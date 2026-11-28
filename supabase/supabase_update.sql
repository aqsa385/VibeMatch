-- VibeMatch update: SQL Editor mein poora paste karke EK baar Run karo.

-- 1) Signup form ka age aur gender
alter table public.profiles
  add column if not exists age smallint check (age between 13 and 120),
  add column if not exists gender text
    check (gender in ('Female','Male','Other','Prefer not to say'));

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  v_username text;
begin
  v_username := left(lower(trim(coalesce(new.raw_user_meta_data->>'username', ''))), 30);
  if char_length(v_username) < 3
     or exists (select 1 from public.profiles p where lower(p.username) = v_username) then
    v_username := 'user_' || substr(replace(new.id::text, '-', ''), 1, 8);
  end if;

  insert into public.profiles (id, username, display_name, age, gender)
  values (
    new.id,
    v_username,
    coalesce(nullif(new.raw_user_meta_data->>'display_name', ''), v_username),
    (new.raw_user_meta_data->>'age')::smallint,
    new.raw_user_meta_data->>'gender'
  );
  return new;
end $$;

-- 2) App mein 10 moods hain, database mein sirf 6 the
insert into public.moods (name, tagline, icon_key, sort_order) values
  ('Focused',    'calm, steady',  'focus',   7),
  ('Nostalgic',  'warm, wistful', 'history', 8),
  ('Mysterious', 'dark, deep',    'night',   9),
  ('Confident',  'bold, strong',  'fire',   10)
on conflict (name) do nothing;

-- naye moods ko starter ke taur par milte julte moods ke gaane do
insert into public.song_moods (song_id, mood_id, score)
select sm.song_id, n.id, sm.score
from (values ('Focused','Chill'), ('Nostalgic','Romantic'),
             ('Mysterious','Dreamy'), ('Confident','Energetic')) as v(new_mood, old_mood)
join public.moods n on n.name = v.new_mood
join public.moods o on o.name = v.old_mood
join public.song_moods sm on sm.mood_id = o.id
on conflict (song_id, mood_id) do nothing;

-- 3) Photo match: mood wahi jo app ne photo se nikala
create or replace function public.create_photo_match(
  p_image_id uuid,
  p_mood_id  smallint
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_uid   uuid := auth.uid();
  v_match uuid;
begin
  if v_uid is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if not exists (select 1 from public.images i
                  where i.id = p_image_id and i.user_id = v_uid) then
    raise exception 'image not found' using errcode = '42501';
  end if;

  insert into public.matches (user_id, input_type, mood_id)
  values (v_uid, 'photo', p_mood_id)
  returning id into v_match;

  insert into public.match_images (match_id, image_id, position)
  values (v_match, p_image_id, 1);

  insert into public.match_songs (match_id, song_id, position, score)
  select v_match, c.song_id, (row_number() over (order by c.shuffled desc))::integer, c.score
    from (select sm.song_id, sm.score,
                 sm.score * (0.85 + 0.30 * random()) as shuffled
            from public.song_moods sm
           where sm.mood_id = p_mood_id
           order by shuffled desc
           limit 5) c;

  return v_match;
end $$;

revoke all on function public.create_photo_match(uuid, smallint) from public, anon;
grant execute on function public.create_photo_match(uuid, smallint) to authenticated;
