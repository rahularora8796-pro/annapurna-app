// Annapurna staff app: log in with a code only (no email, no password to remember).
// First use of a joining code creates that person's staff account; after that the same code
// logs them in on any phone. The owner can issue a new code (old one stops working).
// Returns a one-time token hash; the app turns it into a session with auth.verifyOtp.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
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

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const ip = (req.headers.get("x-forwarded-for") ?? "unknown").split(",")[0].trim().slice(0, 64);
    const since = new Date(Date.now() - 15 * 60 * 1000).toISOString();
    const { count } = await admin.from("login_fails").select("id", { count: "exact", head: true }).eq("ip", ip).gte("at", since);
    if ((count ?? 0) >= 10) return json({ error: "Too many wrong codes. Wait 15 minutes and try again." }, 429);

    const body = await req.json().catch(() => ({}));
    const code = String(body.code ?? "").toUpperCase().replace(/[^A-Z0-9]/g, "");
    const fail = async () => {
      await admin.from("login_fails").insert({ ip });
      return json({ error: "This code is not valid. Ask the owner for your code." }, 400);
    };
    if (code.length < 6 || code.length > 16) return await fail();

    const { data: inv } = await admin.from("staff_invites").select("*").eq("code_hash", await sha256Hex(code)).maybeSingle();
    if (!inv || inv.revoked) return await fail();

    let userId: string | null = inv.used_by ?? inv.target_user ?? null;
    if (userId) {
      const { data: st } = await admin.from("staff").select("active").eq("user_id", userId).maybeSingle();
      if (!st || !st.active) return await fail();
      if (!inv.used_by) await admin.from("staff_invites").update({ used_by: userId, used_at: new Date().toISOString() }).eq("id", inv.id);
    } else {
      if (inv.role === "owner") {
        const { data: owners } = await admin.from("staff").select("user_id").eq("role", "owner").eq("active", true);
        if ((owners ?? []).length) return await fail();
      }
      const email = `${inv.role}-${crypto.randomUUID().slice(0, 8)}@staff.annapurna-vijaynagar.in`;
      const { data: created, error: cErr } = await admin.auth.admin.createUser({ email, password: randomSecret(), email_confirm: true, user_metadata: { name: inv.name, role: inv.role } });
      if (cErr || !created.user) throw cErr ?? new Error("Could not create the account");
      userId = created.user.id;
      const { error: sErr } = await admin.from("staff").insert({ user_id: userId, name: inv.name, role: inv.role });
      if (sErr) { await admin.auth.admin.deleteUser(userId); throw sErr; }
      await admin.from("staff_invites").update({ used_by: userId, used_at: new Date().toISOString() }).eq("id", inv.id);
    }

    const { data: u, error: uErr } = await admin.auth.admin.getUserById(userId!);
    if (uErr || !u.user?.email) throw uErr ?? new Error("Account not found");
    const { data: link, error: lErr } = await admin.auth.admin.generateLink({ type: "magiclink", email: u.user.email });
    if (lErr || !link?.properties?.hashed_token) throw lErr ?? new Error("Could not log in");
    return json({ token_hash: link.properties.hashed_token, name: inv.name, role: inv.role });
  } catch (e) {
    return json({ error: String((e as Error)?.message ?? e) }, 500);
  }
});
