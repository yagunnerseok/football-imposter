-- FOOTBALL IMPOSTER: first playable round
-- Run this file in Supabase SQL Editor after the base schema and RPCs exist.

create table if not exists public.game_round_players (
  id uuid primary key default gen_random_uuid(),
  round_id uuid not null references public.game_rounds(id) on delete cascade,
  room_player_id uuid not null references public.room_players(id) on delete cascade,
  is_impostor boolean not null default false,
  created_at timestamptz not null default now(),
  unique (round_id, room_player_id)
);

alter table public.game_round_players enable row level security;
revoke all on public.game_round_players from anon, authenticated;

create or replace function public.start_game_round(p_code text, p_player_token text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_room public.rooms%rowtype;
  v_host_id uuid;
  v_player_count integer;
  v_round_id uuid;
  v_round_number integer;
  v_secret_player_id uuid;
  v_impostor_count integer;
begin
  select * into v_room
  from public.rooms
  where code = upper(trim(p_code))
  for update;

  if not found then raise exception '방을 찾을 수 없습니다.'; end if;

  select id into v_host_id
  from public.room_players
  where room_id = v_room.id
    and player_token_hash = md5(p_player_token)
    and is_host = true;

  if v_host_id is null then raise exception '방장만 게임을 시작할 수 있습니다.'; end if;
  if v_room.status <> 'waiting' then raise exception '이미 시작된 게임입니다.'; end if;

  select count(*) into v_player_count
  from public.room_players where room_id = v_room.id;
  if v_player_count < 2 then raise exception '게임 시작에는 최소 2명이 필요합니다.'; end if;

  select id into v_secret_player_id from public.players order by random() limit 1;
  if v_secret_player_id is null then raise exception '선수 데이터가 없습니다.'; end if;

  select coalesce(max(round_number), 0) + 1 into v_round_number
  from public.game_rounds where room_id = v_room.id;

  insert into public.game_rounds(room_id, round_number, secret_player_id, status)
  values (v_room.id, v_round_number, v_secret_player_id, 'hint')
  returning id into v_round_id;

  v_impostor_count := least(v_room.impostor_count, v_player_count - 1);

  insert into public.game_round_players(round_id, room_player_id, is_impostor)
  select v_round_id, rp.id,
         (row_number() over (order by random()) <= v_impostor_count)
  from public.room_players rp
  where rp.room_id = v_room.id;

  update public.rooms set status = 'playing' where id = v_room.id;

  return jsonb_build_object(
    'round_id', v_round_id,
    'round_number', v_round_number,
    'player_count', v_player_count,
    'status', 'playing'
  );
end;
$$;

create or replace function public.get_my_round_card(p_code text, p_player_token text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_room_id uuid;
  v_player_id uuid;
  v_round public.game_rounds%rowtype;
  v_is_impostor boolean;
  v_player jsonb;
begin
  select id into v_room_id from public.rooms where code = upper(trim(p_code));
  if v_room_id is null then raise exception '방을 찾을 수 없습니다.'; end if;

  select id into v_player_id
  from public.room_players
  where room_id = v_room_id and player_token_hash = md5(p_player_token);
  if v_player_id is null then raise exception '참가자 인증에 실패했습니다.'; end if;

  select * into v_round
  from public.game_rounds
  where room_id = v_room_id
  order by round_number desc
  limit 1;
  if v_round.id is null then raise exception '아직 시작된 라운드가 없습니다.'; end if;

  select is_impostor into v_is_impostor
  from public.game_round_players
  where round_id = v_round.id and room_player_id = v_player_id;
  if v_is_impostor is null then raise exception '라운드 참가 정보를 찾을 수 없습니다.'; end if;

  if v_is_impostor then
    v_player := null;
  else
    select jsonb_build_object(
      'name', name,
      'nationality', nationality,
      'position', position,
      'current_club', current_club,
      'birth_year', birth_year
    ) into v_player
    from public.players where id = v_round.secret_player_id;
  end if;

  return jsonb_build_object(
    'round_number', v_round.round_number,
    'is_impostor', v_is_impostor,
    'player', v_player,
    'status', v_round.status
  );
end;
$$;

revoke all on function public.start_game_round(text, text) from public;
revoke all on function public.get_my_round_card(text, text) from public;
grant execute on function public.start_game_round(text, text) to anon, authenticated;
grant execute on function public.get_my_round_card(text, text) to anon, authenticated;
