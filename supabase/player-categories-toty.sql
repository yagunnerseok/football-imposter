-- FOOTBALL IMPOSTER: TOTY categories (men's only)
-- Final XI + official 12th player. Run once in Supabase SQL Editor.
-- Player rows are inserted only when the name is not already present.

create table if not exists public.player_categories (
  category_key text primary key,
  display_name text not null,
  sort_order integer not null default 0
);

create table if not exists public.player_category_members (
  category_key text not null references public.player_categories(category_key) on delete cascade,
  player_id uuid not null references public.players(id) on delete cascade,
  selection_type text not null check (selection_type in ('xi','12th')),
  primary key (category_key, player_id)
);

create table if not exists public.room_player_categories (
  room_id uuid primary key references public.rooms(id) on delete cascade,
  category_keys text[] not null default '{}',
  updated_at timestamptz not null default now()
);

alter table public.player_categories enable row level security;
alter table public.player_category_members enable row level security;
alter table public.room_player_categories enable row level security;
revoke all on public.player_categories, public.player_category_members, public.room_player_categories from anon, authenticated;

insert into public.player_categories(category_key,display_name,sort_order) values
 ('toty_fifa20','FIFA 20 TOTY',20),
 ('toty_fifa21','FIFA 21 TOTY',21),
 ('toty_fifa22','FIFA 22 TOTY',22),
 ('toty_fifa23','FIFA 23 TOTY',23),
 ('toty_fc24','FC 24 TOTY',24),
 ('toty_fc25','FC 25 TOTY',25),
 ('toty_fc26','FC 26 TOTY',26)
on conflict(category_key) do update set display_name=excluded.display_name, sort_order=excluded.sort_order;

-- Add missing player records. Nationality and position are descriptive metadata.
with source_players(name,nationality,position) as (values
 ('Lionel Messi','Argentina','Forward'),
 ('Virgil van Dijk','Netherlands','Defender'),
 ('Kylian Mbappé','France','Forward'),
 ('Kevin De Bruyne','Belgium','Midfielder'),
 ('Sadio Mané','Senegal','Forward'),
 ('N''Golo Kanté','France','Midfielder'),
 ('Alisson','Brazil','Goalkeeper'),
 ('Matthijs de Ligt','Netherlands','Defender'),
 ('Trent Alexander-Arnold','England','Defender'),
 ('Frenkie de Jong','Netherlands','Midfielder'),
 ('Andrew Robertson','Scotland','Defender'),
 ('Cristiano Ronaldo','Portugal','Forward'),
 ('Robert Lewandowski','Poland','Forward'),
 ('Bruno Fernandes','Portugal','Midfielder'),
 ('Joshua Kimmich','Germany','Midfielder'),
 ('Alphonso Davies','Canada','Defender'),
 ('Sergio Ramos','Spain','Defender'),
 ('Manuel Neuer','Germany','Goalkeeper'),
 ('Karim Benzema','France','Forward'),
 ('Jude Bellingham','England','Midfielder'),
 ('Luka Modrić','Croatia','Midfielder'),
 ('Achraf Hakimi','Morocco','Defender'),
 ('Éder Militão','Brazil','Defender'),
 ('Theo Hernández','France','Defender'),
 ('Thibaut Courtois','Belgium','Goalkeeper'),
 ('Erling Haaland','Norway','Forward'),
 ('João Cancelo','Portugal','Defender'),
 ('Gianluigi Donnarumma','Italy','Goalkeeper'),
 ('Jorginho','Italy','Midfielder'),
 ('Marquinhos','Brazil','Defender'),
 ('Rúben Dias','Portugal','Defender'),
 ('Rodri','Spain','Midfielder'),
 ('Jeremie Frimpong','Netherlands','Defender'),
 ('Alisson','Brazil','Goalkeeper'),
 ('Vini Jr.','Brazil','Forward'),
 ('Mohamed Salah','Egypt','Forward'),
 ('Cole Palmer','England','Midfielder'),
 ('Grimaldo','Spain','Defender'),
 ('William Saliba','France','Defender'),
 ('Carvajal','Spain','Defender'),
 ('Emiliano Martínez','Argentina','Goalkeeper'),
 ('Ousmane Dembélé','France','Forward'),
 ('Declan Rice','England','Midfielder'),
 ('Vitinha','Portugal','Midfielder'),
 ('Pedri','Spain','Midfielder'),
 ('Nuno Mendes','Portugal','Defender'),
 ('Jules Koundé','France','Defender'),
 ('Raphinha','Brazil','Forward')
)
insert into public.players(name,nationality,position)
select s.name,s.nationality,s.position
from (select distinct on (lower(name)) name,nationality,position from source_players order by lower(name)) s
where not exists (select 1 from public.players p where lower(p.name)=lower(s.name));

-- FIFA 20
with picks(category_key,name,selection_type) as (values
 ('toty_fifa20','Alisson','xi'),
 ('toty_fifa20','Virgil van Dijk','xi'),
 ('toty_fifa20','Trent Alexander-Arnold','xi'),
 ('toty_fifa20','Andrew Robertson','xi'),
 ('toty_fifa20','Matthijs de Ligt','xi'),
 ('toty_fifa20','Kevin De Bruyne','xi'),
 ('toty_fifa20','N''Golo Kanté','xi'),
 ('toty_fifa20','Frenkie de Jong','xi'),
 ('toty_fifa20','Lionel Messi','xi'),
 ('toty_fifa20','Kylian Mbappé','xi'),
 ('toty_fifa20','Sadio Mané','xi'),
 ('toty_fifa20','Cristiano Ronaldo','12th'),
 -- FIFA 21
 ('toty_fifa21','Manuel Neuer','xi'),
 ('toty_fifa21','Trent Alexander-Arnold','xi'),
 ('toty_fifa21','Virgil van Dijk','xi'),
 ('toty_fifa21','Sergio Ramos','xi'),
 ('toty_fifa21','Alphonso Davies','xi'),
 ('toty_fifa21','Joshua Kimmich','xi'),
 ('toty_fifa21','Kevin De Bruyne','xi'),
 ('toty_fifa21','Bruno Fernandes','xi'),
 ('toty_fifa21','Cristiano Ronaldo','xi'),
 ('toty_fifa21','Robert Lewandowski','xi'),
 ('toty_fifa21','Kylian Mbappé','xi'),
 ('toty_fifa21','Lionel Messi','12th'),
 -- FIFA 22
 ('toty_fifa22','Gianluigi Donnarumma','xi'),
 ('toty_fifa22','João Cancelo','xi'),
 ('toty_fifa22','Achraf Hakimi','xi'),
 ('toty_fifa22','Rúben Dias','xi'),
 ('toty_fifa22','Marquinhos','xi'),
 ('toty_fifa22','N''Golo Kanté','xi'),
 ('toty_fifa22','Jorginho','xi'),
 ('toty_fifa22','Kevin De Bruyne','xi'),
 ('toty_fifa22','Lionel Messi','xi'),
 ('toty_fifa22','Robert Lewandowski','xi'),
 ('toty_fifa22','Kylian Mbappé','xi'),
 ('toty_fifa22','Cristiano Ronaldo','12th'),
 -- FIFA 23
 ('toty_fifa23','Thibaut Courtois','xi'),
 ('toty_fifa23','Achraf Hakimi','xi'),
 ('toty_fifa23','Virgil van Dijk','xi'),
 ('toty_fifa23','Éder Militão','xi'),
 ('toty_fifa23','Theo Hernández','xi'),
 ('toty_fifa23','Jude Bellingham','xi'),
 ('toty_fifa23','Kevin De Bruyne','xi'),
 ('toty_fifa23','Luka Modrić','xi'),
 ('toty_fifa23','Lionel Messi','xi'),
 ('toty_fifa23','Karim Benzema','xi'),
 ('toty_fifa23','Kylian Mbappé','xi'),
 ('toty_fifa23','Erling Haaland','12th'),
 -- FC 24
 ('toty_fc24','Alisson','xi'),
 ('toty_fc24','Jeremie Frimpong','xi'),
 ('toty_fc24','Virgil van Dijk','xi'),
 ('toty_fc24','Rúben Dias','xi'),
 ('toty_fc24','Theo Hernández','xi'),
 ('toty_fc24','Rodri','xi'),
 ('toty_fc24','Jude Bellingham','xi'),
 ('toty_fc24','Kevin De Bruyne','xi'),
 ('toty_fc24','Kylian Mbappé','xi'),
 ('toty_fc24','Erling Haaland','xi'),
 ('toty_fc24','Lionel Messi','xi'),
 ('toty_fc24','Cristiano Ronaldo','12th'),
 -- FC 25
 ('toty_fc25','Emiliano Martínez','xi'),
 ('toty_fc25','Carvajal','xi'),
 ('toty_fc25','Virgil van Dijk','xi'),
 ('toty_fc25','William Saliba','xi'),
 ('toty_fc25','Grimaldo','xi'),
 ('toty_fc25','Rodri','xi'),
 ('toty_fc25','Jude Bellingham','xi'),
 ('toty_fc25','Cole Palmer','xi'),
 ('toty_fc25','Mohamed Salah','xi'),
 ('toty_fc25','Kylian Mbappé','xi'),
 ('toty_fc25','Vini Jr.','xi'),
 ('toty_fc25','Cristiano Ronaldo','12th'),
 -- FC 26
 ('toty_fc26','Gianluigi Donnarumma','xi'),
 ('toty_fc26','Jules Koundé','xi'),
 ('toty_fc26','William Saliba','xi'),
 ('toty_fc26','Virgil van Dijk','xi'),
 ('toty_fc26','Nuno Mendes','xi'),
 ('toty_fc26','Declan Rice','xi'),
 ('toty_fc26','Vitinha','xi'),
 ('toty_fc26','Pedri','xi'),
 ('toty_fc26','Ousmane Dembélé','xi'),
 ('toty_fc26','Erling Haaland','xi'),
 ('toty_fc26','Kylian Mbappé','xi'),
 ('toty_fc26','Raphinha','12th')
)
insert into public.player_category_members(category_key,player_id,selection_type)
select picks.category_key,p.id,picks.selection_type
from picks
join public.players p on lower(p.name)=lower(picks.name)
on conflict(category_key,player_id) do update set selection_type=excluded.selection_type;

create or replace function public.set_room_player_categories(p_code text,p_player_token text,p_category_keys text[])
returns jsonb
language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_host_id uuid; v_keys text[]; v_total integer;
begin
 select id into v_room_id from public.rooms where code=upper(trim(p_code)) for update;
 if v_room_id is null then raise exception '방을 찾을 수 없습니다.'; end if;
 select id into v_host_id from public.room_players
 where room_id=v_room_id and player_token_hash=md5(p_player_token) and is_host=true;
 if v_host_id is null then raise exception '방장만 선수 카테고리를 선택할 수 있습니다.'; end if;
 if (select status from public.rooms where id=v_room_id) <> 'waiting' then
   raise exception '게임 시작 전 대기실에서만 카테고리를 변경할 수 있습니다.';
 end if;
 select coalesce(array_agg(distinct x order by x),'{}'::text[]) into v_keys
 from unnest(coalesce(p_category_keys,'{}'::text[])) x
 where x <> 'all';
 if exists(select 1 from unnest(v_keys) k where not exists(select 1 from public.player_categories c where c.category_key=k)) then
   raise exception '선택한 카테고리를 찾을 수 없습니다.';
 end if;
 if cardinality(v_keys)>0 then
   select count(distinct m.player_id) into v_total
   from public.player_category_members m where m.category_key=any(v_keys);
   if v_total < 2 then raise exception '선택한 카테고리에 게임을 진행할 선수가 부족합니다.'; end if;
 end if;
 insert into public.room_player_categories(room_id,category_keys,updated_at)
 values(v_room_id,v_keys,now())
 on conflict(room_id) do update set category_keys=excluded.category_keys,updated_at=now();
 return jsonb_build_object('category_keys',v_keys,'player_pool_size',
   case when cardinality(v_keys)=0 then (select count(*) from public.players)
   else (select count(distinct m.player_id) from public.player_category_members m where m.category_key=any(v_keys)) end);
end;
$$;

create or replace function public.start_game_round(p_code text,p_player_token text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare
 v_room public.rooms%rowtype; v_host_id uuid; v_player_count integer; v_round_id uuid;
 v_round_number integer; v_secret_player_id uuid; v_previous_secret_id uuid;
 v_impostor_count integer; v_previous_status text; v_keys text[]; v_pool_count integer;
begin
 select * into v_room from public.rooms where code=upper(trim(p_code)) for update;
 if not found then raise exception '방을 찾을 수 없습니다.'; end if;
 select id into v_host_id from public.room_players
 where room_id=v_room.id and player_token_hash=md5(p_player_token) and is_host=true;
 if v_host_id is null then raise exception '방장만 게임을 시작할 수 있습니다.'; end if;
 if v_room.status not in ('waiting','finished') then raise exception '현재 라운드가 진행 중입니다.'; end if;
 select count(*) into v_player_count from public.room_players where room_id=v_room.id;
 if v_player_count<2 then raise exception '게임 시작에는 최소 2명이 필요합니다.'; end if;
 select category_keys into v_keys from public.room_player_categories where room_id=v_room.id;
 select id,round_number,status,secret_player_id into v_round_id,v_round_number,v_previous_status,v_previous_secret_id
 from public.game_rounds where room_id=v_room.id order by round_number desc limit 1;
 if v_room.status='finished' and (v_round_id is null or v_previous_status<>'finished') then
   raise exception '현재 라운드가 정상적으로 종료되지 않았습니다.';
 end if;
 v_round_number:=coalesce(v_round_number,0)+1;
 if coalesce(cardinality(v_keys),0)=0 then
   select count(*) into v_pool_count from public.players;
 else
   select count(distinct m.player_id) into v_pool_count from public.player_category_members m where m.category_key=any(v_keys);
 end if;
 if v_pool_count<2 then raise exception '선택한 카테고리에 선수가 부족합니다.'; end if;
 if coalesce(cardinality(v_keys),0)=0 then
   select p.id into v_secret_player_id from public.players p
   where p.id is distinct from v_previous_secret_id order by random() limit 1;
 else
   select p.id into v_secret_player_id from public.players p
   join public.player_category_members m on m.player_id=p.id and m.category_key=any(v_keys)
   where p.id is distinct from v_previous_secret_id order by random() limit 1;
 end if;
 if v_secret_player_id is null then raise exception '선수 데이터가 없습니다.'; end if;
 insert into public.game_rounds(room_id,round_number,secret_player_id,status)
 values(v_room.id,v_round_number,v_secret_player_id,'hint') returning id into v_round_id;
 v_impostor_count:=least(v_room.impostor_count,v_player_count-1);
 insert into public.game_round_players(round_id,room_player_id,is_impostor)
 select v_round_id,rp.id,(row_number() over(order by random())<=v_impostor_count)
 from public.room_players rp where rp.room_id=v_room.id;
 update public.rooms set status='playing' where id=v_room.id;
 return jsonb_build_object('round_id',v_round_id,'round_number',v_round_number,'player_count',v_player_count,'status','playing','player_pool_size',v_pool_count);
end;
$$;

revoke all on function public.set_room_player_categories(text,text,text[]) from public;
grant execute on function public.set_room_player_categories(text,text,text[]) to anon,authenticated;
revoke all on function public.start_game_round(text,text) from public;
grant execute on function public.start_game_round(text,text) to anon,authenticated;
