// Usage (PowerShell, scripts folder mein):
//   $env:YOUTUBE_API_KEY="AIza...apni key..."
//   node find_youtube_ids.mjs
// Input : songs.json   (Supabase SQL se export, neeche guide mein)
// Output: youtube_ids.sql  (Supabase SQL Editor mein paste karke Run)
// Key sirf is terminal mein rehti hai. Isko app ya GitHub mein MAT daalna.
import { readFileSync, writeFileSync } from 'node:fs';

const KEY = process.env.YOUTUBE_API_KEY;
if (!KEY) {
  console.error('YOUTUBE_API_KEY is not set yet.');
  process.exit(1);
}

const songs = JSON.parse(readFileSync('songs.json', 'utf8'));
const esc = (s) => String(s).replace(/'/g, "''");
const lines = [];
let found = 0;

for (const s of songs) {
  const q = `${s.title} ${s.artist} official audio`;
  const url = new URL('https://www.googleapis.com/youtube/v3/search');
  url.search = new URLSearchParams({
    part: 'snippet',
    type: 'video',
    videoEmbeddable: 'true',   // sirf wo videos jo app mein chal sakti hain
    videoSyndicated: 'true',
    maxResults: '1',
    q: q,
    key: KEY,
  });

  const res = await fetch(url);
  const data = await res.json();

  if (!res.ok) {
    console.error('YouTube error:', data.error?.message ?? res.status);
    if (res.status === 403) break; // wrong key
    continue;
  }

  const item = data.items?.[0];
  if (!item) {
    console.log(`NOT FOUND  ${s.title} - ${s.artist}`);
    continue;
  }

  const vid = item.id.videoId;
  found++;
  console.log(`${s.title} - ${s.artist}\n   https://youtu.be/${vid}   (${item.snippet.title})`);
  lines.push(
    `update public.songs set youtube_video_id = '${esc(vid)}' where id = '${esc(s.id)}';`,
  );
}

writeFileSync('youtube_ids.sql', lines.join('\n') + '\n');
console.log(`\n${found}/${songs.length} songs found -> youtube_ids.sql`);
