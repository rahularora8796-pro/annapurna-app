// Annapurna: email a paid bill's invoice to the customer (Resend, from bill@annapurnaindore.com).
// Called by the database (trigger on payments / staff "Send invoice") with the private key in
// public.app_secrets ('invoice_hook_key'). Body: { payment_id }. Status goes to public.invoice_mails.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
const RESEND = Deno.env.get("RESEND_API_KEY") ?? "";
const FROM = Deno.env.get("INVOICE_FROM") ?? "Annapurna <bill@annapurnaindore.com>";
const SITE = "https://annapurnaindore.com";
const json = (b: unknown, status = 200) => new Response(JSON.stringify(b), { status, headers: { "Content-Type": "application/json" } });
const esc = (s: unknown) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]!));
const rs = (n: unknown) => "₹" + (Math.round(Number(n || 0) * 100) / 100).toLocaleString("en-IN");

type Inv = {
  no: string; at: string; table_no: string; channel: string; method: string; subtotal: number; discount: number;
  offer_code: string | null; points_used: number; due: number; total: number; name: string | null;
  items: { qty: number; price: number; amount: number; name_en: string; name_hi?: string }[]; shop?: { address?: string; phone?: string };
};

function mail(inv: Inv, link: string, review: string) {
  const at = new Date(inv.at);
  const day = at.toLocaleDateString("en-IN", { day: "numeric", month: "short", year: "numeric", timeZone: "Asia/Kolkata" });
  const tm = at.toLocaleTimeString("en-IN", { hour: "numeric", minute: "2-digit", timeZone: "Asia/Kolkata" });
  const where = inv.table_no === "PASS" ? "Thali pass" : inv.table_no === "ONLINE" || inv.channel === "delivery" || inv.channel === "takeaway" ? "Online" : "Dine-in · Table " + String(inv.table_no || "").replace(/^T/, "");
  const meth = inv.method === "upi" ? "UPI" : inv.method === "due" ? "Due" : inv.method === "pass" ? "Thali pass" : "Cash";
  const due = Number(inv.due) || 0;
  const td = "padding:8px 6px;border-bottom:1px solid #E3CDB6;font-size:14px;color:#3A1D0E";
  const rows = (inv.items || []).map((i) => `<tr><td style="${td}">${esc(i.name_en)}${i.name_hi ? `<br><span style="font-size:12px;color:#7A5A44">${esc(i.name_hi)}</span>` : ""}</td><td style="${td};text-align:right">${i.qty}</td><td style="${td};text-align:right;white-space:nowrap">${rs(i.amount)}</td></tr>`).join("");
  const line = (a: string, b: string, bold = false) => `<tr><td style="padding:4px 6px;font-size:${bold ? 17 : 14}px;color:${bold ? "#8A4521" : "#3A1D0E"};${bold ? "font-weight:bold;border-top:2px solid #8A4521" : ""}">${a}</td><td style="padding:4px 6px;text-align:right;font-size:${bold ? 17 : 14}px;color:${bold ? "#8A4521" : "#3A1D0E"};${bold ? "font-weight:bold;border-top:2px solid #8A4521" : ""}">${b}</td></tr>`;
  const html = `<!doctype html><html><body style="margin:0;background:#F7F0E6;font-family:Poppins,Arial,sans-serif">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#F7F0E6;padding:20px 10px"><tr><td align="center">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;background:#ffffff;border:1px solid #E3CDB6;border-radius:14px;padding:22px">
<tr><td>
<p style="margin:0;font-size:24px;font-weight:bold;letter-spacing:5px;color:#8A4521">ANNAPURNA</p>
<p style="margin:2px 0 14px;font-size:11px;letter-spacing:3px;color:#6E3618;font-weight:bold">PURE VEG CAFE</p>
<p style="margin:0 0 6px;font-size:15px;color:#3A1D0E">Hi ${esc(inv.name || "there")}, thank you for visiting Annapurna!</p>
<p style="margin:0 0 14px;font-size:14px;color:#7A5A44">Invoice <b style="color:#3A1D0E">${esc(inv.no)}</b> · ${esc(day)}, ${esc(tm)}<br>${esc(where)} · Paid by ${esc(meth)}</p>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="border-collapse:collapse">
<tr><th align="left" style="font-size:12px;color:#6E3618;border-bottom:2px solid #8A4521;padding:6px">Item</th><th align="right" style="font-size:12px;color:#6E3618;border-bottom:2px solid #8A4521;padding:6px">Qty</th><th align="right" style="font-size:12px;color:#6E3618;border-bottom:2px solid #8A4521;padding:6px">Amount</th></tr>
${rows}</table>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-top:10px">
${line("Subtotal", rs(inv.subtotal))}
${Number(inv.discount) ? line("Offer " + esc(inv.offer_code || ""), "−" + rs(inv.discount)) : ""}
${Number(inv.points_used) ? line("Reward points", "−" + rs(inv.points_used)) : ""}
${line("Total", rs(inv.total), true)}
${due ? line("Received now", rs(Number(inv.total) - due)) + line("Due (pay later)", rs(due)) : ""}
</table>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-top:18px;border:1.5px dashed #8A4521;border-radius:12px"><tr><td style="padding:12px 14px">
<p style="margin:0;font-size:15px;font-weight:bold;color:#8A4521">Come back soon: ₹20 off your next visit</p>
<p style="margin:4px 0 0;font-size:13px;color:#7A5A44">Use this code on your next bill of ₹200 or more.</p>
<p style="margin:6px 0 0;font-size:22px;font-weight:bold;letter-spacing:3px;color:#8A4521">AGAIN20</p>
</td></tr></table>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-top:22px;background:#F7F0E6;border-radius:12px"><tr><td style="padding:16px 10px;text-align:center">
<p style="margin:0 0 8px;font-size:16px;font-weight:bold;color:#3A1D0E">How was your visit?</p>
<p style="margin:0">${[1, 2, 3, 4, 5].map((n) => `<a href="${review}&r=${n}" style="display:inline-block;margin:0 3px;text-decoration:none;font-size:34px;line-height:40px;color:#8A4521" title="${n} star${n > 1 ? "s" : ""}">&#9733;</a>`).join("")}</p>
<p style="margin:6px 0 0;font-size:13px;color:#7A5A44">Tap a star to rate us · <a href="${review}" style="color:#8A4521">Write a review</a></p>
</td></tr></table>
<p style="margin:20px 0 6px;text-align:center"><a href="${link}" style="display:inline-block;background:#8A4521;color:#F7F0E6;text-decoration:none;font-weight:bold;font-size:15px;padding:12px 22px;border-radius:10px">View / Download invoice (PDF)</a></p>
<p style="margin:14px 0 0;font-size:12px;color:#7A5A44;text-align:center;line-height:1.6">${esc(inv.shop?.address || "H-3-A, Metro Tower, Scheme No. 54, PU-4, Vijay Nagar, Indore 452010")}${inv.shop?.phone ? " · " + esc(inv.shop.phone) : ""}<br>hello.annapurnaindore@gmail.com · annapurnaindore.com<br>Annapurna Cafe and Restaurant · FSSAI Reg. No. 21426850014963<br>This bill does not include GST.</p>
</td></tr></table></td></tr></table></body></html>`;
  const text = `Annapurna - Pure Veg Cafe\nInvoice ${inv.no} · ${day}, ${tm}\n` +
    (inv.items || []).map((i) => `${i.qty} x ${i.name_en}  ${rs(i.amount)}`).join("\n") +
    `\nTotal ${rs(inv.total)}${due ? ` (due ${rs(due)})` : ""}\nView / download: ${link}\nNext visit: ₹20 off with code AGAIN20 (bill ₹200+)\nHow was your visit? Rate us: ${review}\nAnnapurna Cafe and Restaurant · FSSAI Reg. No. 21426850014963\nThis bill does not include GST.`;
  return { html, text, subject: `Your Annapurna invoice ${inv.no} · ${rs(inv.total)}` };
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "POST only" }, 405);
  const key = req.headers.get("x-hook-key") || "";
  const { data: sec } = await admin.from("app_secrets").select("value").eq("name", "invoice_hook_key").maybeSingle();
  if (!sec?.value || key !== sec.value) return json({ error: "forbidden" }, 403);
  let body: { payment_id?: number };
  try { body = await req.json(); } catch { return json({ error: "bad json" }, 400); }
  const id = Number(body.payment_id);
  if (!Number.isInteger(id) || id <= 0) return json({ error: "bad id" }, 400);

  const { data: m } = await admin.from("invoice_mails").select("*").eq("payment_id", id).maybeSingle();
  if (!m) return json({ error: "not queued" }, 404);
  if (m.status === "sent") return json({ ok: true, already: true });
  if (m.tries >= 5) return json({ error: "too many tries" }, 429);
  const upd = (v: Record<string, unknown>) => admin.from("invoice_mails").update({ ...v, tries: m.tries + 1 }).eq("payment_id", id);
  if (!RESEND) { await upd({ status: "no_key", error: "RESEND_API_KEY missing" }); return json({ error: "no key" }, 500); }

  const { data: pay } = await admin.from("payments").select("inv_token").eq("id", id).maybeSingle();
  if (!pay?.inv_token) { await upd({ status: "failed", error: "no invoice token" }); return json({ error: "no token" }, 404); }
  const { data: inv, error: ie } = await admin.rpc("invoice_get", { p_token: pay.inv_token });
  if (ie || !inv) { await upd({ status: "failed", error: "invoice not found" }); return json({ error: "no invoice" }, 404); }

  const link = `${SITE}/invoice/?t=${pay.inv_token}`;
  const review = `${SITE}/review/?t=${pay.inv_token}`;
  const { html, text, subject } = mail(inv as Inv, link, review);
  const r = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: { Authorization: `Bearer ${RESEND}`, "Content-Type": "application/json" },
    body: JSON.stringify({ from: FROM, to: [m.email], subject, html, text }),
  });
  if (!r.ok) {
    const err = (await r.text()).slice(0, 300);
    console.log("resend error", r.status, err);
    await upd({ status: "failed", error: `resend ${r.status}: ${err}` });
    return json({ error: "send failed" }, 502);
  }
  const out = await r.json().catch(() => ({}));
  await upd({ status: "sent", error: null, provider_id: out?.id ?? null, sent_at: new Date().toISOString() });
  return json({ ok: true });
});
