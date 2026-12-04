// Crée un paiement Afrisend pour l'utilisateur connecté et renvoie payment_url.
// Secrets requis : AFFRISEND_PUBLIC_KEY ; optionnel : AFFRISEND_MODE ("sandbox" par défaut, "live" en production).
import { createClient } from 'npm:@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, 'Content-Type': 'application/json' } });

const MAX_DEPOSIT = 5000; // USD, garde-fou
let cached: { token: string; exp: number } | null = null;

function base() {
  return Deno.env.get('AFFRISEND_MODE') === 'live'
    ? 'https://affrisend.com/api/merchant'
    : 'https://affrisend.com/api/merchant/sandbox';
}

async function token(): Promise<string> {
  if (cached && cached.exp > Date.now()) return cached.token;
  if (!Deno.env.get('AFFRISEND_PUBLIC_KEY')) throw new Error('SECRET_MANQUANT: AFFRISEND_PUBLIC_KEY');
  const r = await fetch(`${base()}/access-token`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ public_key: Deno.env.get('AFFRISEND_PUBLIC_KEY') }),
  });
  const d = await r.json();
  if (!r.ok || !d.token) throw new Error(`AFFRISEND_TOKEN ${r.status}: ${JSON.stringify(d).slice(0, 200)}`);
  cached = { token: d.token, exp: Date.now() + 25 * 60 * 1000 }; // jeton valable ~30 min
  return d.token;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  try {
    const url = Deno.env.get('SUPABASE_URL')!;
    const userClient = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, {
      global: { headers: { Authorization: req.headers.get('Authorization') ?? '' } },
    });
    const { data: { user } } = await userClient.auth.getUser();
    if (!user) return json({ error: 'Session expirée, reconnectez-vous.' }, 401);

    const amount = Math.round(Number((await req.json()).amount) * 100) / 100;
    if (!(amount >= 1 && amount <= MAX_DEPOSIT)) {
      return json({ error: `Montant invalide (entre 1 et ${MAX_DEPOSIT} USD).` }, 400);
    }

    const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
    const { data: p, error } = await admin.from('payments')
      .insert({ user_id: user.id, amount, currency: 'USD' }).select('id').single();
    if (error) throw error;

    const call = async (t: string) => fetch(`${base()}/make-payment`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${t}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        amount, currency: 'USD', transaction_id: p.id,
        description: 'Dépôt OFFIMO',
        ipn_url: `${url}/functions/v1/affrisend-ipn`,
        customer_email: user.email,
      }),
    });
    let r = await call(await token());
    if (r.status === 401) { cached = null; r = await call(await token()); }
    const d = await r.json();
    if (!r.ok || !d.payment_url) {
      await admin.rpc('fail_payment', { p_id: p.id });
      return json({ error: 'Le service de paiement est indisponible, réessayez.' }, 502);
    }
    await admin.from('payments').update({ tnx: d.tnx, payment_url: d.payment_url }).eq('id', p.id);
    return json({ payment_url: d.payment_url });
  } catch (e) {
    console.error(e);
    const m = e instanceof Error ? e.message : JSON.stringify(e);
    if (m.startsWith('SECRET_MANQUANT')) return json({ error: `Configuration serveur incomplète (${m.split(': ')[1]}).` }, 500);
    if (m.startsWith('AFFRISEND_TOKEN')) return json({ error: 'Afrisend a refusé la clé API (vérifiez AFFRISEND_PUBLIC_KEY et le mode sandbox/live).' }, 502);
    return json({ error: `Erreur serveur : ${m.slice(0, 160)}` }, 500);
  }
});
