-- First six player photos for FOOTBALL IMPOSTER.
-- All files are hosted on Wikimedia Commons; attribution and license are stored per player.
-- Run in Supabase SQL Editor after player-photos.sql.
-- Images are delivered only to regular players during the round and to everyone in final results.

update public.players
set image_url = 'https://commons.wikimedia.org/wiki/Special:FilePath/Lionel_Messi_2025.jpg?width=800',
    image_source_url = 'https://commons.wikimedia.org/wiki/File:Lionel_Messi_2025.jpg',
    image_credit = 'Andy Witchger / Wikimedia Commons',
    image_license = 'CC BY 2.0'
where lower(name) = lower('Lionel Messi');

update public.players
set image_url = 'https://commons.wikimedia.org/wiki/Special:FilePath/Cristiano_Ronaldo.jpg?width=800',
    image_source_url = 'https://commons.wikimedia.org/wiki/File:Cristiano_Ronaldo.jpg',
    image_credit = 'AtilaTheHun / Wikimedia Commons',
    image_license = 'CC BY 2.0'
where lower(name) = lower('Cristiano Ronaldo');

update public.players
set image_url = 'https://commons.wikimedia.org/wiki/Special:FilePath/Kylian_Mbappe_2017.jpg?width=800',
    image_source_url = 'https://commons.wikimedia.org/wiki/File:Kylian_Mbappe_2017.jpg',
    image_credit = 'Biser Todorov / Wikimedia Commons',
    image_license = 'CC BY 4.0'
where lower(name) = lower('Kylian Mbappe');

update public.players
set image_url = 'https://commons.wikimedia.org/wiki/Special:FilePath/Erling_Haaland_June_2025.jpg?width=800',
    image_source_url = 'https://commons.wikimedia.org/wiki/File:Erling_Haaland_June_2025.jpg',
    image_credit = 'MichaelEmilio / Wikimedia Commons',
    image_license = 'CC BY 4.0'
where lower(name) = lower('Erling Haaland');

update public.players
set image_url = 'https://commons.wikimedia.org/wiki/Special:FilePath/Martin_%C3%98degaard.JPG?width=800',
    image_source_url = 'https://commons.wikimedia.org/wiki/File:Martin_%C3%98degaard.JPG',
    image_credit = 'Kjetil Eggen / Wikimedia Commons',
    image_license = 'CC BY-SA 4.0'
where lower(name) in (lower('Martin Odegaard'), lower('Martin Ødegaard'));

update public.players
set image_url = 'https://commons.wikimedia.org/wiki/Special:FilePath/Mo_Salah.jpg?width=800',
    image_source_url = 'https://commons.wikimedia.org/wiki/File:Mo_Salah.jpg',
    image_credit = 'Eric The Fish / Wikimedia Commons',
    image_license = 'CC BY 2.0'
where lower(name) = lower('Mohamed Salah');

-- Check which of the six player records received a photo.
select name, image_url, image_credit, image_license
from public.players
where lower(name) in (
  lower('Lionel Messi'),
  lower('Cristiano Ronaldo'),
  lower('Kylian Mbappe'),
  lower('Erling Haaland'),
  lower('Martin Odegaard'),
  lower('Martin Ødegaard'),
  lower('Mohamed Salah')
)
order by name;
