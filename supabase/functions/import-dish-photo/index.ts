// Annapurna: copy a generated dish photo into the "menu" storage bucket and put it on the dish.
// Called with a private key kept in public.app_secrets ('photo_import_key'): from the database (pg_net), or from a
// browser tab while photos are being moved in (the key is rotated afterwards).
// Shrinks each photo to 800 px wide JPEG so the menu stays fast on 4G.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { decode, Image } from "https://deno.land/x/imagescript@1.3.0/mod.ts";

const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "content-type, x-import-key", "Access-Control-Allow-Methods": "POST, OPTIONS" };
const json = (b: unknown, status = 200) => new Response(JSON.stringify(b), { status, headers: { ...cors, "Content-Type": "application/json" } });
// Photos come from the image generator or from the repo's photo-inbox folder (photos the owner sends).
const ALLOWED = ["https://elevenlabsusercontent.com/", "https://raw.githubusercontent.com/rahularora8796-pro/annapurna-app/"];

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "POST only" }, 405);
  const key = req.headers.get("x-import-key") || "";
  const { data: sec } = await admin.from("app_secrets").select("value").eq("name", "photo_import_key").maybeSingle();
  if (!sec?.value || key !== sec.value) return json({ error: "forbidden" }, 403);

  // Each item gives either a url (generated photo) or b64 (a photo the owner sent, already JPEG).
  let body: { dry?: boolean; items?: { id: string; url?: string; b64?: string }[] };
  try { body = await req.json(); } catch { return json({ error: "bad json" }, 400); }
  const items = (body.items || []).slice(0, 6);
  const out: Record<string, string> = {};
  for (const it of items) {
    try {
      if (!it?.id || !/^[a-z0-9_-]{1,40}$/i.test(it.id)) { out[it?.id ?? "?"] = "bad id"; continue; }
      const { data: dish } = await admin.from("menu_items").select("id").eq("id", it.id).maybeSingle();
      if (!dish) { out[it.id] = "no such dish"; continue; }
      let raw: Uint8Array;
      if (it.b64) {
        if (it.b64.length > 4_000_000) { out[it.id] = "too big"; continue; }
        raw = Uint8Array.from(atob(it.b64), (c) => c.charCodeAt(0));
      } else {
        if (!ALLOWED.some((a) => it.url?.startsWith(a))) { out[it.id] = "url not allowed"; continue; }
        const r = await fetch(it.url);
        if (!r.ok) { out[it.id] = "download " + r.status; continue; }
        raw = new Uint8Array(await r.arrayBuffer());
      }
      const img = await decode(raw) as Image;
      if (img.width > 800) img.resize(800, Image.RESIZE_AUTO);
      const jpg = await img.encodeJPEG(80);
      if (body.dry) { out[it.id] = `dry ${img.width}x${img.height} ${jpg.length}`; continue; }
      const path = `dish/${it.id}-${Date.now()}.jpg`;
      const up = await admin.storage.from("menu").upload(path, jpg, { contentType: "image/jpeg", cacheControl: "31536000", upsert: true });
      if (up.error) { out[it.id] = "upload " + up.error.message; continue; }
      const url = admin.storage.from("menu").getPublicUrl(path).data.publicUrl;
      const { error } = await admin.from("menu_items").update({ image_url: url }).eq("id", it.id);
      out[it.id] = error ? "update " + error.message : "ok " + jpg.length;
    } catch (e) {
      out[it.id] = "error " + (e instanceof Error ? e.message : String(e));
    }
  }
  return json({ done: out });
});
