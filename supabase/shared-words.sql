-- Shared word list for every participant. Run in Supabase SQL Editor.
create or replace function public.get_round_words(p_code text,p_player_token text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_pid uuid; v_round_id uuid; v_entries jsonb; v_total int; v_count int;
begin
 select id into v_room_id from public.rooms where code=upper(trim(p_code));
 if v_room_id is null then raise exception '방을 찾을 수 없습니다.'; end if;
 select id into v_pid from public.room_players where room_id=v_room_id and player_token_hash=md5(p_player_token);
 if v_pid is null then raise exception '참가자 인증에 실패했습니다.'; end if;
 select id into v_round_id from public.game_rounds where room_id=v_room_id order by round_number desc limit 1;
 if v_round_id is null then raise exception '시작된 라운드가 없습니다.'; end if;
 select count(*) into v_total from public.room_players where room_id=v_room_id;
 select count(*) into v_count from public.game_word_turns where round_id=v_round_id;
 select coalesce(jsonb_agg(jsonb_build_object('nickname',rp.nickname,'word',wt.word,'lap',wt.lap) order by wt.created_at,wt.id),'[]'::jsonb)
 into v_entries from public.game_word_turns wt join public.room_players rp on rp.id=wt.room_player_id where wt.round_id=v_round_id;
 return jsonb_build_object('entries',v_entries,'turn_count',v_count,'total_turns',v_total*2);
end; $$;
revoke all on function public.get_round_words(text,text) from public;
grant execute on function public.get_round_words(text,text) to anon,authenticated;
