-- Korean nickname cleanup
-- Safe to run more than once. Removes ambiguous or incorrect aliases,
-- then ensures the two Ronaldo names are distinguished.

begin;

-- Cristiano Ronaldo (Portugal): "호나우두" refers to Brazil's Ronaldo Nazário.
delete from public.player_aliases pa
using public.players p
where pa.player_id = p.id
  and p.name = 'Cristiano Ronaldo'
  and p.nationality = 'Portugal'
  and pa.alias = '호나우두';

-- Remove overly broad short forms that can make impostor guesses ambiguous.
delete from public.player_aliases pa
using public.players p
where pa.player_id = p.id
  and (
    (p.name = 'Theo Hernández' and p.nationality = 'France' and pa.alias = '테오')
    or (p.name = 'Neymar' and p.nationality = 'Brazil' and pa.alias = '네이')
    or (p.name = 'Emiliano Martínez' and p.nationality = 'Argentina' and pa.alias = '에밀리아노')
    or (p.name = 'Enzo Fernandez' and p.nationality = 'Argentina' and pa.alias = '엔소')
    or (p.name = 'Oliver Kahn' and p.nationality = 'Germany' and pa.alias = '칸')
    or (p.name = 'Yaya Toure' and p.nationality = 'Ivory Coast' and pa.alias = '투레')
  );

-- Ensure Ronaldo Nazário (Brazil) has the correct Korean alias.
insert into public.player_aliases (player_id, alias)
select p.id, '호나우두'
from public.players p
where p.name = 'Ronaldo'
  and p.nationality = 'Brazil'
  and not exists (
    select 1
    from public.player_aliases pa
    where pa.player_id = p.id
      and pa.alias = '호나우두'
  );

commit;

-- Verification: show the corrected aliases for the two Ronaldo records
-- and the short-name cleanup targets.
select
  p.name,
  p.nationality,
  string_agg(pa.alias, ' | ' order by pa.alias) as korean_aliases
from public.players p
left join public.player_aliases pa on pa.player_id = p.id
where
  (p.name = 'Cristiano Ronaldo' and p.nationality = 'Portugal')
  or (p.name = 'Ronaldo' and p.nationality = 'Brazil')
  or (p.name = 'Theo Hernández' and p.nationality = 'France')
  or (p.name = 'Neymar' and p.nationality = 'Brazil')
  or (p.name = 'Emiliano Martínez' and p.nationality = 'Argentina')
  or (p.name = 'Enzo Fernandez' and p.nationality = 'Argentina')
  or (p.name = 'Oliver Kahn' and p.nationality = 'Germany')
  or (p.name = 'Yaya Toure' and p.nationality = 'Ivory Coast')
group by p.id, p.name, p.nationality
order by p.name;
