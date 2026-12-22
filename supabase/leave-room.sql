-- Allow a participant to leave a waiting room.
-- If the host leaves, transfer host status to another participant.
-- If the host is the last participant, delete the empty room.
create or replace function public.leave_game_room(p_code text,p_player_token text)
returns jsonb
language plpgsql
security definer
set search_path=public,pg_temp
as $$
declare
  v_room_id uuid;
  v_pid uuid;
  v_is_host boolean;
  v_status text;
  v_next_host uuid;
begin
  select id,status
    into v_room_id,v_status
  from public.rooms
  where code=upper(trim(p_code))
  for update;

  if v_room_id is null then
    raise exception '방을 찾을 수 없습니다.';
  end if;

  select id,is_host
    into v_pid,v_is_host
  from public.room_players
  where room_id=v_room_id
    and player_token_hash=md5(p_player_token);

  if v_pid is null then
    raise exception '이미 방에서 나갔거나 퇴장된 참가자입니다.';
  end if;

  if v_status <> 'waiting' then
    raise exception '게임이 진행 중이거나 종료된 방에서는 나갈 수 없습니다.';
  end if;

  if v_is_host then
    select id
      into v_next_host
    from public.room_players
    where room_id=v_room_id
      and id<>v_pid
    order by id
    limit 1;

    if v_next_host is null then
      delete from public.rooms where id=v_room_id;
      return jsonb_build_object('success',true,'room_deleted',true);
    end if;

    update public.room_players
      set is_host=false
    where room_id=v_room_id and is_host=true;

    update public.room_players
      set is_host=true
    where id=v_next_host;
  end if;

  delete from public.room_players where id=v_pid;

  return jsonb_build_object(
    'success',true,
    'room_deleted',false,
    'new_host_id',v_next_host
  );
end;
$$;

revoke all on function public.leave_game_room(text,text) from public;
grant execute on function public.leave_game_room(text,text) to anon,authenticated;
