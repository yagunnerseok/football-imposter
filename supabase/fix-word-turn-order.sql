-- Fix word turn order: room_players has no created_at column.
-- Run this SQL in Supabase SQL Editor.
create or replace function public.submit_round_word(p_code text,p_player_token text,p_word text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_pid uuid; v_round_id uuid; v_count int; v_total int; v_lap int; v_turn int; v_expected uuid; v_entries jsonb;
begin
 if char_length(trim(p_word)) not between 1 and 24 then raise exception '단어는 1~24자로 입력해 주세요.'; end if;
 select id into v_room_id from public.rooms where code=upper(trim(p_code));
 select id into v_pid from public.room_players where room_id=v_room_id and player_token_hash=md5(p_player_token);
 if v_pid is null then raise exception '참가자 인증에 실패했습니다.'; end if;
 select id into v_round_id from public.game_rounds where room_id=v_room_id order by round_number desc limit 1;
 select count(*) into v_total from public.room_players where room_id=v_room_id;
 select count(*) into v_count from public.game_word_turns where round_id=v_round_id;
 if v_count >= v_total*2 then raise exception '두 바퀴 발표가 끝났습니다. 투표해 주세요.'; end if;
 select rp.id into v_expected from public.room_players rp where rp.room_id=v_room_id
 and not exists(select 1 from public.game_word_turns wt where wt.round_id=v_round_id and wt.room_player_id=rp.id and wt.lap=case when v_count < v_total then 1 else 2 end)
 order by rp.id limit 1;
 if v_expected is distinct from v_pid then raise exception '아직 본인 차례가 아닙니다.'; end if;
 v_lap:=case when v_count < v_total then 1 else 2 end;
 v_turn:=v_count+1;
 insert into public.game_word_turns(round_id,room_player_id,lap,word) values(v_round_id,v_pid,v_lap,trim(p_word));
 select jsonb_agg(jsonb_build_object('nickname',rp.nickname,'word',wt.word,'lap',wt.lap) order by wt.created_at)
 into v_entries from public.game_word_turns wt join public.room_players rp on rp.id=wt.room_player_id where wt.round_id=v_round_id;
 return jsonb_build_object('turn_count',v_turn,'total_turns',v_total*2,'lap',v_lap,'entries',coalesce(v_entries,'[]'::jsonb));
end; $$;
revoke all on function public.submit_round_word(text,text,text) from public;
grant execute on function public.submit_round_word(text,text,text) to anon,authenticated;
