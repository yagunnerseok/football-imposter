-- Accept the Korean name for Vitinha in the impostor's final guess.
-- This only adds an alias; it does not change the player or category memberships.
insert into public.player_aliases (player_id, alias)
select p.id, '비티냐'
from public.players p
where lower(trim(p.name)) = 'vitinha'
  and lower(trim(coalesce(p.nationality, ''))) in ('portugal', '포르투갈')
on conflict (player_id, alias) do nothing;

-- Verify the alias was added.
select p.name, p.nationality, pa.alias
from public.players p
join public.player_aliases pa on pa.player_id = p.id
where lower(trim(p.name)) = 'vitinha'
order by pa.alias;
