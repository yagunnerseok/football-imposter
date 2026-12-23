-- FOOTBALL IMPOSTER: explicitly remove Didier Deschamps from the playable player pool.
-- This is a targeted exclusion because he is a former player but is not part of
-- the categories currently offered in the game.
-- Run in Supabase SQL Editor.

begin;

-- Preview the exact matching player row and category memberships.
select p.id, p.name, p.nationality, p.position,
       coalesce(array_agg(pcm.category_key) filter (where pcm.category_key is not null), '{}') as categories
from public.players p
left join public.player_category_members pcm on pcm.player_id = p.id
where lower(trim(p.name)) in ('didier deschamps', 'didier claude deschamps')
group by p.id, p.name, p.nationality, p.position;

-- Remove category and alias links first, then remove the player from the draw pool.
delete from public.player_category_members
where player_id in (
  select id from public.players
  where lower(trim(name)) in ('didier deschamps', 'didier claude deschamps')
);

delete from public.player_aliases
where player_id in (
  select id from public.players
  where lower(trim(name)) in ('didier deschamps', 'didier claude deschamps')
);

delete from public.players
where lower(trim(name)) in ('didier deschamps', 'didier claude deschamps');

-- Confirm the player no longer exists in the playable pool.
select count(*) as didier_deschamps_remaining
from public.players
where lower(trim(name)) in ('didier deschamps', 'didier claude deschamps');

commit;
