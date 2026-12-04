// Arbitre de parties OFFIMO (Dames 10×10 et Ludo) : toutes les règles, le minuteur de 30 s,
// les forfaits et les gains sont décidés ICI, jamais dans l'application.
import { createClient } from 'npm:@supabase/supabase-js@2';

// ═══════════════ MOTEUR (pur, sans dépendance) ═══════════════
// @engine-start
type Mv = { from: number[]; path: number[][]; caps: number[][] };
const N = 10;
const isMan = (p: number) => p === 1 || p === 2;
const sideOf = (p: number) => (p === 0 ? -1 : p % 2 === 1 ? 0 : 1);
const DIRS = [[-1, -1], [-1, 1], [1, -1], [1, 1]];
const inb = (r: number, c: number) => r >= 0 && c >= 0 && r < N && c < N;
const key = (r: number, c: number) => r * N + c;

function newBoard(): number[][] {
  const b = Array.from({ length: N }, () => Array(N).fill(0));
  for (let r = 0; r < N; r++) for (let c = 0; c < N; c++) {
    if ((r + c) % 2 === 1) { if (r < 4) b[r][c] = 2; else if (r > 5) b[r][c] = 1; }
  }
  return b;
}

function captureSeqs(b: number[][], r0: number, c0: number, side: number): Mv[] {
  const piece = b[r0][c0];
  const king = !isMan(piece);
  const out: Mv[] = [];
  const bb = b.map((x) => x.slice());
  bb[r0][c0] = 0;
  const taken = new Set<number>();
  const dfs = (r: number, c: number, path: number[][], caps: number[][]) => {
    let any = false;
    for (const [dr, dc] of DIRS) {
      let rr = r + dr, cc = c + dc;
      if (king) while (inb(rr, cc) && bb[rr][cc] === 0) { rr += dr; cc += dc; }
      if (!inb(rr, cc) || bb[rr][cc] === 0 || taken.has(key(rr, cc))) continue;
      if (sideOf(bb[rr][cc]) === side) continue;
      let lr = rr + dr, lc = cc + dc;
      if (!inb(lr, lc) || bb[lr][lc] !== 0) continue;
      const lands: number[][] = [];
      while (inb(lr, lc) && bb[lr][lc] === 0) { lands.push([lr, lc]); if (!king) break; lr += dr; lc += dc; }
      taken.add(key(rr, cc));
      for (const [a, d] of lands) { any = true; dfs(a, d, [...path, [a, d]], [...caps, [rr, cc]]); }
      taken.delete(key(rr, cc));
    }
    if (!any && caps.length) out.push({ from: [r0, c0], path, caps });
  };
  dfs(r0, c0, [], []);
  return out;
}

function legalMoves(b: number[][], side: number): Mv[] {
  let caps: Mv[] = [];
  for (let r = 0; r < N; r++) for (let c = 0; c < N; c++) {
    if (b[r][c] !== 0 && sideOf(b[r][c]) === side) caps = caps.concat(captureSeqs(b, r, c, side));
  }
  if (caps.length) {
    const mx = Math.max(...caps.map((m) => m.caps.length)); // prise maximale obligatoire
    return caps.filter((m) => m.caps.length === mx);
  }
  const moves: Mv[] = [];
  for (let r = 0; r < N; r++) for (let c = 0; c < N; c++) {
    const p = b[r][c];
    if (p === 0 || sideOf(p) !== side) continue;
    for (const [dr, dc] of DIRS) {
      if (isMan(p) && dr !== (side === 0 ? -1 : 1)) continue;
      let rr = r + dr, cc = c + dc;
      while (inb(rr, cc) && b[rr][cc] === 0) {
        moves.push({ from: [r, c], path: [[rr, cc]], caps: [] });
        if (isMan(p)) break;
        rr += dr; cc += dc;
      }
    }
  }
  return moves;
}

function applyMove(b: number[][], m: Mv, side: number) {
  const [r, c] = m.from;
  let p = b[r][c];
  b[r][c] = 0;
  for (const [cr, cc] of m.caps) b[cr][cc] = 0;
  const [er, ec] = m.path[m.path.length - 1];
  if (isMan(p) && ((side === 0 && er === 0) || (side === 1 && er === N - 1))) p = side === 0 ? 3 : 4;
  b[er][ec] = p;
}

const countSide = (b: number[][], side: number) => b.flat().filter((p) => p !== 0 && sideOf(p) === side).length;

function addFive(b: number[][], side: number) {
  const row = side === 0 ? N - 1 : 0;
  let n = 0;
  for (let c = 0; c < N && n < 5; c++) if ((row + c) % 2 === 1 && b[row][c] === 0) { b[row][c] = side === 0 ? 1 : 2; n++; }
}

// État Dames : { board, turn, legal, phase:'play'|'recours', votes, phaseEnds, recoursDone, autoAddAt, autoAdded, notice, quiet, last }
function damesInit(now: number) {
  const s: any = { board: newBoard(), turn: 0, phase: 'play', recoursDone: false, autoAdded: false, quiet: 0, last: null };
  s.legal = legalMoves(s.board, 0);
  return s;
}

// Retourne l'index (0|1) du vainqueur ou null
function damesWinner(s: any): number | null {
  if (countSide(s.board, 0) === 0) return 1;
  if (countSide(s.board, 1) === 0) return 0;
  if (s.legal.length === 0) return 1 - s.turn; // bloqué = perd
  if (s.quiet >= 60) { // 60 coups sans prise ni pion poussé : départage au nombre de pièces
    const a = countSide(s.board, 0), z = countSide(s.board, 1);
    return a === z ? 0 : a > z ? 0 : 1;
  }
  return null;
}

function damesPlay(s: any, idx: number, now: number): string | null {
  if (s.phase !== 'play') return 'Pause en cours.';
  const m: Mv | undefined = s.legal[idx];
  if (!m) return 'Coup illégal.';
  const side = s.turn;
  const wasMan = isMan(s.board[m.from[0]][m.from[1]]);
  applyMove(s.board, m, side);
  s.quiet = m.caps.length || wasMan ? 0 : s.quiet + 1;
  s.last = { from: m.from, to: m.path[m.path.length - 1], caps: m.caps.length };
  s.turn = 1 - side;
  s.legal = legalMoves(s.board, s.turn);
  if (!s.autoAdded && s.autoAddAt && now >= s.autoAddAt) autoAdd(s);
  // recours : l'un des joueurs a 3 pions ou moins
  if (!s.recoursDone && damesWinner(s) === null && (countSide(s.board, 0) <= 3 || countSide(s.board, 1) <= 3)) {
    s.phase = 'recours'; s.votes = {}; s.phaseEnds = now + 9000; s.recoursDone = true;
  }
  return null;
}
function autoAdd(s: any) {
  addFive(s.board, 0); addFive(s.board, 1); s.autoAdded = true; s.autoAddAt = null;
  s.legal = legalMoves(s.board, s.turn);
}
function damesVote(s: any, who: number, yes: boolean, now: number) {
  if (s.phase !== 'recours') return;
  s.votes[who] = yes;
  if (s.votes[0] !== undefined && s.votes[1] !== undefined) resolveRecours(s, now);
}
function resolveRecours(s: any, now: number) {
  if (s.phase !== 'recours') return;
  if (s.votes[0] === true && s.votes[1] === true) { addFive(s.board, 0); addFive(s.board, 1); s.autoAdded = true; s.notice = null; }
  else { s.notice = { until: now + 6000, text: 'Si l’un de vous ne gagne pas au bout de 10 minutes, il y aura ajout automatique de 5 pions.' }; s.autoAddAt = now + 600000; }
  s.phase = 'play';
  s.legal = legalMoves(s.board, s.turn);
}

// ───────── Ludo ─────────
// pos : -1 base, 0..50 piste commune (case absolue = (siège*13 + pos) % 52), 51..55 couloir, 56 arrivé.
const SAFE = (abs: number) => abs % 13 === 0 || abs % 13 === 8;
function ludoInit(n: number) {
  const seats = n === 2 ? [0, 2] : n === 3 ? [0, 1, 2] : [0, 1, 2, 3];
  return { seats, pos: seats.map(() => [-1, -1, -1, -1]), turn: 0, phase: 'roll', die: 0, sixes: 0, legal: [] as number[], last: null as any };
}
function ludoLegal(s: any, die: number): number[] {
  const out: number[] = [];
  s.pos[s.turn].forEach((p: number, i: number) => {
    if (p === -1) { if (die === 6) out.push(i); }
    else if (p + die <= 56) out.push(i);
  });
  return out;
}
function ludoRoll(s: any, die: number) {
  s.die = die;
  if (die === 6) s.sixes++; else s.sixes = 0;
  if (s.sixes >= 3) { s.sixes = 0; s.legal = []; s.last = { skip: true, die }; nextTurn(s, false); return; }
  s.legal = ludoLegal(s, die);
  if (!s.legal.length) { s.last = { skip: true, die }; nextTurn(s, false); return; }
  s.phase = 'pick';
}
function nextTurn(s: any, again: boolean) {
  if (!again) { s.turn = (s.turn + 1) % s.seats.length; s.sixes = 0; }
  s.phase = 'roll'; s.legal = [];
}
function ludoPick(s: any, pawn: number): string | null {
  if (s.phase !== 'pick' || !s.legal.includes(pawn)) return 'Coup illégal.';
  const me = s.turn, seat = s.seats[me];
  const cur = s.pos[me][pawn];
  const np = cur === -1 ? 0 : cur + s.die;
  s.pos[me][pawn] = np;
  let captured = 0;
  if (np <= 50) {
    const abs = (seat * 13 + np) % 52;
    if (!SAFE(abs)) {
      s.pos.forEach((arr: number[], pi: number) => {
        if (pi === me) return;
        arr.forEach((q: number, qi: number) => {
          if (q >= 0 && q <= 50 && (s.seats[pi] * 13 + q) % 52 === abs) { arr[qi] = -1; captured++; }
        });
      });
    }
  }
  s.last = { pawn, die: s.die, captured };
  nextTurn(s, s.die === 6 || captured > 0 ? s.die === 6 : false);
  return null;
}
const ludoWon = (s: any, i: number) => s.pos[i].every((p: number) => p === 56);
function ludoAuto(s: any, die: number) {
  if (s.phase === 'roll') ludoRoll(s, die);
  if (s.phase === 'pick') {
    const best = [...s.legal].sort((a: number, b: number) => s.pos[s.turn][b] - s.pos[s.turn][a])[0];
    ludoPick(s, best);
  }
}
function ludoRanking(s: any): number[] {
  const score = (i: number) => s.pos[i].filter((p: number) => p === 56).length * 1000 + s.pos[i].reduce((a: number, p: number) => a + Math.max(p, 0), 0);
  return s.pos.map((_: unknown, i: number) => i).sort((a: number, b: number) => score(b) - score(a));
}
// @engine-end

// ═══════════════ SERVEUR ═══════════════
const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, 'Content-Type': 'application/json' } });
const die6 = () => (crypto.getRandomValues(new Uint32Array(1))[0] % 6) + 1;
const TURN_MS = 30000, GRACE_MS = 5 * 60000;

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  try {
    const url = Deno.env.get('SUPABASE_URL')!;
    const authed = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, { global: { headers: { Authorization: req.headers.get('Authorization') ?? '' } } });
    const { data: u } = await authed.auth.getUser();
    const uid = u.user?.id;
    if (!uid) return json({ error: 'Connexion requise.' }, 401);
    const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
    const body = await req.json();
    const id = String(body.id ?? '');
    const { data: g } = await admin.from('games').select('*').eq('id', id).single();
    if (!g || !g.players.includes(uid)) return json({ error: 'Partie introuvable.' }, 404);
    const me = g.players.indexOf(uid);
    const now = Date.now();
    const action = String(body.action ?? 'tick');

    const save = async (patch: Record<string, unknown>) => {
      await admin.from('games').update(patch).eq('id', id);
    };
    const finish = async (ranking: number[]) => {
      await admin.rpc('finish_game', { p_game: id, p_ranking: ranking.map((i) => g.players[i]) });
    };

    if (g.status === 'finished' || g.status === 'cancelled' || g.status === 'pending' || g.status === 'invited') return json({ ok: true, status: g.status });

    // ── Salle d'attente : arrivée des joueurs, forfaits, annulation ──
    if (g.status === 'waiting') {
      const due = new Date(g.scheduled_at).getTime();
      let joined: string[] = g.joined;
      if (action === 'join' && now >= due - 60000 && !joined.includes(uid)) joined = [...joined, uid];
      const late = now > due + GRACE_MS;
      const all = joined.length === g.players.length;
      if (g.mode === 'duel' && late && !all) { await admin.rpc('cancel_game', { p_game: id }); return json({ ok: true, status: 'cancelled' }); }
      if (g.kind === 'dames' && g.mode === 'tournament' && late && !all) {
        // forfait : celui qui est là gagne ; personne => le premier de la liste
        const w = joined.length ? g.players.indexOf(joined[0]) : 0;
        await finish([w, 1 - w]);
        return json({ ok: true, status: 'finished' });
      }
      if (all || (g.kind === 'ludo' && g.mode === 'tournament' && late)) {
        const state = g.kind === 'dames' ? damesInit(now) : ludoInit(g.players.length);
        await save({ joined, status: 'playing', state, turn_deadline: new Date(now + TURN_MS).toISOString() });
        return json({ ok: true, status: 'playing' });
      }
      if (joined.length !== g.joined.length) await save({ joined });
      return json({ ok: true, status: 'waiting' });
    }

    // ── Partie en cours ──
    const s = g.state;
    let deadline = new Date(g.turn_deadline).getTime();
    let touched = false;
    const turnIdx = s.turn as number;
    const over = async (): Promise<boolean> => {
      if (g.kind === 'dames') {
        const w = damesWinner(s);
        if (w !== null) { await save({ state: s }); await finish([w, 1 - w]); return true; }
      } else {
        for (let i = 0; i < s.pos.length; i++) if (ludoWon(s, i)) {
          await save({ state: s });
          await finish(ludoRanking(s)); return true;
        }
      }
      return false;
    };

    // Fin de pause « recours » (9 s) ou ajout automatique à 10 min
    if (g.kind === 'dames') {
      if (s.phase === 'recours' && now >= s.phaseEnds) { resolveRecours(s, now); deadline = now + TURN_MS; touched = true; }
      if (s.phase === 'play' && !s.autoAdded && s.autoAddAt && now >= s.autoAddAt) { autoAdd(s); touched = true; }
    }

    if (action === 'move' && g.kind === 'dames') {
      if (turnIdx !== me) return json({ error: 'Ce n’est pas votre tour.' }, 400);
      const e = damesPlay(s, Number(body.move), now);
      if (e) return json({ error: e }, 400);
      deadline = now + (s.phase === 'recours' ? 9000 + TURN_MS : TURN_MS); touched = true;
    } else if (action === 'vote' && g.kind === 'dames') {
      damesVote(s, me, !!body.yes, now);
      if (s.phase === 'play') deadline = now + TURN_MS;
      touched = true;
    } else if (action === 'roll' && g.kind === 'ludo') {
      if (turnIdx !== me || s.phase !== 'roll') return json({ error: 'Ce n’est pas votre tour.' }, 400);
      ludoRoll(s, die6()); deadline = now + TURN_MS; touched = true;
    } else if (action === 'pick' && g.kind === 'ludo') {
      if (turnIdx !== me) return json({ error: 'Ce n’est pas votre tour.' }, 400);
      const e = ludoPick(s, Number(body.pawn));
      if (e) return json({ error: e }, 400);
      deadline = now + TURN_MS; touched = true;
    } else if (action === 'resign' && g.kind === 'dames') {
      await finish([1 - me, me]); return json({ ok: true, status: 'finished' });
    } else if (now > deadline && (g.kind === 'ludo' || s.phase === 'play')) {
      // Minuteur écoulé : Dames => forfait ; Ludo => le système joue à votre place
      if (g.kind === 'dames') { await finish([1 - turnIdx, turnIdx]); return json({ ok: true, status: 'finished', forfeit: true }); }
      let guard = 0;
      while (now > deadline && guard++ < 4) { ludoAuto(s, die6()); deadline += TURN_MS; if (s.pos.some((_: unknown, i: number) => ludoWon(s, i))) break; }
      deadline = Math.max(deadline, now + 5000); touched = true;
    }

    if (touched) {
      if (await over()) return json({ ok: true, status: 'finished' });
      await save({ state: s, turn_deadline: new Date(deadline).toISOString() });
    }
    return json({ ok: true, status: 'playing' });
  } catch (e) {
    console.error(e);
    return json({ error: 'Erreur serveur : ' + (e instanceof Error ? e.message : String(e)) }, 500);
  }
});
