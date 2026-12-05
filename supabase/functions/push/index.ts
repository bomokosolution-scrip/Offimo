// Edge Function `push` : envoi de notifications (admin -> un joueur ou tous). Secret requis : FIREBASE_SERVICE_ACCOUNT
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info", "Access-Control-Allow-Methods": "POST, OPTIONS" };
const json = (o: unknown, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { ...cors, "content-type": "application/json" } });
const b64u = (b: ArrayBuffer | string) => btoa(typeof b === "string" ? b : String.fromCharCode(...new Uint8Array(b))).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

async function accessToken(sa: any): Promise<string> {
  if (!sa?.private_key || !sa?.client_email || !sa?.project_id)
    throw new Error("Le secret FIREBASE_SERVICE_ACCOUNT est incorrect : collez le fichier JSON de la clé privée du compte de service (il doit contenir private_key et client_email), pas google-services.json.");
  const now = Math.floor(Date.now() / 1000);
  const head = b64u(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = b64u(JSON.stringify({ iss: sa.client_email, scope: "https://www.googleapis.com/auth/firebase.messaging", aud: "https://oauth2.googleapis.com/token", iat: now, exp: now + 3600 }));
  const pem = String(sa.private_key).replace(/\\n/g, "\n").replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const key = await crypto.subtle.importKey("pkcs8", Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)), { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]);
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(`${head}.${claim}`));
  const r = await fetch("https://oauth2.googleapis.com/token", { method: "POST", headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: `${head}.${claim}.${b64u(sig)}` }) });
  const j = await r.json();
  if (!j.access_token) throw new Error("Jeton Google refusé : " + JSON.stringify(j));
  return j.access_token;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const url = Deno.env.get("SUPABASE_URL")!;
    const user = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } });
    const { data: me } = await user.rpc("admin_me");
    if (!me?.role || !["super", "support"].includes(me.role)) return json({ error: "Accès refusé." }, 403);
    const { title, body, username, all } = await req.json();
    if (!title?.trim() || !body?.trim()) return json({ error: "Titre et message requis." }, 400);
    const db = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

    let ids: string[] = [];
    if (all) {
      const { data } = await db.from("profiles").select("id");
      ids = (data ?? []).map((x: any) => x.id);
    } else {
      const { data } = await db.from("profiles").select("id").ilike("username", String(username ?? "").trim()).limit(1);
      if (!data?.length) return json({ error: "Joueur introuvable." }, 404);
      ids = [data[0].id];
    }
    // 1) cloche dans l'application
    const text = `${title.trim()} — ${body.trim()}`;
    for (let i = 0; i < ids.length; i += 500)
      await db.from("notifications").insert(ids.slice(i, i + 500).map((u) => ({ user_id: u, body: text })));
    // 2) push Firebase
    const tokens: string[] = [];
    for (let i = 0; i < ids.length; i += 200) {
      const { data } = await db.from("push_tokens").select("token").in("user_id", ids.slice(i, i + 200));
      (data ?? []).forEach((t: any) => tokens.push(t.token));
    }
    let sent = 0, failed = 0;
    const saRaw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
    if (tokens.length && saRaw) {
      const sa = JSON.parse(saRaw), at = await accessToken(sa);
      for (let i = 0; i < tokens.length; i += 25) {
        await Promise.all(tokens.slice(i, i + 25).map(async (t) => {
          const r = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
            method: "POST", headers: { Authorization: `Bearer ${at}`, "content-type": "application/json" },
            body: JSON.stringify({ message: { token: t, notification: { title: title.trim(), body: body.trim() }, android: { priority: "HIGH", notification: { channel_id: "offimo_default" } } } }) });
          if (r.ok) sent++; else { failed++; const e = await r.text(); if (e.includes("UNREGISTERED") || e.includes("INVALID_ARGUMENT")) await db.from("push_tokens").delete().eq("token", t); }
        }));
      }
    }
    await db.from("admin_log").insert({ admin_name: me.username, action: "push", detail: { all: !!all, username: username ?? null, title, destinataires: ids.length, push_envoyes: sent } });
    return json({ ok: true, destinataires: ids.length, push_envoyes: sent, push_echecs: failed, sans_jeton: ids.length > 0 && !tokens.length, secret_absent: !saRaw });
  } catch (e) { return json({ error: String((e as Error).message ?? e) }, 500); }
});
