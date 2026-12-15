// Annapurna staff app: log in with a code (no email account, no password to remember).
// First use of a joining code creates that person's staff account; after that the same code
// logs them in on any phone. The owner can issue a new code (old one stops working).
// If the owner turned on email OTP for that person (staff.otp_on), a correct code only sends a
// 6-digit OTP to their email (via Resend); the session comes after action "verify" with that OTP.
// Owner-only actions "test" / "test_verify" check an email before OTP is turned on.
// Returns a one-time token hash; the app turns it into a session with auth.verifyOtp.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
const RESEND = Deno.env.get("RESEND_API_KEY") ?? "";
const FROM = Deno.env.get("OTP_FROM") ?? "Annapurna <noreply@annapurnaindore.com>";
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, status = 200) => new Response(JSON.stringify(b), { status, headers: { ...cors, "Content-Type": "application/json" } });

async function sha256Hex(s: string) {
  const buf = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s));
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, "0")).join("");
}
const randomSecret = () => [...crypto.getRandomValues(new Uint8Array(24))].map((b) => b.toString(16).padStart(2, "0")).join("");
const sixDigits = () => String(crypto.getRandomValues(new Uint32Array(1))[0] % 1000000).padStart(6, "0");
const mask = (e: string) => { const [u, d] = e.split("@"); return (u.length <= 2 ? u[0] + "*" : u.slice(0, 2) + "*".repeat(Math.min(6, u.length - 2))) + "@" + d; };
const otpHash = (id: number | string, userId: string, otp: string) => sha256Hex(`${id}:${userId}:${otp}`);

async function sendOtp(to: string, otp: string, name: string, test: boolean) {
  if (!RESEND) throw new Error("OTP email is not set up yet (RESEND_API_KEY missing)");
  name = String(name ?? "").replace(/[<>&"']/g, "").slice(0, 60);
  const html = `<div style="font-family:Arial,sans-serif;background:#F7F0E6;padding:24px"><div style="max-width:420px;margin:auto;background:#FBF8F3;border:1px solid #EADBCE;border-radius:12px;overflow:hidden">
<div style="background:#8A4521;color:#F7F0E6;padding:16px 20px;font-size:20px;font-weight:bold">Annapurna</div>
<div style="padding:20px;color:#33190C"><p style="margin:0 0 8px">${test ? "Test code for" : "Login code for"} ${name}</p>
<p style="font-size:34px;letter-spacing:8px;font-weight:bold;color:#8A4521;margin:8px 0">${otp}</p>
<p style="margin:8px 0 0;font-size:14px">Valid for 10 minutes. ${test ? "Type it in the staff app to turn on email OTP." : "Type it in the Annapurna staff app to finish logging in."}</p>
<p style="margin:12px 0 0;font-size:13px;color:#8A4521">If you did not try to log in, someone has your login code. Tell the owner to set a new code.</p></div></div></div>`;
  const r = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: { Authorization: `Bearer ${RESEND}`, "Content-Type": "application/json" },
    body: JSON.stringify({ from: FROM, to: [to], subject: `${otp} is your Annapurna ${test ? "test" : "login"} code`, html,
      text: `${otp} is your Annapurna ${test ? "test" : "login"} code. Valid for 10 minutes.` }),
  });
  if (!r.ok) { console.log("resend error", r.status, (await r.text()).slice(0, 300)); throw new Error("The OTP email could not be sent. Try again in a minute."); }
}

async function makeOtp(userId: string, email: string, name: string, purpose: "login" | "test") {
  // at most 5 OTP mails per person in 15 minutes
  const since = new Date(Date.now() - 15 * 60 * 1000).toISOString();
  const { count } = await admin.from("staff_otps").select("id", { count: "exact", head: true }).eq("user_id", userId).gte("created_at", since);
  if ((count ?? 0) >= 5) throw new Error("Too many OTP emails. Wait 15 minutes and try again.");
  const otp = sixDigits();
  const { data: row, error } = await admin.from("staff_otps").insert({ user_id: userId, purpose, email, code_hash: "pending", expires_at: new Date(Date.now() + 10 * 60 * 1000).toISOString() }).select("id").single();
  if (error || !row) throw error ?? new Error("Could not create the OTP");
  await admin.from("staff_otps").update({ code_hash: await otpHash(row.id, userId, otp) }).eq("id", row.id);
  await sendOtp(email, otp, name, purpose === "test");
  return row.id as number;
}

// deno-lint-ignore no-explicit-any
async function checkOtp(id: unknown, otp: unknown, purpose: "login" | "test"): Promise<{ ok: boolean; msg?: string; row?: any }> {
  const n = Number(id), o = String(otp ?? "").replace(/\D/g, "");
  if (!Number.isFinite(n) || o.length !== 6) return { ok: false, msg: "Enter the 6-digit code from the email." };
  const { data: r } = await admin.from("staff_otps").select("*").eq("id", n).eq("purpose", purpose).maybeSingle();
  if (!r || r.used_at) return { ok: false, msg: "This code has expired. Ask for a new one." };
  if (new Date(r.expires_at).getTime() < Date.now()) return { ok: false, msg: "This code has expired. Ask for a new one." };
  if (r.attempts >= 5) return { ok: false, msg: "Too many wrong tries. Ask for a new code." };
  if (await otpHash(r.id, r.user_id, o) !== r.code_hash) {
    await admin.from("staff_otps").update({ attempts: r.attempts + 1 }).eq("id", r.id);
    return { ok: false, msg: `Wrong code. ${Math.max(0, 4 - r.attempts)} tries left.` };
  }
  await admin.from("staff_otps").update({ used_at: new Date().toISOString() }).eq("id", r.id);
  return { ok: true, row: r };
}

async function sessionFor(userId: string, name: string, role: string) {
  const { data: u, error: uErr } = await admin.auth.admin.getUserById(userId);
  if (uErr || !u.user?.email) throw uErr ?? new Error("Account not found");
  const { data: link, error: lErr } = await admin.auth.admin.generateLink({ type: "magiclink", email: u.user.email });
  if (lErr || !link?.properties?.hashed_token) throw lErr ?? new Error("Could not log in");
  return json({ token_hash: link.properties.hashed_token, name, role });
}

async function ownerFrom(req: Request) {
  const jwt = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
  const { data } = await admin.auth.getUser(jwt);
  if (!data?.user) return null;
  const { data: st } = await admin.from("staff").select("role,active").eq("user_id", data.user.id).maybeSingle();
  return st?.active && st.role === "owner" ? data.user.id : null;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const ip = (req.headers.get("x-forwarded-for") ?? "unknown").split(",")[0].trim().slice(0, 64);
    const since = new Date(Date.now() - 15 * 60 * 1000).toISOString();
    const { count } = await admin.from("login_fails").select("id", { count: "exact", head: true }).eq("ip", ip).gte("at", since);
    if ((count ?? 0) >= 10) return json({ error: "Too many wrong tries. Wait 15 minutes and try again." }, 429);
    const body = await req.json().catch(() => ({}));
    const action = String(body.action ?? "login");

    // ---- owner: check an email before turning OTP on ----
    if (action === "test" || action === "test_verify") {
      const owner = await ownerFrom(req);
      if (!owner) return json({ error: "Only the owner can do this." }, 403);
      if (action === "test") {
        const { data: st } = await admin.from("staff").select("user_id,name,otp_email,active").eq("user_id", String(body.user ?? "")).maybeSingle();
        if (!st?.active) return json({ error: "Staff not found" }, 400);
        if (!st.otp_email) return json({ error: "Save an email first." }, 400);
        const id = await makeOtp(st.user_id, st.otp_email, st.name, "test");
        return json({ otp_id: id, to: mask(st.otp_email) });
      }
      const c = await checkOtp(body.otp_id, body.otp, "test");
      if (!c.ok) { await admin.from("login_fails").insert({ ip }); return json({ error: c.msg }, 400); }
      const { data: st } = await admin.from("staff").select("otp_email").eq("user_id", c.row!.user_id).maybeSingle();
      if (!st || st.otp_email !== c.row!.email) return json({ error: "The email was changed. Send a new test code." }, 400);
      await admin.from("staff").update({ otp_on: true }).eq("user_id", c.row!.user_id);
      return json({ ok: true });
    }

    // ---- second step of login: the OTP from the email ----
    if (action === "verify") {
      const c = await checkOtp(body.otp_id, body.otp, "login");
      if (!c.ok) { await admin.from("login_fails").insert({ ip }); return json({ error: c.msg }, 400); }
      const { data: st } = await admin.from("staff").select("name,role,active").eq("user_id", c.row!.user_id).maybeSingle();
      if (!st?.active) return json({ error: "This login has been removed. Ask the owner." }, 400);
      return await sessionFor(c.row!.user_id, st.name, st.role);
    }

    // ---- first step: the login code ----
    // Accept a pasted line too ("Owner code: AB12CD34EF"): try the whole text and each word in it.
    const raw = String(body.code ?? "").toUpperCase().slice(0, 200);
    const cands = new Set<string>();
    const whole = raw.replace(/[^A-Z0-9]/g, "");
    if (whole.length >= 6 && whole.length <= 16) cands.add(whole);
    for (const w of raw.split(/[^A-Z0-9]+/)) if (w.length >= 6 && w.length <= 16) cands.add(w);
    const fail = async (why: string) => {
      console.log("staff-login fail", why, { len: whole.length, words: cands.size });
      await admin.from("login_fails").insert({ ip });
      return json({ error: "This code is not valid. Ask the owner for your code." }, 400);
    };
    if (!cands.size) return await fail("no code-like text");

    const hashes = await Promise.all([...cands].slice(0, 10).map(sha256Hex));
    const { data: rows } = await admin.from("staff_invites").select("*").in("code_hash", hashes).eq("revoked", false).limit(1);
    const inv = rows?.[0];
    if (!inv) return await fail("no matching active code");

    let userId: string | null = inv.used_by ?? inv.target_user ?? null;
    if (userId) {
      const { data: st } = await admin.from("staff").select("active,name,role,otp_on,otp_email").eq("user_id", userId).maybeSingle();
      if (!st || !st.active) return await fail("staff removed");
      if (!inv.used_by) await admin.from("staff_invites").update({ used_by: userId, used_at: new Date().toISOString() }).eq("id", inv.id);
      if (st.otp_on && st.otp_email) {
        const id = await makeOtp(userId, st.otp_email, st.name, "login");
        return json({ otp: true, otp_id: id, to: mask(st.otp_email), name: st.name });
      }
    } else {
      if (inv.role === "owner") {
        const { data: owners } = await admin.from("staff").select("user_id").eq("role", "owner").eq("active", true);
        if ((owners ?? []).length) return await fail("owner exists");
      }
      const email = `${inv.role}-${crypto.randomUUID().slice(0, 8)}@staff.annapurna-vijaynagar.in`;
      const { data: created, error: cErr } = await admin.auth.admin.createUser({ email, password: randomSecret(), email_confirm: true, user_metadata: { name: inv.name, role: inv.role } });
      if (cErr || !created.user) throw cErr ?? new Error("Could not create the account");
      userId = created.user.id;
      const { error: sErr } = await admin.from("staff").insert({ user_id: userId, name: inv.name, role: inv.role });
      if (sErr) { await admin.auth.admin.deleteUser(userId); throw sErr; }
      await admin.from("staff_invites").update({ used_by: userId, used_at: new Date().toISOString() }).eq("id", inv.id);
    }
    return await sessionFor(userId!, inv.name, inv.role);
  } catch (e) {
    return json({ error: String((e as Error)?.message ?? e) }, 500);
  }
});
