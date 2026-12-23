-- FOOTBALL IMPOSTER: safe player deduplication + 2002 Ballon d'Or TOP 10 additions
-- Single DO statement: no temporary tables, so it can be run as one selected statement.
-- Preserves category memberships, aliases, exclusions, game history and photo metadata.
-- Run only after reviewing the preflight checks below.

do $$
declare
  m record;
  v_old public.players%rowtype;
  v_keep public.players%rowtype;
begin
  for m in
    select *
    from (values
      ('69682c95-4197-418f-b4d9-3d009af886dd'::uuid,'69a979c7-698c-410d-be14-ddbcbd840e0d'::uuid,'Alisson','Alisson Becker','Alisson'),
      ('c8b3bfb8-1c8a-4562-99a0-ac2d7ef0832e'::uuid,'5ae45fcb-4b3d-4bd1-97eb-44d50178ad3a'::uuid,'Carvajal','Dani Carvajal','Carvajal'),
      ('9acefff2-d438-4564-90ac-4ea9659a8093'::uuid,'6bdbed9e-0f80-47ce-abc2-d4213cf1f0fe'::uuid,'Luka Modric','Luka Modrić','Luka Modric'),
      ('07f85c96-c6c3-4889-86b0-d97cdf2fc5a0'::uuid,'473ed86d-5a2b-4088-853f-eb4b1143adb1'::uuid,'N''Golo Kante','N''Golo Kanté','N''Golo Kante'),
      ('f1c501a6-1150-44aa-bfc1-d0814f6d02f9'::uuid,'f30ab696-cb4b-4bd6-82b7-b563ddec6073'::uuid,'Ousmane Dembele','Ousmane Dembélé','Ousmane Dembele'),
      ('eb306d12-abce-4979-ae05-c1cf851a2d89'::uuid,'719ed991-69cb-4e76-9d01-7f12363ebb1b'::uuid,'Ronaldo Nazario','Ronaldo','Ronaldo Nazario'),
      ('5773a021-d2ad-4bdc-abe6-644852feb369'::uuid,'5d3981cd-cf0d-4f61-b999-2567ae272b41'::uuid,'Sadio Mane','Sadio Mané','Sadio Mane'),
      ('b845df2d-64a2-4da6-9a76-f964dad57349'::uuid,'ca6bbc42-29ed-4ee9-a2ff-ab3065887be0'::uuid,'Vini Jr.','Vinicius Jr.','Vini Jr.'),
      ('04e3a9f7-b2f4-44ec-a13c-99aff0cd22c3'::uuid,'ca6bbc42-29ed-4ee9-a2ff-ab3065887be0'::uuid,'Vinicius Junior','Vinicius Jr.','Vinicius Junior'),
      ('4cabdb00-b332-43cb-a2b0-7122025c58dd'::uuid,'0c1378f2-a890-48ec-9871-196a98b3d6f4'::uuid,'Xavi Hernandez','Xavi','Xavi Hernandez')
    ) as t(old_id,keep_id,old_name,canonical_name,alias_name)
  loop
    select * into v_old from public.players where id=m.old_id;
    select * into v_keep from public.players where id=m.keep_id;

    if v_old.id is null or v_keep.id is null
       or v_old.name <> m.old_name
       or v_old.nationality is distinct from v_keep.nationality
       or v_old.position is distinct from v_keep.position then
      raise exception 'Preflight failed for duplicate mapping % -> %. No changes committed.', m.old_name, m.canonical_name;
    end if;

    -- Move category memberships; preserve winner/top10 classification where present.
    insert into public.player_category_members(category_key,player_id,selection_type)
    select category_key,m.keep_id,selection_type
    from public.player_category_members
    where player_id=m.old_id
    on conflict(category_key,player_id) do update
    set selection_type = case
      when excluded.selection_type='winner' then 'winner'
      when public.player_category_members.selection_type='winner' then 'winner'
      when excluded.selection_type='top10' then 'top10'
      when public.player_category_members.selection_type='top10' then 'top10'
      when excluded.selection_type='12th' then '12th'
      else public.player_category_members.selection_type
    end;

    -- Copy aliases without violating the per-player unique constraint.
    insert into public.player_aliases(player_id,alias)
    select m.keep_id,pa.alias
    from public.player_aliases pa
    where pa.player_id=m.old_id
    on conflict(player_id,alias) do nothing;
    insert into public.player_aliases(player_id,alias)
    values(m.keep_id,m.alias_name)
    on conflict(player_id,alias) do nothing;
    delete from public.player_aliases where player_id=m.old_id;

    -- Preserve references from game history.
    update public.game_rounds set secret_player_id=m.keep_id
    where secret_player_id=m.old_id;

    -- Preserve draw exclusions.
    insert into public.player_draw_exclusions(player_id,reason,created_at)
    select m.keep_id,reason,created_at
    from public.player_draw_exclusions
    where player_id=m.old_id
    on conflict(player_id) do nothing;
    delete from public.player_draw_exclusions where player_id=m.old_id;

    -- Keep any available metadata/photo fields from either record.
    update public.players k
    set birth_year=coalesce(k.birth_year,o.birth_year),
        current_club=coalesce(k.current_club,o.current_club),
        image_url=coalesce(k.image_url,o.image_url),
        image_source_url=coalesce(k.image_source_url,o.image_source_url),
        image_credit=coalesce(k.image_credit,o.image_credit),
        image_license=coalesce(k.image_license,o.image_license)
    from public.players o
    where k.id=m.keep_id and o.id=m.old_id;

    delete from public.players where id=m.old_id;
    update public.players set name=m.canonical_name where id=m.keep_id;
  end loop;

  -- Add two missing 2002 men's Ballon d'Or top-10 players if absent.
  insert into public.players(name,nationality,position)
  select 'Yıldıray Baştürk','Turkey','MF'
  where not exists(select 1 from public.players where lower(name)=lower('Yıldıray Baştürk') and nationality='Turkey');

  insert into public.players(name,nationality,position)
  select 'Alessandro Del Piero','Italy','FW'
  where not exists(select 1 from public.players where lower(name)=lower('Alessandro Del Piero') and nationality='Italy');

  insert into public.player_category_members(category_key,player_id,selection_type)
  select 'ballon_top10_2000',id,'top10'
  from public.players
  where (name='Yıldıray Baştürk' and nationality='Turkey')
     or (name='Alessandro Del Piero' and nationality='Italy')
  on conflict(category_key,player_id) do nothing;

  insert into public.player_aliases(player_id,alias)
  select id,'Yildiray Basturk' from public.players
  where name='Yıldıray Baştürk' and nationality='Turkey'
  on conflict(player_id,alias) do nothing;

  insert into public.player_aliases(player_id,alias)
  select id,'Del Piero' from public.players
  where name='Alessandro Del Piero' and nationality='Italy'
  on conflict(player_id,alias) do nothing;
end $$;

-- Read-only verification after the DO block:
select
  (select count(*) from public.players) as total_players,
  (select count(*) from public.player_categories) as category_types,
  (select count(*) from public.player_category_members where category_key='ballon_winners_2000') as ballon_winners,
  (select count(distinct player_id) from public.player_category_members where category_key='ballon_top10_2000') as ballon_top10,
  (select count(*) from public.player_category_members where category_key='toty_fifa20') as fifa20_members,
  (select count(*) from public.player_category_members where category_key='toty_fifa21') as fifa21_members,
  (select count(*) from public.player_category_members where category_key='toty_fifa22') as fifa22_members,
  (select count(*) from public.player_category_members where category_key='toty_fifa23') as fifa23_members,
  (select count(*) from public.player_category_members where category_key='toty_fc24') as fc24_members,
  (select count(*) from public.player_category_members where category_key='toty_fc25') as fc25_members,
  (select count(*) from public.player_category_members where category_key='toty_fc26') as fc26_members;
