-- FOOTBALL IMPOSTER: remove records explicitly marked as non-player roles.
-- Conservative cleanup: only rows whose position field clearly identifies a non-playing role.
-- Former professional players who later became managers (e.g. Didier Deschamps) are retained
-- when their position is recorded as a playing position such as Midfielder / Defender / Forward / Goalkeeper.
-- Review the preview result before the DELETE statement. Run the whole script in Supabase SQL Editor.

begin;

-- 1) Preview records that will be removed.
select id, name, nationality, position
from public.players
where lower(coalesce(position, '')) ~
  '(manager|coach|assistant coach|head coach|staff|referee|commentator|pundit|analyst|scout|director|president|owner|administrator)'
order by name;

-- 2) Delete only those explicitly labelled non-player roles.
-- Category memberships and aliases referencing these players are removed by their foreign-key cascade.
delete from public.players
where lower(coalesce(position, '')) ~
  '(manager|coach|assistant coach|head coach|staff|referee|commentator|pundit|analyst|scout|director|president|owner|administrator)';

-- 3) Confirm no clearly labelled non-player roles remain.
select count(*) as remaining_non_player_role_records
from public.players
where lower(coalesce(position, '')) ~
  '(manager|coach|assistant coach|head coach|staff|referee|commentator|pundit|analyst|scout|director|president|owner|administrator)';

commit;
