// Edge Function opcional: proxy de YouTube Data API v3.
// Así la API key de YouTube queda en el servidor (secreto de Supabase) y no
// dentro del APK. Solo atiende a usuarios autenticados de Calmora.
//
// Desplegar (requiere Supabase CLI):
//   supabase secrets set YOUTUBE_API_KEY=tu_clave
//   supabase functions deploy youtube
// y en .env de la app: YOUTUBE_VIA_SUPABASE=true
//
// Petición desde la app (POST JSON):
//   { "endpoint": "search" | "videos", "params": { ...parámetros de YouTube } }

const PERMITIDOS: Record<string, string[]> = {
  search: ["part", "q", "type", "maxResults", "pageToken", "relevanceLanguage",
           "safeSearch", "videoEmbeddable", "regionCode", "videoDuration"],
  videos: ["part", "id"],
};

Deno.serve(async (req) => {
  const cors = {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  };
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  // La plataforma ya verifica el JWT del usuario (verify_jwt = true por defecto).
  try {
    const { endpoint, params } = await req.json();
    const permitidos = PERMITIDOS[endpoint];
    if (!permitidos) {
      return new Response(JSON.stringify({ error: "endpoint no permitido" }),
        { status: 400, headers: { ...cors, "Content-Type": "application/json" } });
    }
    const url = new URL(`https://www.googleapis.com/youtube/v3/${endpoint}`);
    for (const k of permitidos) {
      if (params?.[k] !== undefined) url.searchParams.set(k, String(params[k]));
    }
    url.searchParams.set("key", Deno.env.get("YOUTUBE_API_KEY") ?? "");
    const r = await fetch(url);
    const cuerpo = await r.text();
    return new Response(cuerpo,
      { status: r.status, headers: { ...cors, "Content-Type": "application/json" } });
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e) }),
      { status: 500, headers: { ...cors, "Content-Type": "application/json" } });
  }
});
