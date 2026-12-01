// Webhook Afrisend : vérifie la signature HMAC puis crédite le dépôt une seule fois.
// Secret requis : AFFRISEND_SECRET_KEY (clé secrète Afrisend, jamais dans l'application).
import { createClient } from 'npm:@supabase/supabase-js@2';

const enc = new TextEncoder();
const hex = (b: ArrayBuffer) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('');
function safeEqual(a: string, b: string) {
  if (a.length !== b.length) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

Deno.serve(async (req) => {
  if (req.method !== 'POST') return new Response('Method not allowed', { status: 405 });
  const raw = await req.text(); // corps brut : ne jamais re-sérialiser
  const m = /t=(\d+),v1=([a-f0-9]{64})/.exec(req.headers.get('X-AffriSend-Signature') ?? '');
  if (!m) return new Response('Missing signature', { status: 400 });
  if (Math.abs(Date.now() / 1000 - Number(m[1])) > 300) return new Response('Expired', { status: 400 });

  const key = await crypto.subtle.importKey(
    'raw', enc.encode(Deno.env.get('AFFRISEND_SECRET_KEY') ?? ''),
    { name: 'HMAC', hash: 'SHA-256' }, false, ['sign'],
  );
  const expected = hex(await crypto.subtle.sign('HMAC', key, enc.encode(`${m[1]}.${raw}`)));
  if (!safeEqual(expected, m[2])) return new Response('Invalid signature', { status: 403 });

  let evt: { event?: string; data?: { transaction_id?: string; tnx?: string; amount?: number; status?: string } };
  try { evt = JSON.parse(raw); } catch { return new Response('Bad JSON', { status: 400 }); }
  const d = evt.data ?? {};
  if (!d.transaction_id || !UUID.test(d.transaction_id)) return new Response('OK', { status: 200 }); // pas un dépôt OFFIMO

  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  if (evt.event === 'payment.success' && d.status === 'success') {
    const { data, error } = await admin.rpc('credit_deposit', {
      p_id: d.transaction_id, p_tnx: d.tnx ?? '', p_amount: d.amount,
    });
    if (error) { console.error(error); return new Response('Retry', { status: 500 }); } // Afrisend réessaiera
    if (data === false) console.warn('Dépôt ignoré (déjà crédité, inconnu ou montant différent)', d.transaction_id);
  } else if (evt.event === 'payment.failed') {
    await admin.rpc('fail_payment', { p_id: d.transaction_id });
  }
  return new Response('OK', { status: 200 });
});
