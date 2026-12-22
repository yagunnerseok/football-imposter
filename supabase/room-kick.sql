-- Host can remove inactive participants from a waiting room.
create or replace function public.get_room_admin_state(p_code text,p_player_token text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_pid uuid; v_host boolean; v_players jsonb;
begin
 select id into v_room_id from public.rooms where code=upper(trim(p_code));
 if v_room_id is null then raise exception '방을 찾을 수 없습니다.'; end if;
 select id,is_host into v_pid,v_host from public.room_players where room_id=v_room_id and player_token_hash=md5(p_player_token);
 if v_pid is null then raise exception '방 참가 정보가 만료됐습니다. 다시 입장해 주세요.'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',id,'nickname',nickname,'is_host',is_host) order by id),'[]'::jsonb) into v_players from public.room_players where room_id=v_room_id;
 return jsonb_build_object('is_host',v_host,'my_player_id',v_pid,'players',v_players);
end; $$;
create or replace function public.kick_game_player(p_code text,p_host_token text,p_target_player_id uuid)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_host_id uuid; v_status text; v_target_host boolean; v_nick text;
begin
 select id,status into v_room_id,v_status from public.rooms where code=upper(trim(p_code)) for update;
 if v_room_id is null then raise exception '방을 찾을 수 없습니다.'; end if;
 select id into v_host_id from public.room_players where room_id=v_room_id and player_token_hash=md5(p_host_token) and is_host=true;
 if v_host_id is null then raise exception '방장만 참가자를 퇴장시킬 수 있습니다.'; end if;
 if v_status<>'waiting' then raise exception '게임이 시작된 뒤에는 참가자를 퇴장시킬 수 없습니다.'; end if;
 select is_host,nickname into v_target_host,v_nick from public.room_players where id=p_target_player_id and room_id=v_room_id;
 if not found then raise exception '해당 참가자가 방에 없습니다.'; end if;
 if v_target_host then raise exception '방장은 퇴장시킬 수 없습니다.'; end if;
 delete from public.room_players where id=p_target_player_id and room_id=v_room_id;
 return jsonb_build_object('success',true,'nickname',v_nick);
end; $$;
revoke all on function public.get_room_admin_state(text,text) from public;
revoke all on function public.kick_game_player(text,text,uuid) from public;
grant execute on function public.get_room_admin_state(text,text) to anon,authenticated;
grant execute on function public.kick_game_player(text,text,uuid) to anon,authenticated;