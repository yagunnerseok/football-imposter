-- Audit all registered players and their current aliases.
-- Export the result as CSV and share it so Korean answer aliases can be checked
-- against the exact player records before any bulk changes are made.
select
  p.id,
  p.name,
  p.nationality,
  p.position,
  coalesce(
    string_agg(pa.alias, ' | ' order by pa.alias)
      filter (where pa.alias is not null),
    ''
  ) as aliases,
  count(pa.id) as alias_count
from public.players p
left join public.player_aliases pa on pa.player_id = p.id
group by p.id, p.name, p.nationality, p.position
order by p.name, p.id;
