-- FOOTBALL IMPOSTER: allow starting the next round after a finished round.
-- Run this migration once in Supabase SQL Editor.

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
  v_previous_secret_id uuid;
  v_impostor_count integer;
  v_previous_status text;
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

  if v_room.status not in ('waiting', 'finished') then
    raise exception '현재 라운드가 진행 중입니다.';
  end if;

  select count(*) into v_player_count
  from public.room_players where room_id = v_room.id;
  if v_player_count < 2 then raise exception '게임 시작에는 최소 2명이 필요합니다.'; end if;

  select id, round_number, status, secret_player_id
    into v_round_id, v_round_number, v_previous_status, v_previous_secret_id
  from public.game_rounds
  where room_id = v_room.id
  order by round_number desc
  limit 1;

  if v_room.status = 'finished' and
     (v_round_id is null or v_previous_status <> 'finished') then
    raise exception '현재 라운드가 정상적으로 종료되지 않았습니다.';
  end if;

  if v_round_id is null then
    v_round_number := 1;
  else
    v_round_number := v_round_number + 1;
  end if;

  -- Prefer a different secret player on consecutive rounds when the player pool allows it.
  if (select count(*) from public.players) > 1 then
    select id into v_secret_player_id
    from public.players
    where id <> v_previous_secret_id
    order by random()
    limit 1;
  end if;

  if v_secret_player_id is null then
    select id into v_secret_player_id from public.players order by random() limit 1;
  end if;

  if v_secret_player_id is null then raise exception '선수 데이터가 없습니다.'; end if;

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

revoke all on function public.start_game_round(text, text) from public;
grant execute on function public.start_game_round(text, text) to anon, authenticated;
