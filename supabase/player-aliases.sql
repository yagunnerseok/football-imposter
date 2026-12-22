-- Korean / common aliases for final player guesses.
create table if not exists public.player_aliases (
 id uuid primary key default gen_random_uuid(),
 player_id uuid not null references public.players(id) on delete cascade,
 alias text not null,
 unique(player_id, alias)
);
alter table public.player_aliases enable row level security;
revoke all on public.player_aliases from anon, authenticated;

insert into public.player_aliases(player_id,alias)
select p.id,a.alias
from (values
 ('Eden Hazard','아자르'),('Eden Hazard','에덴 아자르'),('Eden Hazard','에당 아자르'),('Eden Hazard','에덴 하자드'),
 ('Son Heung-min','손흥민'),('Son Heung-min','흥민'),('Son Heung-min','쏘니'),('Son Heung-min','SONNY'),
 ('Cristiano Ronaldo','호날두'),('Cristiano Ronaldo','크리스티아누 호날두'),('Cristiano Ronaldo','크리스티아누 호나우두'),('Cristiano Ronaldo','날두'),('Cristiano Ronaldo','CR7'),
 ('Lionel Messi','메시'),('Lionel Messi','리오넬 메시'),('Lionel Messi','라 풀가'),('Lionel Messi','라풀가'),
 ('Kylian Mbappe','음바페'),('Kylian Mbappe','킬리안 음바페'),('Kylian Mbappé','음바페'),('Kylian Mbappé','킬리안 음바페'),
 ('Neymar','네이마르'),('Neymar','네이'),('Mohamed Salah','살라'),('Mohamed Salah','모하메드 살라'),('Mohamed Salah','이집트 왕'),
 ('Kevin De Bruyne','더브라위너'),('Kevin De Bruyne','케빈 더브라위너'),
 ('Harry Kane','케인'),('Harry Kane','해리 케인'),
 ('Erling Haaland','홀란드'),('Erling Haaland','엘링 홀란드'),('Erling Haaland','홀란'),('Erling Haaland','괴물 공격수'),
 ('Robert Lewandowski','레반도프스키'),('Robert Lewandowski','레반도프스키'),
 ('Virgil van Dijk','반다이크'),('Virgil van Dijk','버질 반다이크'),
 ('Jude Bellingham','벨링엄'),('Jude Bellingham','주드 벨링엄'),
 ('Bukayo Saka','사카'),('Bukayo Saka','부카요 사카'),
 ('Martin Odegaard','외데고르'),('Martin Ødegaard','외데고르'),
 ('Sergio Ramos','세르히오 라모스'),('Sergio Ramos','라모스'),
 ('Zlatan Ibrahimovic','즐라탄'),('Zlatan Ibrahimovic','이브라히모비치'),
 ('Andres Iniesta','이니에스타'),('Xavi','사비'),('Ronaldinho','호나우지뉴'),('Ronaldinho','외계인'),
 ('David Beckham','베컴'),('David Beckham','데이비드 베컴'),('Wayne Rooney','루니'),('Thierry Henry','앙리'),('Thierry Henry','티에리 앙리'),('Dennis Bergkamp','베르캄프'),('Dennis Bergkamp','논 플라잉 더치맨')
) as a(player_name,alias)
join public.players p on lower(p.name)=lower(a.player_name)
on conflict(player_id,alias) do nothing;

create or replace function public.submit_impostor_guess(p_code text,p_player_token text,p_guess text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_room_id uuid; v_pid uuid; v_round public.game_rounds%rowtype; v_imp boolean; v_name text; v_correct boolean; v_guess_norm text; v_name_norm text;
begin
 select id into v_room_id from public.rooms where code=upper(trim(p_code));
 select id into v_pid from public.room_players where room_id=v_room_id and player_token_hash=md5(p_player_token);
 if v_pid is null then raise exception '참가자 인증에 실패했습니다.'; end if;
 select * into v_round from public.game_rounds where room_id=v_room_id order by round_number desc limit 1;
 select is_impostor into v_imp from public.game_round_players where round_id=v_round.id and room_player_id=v_pid;
 if not coalesce(v_imp,false) then raise exception '임포스터만 최종 추측을 할 수 있습니다.'; end if;
 select name into v_name from public.players where id=v_round.secret_player_id;
 v_guess_norm:=regexp_replace(lower(trim(coalesce(p_guess,''))),'[^a-z0-9가-힣]','','g');
 v_name_norm:=regexp_replace(lower(trim(coalesce(v_name,''))),'[^a-z0-9가-힣]','','g');
 v_correct:=v_guess_norm=v_name_norm or exists(
  select 1 from public.player_aliases pa where pa.player_id=v_round.secret_player_id
  and regexp_replace(lower(trim(pa.alias)),'[^a-z0-9가-힣]','','g')=v_guess_norm
 );
 update public.game_rounds set status='finished',final_winner=case when v_correct then 'impostor' else 'players' end where id=v_round.id;
 update public.rooms set status='finished' where id=v_room_id;
 return jsonb_build_object('correct',v_correct,'secret_player',v_name,'winner',case when v_correct then 'impostor' else 'players' end);
end; $$;
revoke all on function public.submit_impostor_guess(text,text,text) from public;
grant execute on function public.submit_impostor_guess(text,text,text) to anon,authenticated;
