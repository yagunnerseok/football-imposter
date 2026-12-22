-- FOOTBALL IMPOSTER: two-lap word clues, voting and impostor final guess
create table if not exists public.game_word_turns (
 id uuid primary key default gen_random_uuid(),
 round_id uuid not null references public.game_rounds(id) on delete cascade,
 room_player_id uuid not null references public.room_players(id) on delete cascade,
 lap integer not null check (lap between 1 and 2),
 word text not null check (char_length(trim(word)) between 1 and 24),
 created_at timestamptz not null default now(),
 unique(round_id, room_player_id, lap)
);
create table if not exists public.game_round_votes (
 id uuid primary key default gen_random_uuid(),
 round_id uuid not null references public.game_rounds(id) on delete cascade,
 voter_id uuid not null references public.room_players(id) on delete cascade,
 target_id uuid not null references public.room_players(id) on delete cascade,
 created_at timestamptz not null default now(),
 unique(round_id, voter_id)
);
alter table public.game_word_turns enable row level security;
alter table public.game_round_votes enable row level security;
revoke all on public.game_word_turns, public.game_round_votes from anon, authenticated;

create or replace function public.get_my_round_card(p_code text,p_player_token text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_player_id uuid; v_round public.game_rounds%rowtype; v_imp boolean; v_player jsonb; v_hint text;
begin
 select id into v_room_id from public.rooms where code=upper(trim(p_code));
 if v_room_id is null then raise exception '방을 찾을 수 없습니다.'; end if;
 select id into v_player_id from public.room_players where room_id=v_room_id and player_token_hash=md5(p_player_token);
 if v_player_id is null then raise exception '참가자 인증에 실패했습니다.'; end if;
 select * into v_round from public.game_rounds where room_id=v_room_id order by round_number desc limit 1;
 if v_round.id is null then raise exception '아직 시작된 라운드가 없습니다.'; end if;
 select is_impostor into v_imp from public.game_round_players where round_id=v_round.id and room_player_id=v_player_id;
 if v_imp is null then raise exception '라운드 참가 정보를 찾을 수 없습니다.'; end if;
 select nationality into v_hint from public.players where id=v_round.secret_player_id;
 if not v_imp then
  select jsonb_build_object('name',name,'nationality',nationality,'position',position,'current_club',current_club,'birth_year',birth_year)
  into v_player from public.players where id=v_round.secret_player_id;
 end if;
 return jsonb_build_object('round_number',v_round.round_number,'is_impostor',v_imp,'player',v_player,'public_hint',v_hint,'status',v_round.status);
end; $$;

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
 order by rp.created_at, rp.id limit 1;
 if v_expected is distinct from v_pid then raise exception '아직 본인 차례가 아닙니다.'; end if;
 v_lap:=case when v_count < v_total then 1 else 2 end;
 v_turn:=v_count+1;
 insert into public.game_word_turns(round_id,room_player_id,lap,word) values(v_round_id,v_pid,v_lap,trim(p_word));
 select jsonb_agg(jsonb_build_object('nickname',rp.nickname,'word',wt.word,'lap',wt.lap) order by wt.created_at)
 into v_entries from public.game_word_turns wt join public.room_players rp on rp.id=wt.room_player_id where wt.round_id=v_round_id;
 return jsonb_build_object('turn_count',v_turn,'total_turns',v_total*2,'lap',v_lap,'entries',coalesce(v_entries,'[]'::jsonb));
end; $$;

create or replace function public.cast_round_vote(p_code text,p_player_token text,p_target_nickname text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_pid uuid; v_target uuid; v_round_id uuid; v_total int; v_words int; v_votes int; v_imp uuid; v_imp_nick text; v_caught boolean; v_result jsonb;
begin
 select id into v_room_id from public.rooms where code=upper(trim(p_code));
 select id into v_pid from public.room_players where room_id=v_room_id and player_token_hash=md5(p_player_token);
 select id into v_round_id from public.game_rounds where room_id=v_room_id order by round_number desc limit 1;
 select id into v_target from public.room_players where room_id=v_room_id and nickname=p_target_nickname;
 if v_pid is null or v_target is null then raise exception '참가자 정보를 확인할 수 없습니다.'; end if;
 if v_pid=v_target then raise exception '자기 자신에게 투표할 수 없습니다.'; end if;
 select count(*) into v_total from public.room_players where room_id=v_room_id;
 select count(*) into v_words from public.game_word_turns where round_id=v_round_id;
 if v_words < v_total*2 then raise exception '두 바퀴 단어 발표가 끝난 뒤 투표할 수 있습니다.'; end if;
 insert into public.game_round_votes(round_id,voter_id,target_id) values(v_round_id,v_pid,v_target)
 on conflict(round_id,voter_id) do update set target_id=excluded.target_id;
 select count(*) into v_votes from public.game_round_votes where round_id=v_round_id;
 select rp.id,rp.nickname into v_imp,v_imp_nick from public.game_round_players grp join public.room_players rp on rp.id=grp.room_player_id
 where grp.round_id=v_round_id and grp.is_impostor=true;
 select jsonb_build_object('votes_received',count(*)) into v_result from public.game_round_votes where round_id=v_round_id and target_id=v_imp;
 v_caught:=coalesce((v_result->>'votes_received')::int,0) > v_total/2;
 return jsonb_build_object('votes_cast',v_votes,'votes_needed',v_total,'impostor_caught',v_caught,'impostor_nickname',case when v_votes=v_total then v_imp_nick else null end,'vote_complete',v_votes=v_total);
end; $$;

create or replace function public.submit_impostor_guess(p_code text,p_player_token text,p_guess text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_pid uuid; v_round public.game_rounds%rowtype; v_imp boolean; v_name text; v_correct boolean;
begin
 select id into v_room_id from public.rooms where code=upper(trim(p_code));
 select id into v_pid from public.room_players where room_id=v_room_id and player_token_hash=md5(p_player_token);
 select * into v_round from public.game_rounds where room_id=v_room_id order by round_number desc limit 1;
 select is_impostor into v_imp from public.game_round_players where round_id=v_round.id and room_player_id=v_pid;
 if not coalesce(v_imp,false) then raise exception '임포스터만 최종 추측을 할 수 있습니다.'; end if;
 select name into v_name from public.players where id=v_round.secret_player_id;
 v_correct:=lower(trim(p_guess))=lower(trim(v_name));
 update public.game_rounds set status='finished' where id=v_round.id;
 update public.rooms set status='finished' where id=v_room_id;
 return jsonb_build_object('correct',v_correct,'secret_player',v_name,'winner',case when v_correct then 'impostor' else 'players' end);
end; $$;
revoke all on function public.submit_round_word(text,text,text) from public;
revoke all on function public.cast_round_vote(text,text,text) from public;
revoke all on function public.submit_impostor_guess(text,text,text) from public;
grant execute on function public.submit_round_word(text,text,text) to anon,authenticated;
grant execute on function public.cast_round_vote(text,text,text) to anon,authenticated;
grant execute on function public.submit_impostor_guess(text,text,text) to anon,authenticated;
