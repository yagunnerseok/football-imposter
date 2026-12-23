-- Restore the shared nationality hint while keeping role-safe player photo delivery.
-- Run this in Supabase SQL Editor after the player-photos.sql migration.

create or replace function public.get_my_round_card(p_code text,p_player_token text)
returns jsonb
language plpgsql
security definer
set search_path=public,pg_temp
as $$
declare
  v_room_id uuid;
  v_player_id uuid;
  v_round public.game_rounds%rowtype;
  v_is_impostor boolean;
  v_player jsonb;
  v_public_hint text;
begin
  select id into v_room_id
  from public.rooms
  where code=upper(trim(p_code));

  if v_room_id is null then
    raise exception '방을 찾을 수 없습니다.';
  end if;

  select id into v_player_id
  from public.room_players
  where room_id=v_room_id
    and player_token_hash=md5(p_player_token);

  if v_player_id is null then
    raise exception '참가자 인증에 실패했습니다.';
  end if;

  select * into v_round
  from public.game_rounds
  where room_id=v_room_id
  order by round_number desc
  limit 1;

  if v_round.id is null then
    raise exception '아직 시작된 라운드가 없습니다.';
  end if;

  select is_impostor into v_is_impostor
  from public.game_round_players
  where round_id=v_round.id
    and room_player_id=v_player_id;

  if v_is_impostor is null then
    raise exception '라운드 참가 정보를 찾을 수 없습니다.';
  end if;

  -- The public hint is the secret player's nationality and is shared by every role.
  select nationality into v_public_hint
  from public.players
  where id=v_round.secret_player_id;

  if v_is_impostor then
    v_player := null;
  else
    select jsonb_build_object(
      'name',name,
      'nationality',nationality,
      'position',position,
      'current_club',current_club,
      'birth_year',birth_year,
      'image_url',image_url
    )
    into v_player
    from public.players
    where id=v_round.secret_player_id;
  end if;

  return jsonb_build_object(
    'round_number',v_round.round_number,
    'is_impostor',v_is_impostor,
    'public_hint',v_public_hint,
    'player',v_player,
    'status',v_round.status
  );
end;
$$;

revoke all on function public.get_my_round_card(text,text) from public;
grant execute on function public.get_my_round_card(text,text) to anon,authenticated;
