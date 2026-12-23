-- FOOTBALL IMPOSTER: safely exclude explicitly non-player records from all future draws.
-- Historical game_rounds references are preserved. Real former players who became
-- managers remain eligible when their position is a playing position.
-- This script only flags rows whose position field explicitly names a non-playing role.

begin;

create table if not exists public.player_draw_exclusions (
  player_id uuid primary key references public.players(id) on delete cascade,
  reason text not null,
  created_at timestamptz not null default now()
);

alter table public.player_draw_exclusions enable row level security;
revoke all on public.player_draw_exclusions from anon, authenticated;

-- Preview the exact rows that will be excluded.
select id, name, nationality, position
from public.players
where lower(coalesce(position, '')) ~
  '(^|[^a-z])(manager|head coach|assistant coach|coach|staff|referee|commentator|pundit|analyst|scout|director|president|owner|administrator)([^a-z]|$)'
order by name;

-- Exclude only those explicitly labelled non-playing roles.
insert into public.player_draw_exclusions(player_id, reason)
select id, 'Non-playing role recorded in position field'
from public.players
where lower(coalesce(position, '')) ~
  '(^|[^a-z])(manager|head coach|assistant coach|coach|staff|referee|commentator|pundit|analyst|scout|director|president|owner|administrator)([^a-z]|$)'
on conflict (player_id) do nothing;

-- Preserve the existing category and multi-round behavior, filtering exclusions.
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
   select count(*) into v_pool_count from public.players p
   where not exists(select 1 from public.player_draw_exclusions x where x.player_id=p.id);
 else
   select count(distinct m.player_id) into v_pool_count
   from public.player_category_members m
   join public.players p on p.id=m.player_id
   where m.category_key=any(v_keys)
     and not exists(select 1 from public.player_draw_exclusions x where x.player_id=p.id);
 end if;
 if v_pool_count<2 then raise exception '선택한 카테고리에 선수가 부족합니다.'; end if;
 if coalesce(cardinality(v_keys),0)=0 then
   select p.id into v_secret_player_id from public.players p
   where p.id is distinct from v_previous_secret_id
     and not exists(select 1 from public.player_draw_exclusions x where x.player_id=p.id)
   order by random() limit 1;
 else
   select p.id into v_secret_player_id from public.players p
   join public.player_category_members m on m.player_id=p.id and m.category_key=any(v_keys)
   where p.id is distinct from v_previous_secret_id
     and not exists(select 1 from public.player_draw_exclusions x where x.player_id=p.id)
   order by random() limit 1;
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

revoke all on function public.start_game_round(text,text) from public;
grant execute on function public.start_game_round(text,text) to anon,authenticated;

commit;

-- Verification: excluded records and reasons.
select p.name, p.position, x.reason
from public.player_draw_exclusions x
join public.players p on p.id=x.player_id
order by p.name;
