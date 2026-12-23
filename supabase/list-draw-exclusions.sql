-- Show the people currently excluded from future player draws.
select
  p.name,
  p.nationality,
  p.position,
  x.reason,
  x.created_at
from public.player_draw_exclusions x
join public.players p on p.id = x.player_id
order by p.name;
