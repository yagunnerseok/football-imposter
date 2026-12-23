-- Shared voting progress and final result for all players. Run in Supabase SQL Editor.
alter table public.game_rounds add column if not exists final_winner text;
create or replace function public.cast_round_vote(p_code text,p_player_token text,p_target_nickname text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_pid uuid; v_target uuid; v_round_id uuid; v_total int; v_words int; v_votes int; v_imp uuid; v_imp_nick text; v_caught boolean;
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
 select count(*) into v_votes from public.game_round_votes where round_id=v_round_id;
 if v_votes=v_total then raise exception '투표가 이미 마감됐습니다.'; end if;
 insert into public.game_round_votes(round_id,voter_id,target_id) values(v_round_id,v_pid,v_target) on conflict(round_id,voter_id) do update set target_id=excluded.target_id;
 select count(*) into v_votes from public.game_round_votes where round_id=v_round_id;
 select rp.id,rp.nickname into v_imp,v_imp_nick from public.game_round_players grp join public.room_players rp on rp.id=grp.room_player_id where grp.round_id=v_round_id and grp.is_impostor=true;
 select count(*) into v_words from public.game_round_votes where round_id=v_round_id and target_id=v_imp;
 v_caught:=v_words > v_total/2;
 if v_votes=v_total and not v_caught then
  update public.game_rounds set status='finished',final_winner='impostor' where id=v_round_id;
  update public.rooms set status='finished' where id=v_room_id;
 end if;
 return jsonb_build_object('votes_cast',v_votes,'votes_needed',v_total,'impostor_caught',v_caught,'vote_complete',v_votes=v_total);
end; $$;
create or replace function public.get_round_vote_state(p_code text,p_player_token text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_pid uuid; v_round public.game_rounds%rowtype; v_total int; v_votes int; v_imp uuid; v_imp_votes int; v_has_voted boolean; v_winner text; v_name text; v_imp_nick text; v_vote_details jsonb;
begin
 select id into v_room_id from public.rooms where code=upper(trim(p_code));
 select id into v_pid from public.room_players where room_id=v_room_id and player_token_hash=md5(p_player_token);
 if v_pid is null then raise exception '참가자 인증에 실패했습니다.'; end if;
 select * into v_round from public.game_rounds where room_id=v_room_id order by round_number desc limit 1;
 if v_round.id is null then raise exception '시작된 라운드가 없습니다.'; end if;
 select count(*) into v_total from public.room_players where room_id=v_room_id;
 select count(*) into v_votes from public.game_round_votes where round_id=v_round.id;
 select exists(select 1 from public.game_round_votes where round_id=v_round.id and voter_id=v_pid) into v_has_voted;
 select grp.room_player_id,rp.nickname into v_imp,v_imp_nick from public.game_round_players grp join public.room_players rp on rp.id=grp.room_player_id where grp.round_id=v_round.id and grp.is_impostor=true;
 select count(*) into v_imp_votes from public.game_round_votes where round_id=v_round.id and target_id=v_imp;
 select coalesce(jsonb_agg(jsonb_build_object('voter',voter.nickname,'target',target.nickname) order by voter.nickname),'[]'::jsonb) into v_vote_details
 from public.game_round_votes grv join public.room_players voter on voter.id=grv.voter_id join public.room_players target on target.id=grv.target_id where grv.round_id=v_round.id;
 v_winner:=v_round.final_winner;
 if v_winner is null and v_round.status='finished' then v_winner:='impostor'; end if;
 if v_winner is not null then select p.name into v_name from public.players p where p.id=v_round.secret_player_id; end if;
 return jsonb_build_object('votes_cast',v_votes,'votes_needed',v_total,'has_voted',v_has_voted,'vote_complete',v_votes=v_total,'impostor_caught',v_imp_votes > v_total/2,'finished',v_winner is not null,'winner',v_winner,'secret_player',v_name,'impostor_nickname',case when v_winner is not null then v_imp_nick else null end,'vote_details',case when v_votes=v_total then v_vote_details else '[]'::jsonb end);
end; $$;
insert into public.player_aliases(player_id,alias)
select p.id,a.alias
from (values
 ('Ruud Gullit','루드 굴리트'),
 ('Ruud Gullit','굴리트'),
 ('Ruud Gullit','루드굴리트'),
 ('Roberto Carlos','호베르토 카를로스'),
 ('Roberto Carlos','호베르투 카를루스'),
 ('Roberto Carlos','로베르토 카를로스'),
 ('Roberto Carlos','호베르토카를로스'),
 ('Roberto Carlos','카를로스')
) as a(player_name,alias)
join public.players p on lower(p.name)=lower(a.player_name)
on conflict(player_id,alias) do nothing;

create or replace function public.submit_impostor_guess(p_code text,p_player_token text,p_guess text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_pid uuid; v_round public.game_rounds%rowtype; v_imp boolean; v_name text; v_correct boolean; v_imp_nick text; v_total int; v_votes int; v_imp_votes int;
begin
 select id into v_room_id from public.rooms where code=upper(trim(p_code));
 select id into v_pid from public.room_players where room_id=v_room_id and player_token_hash=md5(p_player_token);
 select * into v_round from public.game_rounds where room_id=v_room_id order by round_number desc limit 1;
 select is_impostor into v_imp from public.game_round_players where round_id=v_round.id and room_player_id=v_pid;
 select nickname into v_imp_nick from public.room_players where id=v_pid;
 if not coalesce(v_imp,false) then raise exception '임포스터만 최종 추측을 할 수 있습니다.'; end if;
 if v_round.status='finished' then raise exception '이미 게임이 종료됐습니다.'; end if;
 select count(*) into v_total from public.room_players where room_id=v_room_id;
 select count(*) into v_votes from public.game_round_votes where round_id=v_round.id;
 select count(*) into v_imp_votes from public.game_round_votes where round_id=v_round.id and target_id=v_pid;
 if v_votes<>v_total or v_imp_votes<=v_total/2 then raise exception '모든 참가자의 투표가 끝나고 과반수 지목을 받은 뒤에만 추측할 수 있습니다.'; end if;
 select name into v_name from public.players where id=v_round.secret_player_id;
 v_correct:=
  regexp_replace(lower(trim(coalesce(p_guess,''))),'[^a-z0-9가-힣]','','g')
  = regexp_replace(lower(trim(coalesce(v_name,''))),'[^a-z0-9가-힣]','','g')
  or exists (
    select 1 from public.player_aliases pa
    where pa.player_id=v_round.secret_player_id
      and regexp_replace(lower(trim(pa.alias)),'[^a-z0-9가-힣]','','g')
        = regexp_replace(lower(trim(coalesce(p_guess,''))),'[^a-z0-9가-힣]','','g')
  );
 update public.game_rounds set status='finished',final_winner=case when v_correct then 'impostor' else 'players' end where id=v_round.id;
 update public.rooms set status='finished' where id=v_room_id;
 return jsonb_build_object('correct',v_correct,'secret_player',v_name,'winner',case when v_correct then 'impostor' else 'players' end,'impostor_nickname',v_imp_nick);
end; $$;
revoke all on function public.get_round_vote_state(text,text) from public;
grant execute on function public.get_round_vote_state(text,text) to anon,authenticated;
revoke all on function public.cast_round_vote(text,text,text) from public;
grant execute on function public.cast_round_vote(text,text,text) to anon,authenticated;
revoke all on function public.submit_impostor_guess(text,text,text) from public;
grant execute on function public.submit_impostor_guess(text,text,text) to anon,authenticated;
