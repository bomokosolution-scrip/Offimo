// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'core.dart';

class GamesHub extends StatelessWidget {
  const GamesHub({super.key});
  Widget _card(BuildContext c, IconData i, Color col, String t, String s, Widget p) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => go(c, p),
          child: Panel(
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: col.withValues(alpha: .14), borderRadius: BorderRadius.circular(16)),
                child: Icon(i, color: col, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  Text(s, style: TextStyle(fontSize: 12.5, color: Colors.blueGrey.shade600)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Page2(children: [
        _card(context, Icons.grid_on_rounded, kNavy, 'Jeu de dames 10×10', 'Partie rapide contre un adversaire', const CheckersScreen()),
        _card(context, Icons.casino_rounded, const Color(0xFFC0392B), 'Ludo', 'Dés, pions et parties à 4 joueurs', const LudoScreen()),
        _card(context, Icons.emoji_events_rounded, kGold, 'Tournois', 'Inscriptions, qualifications, finales', const TournamentsScreen()),
        _card(context, Icons.forum_rounded, const Color(0xFF2A9D8F), 'Chat des joueurs', 'Discutez avec la communauté', const ChatScreen()),
      ]);
}

// ───────────────────────── Dames 10×10 ─────────────────────────
// Version locale simplifiée : déplacements en diagonale, prise simple, dames à l'arrivée.
// Les règles complètes (prise obligatoire, rafles) et le multijoueur seront gérés côté serveur.

class CheckersScreen extends StatefulWidget {
  const CheckersScreen({super.key});
  @override
  State<CheckersScreen> createState() => _CheckersState();
}

class _CheckersState extends State<CheckersScreen> {
  static const _turnSeconds = 30;
  late List<List<int>> b; // 0 vide, 1/3 vous (pion/dame), 2/4 adversaire
  bool myTurn = true;
  int? sr, sc;
  int secs = _turnSeconds;
  String? over;
  Timer? _t;
  final _rnd = Random();

  @override
  void initState() {
    super.initState();
    _reset();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _reset() {
    b = List.generate(10, (r) => List.generate(10, (c) => (r + c).isOdd ? (r < 4 ? 2 : (r > 5 ? 1 : 0)) : 0));
    myTurn = true;
    sr = sc = null;
    over = null;
    secs = _turnSeconds;
  }

  void _tick() {
    if (over != null || !mounted) return;
    setState(() => secs--);
    if (secs <= 0) {
      setState(() => over = myTurn ? 'Vous êtes resté inactif : partie perdue.' : 'L’adversaire est inactif : vous gagnez !');
    }
  }

  int _owner(int p) => p == 0 ? 0 : (p == 1 || p == 3 ? 1 : 2);

  List<List<int>> _moves(int r, int c) {
    final p = b[r][c], o = _owner(p), res = <List<int>>[];
    final king = p > 2, fwd = o == 1 ? -1 : 1;
    for (final dr in [-1, 1]) {
      for (final dc in [-1, 1]) {
        final r1 = r + dr, c1 = c + dc, r2 = r + 2 * dr, c2 = c + 2 * dc;
        if (r1 < 0 || r1 > 9 || c1 < 0 || c1 > 9) continue;
        if (b[r1][c1] == 0 && (king || dr == fwd)) res.add([r1, c1, -1, -1]);
        if (r2 < 0 || r2 > 9 || c2 < 0 || c2 > 9) continue;
        final m = _owner(b[r1][c1]);
        if (m != 0 && m != o && b[r2][c2] == 0) res.add([r2, c2, r1, c1]);
      }
    }
    return res;
  }

  void _apply(int r, int c, List<int> m) {
    var p = b[r][c];
    b[r][c] = 0;
    if (m[2] >= 0) b[m[2]][m[3]] = 0;
    if (p == 1 && m[0] == 0) p = 3;
    if (p == 2 && m[0] == 9) p = 4;
    b[m[0]][m[1]] = p;
  }

  bool _has(int o) => b.any((row) => row.any((p) => _owner(p) == o));

  void _tap(int r, int c) {
    if (over != null || !myTurn) return;
    if (_owner(b[r][c]) == 1) {
      setState(() {
        sr = r;
        sc = c;
      });
      return;
    }
    if (sr == null) return;
    final m = _moves(sr!, sc!).where((x) => x[0] == r && x[1] == c).toList();
    if (m.isEmpty) {
      showMsg(context, 'Déplacement impossible : jouez en diagonale sur une case libre.', error: true);
      return;
    }
    setState(() {
      _apply(sr!, sc!, m.first);
      sr = sc = null;
      myTurn = false;
      secs = _turnSeconds;
      if (!_has(2)) over = 'Bravo, vous avez gagné la partie !';
    });
    if (over == null) Future.delayed(const Duration(milliseconds: 700), _bot);
  }

  void _bot() {
    if (!mounted || over != null) return;
    final all = <List<int>>[]; // [r, c, r2, c2, capR, capC]
    for (var r = 0; r < 10; r++) {
      for (var c = 0; c < 10; c++) {
        if (_owner(b[r][c]) == 2) {
          for (final m in _moves(r, c)) {
            all.add([r, c, ...m]);
          }
        }
      }
    }
    if (all.isEmpty) {
      setState(() => over = 'L’adversaire ne peut plus jouer : vous gagnez !');
      return;
    }
    final caps = all.where((m) => m[4] >= 0).toList();
    final pick = (caps.isNotEmpty ? caps : all)[_rnd.nextInt((caps.isNotEmpty ? caps : all).length)];
    setState(() {
      _apply(pick[0], pick[1], pick.sublist(2));
      myTurn = true;
      secs = _turnSeconds;
      if (!_has(1)) over = 'Vous n’avez plus de pions : partie perdue.';
    });
  }

  Widget _cell(int r, int c) {
    final dark = (r + c).isOdd, p = b[r][c], sel = sr == r && sc == c;
    return GestureDetector(
      onTap: dark ? () => _tap(r, c) : null,
      child: Container(
        decoration: BoxDecoration(
          color: sel ? kGold.withValues(alpha: .55) : (dark ? const Color(0xFF3B4A6B) : const Color(0xFFEDE6D6)),
          border: sel ? Border.all(color: kGold, width: 2) : null,
        ),
        child: p == 0
            ? null
            : Center(
                child: FractionallySizedBox(
                  widthFactor: .74,
                  heightFactor: .74,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _owner(p) == 1 ? const Color(0xFFFFFEFC) : const Color(0xFF14181F),
                      border: Border.all(color: _owner(p) == 1 ? kGold : Colors.white24, width: 2),
                    ),
                    child: p > 2 ? Icon(Icons.star_rounded, size: 16, color: _owner(p) == 1 ? kGold : Colors.white70) : null,
                  ),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Dames 10×10'), actions: [
          IconButton(tooltip: 'Nouvelle partie', icon: const Icon(Icons.refresh_rounded), onPressed: () => setState(_reset)),
        ]),
        body: Page2(max: 560, children: [
          Row(children: [
            Expanded(child: Text(myTurn ? 'À vous de jouer' : 'L’adversaire réfléchit…', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
            Chip(
              avatar: Icon(Icons.timer_outlined, size: 18, color: secs <= 8 ? kErr : kNavy),
              label: Text('${max(secs, 0)} s', style: TextStyle(fontWeight: FontWeight.w800, color: secs <= 8 ? kErr : kNavy)),
            ),
          ]),
          const SizedBox(height: 10),
          if (over != null) ...[Banner2(over!), const SizedBox(height: 10)],
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.count(
                crossAxisCount: 10,
                physics: const NeverScrollableScrollPhysics(),
                children: [for (var r = 0; r < 10; r++) for (var c = 0; c < 10; c++) _cell(r, c)],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Chaque tour dure 30 s : un joueur inactif perd la partie.', style: TextStyle(fontSize: 12.5, color: Colors.blueGrey.shade600)),
        ]),
      );
}

// ───────────────────────── Ludo ─────────────────────────
// Version locale simplifiée (4 joueurs, 4 pions, un 6 pour sortir, 57 cases jusqu'à l'arrivée).

class LudoScreen extends StatefulWidget {
  const LudoScreen({super.key});
  @override
  State<LudoScreen> createState() => _LudoState();
}

class _LudoState extends State<LudoScreen> {
  static const _names = ['Vous', 'Bot Vert', 'Bot Jaune', 'Bot Bleu'];
  static const _cols = [Color(0xFFC0392B), Color(0xFF2A9D8F), kGold, Color(0xFF4776C8)];
  final _rnd = Random();
  final pos = List.generate(4, (_) => List.filled(4, -1)); // -1 base, 0..56 piste, 57 arrivée
  int turn = 0, dice = 0;
  bool rolled = false;
  int? winner;

  List<int> _movable() => [
        for (var i = 0; i < 4; i++)
          if ((pos[turn][i] == -1 && dice == 6) || (pos[turn][i] >= 0 && pos[turn][i] + dice <= 57)) i
      ];

  void _roll() {
    if (rolled || winner != null) return;
    setState(() {
      dice = _rnd.nextInt(6) + 1;
      rolled = true;
    });
    if (_movable().isEmpty) {
      Future.delayed(const Duration(milliseconds: 600), _endTurn);
    }
  }

  void _endTurn() {
    if (!mounted) return;
    setState(() {
      rolled = false;
      turn = (turn + 1) % 4;
    });
    if (turn != 0) _bot();
  }

  void _move(int i) {
    setState(() {
      pos[turn][i] = pos[turn][i] == -1 ? 0 : pos[turn][i] + dice;
      if (pos[turn].every((p) => p == 57)) winner = turn;
    });
    if (winner != null) return;
    if (dice == 6) {
      setState(() => rolled = false);
      if (turn != 0) _bot();
    } else {
      _endTurn();
    }
  }

  Future<void> _bot() async {
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted || winner != null) return;
    _roll();
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted || !rolled || winner != null) return;
    final m = _movable();
    if (m.isNotEmpty) _move(m.last);
  }

  @override
  Widget build(BuildContext context) {
    final canMove = rolled && turn == 0 && winner == null ? _movable() : <int>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Ludo')),
      body: Page2(children: [
        if (winner != null) ...[Banner2('${_names[winner!]} remporte la partie !'), const SizedBox(height: 12)],
        for (var p = 0; p < 4; p++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              color: turn == p && winner == null ? _cols[p].withValues(alpha: .08) : null,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  CircleAvatar(radius: 7, backgroundColor: _cols[p]),
                  const SizedBox(width: 8),
                  Text(_names[p], style: const TextStyle(fontWeight: FontWeight.w800)),
                  if (turn == p && winner == null) const Text('  · son tour', style: TextStyle(fontSize: 12)),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          onTap: p == 0 && canMove.contains(i) ? () => _move(i) : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: _cols[p].withValues(alpha: p == 0 && canMove.contains(i) ? .35 : .12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: p == 0 && canMove.contains(i) ? _cols[p] : Colors.transparent, width: 2),
                            ),
                            child: Column(children: [
                              Icon(Icons.person_pin_circle_rounded, color: _cols[p]),
                              Text(pos[p][i] == -1 ? 'Base' : (pos[p][i] == 57 ? 'Arrivé' : '${pos[p][i]}/57'), style: const TextStyle(fontSize: 11)),
                            ]),
                          ),
                        ),
                      ),
                    ),
                ]),
              ]),
            ),
          ),
        const SizedBox(height: 6),
        Row(children: [
          Container(
            width: 62,
            height: 62,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kNavy, width: 2)),
            child: Text(dice == 0 ? '–' : '$dice', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: kNavy)),
          ),
          const SizedBox(width: 14),
          Expanded(child: PButton(turn == 0 ? 'Lancer le dé' : 'Tour de ${_names[turn]}', turn == 0 && !rolled && winner == null ? _roll : null, icon: Icons.casino_rounded)),
        ]),
        const SizedBox(height: 10),
        Text(rolled && turn == 0 && canMove.isNotEmpty ? 'Touchez un pion en surbrillance pour le déplacer.' : 'Il faut un 6 pour sortir un pion de la base.',
            style: TextStyle(fontSize: 12.5, color: Colors.blueGrey.shade600)),
      ]),
    );
  }
}

// ───────────────────────── Tournois ─────────────────────────

class TournamentsScreen extends StatefulWidget {
  const TournamentsScreen({super.key});
  @override
  State<TournamentsScreen> createState() => _TournamentsState();
}

class _TournamentsState extends State<TournamentsScreen> {
  static const _stages = ['Inscriptions', 'Qualifications', 'Finale'];
  final _items = [
    ['Tournoi Dames du week-end', 'Dames 10×10', '32', '0'],
    ['Coupe Ludo OFFIMO', 'Ludo', '16', '1'],
    ['Grande finale mensuelle', 'Dames 10×10', '8', '2'],
  ];
  final _joined = <int>{};

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Tournois')),
        body: Page2(children: [
          for (var i = 0; i < _items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_items[i][0], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  Text('${_items[i][1]} · ${_items[i][2]} places', style: TextStyle(fontSize: 12.5, color: Colors.blueGrey.shade600)),
                  const SizedBox(height: 12),
                  Row(children: [
                    for (var s = 0; s < 3; s++)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: s <= int.parse(_items[i][3]) ? kNavy : kLine,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(_stages[s], style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: s <= int.parse(_items[i][3]) ? Colors.white : Colors.black54)),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 12),
                  PButton(
                    _joined.contains(i) ? 'Inscrit ✓' : (_items[i][3] == '0' ? 'S’inscrire' : 'Inscriptions closes'),
                    _items[i][3] == '0' && !_joined.contains(i)
                        ? () {
                            setState(() => _joined.add(i));
                            showMsg(context, 'Inscription enregistrée.');
                          }
                        : null,
                    outlined: true,
                  ),
                ]),
              ),
            ),
        ]),
      );
}

// ───────────────────────── Chat ─────────────────────────

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatState();
}

class _ChatState extends State<ChatScreen> {
  final _c = TextEditingController();
  final _msgs = <List<String>>[
    ['amani', 'Salut tout le monde ! Qui pour une partie de dames ?'],
    ['grace_k', 'Moi, dans 5 minutes 👍'],
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _send() {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    // TODO : envoyer via WebSocket / backend (modération incluse).
    setState(() => _msgs.add([appState.username, t]));
    _c.clear();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Chat des joueurs')),
        body: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              for (final m in _msgs)
                Align(
                  alignment: m[0] == appState.username ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 300),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: m[0] == appState.username ? kNavy : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: kLine),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m[0], style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: m[0] == appState.username ? kGold : Colors.blueGrey)),
                      Text(m[1], style: TextStyle(color: m[0] == appState.username ? Colors.white : Colors.black87)),
                    ]),
                  ),
                ),
            ]),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(children: [
                Expanded(child: TextField(controller: _c, onSubmitted: (_) => _send(), decoration: const InputDecoration(hintText: 'Votre message'))),
                const SizedBox(width: 8),
                IconButton.filled(onPressed: _send, icon: const Icon(Icons.send_rounded), style: IconButton.styleFrom(backgroundColor: kNavy)),
              ]),
            ),
          ),
        ]),
      );
}
