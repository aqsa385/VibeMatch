-- =====================================================================
-- VibeMatch  |  COMPLETE DATABASE  (Supabase version)
-- Paste the whole file in Supabase Dashboard > SQL Editor > Run (run ONCE).
-- Creates: 14 tables, triggers, create_match()/more_songs(), RLS, private
-- storage bucket, and seed data (6 moods, 12 colour families, 36 songs).
-- =====================================================================


-- =====================================================================
-- VibeMatch  |  001  |  SCHEMA (tables, constraints, indexes)
-- Normalised to 3NF. Run FIRST.
-- =====================================================================

-- ---------- 1. USERS ------------------------------------------------
-- Email/password live in auth.users (Supabase Auth). We never store them.
create table public.profiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  username     text not null check (char_length(username) between 3 and 30),
  display_name text,
  avatar_path  text,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create unique index profiles_username_lower_uq on public.profiles (lower(username));

-- ---------- 2. MOOD + COLOUR REFERENCE DATA -------------------------
create table public.moods (
  id         smallint generated always as identity primary key,
  name       text not null unique,          -- Happy, Romantic, Chill ...
  tagline    text not null,                 -- "soft, relaxed" (result screen)
  icon_key   text not null,                 -- Flutter maps this to an icon
  sort_order smallint not null default 0    -- order on the mood grid
);

create table public.color_families (
  id         smallint generated always as identity primary key,
  name       text not null unique,          -- Red, Blue, Purple ...
  sample_hex char(7) not null check (sample_hex ~ '^#[0-9A-Fa-f]{6}$')
);

-- Which colour family pushes towards which mood (M:N with a weight)
create table public.color_mood_rules (
  color_family_id smallint not null references public.color_families(id) on delete cascade,
  mood_id         smallint not null references public.moods(id)          on delete cascade,
  weight          numeric(4,3) not null check (weight > 0 and weight <= 1),
  primary key (color_family_id, mood_id)
);
create index color_mood_rules_mood_idx on public.color_mood_rules (mood_id);

-- ---------- 3. MUSIC CATALOGUE --------------------------------------
create table public.artists (
  id   uuid primary key default gen_random_uuid(),
  name text not null unique
);

create table public.songs (
  id                uuid primary key default gen_random_uuid(),
  provider          text not null default 'manual'
                    check (provider in ('manual','deezer','itunes','spotify')),
  external_track_id text not null,
  title             text not null,
  cover_url         text,
  preview_url       text,                  -- 30s clip url (may be null)
  external_url      text,                  -- opens full song in provider app
  duration_sec      integer check (duration_sec > 0),
  created_at        timestamptz not null default now(),
  unique (provider, external_track_id)
);

-- Song <-> Artist (M:N; position 1 = main artist, 2 = feat. ...)
create table public.song_artists (
  song_id   uuid not null references public.songs(id)   on delete cascade,
  artist_id uuid not null references public.artists(id) on delete cascade,
  position  smallint not null default 1 check (position > 0),
  primary key (song_id, artist_id)
);
create index song_artists_artist_idx on public.song_artists (artist_id);

-- Song <-> Mood (M:N; score = how well the song fits that mood)
create table public.song_moods (
  song_id uuid     not null references public.songs(id) on delete cascade,
  mood_id smallint not null references public.moods(id) on delete cascade,
  score   numeric(4,3) not null check (score > 0 and score <= 1),
  primary key (song_id, mood_id)
);
create index song_moods_mood_score_idx on public.song_moods (mood_id, score desc);

-- ---------- 4. USER IMAGES + EXTRACTED COLOURS ----------------------
create table public.images (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references public.profiles(id) on delete cascade,
  storage_path text not null unique,       -- '<user_id>/<file>.jpg' in bucket vibe-images
  created_at   timestamptz not null default now(),
  check (storage_path like user_id::text || '/%')
);
create index images_user_idx on public.images (user_id, created_at desc);

-- One row per extracted colour (replaces the old JSONB palette -> 1NF)
-- color_family_id is filled automatically by a trigger (see functions file).
create table public.image_colors (
  image_id        uuid     not null references public.images(id) on delete cascade,
  rank            smallint not null check (rank between 1 and 10),  -- 1 = dominant
  hex             char(7)  not null check (hex ~ '^#[0-9A-Fa-f]{6}$'),
  proportion      numeric(4,3) not null check (proportion > 0 and proportion <= 1),
  color_family_id smallint not null references public.color_families(id),
  primary key (image_id, rank)
);
create index image_colors_family_idx on public.image_colors (color_family_id);

-- ---------- 5. MATCHES (one "Vibe Match" result) --------------------
create table public.matches (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles(id) on delete cascade,
  input_type text not null check (input_type in ('photo','mood')),
  mood_id    smallint not null references public.moods(id),  -- final mood shown on result
  confidence numeric(4,3) check (confidence between 0 and 1),
  is_saved   boolean not null default false,                 -- "Saved" tab
  created_at timestamptz not null default now(),
  check (input_type = 'photo' or confidence is null)
);
create index matches_user_idx  on public.matches (user_id, created_at desc);
create index matches_saved_idx on public.matches (user_id) where is_saved;
create index matches_mood_idx  on public.matches (mood_id);

-- Photos used in a match (user can add several: the "+" button)
create table public.match_images (
  match_id uuid not null references public.matches(id) on delete cascade,
  image_id uuid not null references public.images(id)  on delete cascade,
  position smallint not null check (position > 0),
  primary key (match_id, image_id),
  unique (match_id, position)
);
create index match_images_image_idx on public.match_images (image_id);

-- Recommended playlist of a match ("More songs" appends rows)
create table public.match_songs (
  match_id uuid not null references public.matches(id) on delete cascade,
  song_id  uuid not null references public.songs(id)   on delete cascade,
  position integer not null check (position > 0),
  score    numeric(4,3) not null check (score > 0 and score <= 1),
  primary key (match_id, song_id),
  unique (match_id, position)
);
create index match_songs_song_idx on public.match_songs (song_id);

-- ---------- 6. USER LIBRARY -----------------------------------------
create table public.favorite_songs (
  user_id  uuid not null references public.profiles(id) on delete cascade,
  song_id  uuid not null references public.songs(id)    on delete cascade,
  saved_at timestamptz not null default now(),
  primary key (user_id, song_id)
);
create index favorite_songs_song_idx on public.favorite_songs (song_id);


-- =====================================================================
-- VibeMatch  |  002  |  FUNCTIONS + TRIGGERS (backend logic in SQL)
-- Run AFTER 001.
-- =====================================================================

-- ---------- A. updated_at helper ------------------------------------
create or replace function public.set_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger profiles_set_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

-- ---------- B. auto-create profile when a user signs up -------------
-- Flutter passes username in signUp(data: {'username': ...}).
-- Doing it in a trigger means it works even when email confirmation is ON.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  v_username text;
begin
  v_username := lower(coalesce(nullif(trim(new.raw_user_meta_data->>'username'), ''), ''));

  -- too short, or already taken -> generate a safe unique one
  if char_length(v_username) < 3
     or exists (select 1 from public.profiles p where lower(p.username) = v_username) then
    v_username := 'user_' || substr(replace(new.id::text, '-', ''), 1, 8);
  end if;

  insert into public.profiles (id, username, display_name)
  values (
    new.id,
    left(v_username, 30),
    coalesce(nullif(new.raw_user_meta_data->>'display_name', ''), left(v_username, 30))
  );
  return new;
end $$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- ---------- C. classify a hex colour into a colour family -----------
create or replace function public.classify_hex(p_hex text)
returns smallint language plpgsql stable set search_path = '' as $$
declare
  r numeric; g numeric; b numeric;
  mx numeric; mn numeric; d numeric;
  h numeric := 0; s numeric := 0; l numeric;
  fam text; v_id smallint;
begin
  r := ('x' || substr(p_hex, 2, 2))::bit(8)::int / 255.0;
  g := ('x' || substr(p_hex, 4, 2))::bit(8)::int / 255.0;
  b := ('x' || substr(p_hex, 6, 2))::bit(8)::int / 255.0;
  mx := greatest(r, g, b);  mn := least(r, g, b);
  d  := mx - mn;            l  := (mx + mn) / 2;

  if d > 0 then
    s := d / (1 - abs(2 * l - 1));
    if    mx = r then h := 60 * mod(((g - b) / d) + 6, 6);
    elsif mx = g then h := 60 * (((b - r) / d) + 2);
    else              h := 60 * (((r - g) / d) + 4);
    end if;
  end if;

  if    l >= 0.92 then fam := 'White';
  elsif l <= 0.12 then fam := 'Black';
  elsif s <  0.12 then fam := 'Gray';
  elsif h < 15 or h >= 345 then
    fam := case when l >= 0.75 then 'Pink' else 'Red' end;
  elsif h < 45 then
    fam := case when l < 0.40 then 'Brown' else 'Orange' end;
  elsif h < 70  then fam := 'Yellow';
  elsif h < 165 then fam := 'Green';
  elsif h < 200 then fam := 'Teal';
  elsif h < 255 then fam := 'Blue';
  elsif h < 290 then fam := 'Purple';
  else               fam := 'Pink';
  end if;

  select id into v_id from public.color_families where name = fam;
  return v_id;
end $$;

-- Fill hex (upper-case) + color_family_id on every insert, so the app only
-- has to send  image_id, rank, hex, proportion.
create or replace function public.image_colors_before_insert()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.hex := upper(new.hex);
  new.color_family_id := public.classify_hex(new.hex);
  return new;
end $$;

create trigger image_colors_classify
before insert on public.image_colors
for each row execute function public.image_colors_before_insert();

-- ---------- D. create_match : the core recommendation logic ---------
-- Photo flow : create_match(p_image_ids => ARRAY[...])
-- Mood  flow : create_match(p_mood_id   => 3)
-- Returns the new match id.
create or replace function public.create_match(
  p_image_ids  uuid[]   default null,
  p_mood_id    smallint default null,
  p_song_count integer  default 10
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_uid    uuid := auth.uid();
  v_match  uuid;
  v_mood   smallint;
  v_conf   numeric;
  v_type   text;
  v_unique integer;
  v_owned  integer;
begin
  if v_uid is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if p_song_count is null or p_song_count < 1 or p_song_count > 50 then
    raise exception 'p_song_count must be between 1 and 50' using errcode = '22023';
  end if;

  if p_image_ids is not null and cardinality(p_image_ids) > 0 then
    -- ---- PHOTO FLOW -------------------------------------------------
    v_type := 'photo';

    select count(distinct x) into v_unique from unnest(p_image_ids) as x;
    select count(*) into v_owned
      from public.images i
     where i.id = any (p_image_ids) and i.user_id = v_uid;
    if v_owned <> v_unique then
      raise exception 'image not found' using errcode = '42501';
    end if;

    -- mood score = sum( colour proportion x rule weight ), normalised
    select t.mood_id, t.s / nullif(t.total, 0)
      into v_mood, v_conf
      from (
        select r.mood_id,
               sum(ic.proportion * r.weight)           as s,
               sum(sum(ic.proportion * r.weight)) over () as total
          from public.image_colors ic
          join public.color_mood_rules r on r.color_family_id = ic.color_family_id
         where ic.image_id = any (p_image_ids)
         group by r.mood_id
      ) t
     order by t.s desc, t.mood_id
     limit 1;

    if v_mood is null then
      raise exception 'no colour data for these images' using errcode = 'P0002';
    end if;

  elsif p_mood_id is not null then
    -- ---- MOOD FLOW --------------------------------------------------
    v_type := 'mood';
    select m.id into v_mood from public.moods m where m.id = p_mood_id;
    if v_mood is null then
      raise exception 'unknown mood' using errcode = 'P0002';
    end if;
    v_conf := null;
  else
    raise exception 'give p_image_ids or p_mood_id' using errcode = '22023';
  end if;

  insert into public.matches (user_id, input_type, mood_id, confidence)
  values (v_uid, v_type, v_mood, round(v_conf, 3))
  returning id into v_match;

  if v_type = 'photo' then
    insert into public.match_images (match_id, image_id, position)
    select v_match, d.id, (row_number() over (order by d.first_pos))::smallint
      from (select x.id, min(x.ord) as first_pos
              from unnest(p_image_ids) with ordinality as x(id, ord)
             group by x.id) d;
  end if;

  -- pick songs: best score first, with a little shuffle so repeats differ
  insert into public.match_songs (match_id, song_id, position, score)
  select v_match, c.song_id, (row_number() over (order by c.shuffled desc))::integer, c.score
    from (
      select sm.song_id, sm.score,
             sm.score * (0.85 + 0.30 * random()) as shuffled
        from public.song_moods sm
       where sm.mood_id = v_mood
       order by shuffled desc
       limit p_song_count
    ) c;

  return v_match;
end $$;

-- ---------- E. more_songs : the "More songs" button -----------------
-- Appends songs (not already in the match). Returns how many were added.
create or replace function public.more_songs(
  p_match_id uuid,
  p_count    integer default 10
) returns integer
language plpgsql security definer set search_path = '' as $$
declare
  v_uid  uuid := auth.uid();
  v_mood smallint;
  v_max  integer;
  v_add  integer;
begin
  if v_uid is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if p_count is null or p_count < 1 or p_count > 50 then
    raise exception 'p_count must be between 1 and 50' using errcode = '22023';
  end if;

  select m.mood_id into v_mood
    from public.matches m
   where m.id = p_match_id and m.user_id = v_uid;
  if v_mood is null then
    raise exception 'match not found' using errcode = '42501';
  end if;

  select coalesce(max(ms.position), 0) into v_max
    from public.match_songs ms where ms.match_id = p_match_id;

  with ins as (
    insert into public.match_songs (match_id, song_id, position, score)
    select p_match_id, c.song_id, v_max + (row_number() over (order by c.shuffled desc))::integer, c.score
      from (
        select sm.song_id, sm.score,
               sm.score * (0.85 + 0.30 * random()) as shuffled
          from public.song_moods sm
         where sm.mood_id = v_mood
           and not exists (select 1 from public.match_songs x
                            where x.match_id = p_match_id and x.song_id = sm.song_id)
         order by shuffled desc
         limit p_count
      ) c
    returning 1
  )
  select count(*) into v_add from ins;

  return v_add;
end $$;


-- =====================================================================
-- VibeMatch  |  003  |  SECURITY (grants, RLS policies, Storage)
-- Run AFTER 002.
-- NOTE: since Oct 30 2026 Supabase no longer exposes new tables to the
-- Data API automatically, so the GRANTs below are REQUIRED, not optional.
-- =====================================================================

-- ---------- A. Row Level Security ON for every table ---------------
alter table public.profiles         enable row level security;
alter table public.moods            enable row level security;
alter table public.color_families   enable row level security;
alter table public.color_mood_rules enable row level security;
alter table public.artists          enable row level security;
alter table public.songs            enable row level security;
alter table public.song_artists     enable row level security;
alter table public.song_moods       enable row level security;
alter table public.images           enable row level security;
alter table public.image_colors     enable row level security;
alter table public.matches          enable row level security;
alter table public.match_images     enable row level security;
alter table public.match_songs      enable row level security;
alter table public.favorite_songs   enable row level security;

-- ---------- B. Table privileges (what each role may even try) -------
-- Catalogue / reference data: read-only for everyone
grant select on public.moods, public.color_families, public.color_mood_rules,
                public.artists, public.songs, public.song_artists, public.song_moods
  to anon, authenticated;

-- User data
grant select on public.profiles to authenticated;
grant update (username, display_name, avatar_path) on public.profiles to authenticated;

grant select, insert, delete on public.images       to authenticated;
grant select, insert         on public.image_colors to authenticated;
grant select, delete         on public.matches      to authenticated;
grant update (is_saved)      on public.matches      to authenticated;
grant select                 on public.match_images to authenticated;
grant select                 on public.match_songs  to authenticated;
grant select, insert, delete on public.favorite_songs to authenticated;

-- service_role (server scripts / dashboard) gets everything
grant select, insert, update, delete on all tables in schema public to service_role;

-- ---------- C. Policies --------------------------------------------
-- Reference + catalogue: anyone can read
create policy "read moods"        on public.moods            for select to anon, authenticated using (true);
create policy "read families"     on public.color_families   for select to anon, authenticated using (true);
create policy "read rules"        on public.color_mood_rules for select to anon, authenticated using (true);
create policy "read artists"      on public.artists          for select to anon, authenticated using (true);
create policy "read songs"        on public.songs            for select to anon, authenticated using (true);
create policy "read song_artists" on public.song_artists    for select to anon, authenticated using (true);
create policy "read song_moods"   on public.song_moods       for select to anon, authenticated using (true);

-- profiles: own row only (insert happens in the signup trigger)
create policy "own profile read"   on public.profiles for select to authenticated
  using (id = (select auth.uid()));
create policy "own profile update" on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- images
create policy "own images read"   on public.images for select to authenticated
  using (user_id = (select auth.uid()));
create policy "own images insert" on public.images for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "own images delete" on public.images for delete to authenticated
  using (user_id = (select auth.uid()));

-- image_colors (through the parent image)
create policy "own colors read" on public.image_colors for select to authenticated
  using (exists (select 1 from public.images i
                  where i.id = image_id and i.user_id = (select auth.uid())));
create policy "own colors insert" on public.image_colors for insert to authenticated
  with check (exists (select 1 from public.images i
                       where i.id = image_id and i.user_id = (select auth.uid())));

-- matches: rows are CREATED only by create_match() (security definer)
create policy "own matches read"   on public.matches for select to authenticated
  using (user_id = (select auth.uid()));
create policy "own matches update" on public.matches for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "own matches delete" on public.matches for delete to authenticated
  using (user_id = (select auth.uid()));

create policy "own match_images read" on public.match_images for select to authenticated
  using (exists (select 1 from public.matches m
                  where m.id = match_id and m.user_id = (select auth.uid())));
create policy "own match_songs read" on public.match_songs for select to authenticated
  using (exists (select 1 from public.matches m
                  where m.id = match_id and m.user_id = (select auth.uid())));

-- favourites
create policy "own favs read"   on public.favorite_songs for select to authenticated
  using (user_id = (select auth.uid()));
create policy "own favs insert" on public.favorite_songs for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy "own favs delete" on public.favorite_songs for delete to authenticated
  using (user_id = (select auth.uid()));

-- ---------- D. Function execute rights ------------------------------
revoke all on function public.create_match(uuid[], smallint, integer) from public, anon;
revoke all on function public.more_songs(uuid, integer)               from public, anon;
revoke all on function public.classify_hex(text)                      from public, anon;
grant execute on function public.create_match(uuid[], smallint, integer) to authenticated;
grant execute on function public.more_songs(uuid, integer)               to authenticated;
grant execute on function public.classify_hex(text)                      to authenticated;

-- trigger-only functions must not be callable from the API
revoke all on function public.handle_new_user()           from public, anon, authenticated;
revoke all on function public.image_colors_before_insert() from public, anon, authenticated;
revoke all on function public.set_updated_at()            from public, anon, authenticated;

-- ---------- E. Storage bucket (private) + policies ------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('vibe-images', 'vibe-images', false, 5242880,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- Folder layout: vibe-images/<user_id>/<file>.jpg
create policy "vibe-images upload own" on storage.objects for insert to authenticated
  with check (bucket_id = 'vibe-images'
              and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "vibe-images read own" on storage.objects for select to authenticated
  using (bucket_id = 'vibe-images'
         and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "vibe-images delete own" on storage.objects for delete to authenticated
  using (bucket_id = 'vibe-images'
         and (storage.foldername(name))[1] = (select auth.uid())::text);


-- =====================================================================
-- VibeMatch  |  004  |  SEED: moods, colour families, colour->mood rules
-- Run AFTER 003. Safe to re-run (guarded by ON CONFLICT).
-- The weights are STARTER values - tune them while testing.
-- =====================================================================

insert into public.moods (name, tagline, icon_key, sort_order) values
  ('Happy',     'bright, cheerful',     'sun',        1),
  ('Romantic',  'warm, tender',         'heart',      2),
  ('Chill',     'soft, relaxed',        'waves',      3),
  ('Sad',       'slow, reflective',     'cloud',      4),
  ('Energetic', 'fast, pumped up',      'bolt',       5),
  ('Dreamy',    'floaty, imaginative',  'cloud_moon', 6)
on conflict (name) do nothing;

insert into public.color_families (name, sample_hex) values
  ('Red',    '#D64545'), ('Orange', '#F59A5B'), ('Yellow', '#F8DE82'),
  ('Green',  '#5BAA6E'), ('Teal',   '#3FA7A3'), ('Blue',   '#4A7BD0'),
  ('Purple', '#8A5CC2'), ('Pink',   '#EDA9B8'), ('Brown',  '#8B5E3C'),
  ('Gray',   '#8E8E93'), ('Black',  '#1C1C1E'), ('White',  '#F7F7F7')
on conflict (name) do nothing;

-- colour family -> mood  (weight 0..1)
insert into public.color_mood_rules (color_family_id, mood_id, weight)
select f.id, m.id, v.w
from (values
  ('Red','Energetic',0.90), ('Red','Romantic',0.60), ('Red','Happy',0.25),
  ('Orange','Happy',0.85), ('Orange','Energetic',0.70),
  ('Yellow','Happy',0.95), ('Yellow','Energetic',0.45),
  ('Green','Chill',0.80), ('Green','Happy',0.45),
  ('Teal','Chill',0.85), ('Teal','Dreamy',0.55),
  ('Blue','Chill',0.85), ('Blue','Sad',0.65), ('Blue','Dreamy',0.45),
  ('Purple','Dreamy',0.90), ('Purple','Romantic',0.55), ('Purple','Sad',0.35),
  ('Pink','Romantic',0.90), ('Pink','Dreamy',0.60), ('Pink','Happy',0.40),
  ('Brown','Chill',0.55), ('Brown','Sad',0.45), ('Brown','Romantic',0.30),
  ('Gray','Sad',0.80), ('Gray','Chill',0.40),
  ('Black','Sad',0.60), ('Black','Energetic',0.40),
  ('White','Chill',0.70), ('White','Dreamy',0.50)
) as v(fam, mood, w)
join public.color_families f on f.name = v.fam
join public.moods          m on m.name = v.mood
on conflict (color_family_id, mood_id) do nothing;


-- =====================================================================
-- VibeMatch  |  005  |  SEED: starter song catalogue (36 songs)
-- Run AFTER 004. Safe to re-run.
-- provider = 'manual' and no preview_url yet: the ingestion script
-- (scripts/enrich_songs.mjs) fills cover_url / preview_url / external_url later.
-- Mood scores are subjective starter values - edit freely.
-- =====================================================================

create temp table seed_tracks (
  title   text,
  artists text[],
  mood    text,
  score   numeric
) on commit drop;

insert into seed_tracks (title, artists, mood, score) values
  -- Happy
  ('Happy',                    array['Pharrell Williams'],                'Happy', 0.95),
  ('Walking on Sunshine',      array['Katrina and the Waves'],            'Happy', 0.92),
  ('Can''t Stop the Feeling!', array['Justin Timberlake'],                'Happy', 0.90),
  ('Good as Hell',             array['Lizzo'],                            'Happy', 0.85),
  ('Shake It Off',             array['Taylor Swift'],                     'Happy', 0.85),
  ('Uptown Funk',              array['Mark Ronson','Bruno Mars'],         'Happy', 0.80),
  ('Uptown Funk',              array['Mark Ronson','Bruno Mars'],         'Energetic', 0.75),
  -- Romantic
  ('Perfect',                  array['Ed Sheeran'],                       'Romantic', 0.92),
  ('All of Me',                array['John Legend'],                      'Romantic', 0.92),
  ('Thinking Out Loud',        array['Ed Sheeran'],                       'Romantic', 0.88),
  ('Just the Way You Are',     array['Bruno Mars'],                       'Romantic', 0.85),
  ('At Last',                  array['Etta James'],                       'Romantic', 0.85),
  ('Better Together',          array['Jack Johnson'],                     'Romantic', 0.80),
  ('Better Together',          array['Jack Johnson'],                     'Chill',    0.75),
  -- Chill
  ('Midnight',                 array['Coldplay'],                         'Chill', 0.85),
  ('Midnight',                 array['Coldplay'],                         'Dreamy', 0.60),
  ('Banana Pancakes',          array['Jack Johnson'],                     'Chill', 0.90),
  ('Sunday Morning',           array['Maroon 5'],                         'Chill', 0.85),
  ('Put Your Records On',      array['Corinne Bailey Rae'],               'Chill', 0.85),
  ('Come Away With Me',        array['Norah Jones'],                      'Chill', 0.88),
  ('Gravity',                  array['John Mayer'],                       'Chill', 0.78),
  -- Sad
  ('Someone Like You',         array['Adele'],                            'Sad', 0.93),
  ('Fix You',                  array['Coldplay'],                         'Sad', 0.90),
  ('Skinny Love',              array['Bon Iver'],                         'Sad', 0.88),
  ('Hurt',                     array['Johnny Cash'],                      'Sad', 0.90),
  ('The Night We Met',         array['Lord Huron'],                       'Sad', 0.88),
  ('Mad World',                array['Gary Jules'],                       'Sad', 0.90),
  -- Energetic
  ('Eye of the Tiger',         array['Survivor'],                         'Energetic', 0.92),
  ('Don''t Stop Me Now',       array['Queen'],                            'Energetic', 0.93),
  ('Stronger',                 array['Kanye West'],                       'Energetic', 0.88),
  ('Titanium',                 array['David Guetta','Sia'],               'Energetic', 0.85),
  ('Can''t Hold Us',           array['Macklemore & Ryan Lewis'],          'Energetic', 0.90),
  ('Levitating',               array['Dua Lipa'],                         'Energetic', 0.86),
  -- Dreamy
  ('Dreams',                   array['Fleetwood Mac'],                    'Dreamy', 0.85),
  ('Space Song',               array['Beach House'],                      'Dreamy', 0.92),
  ('Electric Love',            array['BØRNS'],                            'Dreamy', 0.82),
  ('Ocean Eyes',               array['Billie Eilish'],                    'Dreamy', 0.85),
  ('Cherry-coloured Funk',     array['Cocteau Twins'],                    'Dreamy', 0.90),
  ('Young and Beautiful',      array['Lana Del Rey'],                     'Dreamy', 0.80);

-- artists
insert into public.artists (name)
select distinct a from seed_tracks, unnest(artists) as a
on conflict (name) do nothing;

-- songs (one per title + main artist)
insert into public.songs (provider, external_track_id, title)
select distinct 'manual',
       lower(regexp_replace(title || '-' || artists[1], '[^a-zA-Z0-9]+', '-', 'g')),
       title
from seed_tracks
on conflict (provider, external_track_id) do nothing;

-- song <-> artist
insert into public.song_artists (song_id, artist_id, position)
select distinct s.id, ar.id, a.ord::smallint
from seed_tracks t
cross join lateral unnest(t.artists) with ordinality as a(name, ord)
join public.songs   s  on s.provider = 'manual'
                      and s.external_track_id =
                          lower(regexp_replace(t.title || '-' || t.artists[1], '[^a-zA-Z0-9]+', '-', 'g'))
join public.artists ar on ar.name = a.name
on conflict (song_id, artist_id) do nothing;

-- song <-> mood
insert into public.song_moods (song_id, mood_id, score)
select s.id, m.id, t.score
from seed_tracks t
join public.songs s on s.provider = 'manual'
                   and s.external_track_id =
                       lower(regexp_replace(t.title || '-' || t.artists[1], '[^a-zA-Z0-9]+', '-', 'g'))
join public.moods m on m.name = t.mood
on conflict (song_id, mood_id) do nothing;
