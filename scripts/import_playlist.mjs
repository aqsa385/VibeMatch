// Use: node import_playlist.mjs "PLAYLIST_LINK" "MOOD_NAME" [max]
// Env: YOUTUBE_API_KEY, SUPABASE_URL, SUPABASE_SECRET_KEY

const { YOUTUBE_API_KEY, SUPABASE_URL, SUPABASE_SECRET_KEY: KEY } = process.env;
const [link, moodName, max = '50'] = process.argv.slice(2);

if (!YOUTUBE_API_KEY || !SUPABASE_URL || !KEY || !link || !moodName) {
  console.error('Env variables ya playlist link / mood name is missing.');
  process.exit(1);
}

async function db(path, body, prefer = 'return=representation') {
  const headers = { apikey: KEY, 'Content-Type': 'application/json', Prefer: prefer };
  if (KEY.startsWith('eyJ')) headers.Authorization = `Bearer ${KEY}`;
  const res = await fetch(`${SUPABASE_URL.replace(/\/$/, '')}/rest/v1/${path}`, {
    method: body ? 'POST' : 'GET',
    headers,
    body: body && JSON.stringify(body),
  });
  const text = await res.text();
  if (!res.ok) throw new Error(`Supabase ${res.status}: ${text}`);
  return text ? JSON.parse(text) : [];
}

async function yt(endpoint, params) {
  const query = new URLSearchParams({ ...params, key: YOUTUBE_API_KEY });
  const res = await fetch(`https://www.googleapis.com/youtube/v3/${endpoint}?${query}`);
  const data = await res.json();
  if (!res.ok) throw new Error(`YouTube ${res.status}: ${data.error?.message}`);
  return data;
}

const playlistId = link.match(/[?&]list=([\w-]+)/)?.[1] ?? link;

const moods = await db('moods?select=id,name');
const mood = moods.find((m) => m.name.toLowerCase() === moodName.toLowerCase());
if (!mood) {
  console.error('Mood nahi mila. Ye moods hain:', moods.map((m) => m.name).join(', '));
  process.exit(1);
}

// Purane data se provider aur score ki value lete hain
const [sample] = await db('songs?select=provider&limit=1');
const [scoreSample] = await db('song_moods?select=score&order=score.desc&limit=1');

let pageToken = '';
let added = 0;
let linked = 0;

do {
  const page = await yt('playlistItems', {
    part: 'snippet', playlistId, maxResults: '50', pageToken,
  });
  const items = page.items.filter((i) => i.snippet.videoOwnerChannelTitle);
  const ids = items.map((i) => i.snippet.resourceId.videoId);
  const videos = ids.length
    ? await yt('videos', { part: 'status', id: ids.join(',') })
    : { items: [] };
  const playable = new Set(videos.items.filter((v) => v.status.embeddable).map((v) => v.id));

  for (const { snippet } of items) {
    if (linked >= Number(max)) break;
    const videoId = snippet.resourceId.videoId;
    if (!playable.has(videoId)) continue;

    let [song] = await db(`songs?select=id&youtube_video_id=eq.${videoId}&limit=1`);
    if (!song) {
      [song] = await db('songs', {
        provider: sample.provider,
        external_track_id: `yt:${videoId}`,
        title: snippet.title,
        cover_url: snippet.thumbnails?.high?.url ?? null,
        external_url: `https://youtu.be/${videoId}`,
        youtube_video_id: videoId,
      });
      added++;
    }

    const hasArtist = await db(`song_artists?select=song_id&song_id=eq.${song.id}&limit=1`);
    if (!hasArtist.length) {
      const name = snippet.videoOwnerChannelTitle.replace(/ - Topic$/, '');
      let [artist] = await db(`artists?select=id&name=eq.${encodeURIComponent(name)}&limit=1`);
      if (!artist) [artist] = await db('artists', { name });
      await db('song_artists', { song_id: song.id, artist_id: artist.id, position: 1 });
    }

    await db(
      'song_moods',
      { song_id: song.id, mood_id: mood.id, score: scoreSample.score },
      'resolution=ignore-duplicates',
    );
    linked++;
    console.log(`${linked}. ${snippet.title}`);
  }

  pageToken = page.nextPageToken ?? '';
} while (pageToken && linked < Number(max));

console.log(`Done: ${linked} songs "${mood.name}" mein, ${added} bilkul naye.`);