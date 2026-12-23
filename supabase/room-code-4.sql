-- FOOTBALL IMPOSTER: create new rooms with 4-character invite codes.
-- Existing 6-character room codes remain valid for joining; this changes new room creation only.

create or replace function public.create_game_room(
  p_nickname text,
  p_max_players integer default 10,
  p_impostor_count integer default 1
)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_room_id uuid;
  v_player_id uuid;
  v_token text;
  v_code text;
begin
  if char_length(trim(p_nickname)) not between 1 and 16 then
    raise exception 'Nickname must be 1-16 characters';
  end if;

  if p_max_players not between 3 and 10 then
    raise exception 'Invalid player limit';
  end if;

  if p_impostor_count not between 1 and 2
     or p_impostor_count >= p_max_players then
    raise exception 'Invalid impostor count';
  end if;

  v_token := gen_random_uuid()::text;

  loop
    v_code := upper(substr(
      replace(gen_random_uuid()::text, '-', ''), 1, 4
    ));

    exit when not exists (
      select 1 from public.rooms where code = v_code
    );
  end loop;

  insert into public.rooms
    (code, max_players, impostor_count)
  values
    (v_code, p_max_players, p_impostor_count)
  returning id into v_room_id;

  insert into public.room_players
    (room_id, nickname, player_token_hash, is_host)
  values
    (v_room_id, trim(p_nickname), md5(v_token), true)
  returning id into v_player_id;

  update public.rooms
  set host_player_id = v_player_id
  where id = v_room_id;

  return jsonb_build_object(
    'room_code', v_code,
    'player_id', v_player_id,
    'player_token', v_token,
    'is_host', true
  );
end;
$function$;

-- Preserve the existing RPC access policy.
revoke all on function public.create_game_room(text, integer, integer) from public;
grant execute on function public.create_game_room(text, integer, integer) to anon, authenticated;
