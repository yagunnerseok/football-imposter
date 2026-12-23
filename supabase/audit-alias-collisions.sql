-- Read-only audit: find aliases shared by multiple players.
-- Matching normalization mirrors submit_impostor_guess:
-- lowercase + remove characters outside English letters, digits, and Korean syllables.

-- 1) Exact normalized alias collisions across different players.
select
  regexp_replace(lower(trim(pa.alias)), '[^a-z0-9가-힣]', '', 'g') as normalized_alias,
  string_agg(distinct pa.alias, ' | ' order by pa.alias) as alias_spellings,
  count(distinct p.id) as player_count,
  string_agg(distinct p.name || ' (' || p.nationality || ')', ' / ' order by p.name || ' (' || p.nationality || ')') as players
from public.player_aliases pa
join public.players p on p.id = pa.player_id
group by regexp_replace(lower(trim(pa.alias)), '[^a-z0-9가-힣]', '', 'g')
having count(distinct p.id) > 1
order by player_count desc, normalized_alias;

-- 2) Similar/ambiguous short aliases (one or two Korean syllables).
-- This is a review list, not necessarily an error: aliases are player-scoped.
select
  pa.alias,
  p.name,
  p.nationality
from public.player_aliases pa
join public.players p on p.id = pa.player_id
where pa.alias ~ '^[가-힣]{1,2}$'
order by pa.alias, p.name;

-- 3) Verify key Ronaldo/Xavi aliases specifically.
select
  p.name,
  p.nationality,
  string_agg(pa.alias, ' | ' order by pa.alias) as aliases
from public.players p
left join public.player_aliases pa on pa.player_id = p.id
where (p.name in ('Cristiano Ronaldo', 'Ronaldo', 'Xavi', 'Xabi Alonso'))
group by p.id, p.name, p.nationality
order by p.name;
