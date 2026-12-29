import { createClient } from 'npm:@supabase/supabase-js@2';

const reply = (body: unknown, status = 200) => Response.json(body, { status });

Deno.serve(async (req) => {
  // Réservé aux parents : la clé d'API reste sur le serveur.
  const db = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_ANON_KEY')!,
    { global: { headers: { Authorization: req.headers.get('Authorization') ?? '' } } },
  );
  const { data: admin } = await db.from('admins').select('user_id').maybeSingle();
  if (!admin) return reply({ error: 'Accès refusé' }, 403);

  const { playlist_id } = await req.json().catch(() => ({}));
  if (!/^\d{1,25}$/.test(playlist_id ?? '')) return reply({ error: 'Playlist invalide' }, 400);

  const res = await fetch(
    `https://apidirect.io/v1/tiktok/playlist/videos?playlist_id=${playlist_id}&pages=4`,
    { headers: { 'X-API-Key': Deno.env.get('APIDIRECT_KEY')! } },
  );
  if (!res.ok) return reply({ error: `Service d'import : erreur ${res.status}` }, 502);
  const { videos = [] } = await res.json();
  return reply({
    videos: videos.map((v: Record<string, string>) => ({
      id: v.video_id, url: v.url, caption: v.title,
    })),
  });
});
