-- FOOTBALL IMPOSTER: 3-round scoring and final standings
-- Run once in Supabase SQL Editor after the existing voting migrations.

create or replace function public.get_room_scoreboard(p_code text, p_player_token text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_room_id uuid;
  v_pid uuid;
  v_round_count integer;
  v_players jsonb;
begin
  select id into v_room_id
  from public.rooms
  where code = upper(trim(p_code));

  select id into v_pid
  from public.room_players
  where room_id = v_room_id
    and player_token_hash = md5(p_player_token);

  if v_room_id is null or v_pid is null then
    raise exception '참가자 인증에 실패했습니다.';
  end if;

  select count(*) into v_round_count
  from public.game_rounds
  where room_id = v_room_id
    and round_number <= 3;

  with round_points as (
    select
      rp.id as player_id,
      gr.round_number,
      case
        when grp.is_impostor then
          case when gr.final_winner = 'impostor' then 2 else 0 end
        else
          case when exists (
            select 1
            from public.game_round_votes v
            join public.game_round_players imp
              on imp.round_id = v.round_id
             and imp.room_player_id = v.target_id
             and imp.is_impostor = true
            where v.round_id = gr.id
              and v.voter_id = rp.id
          ) then 2 else 0 end
      end as points,
      case
        when grp.is_impostor and gr.final_winner = 'impostor' then 1
        else 0
      end as impostor_win,
      case
        when not grp.is_impostor and exists (
          select 1
          from public.game_round_votes v
          join public.game_round_players imp
            on imp.round_id = v.round_id
           and imp.room_player_id = v.target_id
           and imp.is_impostor = true
          where v.round_id = gr.id
            and v.voter_id = rp.id
        ) then 1 else 0
      end as correct_vote
    from public.room_players rp
    join public.game_round_players grp on grp.room_player_id = rp.id
    join public.game_rounds gr on gr.id = grp.round_id
    where rp.room_id = v_room_id
      and gr.round_number <= 3
  ),
  totals as (
    select
      rp.id as player_id,
      rp.nickname,
      coalesce(sum(p.points), 0)::integer as score,
      coalesce(sum(p.impostor_win), 0)::integer as impostor_wins,
      coalesce(sum(p.correct_vote), 0)::integer as correct_votes
    from public.room_players rp
    left join round_points p on p.player_id = rp.id
    where rp.room_id = v_room_id
    group by rp.id, rp.nickname
  ),
  ranked as (
    select *,
      min(score) over () as lowest_score
    from totals
  ),
  marked as (
    select *,
      min(impostor_wins) filter (where score = lowest_score) over () as fewest_impostor_wins_at_lowest
    from ranked
  )
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'player_id', player_id,
        'nickname', nickname,
        'score', score,
        'impostor_wins', impostor_wins,
        'correct_votes', correct_votes,
        'last_place', (score = lowest_score and impostor_wins = fewest_impostor_wins_at_lowest)
      )
      order by score desc, impostor_wins desc, nickname
    ),
    '[]'::jsonb
  )
  into v_players
  from marked;

  return jsonb_build_object(
    'round_count', v_round_count,
    'round_limit', 3,
    'complete', v_round_count >= 3,
    'players', v_players
  );
end;
$$;

revoke all on function public.get_room_scoreboard(text, text) from public;
grant execute on function public.get_room_scoreboard(text, text) to anon, authenticated;
