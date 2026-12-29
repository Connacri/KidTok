create table public.admins (
  user_id uuid primary key references auth.users on delete cascade
);
create table public.videos (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  url text not null check (url like 'https://%'),
  tiktok_id text not null,
  episode int not null check (episode > 0),
  theme text not null,
  type text not null,
  age text not null check (age in ('2-4','5-7','8-12')),
  created_at timestamptz not null default now()
);
alter table public.admins enable row level security;
alter table public.videos enable row level security;

create policy "voir son statut" on public.admins
  for select to authenticated using (user_id = auth.uid());
create policy "lecture publique" on public.videos
  for select to anon, authenticated using (true);
create policy "ecriture admin" on public.videos
  for all to authenticated
  using (exists (select 1 from public.admins where user_id = auth.uid()))
  with check (exists (select 1 from public.admins where user_id = auth.uid()));

create unique index on public.videos (title, episode);

-- Après avoir créé votre compte dans Authentication > Users :
-- insert into public.admins select id from auth.users where email = 'vous@exemple.com';
