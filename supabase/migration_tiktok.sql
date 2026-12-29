-- Base déjà créée : supprime les anciens liens .mp4, puis ajoute les épisodes.
delete from public.videos;
alter table public.videos
  add column tiktok_id text not null,
  add column episode int not null check (episode > 0);
create unique index on public.videos (title, episode);
