// Annapurna: English -> Hindi for menu descriptions and offer titles (owner + manager only).
// Uses the free MyMemory API; every result is cached in public.translations so each sentence is paid for once.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, status = 200) => new Response(JSON.stringify(b), { status, headers: { ...cors, "Content-Type": "application/json" } });
const hasLatin = (s: string) => /[A-Za-z]{2}/.test(s);
const hasDeva = (s: string) => /[ऀ-ॿ]/.test(s);

async function mymemory(text: string): Promise<string | null> {
  const email = Deno.env.get("MYMEMORY_EMAIL");
  const url = `https://api.mymemory.translated.net/get?q=${encodeURIComponent(text)}&langpair=en|hi${email ? `&de=${encodeURIComponent(email)}` : ""}`;
  const r = await fetch(url, { headers: { "User-Agent": "annapurna-app" } });
  if (!r.ok) return null;
  const d = await r.json().catch(() => null);
  const out = d?.responseData?.translatedText;
  if (!out || d?.quotaFinished || Number(d?.responseStatus) !== 200) return null;
  const s = String(out).trim();
  if (!hasDeva(s) || /MYMEMORY WARNING|QUERY LENGTH LIMIT/i.test(s)) return null;
  return s;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const jwt = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
    const { data: u } = await admin.auth.getUser(jwt);
    if (!u?.user) return json({ error: "Please log in" }, 401);
    const { data: st } = await admin.from("staff").select("role,active").eq("user_id", u.user.id).maybeSingle();
    if (!st || !st.active || !["owner", "manager"].includes(st.role)) return json({ error: "Not allowed" }, 403);

    const body = await req.json().catch(() => ({}));
    const texts: string[] = Array.isArray(body.texts) ? body.texts.slice(0, 20).map((t: unknown) => String(t ?? "").trim().slice(0, 500)) : [];
    const want = [...new Set(texts.filter((t) => t && hasLatin(t)))];
    const map: Record<string, string> = {};
    if (want.length) {
      const { data: cached } = await admin.from("translations").select("src,hi").in("src", want);
      (cached ?? []).forEach((r: { src: string; hi: string }) => (map[r.src] = r.hi));
      for (const t of want.filter((t) => !map[t])) {
        const hi = await mymemory(t);
        if (hi) { map[t] = hi; await admin.from("translations").upsert({ src: t, hi }); }
      }
    }
    return json({ hi: texts.map((t) => (t ? (hasLatin(t) ? map[t] ?? null : t) : null)) });
  } catch (e) {
    return json({ error: String((e as Error)?.message ?? e) }, 500);
  }
});
