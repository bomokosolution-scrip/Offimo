// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import 'core.dart';
import 'fx.dart';

String _fc(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ');
String _matches(int slots, bool dames) {
  final k = dames ? 2 : 4;
  var n = slots, r = 0;
  while (n > 1) {
    n ~/= k;
    r++;
  }
  return r == 1 ? '1 match' : '$r matchs à gagner';
}

String _when(DateTime d) {
  final l = d.toLocal();
  String p(int x) => x.toString().padLeft(2, '0');
  return '${p(l.day)}/${p(l.month)} ${p(l.hour)}:${p(l.minute)}';
}

Future<String?> _rpc(String fn, [Map<String, dynamic>? params]) async {
  try {
    await Backend.c.rpc(fn, params: params);
    return null;
  } catch (e) {
    return friendly(e);
  }
}

Widget _needLive() => const Padding(
      padding: EdgeInsets.all(20),
      child: Banner2('Cette fonction nécessite la connexion à votre compte (indisponible en mode démonstration).'),
    );

// ───────────────────────── Tournois ─────────────────────────

class TournamentsScreen extends StatefulWidget {
  const TournamentsScreen({super.key, this.embedded = false});
  final bool embedded;
  @override
  State<TournamentsScreen> createState() => _TournamentsState();
}

class _TournamentsState extends State<TournamentsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!Backend.enabled) {
      setState(() => _loading = false);
      return;
    }
    try {
      final r = await Backend.c.rpc('list_tournaments') as List;
      if (mounted) {
        setState(() {
          _items = [for (final x in r) Map<String, dynamic>.from(x as Map)];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showMsg(context, friendly(e), error: true);
      }
    }
  }

  Future<void> _join(Map<String, dynamic> t) async {
    final free = t['free'] == true;
    final fee = (t['fee_usd'] as num).toDouble();
    final credits = free ? 0 : appState.credits;
    final choice = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t['name'] as String),
        content: Text(free
            ? 'Inscription gratuite (réservée aux joueurs ayant déposé au moins 2 \$).'
            : 'L’inscription coûte ${_fc(t['fee_fc'] as int)} FC (≈ ${usd(fee)}), prélevés sur votre solde de jeu.${credits > 0 ? '\nVous avez $credits tournoi(s) sans miser grâce à vos invitations.' : ''}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annuler')),
          if (credits > 0) TextButton(onPressed: () => Navigator.pop(c, 'credit'), child: const Text('Sans miser')),
          FilledButton(onPressed: () => Navigator.pop(c, 'pay'), child: Text(free ? 'Confirmer' : 'Payer')),
        ],
      ),
    );
    if (choice == null) return;
    setState(() => _busyId = t['id'] as String);
    final err = await _rpc('join_tournament', {'p_id': t['id'], 'p_credit': choice == 'credit'});
    if (!mounted) return;
    setState(() => _busyId = null);
    if (err != null) {
      showMsg(context, err, error: true);
    } else {
      showMsg(context, 'Tu t’es inscrit ! Vous serez prévenu(e) dès que le tournoi démarre.');
      appState.refresh();
    }
    _load();
  }

  Future<void> _launch(Map<String, dynamic> t) async {
    try {
      final r = await Backend.c.rpc('admin_launch_free', params: {'p_id': t['id']});
      if (mounted) showMsg(context, '$r');
    } catch (e) {
      if (mounted) showMsg(context, friendly(e), error: true);
    }
    _load();
  }

  Widget _card(Map<String, dynamic> t) {
    final free = t['free'] == true;
    final status = t['status'] as String;
    final joined = t['joined'] == true;
    final prizes = [for (final p in (t['payouts_fc'] as List)) p as int];
    final ord = ['1er', '2e', '3e', '4e'];
    final entered = t['entered'] as int, slots = t['slots'] as int;
    final dames = t['kind'] == 'dames';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(dames ? Icons.grid_on_rounded : Icons.casino_rounded, color: dames ? kNavy : const Color(0xFFC0392B)),
            const SizedBox(width: 8),
            Expanded(child: Text(t['name'] as String, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                  color: free ? const Color(0xFFDCFCE7) : kGold.withValues(alpha: .2), borderRadius: BorderRadius.circular(20)),
              child: Text(free ? 'GRATUIT' : '${_fc(t['fee_fc'] as int)} FC',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: free ? const Color(0xFF059669) : kNavy)),
            ),
          ]),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: entered / slots, minHeight: 6, backgroundColor: kLine, color: kGold),
          ),
          const SizedBox(height: 6),
          Text(free ? '$entered inscrits · lancé par OFFIMO selon le nombre d’inscrits (surplus gardé en tête de liste)' : '$entered / $slots inscrits · ${_matches(slots, dames)}',
              style: TextStyle(fontSize: 12.5, color: Colors.blueGrey.shade600)),
          const SizedBox(height: 4),
          Text('Prix : ${[for (var i = 0; i < prizes.length; i++) '${ord[i]} ${_fc(prizes[i])} FC'].join(' · ')}',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          if (t['starts_at'] != null)
            Text('Premier match : ${_when(DateTime.parse(t['starts_at'] as String))}', style: const TextStyle(fontSize: 12.5)),
          const SizedBox(height: 10),
          Row(children: [
            if (status == 'open')
              Expanded(
                child: PButton(joined ? 'Inscrit ✓' : 'S’inscrire', joined ? null : () => _join(t),
                    loading: _busyId == t['id']),
              ),
            if (status == 'open' && free && appState.isAdmin) ...[
              const SizedBox(width: 10),
              Expanded(child: PButton('Lancer', () => _launch(t), outlined: true)),
            ],
            if (status != 'open' || joined) ...[
              if (status == 'open') const SizedBox(width: 10),
              Expanded(
                child: PButton('Voir le tableau', () => go(context, BracketScreen(id: t['id'] as String, title: t['name'] as String)),
                    outlined: true),
              ),
            ],
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: widget.embedded ? null : AppBar(title: const Text('Tournois')),
        body: !Backend.enabled
            ? _needLive()
            : _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: Page2(children: [
                      const Banner2(
                          'Chaque tournoi a son tableau, ses horaires et ses prix. Vous jouez chaque match à l’heure indiquée : 30 secondes par coup, forfait après 5 minutes d’absence.'),
                      const SizedBox(height: 12),
                      for (final t in _items) _card(t),
                      if (_items.isEmpty) const Center(child: Text('Aucun tournoi pour le moment.')),
                    ]),
                  ),
      );
}

class BracketScreen extends StatefulWidget {
  const BracketScreen({super.key, required this.id, required this.title});
  final String id, title;
  @override
  State<BracketScreen> createState() => _BracketState();
}

class _BracketState extends State<BracketScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Backend.c.rpc('tournament_bracket', params: {'p_id': widget.id}) as List;
      if (mounted) {
        setState(() {
          _rows = [for (final x in r) Map<String, dynamic>.from(x as Map)];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showMsg(context, friendly(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rounds = <int, List<Map<String, dynamic>>>{};
    for (final r in _rows) {
      rounds.putIfAbsent(r['round'] as int, () => []).add(r);
    }
    final keys = rounds.keys.toList()..sort();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: Page2(children: [
                if (_rows.isEmpty) const Banner2('Le tableau sera publié dès que le tournoi sera complet.'),
                for (final k in keys) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 6),
                    child: Text(k == keys.last && keys.length > 1 ? 'Tour $k · Finale' : 'Tour $k',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  ),
                  for (final m in rounds[k]!)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        padding: const EdgeInsets.all(12),
                        color: m['mine'] == true ? kGold.withValues(alpha: .12) : null,
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(((m['players'] as List).isEmpty ? ['À déterminer'] : (m['players'] as List).cast<String>()).join('  vs  '),
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                              Text(
                                  m['status'] == 'finished'
                                      ? 'Vainqueur : ${m['winner']}'
                                      : '${_when(DateTime.parse(m['scheduled_at'] as String))} · ${m['status'] == 'playing' ? 'en cours' : m['status'] == 'pending' ? 'en attente du tour précédent' : 'à venir'}',
                                  style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600)),
                            ]),
                          ),
                          if (m['mine'] == true && (m['status'] == 'waiting' || m['status'] == 'playing'))
                            FilledButton(
                              onPressed: () => go(context, OnlineGameScreen(id: m['game_id'] as String)),
                              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF059669)),
                              child: const Text('Jouer'),
                            ),
                        ]),
                      ),
                    ),
                ],
              ]),
            ),
    );
  }
}

// ───────────────────────── Amis, défis et paris ─────────────────────────

class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: const Text('Jouer avec un ami')), body: const FriendsTab());
}

class FriendsTab extends StatefulWidget {
  const FriendsTab({super.key});
  @override
  State<FriendsTab> createState() => _FriendsState();
}

class _FriendsState extends State<FriendsTab> {
  final _name = TextEditingController();
  List<Map<String, dynamic>> _friends = [], _games = [];
  Timer? _t;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 8), (_) => _load());
  }

  @override
  void dispose() {
    _t?.cancel();
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!Backend.enabled) return;
    try {
      final f = await Backend.c.rpc('list_friends') as List;
      final g = await Backend.c.rpc('my_games') as List;
      if (mounted) {
        setState(() {
          _friends = [for (final x in f) Map<String, dynamic>.from(x as Map)];
          _games = [for (final x in g) Map<String, dynamic>.from(x as Map)];
        });
      }
    } catch (_) {}
  }

  Future<void> _add() async {
    final n = _name.text.trim();
    if (n.isEmpty) return;
    setState(() => _busy = true);
    final err = await _rpc('add_friend', {'p_username': n});
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      showMsg(context, err, error: true);
    } else {
      _name.clear();
      showMsg(context, 'Demande envoyée à $n.');
      _load();
    }
  }

  Future<void> _answer(String u, bool yes) async {
    final err = await _rpc('respond_friend', {'p_username': u, 'p_accept': yes});
    if (!mounted) return;
    if (err != null) showMsg(context, err, error: true);
    _load();
  }

  Future<void> _answerDuel(Map<String, dynamic> g, bool yes) async {
    final err = await _rpc('respond_duel', {'p_id': g['id'], 'p_accept': yes});
    if (!mounted) return;
    if (err != null) {
      showMsg(context, err, error: true);
    } else if (yes) {
      go(context, OnlineGameScreen(id: g['id'] as String));
    }
    _load();
  }

  Future<void> _challenge(String friend) async {
    String kind = 'dames';
    final stake = TextEditingController(text: '1');
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(c).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Défier $friend', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'dames', label: Text('Dames 10×10'), icon: Icon(Icons.grid_on_rounded)),
                ButtonSegment(value: 'ludo', label: Text('Ludo'), icon: Icon(Icons.casino_rounded)),
              ],
              selected: {kind},
              onSelectionChanged: (s) => set(() => kind = s.first),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: stake,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Mise de chacun (USD) — 0 pour jouer sans pari', prefixIcon: Icon(Icons.paid_outlined)),
            ),
            const SizedBox(height: 8),
            Text('Le gagnant remporte la mise des deux joueurs, moins la commission OFFIMO (12 %). Les mises sont bloquées quand $friend accepte.',
                style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600)),
            const SizedBox(height: 14),
            PButton('Envoyer le défi', () => Navigator.pop(c, true)),
          ]),
        ),
      ),
    );
    final amount = double.tryParse(stake.text.replaceAll(',', '.')) ?? 0;
    if (ok != true || !mounted) return;
    try {
      final id = await Backend.c.rpc('create_duel', params: {'p_kind': kind, 'p_opp': friend, 'p_stake': amount});
      if (mounted) go(context, OnlineGameScreen(id: id as String));
    } catch (e) {
      if (mounted) showMsg(context, friendly(e), error: true);
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!Backend.enabled) return _needLive();
    final friends = _friends.where((f) => f['relation'] == 'friend').toList();
    final incoming = _friends.where((f) => f['relation'] == 'incoming').toList();
    final outgoing = _friends.where((f) => f['relation'] == 'outgoing').toList();
    final invites = _games.where((g) => g['incoming'] == true).toList();
    final active = _games.where((g) => g['incoming'] != true).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: Page2(children: [
        Panel(
          child: Row(children: [
            const Icon(Icons.groups_rounded, size: 30, color: kGold),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Taille de l’équipe', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                Text('${appState.network.where((x) => x.gen == 1).length} directs · ${appState.network.where((x) => x.gen == 2).length} en génération 2 · ${appState.network.where((x) => x.gen == 3).length} en génération 3', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              ]),
            ),
            Text('${appState.network.length}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 26, color: kGold)),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nom d’utilisateur de votre ami', prefixIcon: Icon(Icons.person_add_alt_1_rounded)))),
          const SizedBox(width: 8),
          SizedBox(width: 90, child: PButton('Ajouter', _add, loading: _busy)),
        ]),
        const SizedBox(height: 14),
        for (final g in invites)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              color: kGold.withValues(alpha: .14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${g['opponent']} vous défie aux ${g['kind'] == 'dames' ? 'dames' : 'ludo'}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(((g['stake'] as num) > 0) ? 'Mise : ${usd((g['stake'] as num).toDouble())} chacun' : 'Sans pari',
                    style: const TextStyle(fontSize: 12.5)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: PButton('Accepter', () => _answerDuel(g, true))),
                  const SizedBox(width: 8),
                  Expanded(child: PButton('Refuser', () => _answerDuel(g, false), outlined: true)),
                ]),
              ]),
            ),
          ),
        for (final g in active)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Row(children: [
                Icon(g['kind'] == 'dames' ? Icons.grid_on_rounded : Icons.casino_rounded, color: kNavy),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(g['mode'] == 'duel' ? 'Duel contre ${g['opponent']}' : 'Match de tournoi',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                        g['status'] == 'invited'
                            ? 'En attente de sa réponse'
                            : g['status'] == 'playing'
                                ? 'En cours'
                                : 'Début : ${_when(DateTime.parse(g['scheduled_at'] as String))}',
                        style: const TextStyle(fontSize: 12.5)),
                  ]),
                ),
                FilledButton(
                  onPressed: () => go(context, OnlineGameScreen(id: g['id'] as String)),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF059669)),
                  child: Text(g['status'] == 'playing' ? 'Reprendre' : 'Ouvrir'),
                ),
              ]),
            ),
          ),
        for (final f in incoming)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Row(children: [
                Expanded(child: Text('${f['username']} veut devenir votre ami', style: const TextStyle(fontWeight: FontWeight.w700))),
                IconButton(onPressed: () => _answer(f['username'] as String, true), icon: const Icon(Icons.check_circle, color: Color(0xFF059669))),
                IconButton(onPressed: () => _answer(f['username'] as String, false), icon: const Icon(Icons.cancel, color: kErr)),
              ]),
            ),
          ),
        const Text('Mes amis', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        if (friends.isEmpty) const Banner2('Ajoutez un ami par son nom d’utilisateur. Dès qu’il accepte, vous le voyez en ligne et pouvez le défier.'),
        for (final f in friends)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Row(children: [
                Stack(children: [
                  CircleAvatar(backgroundColor: kNavy, child: Text((f['username'] as String)[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                          color: f['online'] == true ? const Color(0xFF22C55E) : Colors.grey,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2)),
                    ),
                  ),
                ]),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(f['username'] as String, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(f['online'] == true ? 'En ligne' : 'Hors ligne', style: const TextStyle(fontSize: 12)),
                  ]),
                ),
                FilledButton(
                  onPressed: () => _challenge(f['username'] as String),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF059669)),
                  child: const Text('Défier'),
                ),
              ]),
            ),
          ),
        if (outgoing.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('Demandes envoyées : ${outgoing.map((f) => f['username']).join(', ')}', style: TextStyle(fontSize: 12.5, color: Colors.blueGrey.shade600)),
        ],
      ]),
    );
  }
}

// ───────────────────────── Partie en ligne (arbitrée par le serveur) ─────────────────────────

const _seatColors = [Color(0xFFE53935), Color(0xFF43A047), Color(0xFFFDD835), Color(0xFF1E88E5)];

class OnlineGameScreen extends StatefulWidget {
  const OnlineGameScreen({super.key, required this.id});
  final String id;
  @override
  State<OnlineGameScreen> createState() => _OnlineGameState();
}

class _OnlineGameState extends State<OnlineGameScreen> {
  Map<String, dynamic>? g;
  final _names = <String, String>{};
  List<Map<String, dynamic>> _msgs = [];
  StreamSubscription? _gs, _ms;
  Timer? _tk;
  DateTime _lastCall = DateTime.fromMillisecondsSinceEpoch(0);
  bool _busy = false, _chat = false;
  int? _sr, _sc;
  final _say = TextEditingController();
  String get _me => Backend.c.auth.currentUser?.id ?? '';

  @override
  void initState() {
    super.initState();
    _gs = Backend.c.from('games').stream(primaryKey: ['id']).eq('id', widget.id).listen((rows) {
      if (rows.isNotEmpty && mounted) {
        final n = Map<String, dynamic>.from(rows.first);
        final wasMine = g != null && g!['state'] != null && (g!['state'] as Map)['turn'] == (g!['players'] as List).indexOf(_me);
        final isMine = n['status'] == 'playing' && n['state'] != null && (n['state'] as Map)['turn'] == (n['players'] as List).indexOf(_me);
        _fx(g, n, isMine && !wasMine);
        setState(() => g = n);
      }
    });
    _ms = Backend.c.from('game_messages').stream(primaryKey: ['id']).eq('game_id', widget.id).order('created_at', ascending: true).listen((rows) {
      if (mounted) setState(() => _msgs = [for (final r in rows) Map<String, dynamic>.from(r)]);
    });
    _loadNames();
    _tk = Timer.periodic(const Duration(seconds: 1), (_) => _clock());
    _first();
  }

  void _fx(Map<String, dynamic>? o, Map<String, dynamic> n, bool myTurnNow) {
    if (n['status'] == 'finished' && o?['status'] != 'finished') {
      HapticFeedback.heavyImpact();
      final rk = ((n['ranking'] as List?) ?? []).cast<String>();
      Sfx.play(rk.isNotEmpty && rk.first == _me ? 'win' : 'lose');
      return;
    }
    final os = o?['state'] as Map?, ns = n['state'] as Map?;
    if (os == null || ns == null) return;
    if (n['kind'] == 'dames') {
      final last = ns['last'];
      if (last != null && jsonEncode(os['last']) != jsonEncode(last)) {
        Sfx.play(((last as Map)['caps'] ?? 0) > 0 ? 'capture' : 'move');
      }
    } else if (os['die'] != ns['die']) {
      Sfx.play('dice');
    } else if (jsonEncode(os['pos']) != jsonEncode(ns['pos'])) {
      Sfx.play('move');
    }
    if (myTurnNow) {
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 450), () => Sfx.play('turn'));
    }
  }

  Future<void> _first() async {
    try {
      final r = await Backend.c.from('games').select().eq('id', widget.id).single();
      if (mounted) setState(() => g = Map<String, dynamic>.from(r));
    } catch (_) {}
  }

  Future<void> _loadNames() async {
    try {
      final r = await Backend.c.rpc('game_players', params: {'p_game': widget.id}) as List;
      if (mounted) {
        setState(() {
          for (final x in r) {
            _names[x['id'] as String] = x['username'] as String;
          }
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _gs?.cancel();
    _ms?.cancel();
    _tk?.cancel();
    _say.dispose();
    super.dispose();
  }

  int get _nowMs => DateTime.now().millisecondsSinceEpoch;
  int? _ms2(String? iso) => iso == null ? null : DateTime.parse(iso).millisecondsSinceEpoch;

  void _clock() {
    final x = g;
    if (x == null || !mounted) return;
    final status = x['status'] as String;
    final since = DateTime.now().difference(_lastCall).inSeconds;
    if (status == 'waiting') {
      final due = _ms2(x['scheduled_at'] as String?) ?? 0;
      if (_nowMs >= due - 60000 && since >= 4) _act('join');
    } else if (status == 'playing') {
      final dl = _ms2(x['turn_deadline'] as String?) ?? 0;
      final st = x['state'] as Map?;
      final pe = st?['phaseEnds'] as num?;
      final isLate = _nowMs > dl + 400 || (st?['phase'] == 'recours' && pe != null && _nowMs > pe + 300);
      if (isLate && since >= 3) _act('tick');
    }
    setState(() {});
  }

  Future<void> _act(String action, [Map<String, dynamic> extra = const {}]) async {
    if (_busy && action != 'tick' && action != 'join') return;
    _lastCall = DateTime.now();
    if (action != 'tick' && action != 'join') setState(() => _busy = true);
    try {
      final r = await Backend.c.functions.invoke('game', body: {'id': widget.id, 'action': action, ...extra});
      final d = r.data;
      if (d is Map && d['status'] != null && g != null && d['status'] != g!['status'] && mounted) {
        final fresh = await Backend.c.from('games').select().eq('id', widget.id).single();
        if (mounted) setState(() => g = Map<String, dynamic>.from(fresh));
      }
    } catch (e) {
      if (mounted && action != 'tick' && action != 'join') showMsg(context, friendly(e), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  String _nm(String id) => _names[id] ?? 'Joueur';

  Future<void> _send() async {
    final t = _say.text.trim();
    if (t.isEmpty) return;
    _say.clear();
    final err = await _rpc('send_game_message', {'p_game': widget.id, 'p_body': t});
    if (err != null && mounted) showMsg(context, err, error: true);
  }

  @override
  Widget build(BuildContext context) {
    final x = g;
    final dames = x?['kind'] == 'dames';
    return Scaffold(
      appBar: AppBar(
        title: Text(x == null ? 'Partie' : (dames ? 'Dames 10×10' : 'Ludo')),
        actions: [
          IconButton(
            tooltip: 'Son',
            icon: Icon(Sfx.on ? Icons.volume_up_rounded : Icons.volume_off_rounded),
            onPressed: () => setState(() => Sfx.on = !Sfx.on),
          ),
        ],
      ),
      body: x == null
          ? const Center(child: CircularProgressIndicator())
          : Page2(max: 560, children: [
              _body(x),
              const SizedBox(height: 12),
              if ((x['status'] == 'playing' || x['status'] == 'waiting' || x['status'] == 'finished')) _chatBox(),
            ]),
    );
  }

  Widget _body(Map<String, dynamic> x) {
    final status = x['status'] as String;
    final players = (x['players'] as List).cast<String>();
    final stake = (x['stake'] as num).toDouble();
    if (status == 'invited') {
      return const Banner2('Défi envoyé : en attente de la réponse de votre ami.');
    }
    if (status == 'cancelled') {
      return const Banner2('Cette partie a été annulée. Les mises éventuelles sont remboursées.', error: true);
    }
    if (status == 'pending') {
      return const Banner2('Cette partie commencera dès que les adversaires du tour précédent seront connus.');
    }
    if (status == 'finished') {
      final rk = ((x['ranking'] as List?) ?? []).cast<String>();
      final won = rk.isNotEmpty && rk.first == _me;
      return Stack(clipBehavior: Clip.none, children: [
        Panel(
        child: Column(children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Icon(won ? Icons.emoji_events_rounded : Icons.sentiment_neutral_rounded, size: 72, color: won ? kGold : Colors.blueGrey),
          ),
          const SizedBox(height: 8),
          Text(won ? 'Victoire ! Bravo 🎉' : 'Défaite… courage, la prochaine sera la bonne !',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          if (won && x['mode'] == 'tournament') const Text('Vous passez au tour suivant (voir le tableau du tournoi).', textAlign: TextAlign.center),
          if (x['mode'] == 'duel' && stake > 0)
            Text(won ? 'Gain crédité sur votre solde de jeu.' : 'Mise perdue : ${usd(stake)}.', textAlign: TextAlign.center),
          const SizedBox(height: 10),
          for (var i = 0; i < rk.length; i++) Text('${i + 1}. ${_nm(rk[i])}', style: TextStyle(fontWeight: i == 0 ? FontWeight.w800 : FontWeight.w500)),
          const SizedBox(height: 12),
          PButton('Retour', () => Navigator.pop(context), outlined: true),
        ]),
        ),
        if (won) const Positioned(left: 0, right: 0, top: -10, height: 420, child: IgnorePointer(child: Confetti())),
      ]);
    }
    if (status == 'waiting') {
      final due = DateTime.parse(x['scheduled_at'] as String);
      final left = due.difference(DateTime.now());
      final joined = (x['joined'] as List).cast<String>();
      return Panel(
        child: Column(children: [
          const Icon(Icons.hourglass_top_rounded, size: 44, color: kNavy),
          const SizedBox(height: 8),
          Text(left.isNegative ? 'En attente des joueurs…' : 'Début dans ${left.inHours > 0 ? '${left.inHours} h ' : ''}${left.inMinutes % 60} min ${left.inSeconds % 60} s',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          Text('Début prévu : ${_when(due)}', style: const TextStyle(fontSize: 12.5)),
          const SizedBox(height: 10),
          for (final p in players)
            ListTile(
              dense: true,
              leading: Icon(joined.contains(p) ? Icons.check_circle : Icons.radio_button_unchecked, color: joined.contains(p) ? const Color(0xFF059669) : Colors.grey),
              title: Text(_nm(p) + (p == _me ? ' (vous)' : '')),
            ),
          const SizedBox(height: 6),
          Text('Restez sur cet écran. Si votre adversaire tarde plus de 5 minutes, vous gagnez par forfait.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600)),
        ]),
      );
    }
    // playing
    final st = Map<String, dynamic>.from(x['state'] as Map);
    final me = players.indexOf(_me);
    final turn = st['turn'] as int;
    final myTurn = turn == me;
    final dl = _ms2(x['turn_deadline'] as String?) ?? _nowMs;
    final secs = math.max(0, ((dl - _nowMs) / 1000).ceil());
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: (myTurn ? const Color(0xFF22C55E) : kErr).withValues(alpha: .13),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: myTurn ? const Color(0xFF22C55E) : kErr),
        ),
        child: Row(children: [
          Icon(Icons.circle, size: 14, color: myTurn ? const Color(0xFF22C55E) : kErr),
          const SizedBox(width: 8),
          Expanded(child: Text(myTurn ? 'À vous de jouer' : 'Tour de ${_nm(players[turn])}', style: const TextStyle(fontWeight: FontWeight.w800))),
          Text('$secs s', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: secs <= 8 ? kErr : kNavy)),
        ]),
      ),
      if (stake > 0) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Mise en jeu : ${usd(stake * 2)}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5))),
      const SizedBox(height: 10),
      if (x['kind'] == 'dames') ..._dames(st, me, myTurn, players) else ..._ludo(st, me, myTurn, players),
    ]);
  }

  // ── Dames ──
  List<Widget> _dames(Map<String, dynamic> st, int me, bool myTurn, List<String> players) {
    final board = [for (final r in st['board'] as List) (r as List).cast<int>()];
    final legal = [for (final m in st['legal'] as List) Map<String, dynamic>.from(m as Map)];
    final play = st['phase'] == 'play';
    List<int> pt(dynamic v) => (v as List).cast<int>();
    final targets = <int, int>{}; // case (r*10+c) -> index du coup
    if (_sr != null && myTurn && play) {
      for (var i = 0; i < legal.length; i++) {
        final f = pt(legal[i]['from']);
        if (f[0] == _sr && f[1] == _sc) {
          final path = (legal[i]['path'] as List);
          final e = pt(path.last);
          targets.putIfAbsent(e[0] * 10 + e[1], () => i);
        }
      }
    }
    final movable = <int>{};
    if (myTurn && play) {
      for (final m in legal) {
        final f = pt(m['from']);
        movable.add(f[0] * 10 + f[1]);
      }
    }
    final last = st['last'] as Map?;
    final lastKeys = <int>{};
    if (last != null) {
      final f = pt(last['from']), t = pt(last['to']);
      lastKeys.addAll([f[0] * 10 + f[1], t[0] * 10 + t[1]]);
    }
    void tap(int r, int c) {
      if (!myTurn || !play || _busy) return;
      final k = r * 10 + c;
      if (targets.containsKey(k)) {
        final idx = targets[k]!;
        setState(() {
          _sr = null;
          _sc = null;
        });
        _act('move', {'move': idx});
      } else if (movable.contains(k)) {
        setState(() {
          _sr = r;
          _sc = c;
        });
      } else {
        setState(() {
          _sr = null;
          _sc = null;
        });
      }
    }

    final now = _nowMs;
    final votes = (st['votes'] as Map?) ?? {};
    final notice = st['notice'] as Map?;
    final recours = st['phase'] == 'recours';
    return [
      if (recours)
        Panel(
          color: kGold.withValues(alpha: .15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Êtes-vous d’accord pour le recours / ajout de 5 pions sur la première ligne à chacun ?',
                style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            LinearProgressIndicator(
                value: (((st['phaseEnds'] as num).toInt() - now) / 9000).clamp(0.0, 1.0).toDouble(), minHeight: 6, color: kGold, backgroundColor: kLine),
            const SizedBox(height: 8),
            if (votes['$me'] == null)
              Row(children: [
                Expanded(child: PButton('Oui', () => _act('vote', {'yes': true}))),
                const SizedBox(width: 8),
                Expanded(child: PButton('Non', () => _act('vote', {'yes': false}), outlined: true)),
              ])
            else
              const Text('Réponse envoyée. En attente de l’adversaire…', textAlign: TextAlign.center),
          ]),
        ),
      if (!recours && notice != null && (notice['until'] as num).toInt() > now) Banner2(notice['text'] as String),
      const SizedBox(height: 8),
      Wrap(spacing: 6, alignment: WrapAlignment.center, children: [
        for (var i = 0; i < kBoards.length; i++)
          ChoiceChip(
            label: Text(kBoards[i].name, style: const TextStyle(fontSize: 11.5)),
            selected: appState.boardTheme == i,
            onSelected: (_) => appState.setBoard(i),
          ),
      ]),
      const SizedBox(height: 8),
      AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Column(children: [
            for (var i = 0; i < 10; i++)
              Expanded(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (var j = 0; j < 10; j++)
                    Builder(builder: (_) {
                      final r = me == 1 ? 9 - i : i, c = me == 1 ? 9 - j : j;
                      final dark = (r + c) % 2 == 1;
                      final bt = kBoards[appState.boardTheme % kBoards.length];
                      final p = board[r][c];
                      final k = r * 10 + c;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => tap(r, c),
                          child: Container(
                            decoration: BoxDecoration(
                              color: _sr == r && _sc == c
                                  ? const Color(0xFFE9C46A)
                                  : lastKeys.contains(k)
                                      ? const Color(0xFFB98A4F)
                                      : (dark ? bt.dark : bt.light),
                            ),
                            child: Stack(alignment: Alignment.center, children: [
                              if (p != 0)
                                FractionallySizedBox(
                                  widthFactor: .78,
                                  heightFactor: .78,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: p == 1 || p == 3 ? const Color(0xFFF8F4EC) : const Color(0xFF1B1B1B),
                                      border: Border.all(color: movable.contains(k) ? const Color(0xFF22C55E) : Colors.black26, width: movable.contains(k) ? 2.2 : 1),
                                      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 2, offset: Offset(0, 1))],
                                    ),
                                    child: (p == 3 || p == 4)
                                        ? Icon(Icons.workspace_premium_rounded, size: 15, color: p == 3 ? const Color(0xFFB8860B) : kGold)
                                        : null,
                                  ),
                                ),
                              if (targets.containsKey(k))
                                FractionallySizedBox(
                                  widthFactor: .34,
                                  heightFactor: .34,
                                  child: Container(decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xAA22C55E))),
                                ),
                            ]),
                          ),
                        ),
                      );
                    }),
                ]),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 8),
      Text('Vos pions : ${me == 0 ? 'clairs' : 'foncés'} · prise obligatoire · 30 s par coup',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600)),
      const SizedBox(height: 6),
      TextButton(
        onPressed: () async {
          final ok = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('Abandonner ?'),
              content: const Text('Vous perdrez la partie (et la mise éventuelle).'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Continuer')),
                FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Abandonner')),
              ],
            ),
          );
          if (ok == true) _act('resign');
        },
        child: const Text('Abandonner', style: TextStyle(color: kErr)),
      ),
    ];
  }

  // ── Ludo ──
  List<Widget> _ludo(Map<String, dynamic> st, int me, bool myTurn, List<String> players) {
    final seats = (st['seats'] as List).cast<int>();
    final pos = [for (final r in st['pos'] as List) (r as List).cast<int>()];
    final legal = (st['legal'] as List).cast<int>();
    final phase = st['phase'] as String;
    final die = st['die'] as int;
    final turn = st['turn'] as int;
    return [
      AspectRatio(aspectRatio: 1, child: CustomPaint(painter: _LudoPainter(seats, pos))),
      const SizedBox(height: 10),
      Center(
        child: myTurn && phase == 'roll'
            ? SizedBox(width: 220, child: PButton('Lancer le dé', () => _act('roll'), icon: Icons.casino_rounded, loading: _busy))
            : Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kNavy, width: 2)),
                child: Text(die == 0 ? '–' : '$die', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
              ),
      ),
      if (myTurn && phase == 'pick')
        const Padding(padding: EdgeInsets.only(top: 6), child: Text('Touchez le pion à avancer', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700))),
      const SizedBox(height: 10),
      for (var i = 0; i < players.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Panel(
            padding: const EdgeInsets.all(10),
            color: i == turn ? _seatColors[seats[i]].withValues(alpha: .12) : null,
            child: Row(children: [
              CircleAvatar(radius: 9, backgroundColor: _seatColors[seats[i]]),
              const SizedBox(width: 8),
              Expanded(child: Text(_nm(players[i]) + (i == me ? ' (vous)' : ''), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
              for (var k = 0; k < 4; k++)
                Padding(
                  padding: const EdgeInsets.only(left: 5),
                  child: GestureDetector(
                    onTap: i == me && myTurn && phase == 'pick' && legal.contains(k) ? () => _act('pick', {'pawn': k}) : null,
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: pos[i][k] == 56 ? _seatColors[seats[i]] : Colors.white,
                        border: Border.all(
                            color: i == me && myTurn && phase == 'pick' && legal.contains(k) ? const Color(0xFF22C55E) : _seatColors[seats[i]],
                            width: i == me && myTurn && phase == 'pick' && legal.contains(k) ? 3.5 : 2),
                      ),
                      child: Text(pos[i][k] == -1 ? '⌂' : pos[i][k] == 56 ? '✓' : '${pos[i][k] + 1}',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: pos[i][k] == 56 ? Colors.white : Colors.black87)),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      Text('Un 6 fait sortir un pion et vous fait rejouer. Si le temps est écoulé, le système joue à votre place.',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600)),
    ];
  }

  // ── Chat à côté de la partie ──
  Widget _chatBox() => Panel(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InkWell(
            onTap: () => setState(() => _chat = !_chat),
            child: Row(children: [
              const Icon(Icons.chat_bubble_outline_rounded, size: 20),
              const SizedBox(width: 8),
              Text('Chat (${_msgs.length})', style: const TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              Icon(_chat ? Icons.expand_less : Icons.expand_more),
            ]),
          ),
          if (_chat) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 160,
              child: ListView(reverse: true, children: [
                for (final m in _msgs.reversed)
                  Align(
                    alignment: m['sender'] == _me ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                          color: m['sender'] == _me ? kNavy : kLine, borderRadius: BorderRadius.circular(12)),
                      child: Text(m['sender'] == _me ? '${m['body']}' : '${m['username']} : ${m['body']}',
                          style: TextStyle(fontSize: 13, color: m['sender'] == _me ? Colors.white : Colors.black87)),
                    ),
                  ),
              ]),
            ),
            Row(children: [
              Expanded(child: TextField(controller: _say, onSubmitted: (_) => _send(), decoration: const InputDecoration(hintText: 'Message (restez courtois)', isDense: true))),
              IconButton(onPressed: _send, icon: const Icon(Icons.send_rounded, color: kNavy)),
            ]),
          ],
        ]),
      );
}

class _LudoPainter extends CustomPainter {
  _LudoPainter(this.seats, this.pos);
  final List<int> seats;
  final List<List<int>> pos;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final big = s.shortestSide / 2 - 14;
    canvas.drawCircle(c, big + 12, Paint()..color = const Color(0xFFF8FAFC));
    Offset at(int abs, [double scale = 1]) {
      final a = 2 * math.pi * abs / 52 - math.pi / 2;
      return c + Offset(math.cos(a), math.sin(a)) * big * scale;
    }

    for (var i = 0; i < 52; i++) {
      final start = i % 13 == 0;
      final safe = i % 13 == 8;
      final col = start ? _seatColors[(i ~/ 13) % 4] : Colors.white;
      canvas.drawCircle(at(i), 8.5, Paint()..color = col);
      canvas.drawCircle(
          at(i),
          8.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = safe ? 2.2 : 1
            ..color = safe ? kGold : Colors.black26);
    }
    // couloirs d'arrivée
    for (final seat in seats) {
      final entry = (seat * 13 + 50) % 52;
      for (var k = 1; k <= 5; k++) {
        canvas.drawCircle(at(entry, 1 - .12 * k), 6, Paint()..color = _seatColors[seat].withValues(alpha: .35));
      }
    }
    // pions
    final used = <int, int>{};
    for (var pi = 0; pi < pos.length; pi++) {
      final seat = seats[pi];
      for (final p in pos[pi]) {
        if (p < 0 || p >= 56) continue;
        Offset o;
        int key;
        if (p <= 50) {
          key = (seat * 13 + p) % 52;
          o = at(key);
        } else {
          final entry = (seat * 13 + 50) % 52;
          key = 100 + seat * 10 + (p - 50);
          o = at(entry, 1 - .12 * (p - 50));
        }
        final n = used[key] ?? 0;
        used[key] = n + 1;
        o += Offset(n * 4.0, -n * 4.0);
        canvas.drawCircle(o, 7.5, Paint()..color = _seatColors[seat]);
        canvas.drawCircle(
            o,
            7.5,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = Colors.black87);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LudoPainter old) => true;
}

// ───────────────────────── Administration des retraits ─────────────────────────

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminState();
}

class _AdminState extends State<AdminScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Backend.c.rpc('admin_withdrawals') as List;
      if (mounted) {
        setState(() {
          _rows = [for (final x in r) Map<String, dynamic>.from(x as Map)];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showMsg(context, friendly(e), error: true);
      }
    }
  }

  Future<void> _set(String id, String status) async {
    final err = await _rpc('admin_set_withdrawal', {'p_id': id, 'p_status': status});
    if (!mounted) return;
    if (err != null) showMsg(context, err, error: true);
    _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Retraits à traiter')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: Page2(children: [
                  if (_rows.isEmpty) const Banner2('Aucune demande.'),
                  for (final w in _rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${w['username']} · ${usd((w['amount'] as num).toDouble())} · ${w['source']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${w['method']} → ${w['account']}'),
                          Text('${_when(DateTime.parse(w['created_at'] as String))} · ${w['status']}', style: const TextStyle(fontSize: 12)),
                          if (w['status'] == 'pending' || w['status'] == 'processing')
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Row(children: [
                                Expanded(child: PButton('Payé', () => _set(w['id'] as String, 'success'))),
                                const SizedBox(width: 8),
                                Expanded(child: PButton('Refuser', () => _set(w['id'] as String, 'rejected'), outlined: true)),
                              ]),
                            ),
                        ]),
                      ),
                    ),
                ]),
              ),
      );
}
