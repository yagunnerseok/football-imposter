-- Add the commonly used Korean spelling "셰브첸코" for Andriy Shevchenko.
-- Safe to run repeatedly.
insert into public.player_aliases (player_id, alias)
select p.id, '셰브첸코'
from public.players p
where p.name = 'Andriy Shevchenko'
  and p.nationality = 'Ukraine'
  and not exists (
    select 1
    from public.player_aliases pa
    where pa.player_id = p.id
      and pa.alias = '셰브첸코'
  );

-- Verify the player's registered aliases.
select
  p.name,
  p.nationality,
  string_agg(pa.alias, ' | ' order by pa.alias) as aliases
from public.players p
left join public.player_aliases pa on pa.player_id = p.id
where p.name = 'Andriy Shevchenko'
  and p.nationality = 'Ukraine'
group by p.id, p.name, p.nationality;
