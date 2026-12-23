-- Verified category/player corrections for FOOTBALL IMPOSTER
-- Scope:
-- 1) Merge 9 confirmed duplicate-player groups (10 duplicate rows) without losing
--    category memberships, aliases, draw exclusions, images, or game history.
-- 2) Correct FIFA 21 TOTY: the official Final XI has Cristiano Ronaldo in the XI;
--    Lionel Messi was not selected and FIFA 21 has no separate 12th-player winner.
-- This script is transactional. Review the preflight checks before running.

begin;

create temporary table _player_merge_map (
  old_id uuid primary key,
  keep_id uuid not null,
  old_name text not null,
  canonical_name text not null,
  alias_name text not null
) on commit drop;

insert into _player_merge_map (old_id, keep_id, old_name, canonical_name, alias_name) values
('69682c95-4197-418f-b4d9-3d009af886dd','69a979c7-698c-410d-be14-ddbcbd840e0d','Alisson','Alisson Becker','Alisson'),
('c8b3bfb8-1c8a-4562-99a0-ac2d7ef0832e','5ae45fcb-4b3d-4bd1-97eb-44d50178ad3a','Carvajal','Dani Carvajal','Carvajal'),
('9acefff2-d438-4564-90ac-4ea9659a8093','6bdbed9e-0f80-47ce-abc2-d4213cf1f0fe','Luka Modric','Luka Modrić','Luka Modric'),
('07f85c96-c6c3-4889-86b0-d97cdf2fc5a0','473ed86d-5a2b-4088-853f-eb4b1143adb1','N''Golo Kante','N''Golo Kanté','N''Golo Kante'),
('f1c501a6-1150-44aa-bfc1-d0814f6d02f9','f30ab696-cb4b-4bd6-82b7-b563ddec6073','Ousmane Dembele','Ousmane Dembélé','Ousmane Dembele'),
('eb306d12-abce-4979-ae05-c1cf851a2d89','719ed991-69cb-4e76-9d01-7f12363ebb1b','Ronaldo Nazario','Ronaldo','Ronaldo Nazario'),
('5773a021-d2ad-4bdc-abe6-644852feb369','5d3981cd-cf0d-4f61-b999-2567ae272b41','Sadio Mane','Sadio Mané','Sadio Mane'),
('b845df2d-64a2-4da6-9a76-f964dad57349','ca6bbc42-29ed-4ee9-a2ff-ab3065887be0','Vini Jr.','Vinicius Jr.','Vini Jr.'),
('04e3a9f7-b2f4-44ec-a13c-99aff0cd22c3','ca6bbc42-29ed-4ee9-a2ff-ab3065887be0','Vinicius Junior','Vinicius Jr.','Vinicius Junior'),
('4cabdb00-b332-43cb-a2b0-7122025c58dd','0c1378f2-a890-48ec-9871-196a98b3d6f4','Xavi Hernandez','Xavi','Xavi Hernandez');

do $$
declare
  missing_count integer;
begin
  select count(*) into missing_count
  from _player_merge_map m
  left join public.players oldp on oldp.id = m.old_id and oldp.name = m.old_name
  left join public.players keep on keep.id = m.keep_id
  where oldp.id is null or keep.id is null
     or oldp.nationality is distinct from keep.nationality
     or oldp.position is distinct from keep.position;

  if missing_count <> 0 then
    raise exception 'Preflight failed: one or more player IDs/names/nationality/positions differ from the audited CSV. No changes applied.';
  end if;
end $$;

-- Preserve every category membership from duplicate rows.
insert into public.player_category_members (category_key, player_id, selection_type)
select pcm.category_key, m.keep_id, pcm.selection_type
from public.player_category_members pcm
join _player_merge_map m on m.old_id = pcm.player_id
on conflict (category_key, player_id) do update
set selection_type = case
  when excluded.selection_type = 'winner' then 'winner'
  when public.player_category_members.selection_type = 'winner' then 'winner'
  when excluded.selection_type = 'top10' then 'top10'
  else public.player_category_members.selection_type
end;

-- Preserve references and metadata before removing duplicate rows.
update public.player_aliases pa
set player_id = m.keep_id
from _player_merge_map m
where pa.player_id = m.old_id
  and not exists (
    select 1 from public.player_aliases existing
    where existing.player_id = m.keep_id and existing.alias = pa.alias
  );

delete from public.player_aliases pa
using _player_merge_map m
where pa.player_id = m.old_id;

update public.game_rounds gr
set secret_player_id = m.keep_id
from _player_merge_map m
where gr.secret_player_id = m.old_id;

update public.player_draw_exclusions x
set player_id = m.keep_id
from _player_merge_map m
where x.player_id = m.old_id
  and not exists (
    select 1 from public.player_draw_exclusions existing where existing.player_id = m.keep_id
  );

delete from public.player_draw_exclusions x
using _player_merge_map m
where x.player_id = m.old_id;

update public.players keep
set
  birth_year = coalesce(keep.birth_year, oldp.birth_year),
  current_club = coalesce(keep.current_club, oldp.current_club),
  image_url = coalesce(keep.image_url, oldp.image_url),
  image_source_url = coalesce(keep.image_source_url, oldp.image_source_url),
  image_credit = coalesce(keep.image_credit, oldp.image_credit),
  image_license = coalesce(keep.image_license, oldp.image_license)
from _player_merge_map m
join public.players oldp on oldp.id = m.old_id
where keep.id = m.keep_id;

delete from public.players p
using _player_merge_map m
where p.id = m.old_id;

update public.players p
set name = v.canonical_name
from (values
  ('69a979c7-698c-410d-be14-ddbcbd840e0d'::uuid, 'Alisson Becker'),
  ('5ae45fcb-4b3d-4bd1-97eb-44d50178ad3a'::uuid, 'Dani Carvajal'),
  ('6bdbed9e-0f80-47ce-abc2-d4213cf1f0fe'::uuid, 'Luka Modrić'),
  ('473ed86d-5a2b-4088-853f-eb4b1143adb1'::uuid, 'N''Golo Kanté'),
  ('f30ab696-cb4b-4bd6-82b7-b563ddec6073'::uuid, 'Ousmane Dembélé'),
  ('719ed991-69cb-4e76-9d01-7f12363ebb1b'::uuid, 'Ronaldo'),
  ('5d3981cd-cf0d-4f61-b999-2567ae272b41'::uuid, 'Sadio Mané'),
  ('ca6bbc42-29ed-4ee9-a2ff-ab3065887be0'::uuid, 'Vinicius Jr.'),
  ('0c1378f2-a890-48ec-9871-196a98b3d6f4'::uuid, 'Xavi')
) as v(id, canonical_name)
where p.id = v.id;

-- Retain old spellings and common forms as aliases on the surviving player rows.
insert into public.player_aliases (player_id, alias)
select keep_id, alias_name
from _player_merge_map
on conflict (player_id, alias) do nothing;

-- FIFA 21 official selection: Messi is in the Final XI; Cristiano Ronaldo is
-- the 12th player. Correct the two existing, reversed assignments.
update public.player_category_members
set selection_type = 'xi'
where category_key = 'toty_fifa21'
  and player_id = (
    select id from public.players where name = 'Lionel Messi' and nationality = 'Argentina'
  );

update public.player_category_members
set selection_type = '12th'
where category_key = 'toty_fifa21'
  and player_id = (
    select id from public.players where name = 'Cristiano Ronaldo' and nationality = 'Portugal'
  );

-- Add two confirmed omissions from the official 2002 men's Ballon d'Or top 10:
-- Yıldıray Baştürk (9th) and Alessandro Del Piero (10th).
insert into public.players (name, nationality, position)
select v.name, v.nationality, v.position
from (values
  ('Yıldıray Baştürk', 'Turkey', 'MF'),
  ('Alessandro Del Piero', 'Italy', 'FW')
) as v(name, nationality, position)
where not exists (
  select 1 from public.players p
  where lower(p.name) = lower(v.name)
    and p.nationality = v.nationality
);

insert into public.player_category_members (category_key, player_id, selection_type)
select 'ballon_top10_2000', p.id, 'top10'
from public.players p
where (p.name = 'Yıldıray Baştürk' and p.nationality = 'Turkey')
   or (p.name = 'Alessandro Del Piero' and p.nationality = 'Italy')
on conflict (category_key, player_id) do nothing;

insert into public.player_aliases (player_id, alias)
select p.id, v.alias
from (values
  ('Yıldıray Baştürk', 'Turkey', 'Yildiray Basturk'),
  ('Alessandro Del Piero', 'Italy', 'Del Piero')
) as v(name, nationality, alias)
join public.players p on p.name = v.name and p.nationality = v.nationality
on conflict (player_id, alias) do nothing;

commit;

-- Post-checks: expected 168 players after merging duplicates and adding two missing 2002 top-10 players; FIFA 21 should have 11 XI and one 12th.
select
  (select count(*) from public.players) as total_players_after_merge,
  (select count(*) from public.player_category_members where category_key = 'toty_fifa21' and selection_type = 'xi') as fifa21_xi_count,
  (select count(*) from public.player_category_members where category_key = 'toty_fifa21' and selection_type = '12th') as fifa21_12th_count,
  (select count(*) from public.game_rounds where secret_player_id = '5d3981cd-cf0d-4f61-b999-2567ae272b41') as sadio_mane_game_history;
