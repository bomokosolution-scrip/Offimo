// Connexion par e-mail OU nom d'utilisateur, sans jamais révéler l'e-mail associé à un nom.
import { createClient } from 'npm:@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, 'Content-Type': 'application/json' } });
const BAD = 'Identifiant ou mot de passe incorrect.';

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  try {
    const { identifier, password } = await req.json();
    const id = String(identifier ?? '').trim();
    if (!id || !password) return json({ error: BAD }, 400);
    const url = Deno.env.get('SUPABASE_URL')!;
    let email = id;
    if (!id.includes('@')) {
      const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
      const { data } = await admin.from('profiles').select('email').ilike('username', id).maybeSingle();
      if (!data) return json({ error: BAD }, 400);
      email = data.email;
    }
    const anon = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!);
    const { data, error } = await anon.auth.signInWithPassword({ email, password });
    if (error || !data.session) {
      const msg = error?.message?.toLowerCase().includes('confirm')
        ? 'Confirmez d’abord votre adresse e-mail (lien reçu par e-mail).' : BAD;
      return json({ error: msg }, 400);
    }
    return json({ access_token: data.session.access_token, refresh_token: data.session.refresh_token });
  } catch {
    return json({ error: 'Erreur inattendue, réessayez.' }, 500);
  }
});
