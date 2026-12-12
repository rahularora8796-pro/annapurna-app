// Annapurna push notifications.
// action "key": returns the public key the browser needs to subscribe.
// action "staff": called by the database (x-push-key) for a new order, table call or Thali Pass request; rings staff phones.
// action "send": staff send order updates to one order's customer (order_id / online_id / booking phone);
//                only the owner can send offers to everyone or to a group of phone numbers.
// The VAPID key pair is created here on first use and kept in public.app_secrets (no API access).
import * as webpush from "jsr:@negrel/webpush@0.5.0";
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const SB_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const ANON = Deno.env.get("SUPABASE_ANON_KEY")!;
const admin = createClient(SB_URL, SERVICE, { auth: { persistSession: false } });
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, status = 200) => new Response(JSON.stringify(b), { status, headers: { ...cors, "Content-Type": "application/json" } });

let appServer: webpush.ApplicationServer | null = null;
let publicKey = "";

async function ready() {
  if (appServer) return;
  let row = (await admin.from("app_secrets").select("value").eq("name", "vapid").maybeSingle()).data;
  if (!row) {
    const fresh = await webpush.generateVapidKeys({ extractable: true });
    const exported = await webpush.exportVapidKeys(fresh);
    const ins = await admin.from("app_secrets").insert({ name: "vapid", value: JSON.stringify(exported) });
    if (ins.error) row = (await admin.from("app_secrets").select("value").eq("name", "vapid").single()).data;
    else row = { value: JSON.stringify(exported) };
  }
  const keys = await webpush.importVapidKeys(JSON.parse(row!.value), { extractable: false });
  publicKey = await webpush.exportApplicationServerKey(keys);
  appServer = await webpush.ApplicationServer.new({
    contactInformation: "https://rahularora8796-pro.github.io/annapurna-app/",
    vapidKeys: keys,
  });
}

const clean = (v: unknown, n: number) => String(v ?? "").replace(/[\u0000-\u001f]/g, " ").trim().slice(0, n);

// Staff alert: who hears what.
const ROLES: Record<string, string[]> = { order: ["owner", "manager", "kitchen", "waiter"], call: ["owner", "manager", "waiter"], pass: ["owner", "manager"] };
const CALL: Record<string, string> = { waiter: "calls the waiter", paani: "wants water", bill: "will pay cash at the counter", upi: "paid online, please check" };
// deno-lint-ignore no-explicit-any
async function staffAlert(req: Request, b: any) {
  const { data: sec } = await admin.from("app_secrets").select("value").eq("name", "push_key").maybeSingle();
  if (!sec?.value || req.headers.get("x-push-key") !== sec.value) return json({ error: "forbidden" }, 403);
  const kind = String(b.kind || "");
  const roles = ROLES[kind];
  if (!roles) return json({ error: "Unknown kind" }, 400);
  let title = "Annapurna", text = "", url = "./staff/", tag = "";
  if (kind === "order") {
    if (b.online_id) { title = `Online order #${clean(b.online_id, 10)} to cook`; text = clean(b.name, 40); tag = "o" + b.id; url = "./staff/#kitchen"; }
    else { title = `New order · Table ${clean(b.table_no, 10)}`; text = [`Round ${clean(b.round, 4)}`, clean(b.name, 40)].filter(Boolean).join(" · "); tag = "o" + b.id; url = "./staff/#kitchen"; }
  } else if (kind === "call") {
    title = `Table ${clean(b.table_no, 10)} ${CALL[String(b.call)] || "needs you"}`; text = b.amount ? `₹${clean(b.amount, 8)}` : (b.amount === 0 && b.call === "bill" ? "₹0 · nothing to collect (Thali Pass)" : ""); tag = "c" + b.id; url = "./staff/#floor";
    if (b.amount === 0 && b.call === "bill") title = `Table ${clean(b.table_no, 10)} is done (₹0 bill)`;
  } else if (kind === "pass") {
    title = "New Thali Pass request"; text = [clean(b.name, 40), b.amount ? `₹${clean(b.amount, 8)} to collect` : ""].filter(Boolean).join(" · "); tag = "p" + b.id; url = "./staff/#pass";
  }

  const { data: staff } = await admin.from("staff").select("user_id").eq("active", true).in("role", roles);
  const ids = (staff ?? []).map((x) => x.user_id);
  if (!ids.length) return json({ sent: 0 });
  const { data: subs } = await admin.from("staff_push_subs").select("id,endpoint,p256dh,auth").in("user_id", ids).limit(500);
  const payload = JSON.stringify({ title, body: text, url, tag, staff: true });
  let sent = 0, failed = 0; const gone: number[] = [];
  await Promise.all((subs ?? []).map(async (s) => {
    try { await appServer!.subscribe({ endpoint: s.endpoint, keys: { p256dh: s.p256dh, auth: s.auth } }).pushTextMessage(payload, { urgency: webpush.Urgency.High, ttl: 600 }); sent++; }
    catch (e) { failed++; if (e instanceof webpush.PushMessageError && (e.isGone() || e.response.status === 404)) gone.push(s.id); }
  }));
  if (gone.length) await admin.from("staff_push_subs").delete().in("id", gone);
  return json({ sent, failed, removed: gone.length });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    await ready();
    const body = await req.json().catch(() => ({}));
    if (body.action === "key") return json({ key: publicKey });
    if (body.action === "staff") return await staffAlert(req, body);
    if (body.action !== "send") return json({ error: "Unknown action" }, 400);

    const userClient = createClient(SB_URL, ANON, { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } }, auth: { persistSession: false } });
    const { data: { user } } = await userClient.auth.getUser();
    if (!user) return json({ error: "Log in first" }, 401);
    const { data: st } = await admin.from("staff").select("role,name").eq("user_id", user.id).maybeSingle();
    if (!st) return json({ error: "Not allowed" }, 403);

    // who gets it
    let phones: string[] | null = null;
    let broadcast = false;
    if (body.order_id) {
      const { data } = await admin.from("orders").select("customer_id, customers(phone)").eq("id", Number(body.order_id)).maybeSingle();
      // deno-lint-ignore no-explicit-any
      const p = (data as any)?.customers?.phone;
      phones = p ? [p] : [];
    } else if (body.online_id) {
      const { data } = await admin.from("online_orders").select("phone").eq("id", Number(body.online_id)).maybeSingle();
      phones = data?.phone ? [data.phone] : [];
    } else if (body.booking_id) {
      const { data } = await admin.from("bookings").select("phone").eq("id", Number(body.booking_id)).maybeSingle();
      phones = data?.phone ? [data.phone] : [];
    } else {
      if (st.role !== "owner") return json({ error: "Only the owner can send offers" }, 403);
      broadcast = true;
      if (Array.isArray(body.phones)) phones = body.phones.map(String).filter((p: string) => /^[6-9]\d{9}$/.test(p)).slice(0, 5000);
    }
    if (phones && phones.length === 0) return json({ sent: 0, failed: 0, removed: 0, note: "Customer has not turned on notifications" });

    const title = clean(body.title, 60) || "Annapurna";
    const text = clean(body.body, 180);
    const url = clean(body.url, 300) || "./";

    let q = admin.from("push_subs").select("id,endpoint,p256dh,auth");
    if (phones) q = q.in("phone", phones);
    const { data: subs, error } = await q.limit(5000);
    if (error) throw error;

    let sent = 0, failed = 0;
    const gone: number[] = [];
    const payload = JSON.stringify({ title, body: text, url });
    const list = subs ?? [];
    for (let i = 0; i < list.length; i += 50) {
      await Promise.all(list.slice(i, i + 50).map(async (s) => {
        try {
          await appServer!.subscribe({ endpoint: s.endpoint, keys: { p256dh: s.p256dh, auth: s.auth } }).pushTextMessage(payload, {});
          sent++;
        } catch (e) {
          failed++;
          if (e instanceof webpush.PushMessageError && (e.isGone() || e.response.status === 404)) gone.push(s.id);
        }
      }));
    }
    if (gone.length) await admin.from("push_subs").delete().in("id", gone);
    if (broadcast) await admin.from("push_log").insert({ title, body: text, url, target: phones ? `${phones.length} customers` : "all", sent, failed, created_by: st.name });
    return json({ sent, failed, removed: gone.length });
  } catch (e) {
    return json({ error: String((e as Error)?.message ?? e) }, 500);
  }
});
