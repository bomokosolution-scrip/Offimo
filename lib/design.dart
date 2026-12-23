import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import 'core.dart';
import 'games.dart' show GamesHub;
import 'boutique.dart';
import 'shell.dart' show HomeShell, MoneyScreen;

const _kOrange = Color(0xFFF59E0B);

// ───────────────────────── Page de chargement ─────────────────────────

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next});
  final Widget next;
  @override
  State<SplashScreen> createState() => _SplashState();
}

class _SplashState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _bar = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..forward();
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
  static const _texts = [
    'Vérification des mises à jour...',
    'Chargement de vos préférences...',
    'Restauration de votre session...',
    'Préparation de votre bureau mobile...',
    'Connexion au profil...',
  ];

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 3300), () {
      if (mounted) Navigator.pushReplacement(context, fadeRoute(widget.next));
    });
  }

  @override
  void dispose() {
    _bar.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFEFF6FF), Colors.white, Color(0xFFFFF7ED)], stops: [0, .35, 1])),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ScaleTransition(
                    scale: Tween(begin: .96, end: 1.04).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
                    child: const OffimoLogo(size: 150),
                  ),
                  const SizedBox(height: 14),
                  const Text('Travail • Réflexion • Choix', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF334155))),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
                    child: AnimatedBuilder(
                      animation: _bar,
                      builder: (_, __) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Row(children: [Icon(Icons.bolt_rounded, color: _kOrange, size: 18), SizedBox(width: 6), Text('Chargement en cours...', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF0F172A)))]),
                        const SizedBox(height: 6),
                        Text(_texts[(_bar.value * 5).floor().clamp(0, 4)], style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            height: 8,
                            child: Stack(children: [
                              Container(color: const Color(0xFFE2E8F0)),
                              FractionallySizedBox(
                                  widthFactor: _bar.value.clamp(0.0, 1.0).toDouble(),
                                  child: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF00C853), Color(0xFF2962FF), Color(0xFFFF7A00)])))),
                            ]),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('OFFIMO • mon bureau mobile', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                ]),
              ),
            ),
          ),
        ),
      );
}

// ───────────────────────── Choix du profil ─────────────────────────

class _Die extends StatelessWidget {
  const _Die(this.v);
  final int v;
  static const _pos = {
    1: [Offset(.5, .5)],
    2: [Offset(.3, .3), Offset(.7, .7)],
    3: [Offset(.28, .28), Offset(.5, .5), Offset(.72, .72)],
    4: [Offset(.3, .3), Offset(.7, .3), Offset(.3, .7), Offset(.7, .7)],
    5: [Offset(.28, .28), Offset(.72, .28), Offset(.5, .5), Offset(.28, .72), Offset(.72, .72)],
    6: [Offset(.3, .28), Offset(.7, .28), Offset(.3, .5), Offset(.7, .5), Offset(.3, .72), Offset(.7, .72)],
  };
  @override
  Widget build(BuildContext context) => Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))]),
        child: LayoutBuilder(
          builder: (_, c) => Stack(children: [
            for (final o in _pos[v]!)
              Positioned(left: o.dx * c.maxWidth - 5, top: o.dy * c.maxHeight - 5, child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFF111111), shape: BoxShape.circle))),
          ]),
        ),
      );
}

class ProfileChoiceScreen extends StatelessWidget {
  const ProfileChoiceScreen({super.key});

  void _enter(BuildContext c, {String p = 'aff', Widget? open}) {
    if ((p == 'aff' || p == 'shop') && !appState.unlocked) {
      Navigator.push(c, fadeRoute(ActivationScreen(then: p)));
      return;
    }
    appState.setProfile(p);
    Navigator.pushAndRemoveUntil(c, fadeRoute(p == 'shop' ? const BoutiqueShell() : HomeShell(open: open)), (_) => false);
  }

  Widget _games() => Scaffold(appBar: AppBar(title: const Text('Jeux')), body: const GamesHub());

  Widget _btn(String t, List<Color> g, VoidCallback f) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: LinearGradient(colors: g), borderRadius: BorderRadius.circular(99), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))]),
          child: TextButton(
            onPressed: f,
            style: TextButton.styleFrom(foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 11)),
            child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ),
      );

  Widget _card(BuildContext c, {required Widget child, Gradient? grad, VoidCallback? onTap}) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 360),
          margin: const EdgeInsets.only(bottom: 18),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
              color: grad == null ? surfaceOf(c) : null,
              gradient: grad,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: grad == null ? lineOf(c) : const Color(0xFFE6C87A)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .10), blurRadius: 24, offset: const Offset(0, 10))]),
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 24), children: [
            const Center(child: OffimoLogo(size: 100)),
            const SizedBox(height: 10),
            const Center(child: Text('BIENVENUE SUR OFFIMO', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: .3))),
            const SizedBox(height: 4),
            const Center(child: Text('Choisissez votre profil', style: TextStyle(fontSize: 16, color: Color(0xFF64748B)))),
            const SizedBox(height: 10),
            Center(child: Container(width: 60, height: 4, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF00C853), Color(0xFF2962FF)]), borderRadius: BorderRadius.circular(10)))),
            const SizedBox(height: 18),
            Center(
              child: _card(context,
                  grad: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF7CC), Color(0xFFF5E3A8), Color(0xFFD9B96A)]),
                  onTap: () => _enter(context),
                  child: Column(children: [
                    const Icon(Icons.workspace_premium_rounded, size: 50, color: Color(0xFF8A6D1B)),
                    const Text('AFFILIATION', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF8A6D1B))),
                    const Text('Gagnez avec vos filleuls', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF111111))),
                    const SizedBox(height: 6),
                    _btn('Ouvrir', const [Color(0xFFC9A84C), Color(0xFF8A6D1B)], () => _enter(context)),
                  ])),
            ),
            Center(
              child: _card(context,
                  grad: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFBCFE8), Color(0xFFC4B5FD)]),
                  onTap: () => _enter(context, p: 'shop'),
                  child: Column(children: [
                    const Icon(Icons.shopping_bag_rounded, size: 46, color: Color(0xFF7C3AED)),
                    const Text('BOUTIQUE OFFIMO', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF6D28D9))),
                    const Text('Produits digitaux : ebooks, formations, templates', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF111111))),
                    const SizedBox(height: 6),
                    _btn('Ouvrir', const [Color(0xFFEC4899), Color(0xFF8B5CF6)], () => _enter(context, p: 'shop')),
                  ])),
            ),
            Center(
              child: _card(context,
                  onTap: () => _enter(context, p: 'dames'),
                  child: Column(children: [
                    const Text('JEU DE DAMES 10x10', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF065F2E))),
                    const SizedBox(height: 10),
                    ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/images/damier_profil.jpg', height: 150, fit: BoxFit.cover)),
                    _btn('Ouvrir', const [Color(0xFF22B45A), Color(0xFF0E7A3D)], () => _enter(context, p: 'dames')),
                  ])),
            ),
            Center(
              child: _card(context,
                  onTap: () => _enter(context, p: 'ludo', open: _games()),
                  child: Column(children: [
                    const Text('JEU DE LUDO', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFFE85D00))),
                    const SizedBox(height: 10),
                    Container(
                      height: 130,
                      width: double.infinity,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFA16207), Color(0xFF8B5A2B)])),
                      child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [_Die(5), SizedBox(width: 14), _Die(6)]),
                    ),
                    _btn('Ouvrir', const [Color(0xFFFF9A2A), Color(0xFFFF7A00)], () => _enter(context, p: 'ludo', open: _games())),
                  ])),
            ),
            const Center(child: Text('Ensemble vers un avenir meilleur.', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1E3A5F)))),
          ]),
        ),
      );
}

// ───────────────────────── Activation du profil ─────────────────────────

class ActivationScreen extends StatefulWidget {
  const ActivationScreen({super.key, this.then});
  final String? then; // profil à ouvrir après activation ('aff' ou 'shop')
  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  final _c = TextEditingController();
  Timer? _t;
  int _left = 0;
  String? _err;
  bool _busy = false, _sent = false;
  String _pay = '';

  String get _masked {
    final e = appState.email ?? '';
    final i = e.indexOf('@');
    if (i < 2) return e;
    return '${e[0]}${'*' * (i - 2)}${e.substring(i - 1)}';
  }

  @override
  void initState() {
    super.initState();
    _send();
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    final e = await appState.sendActivationCode();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _err = e;
      _sent = e == null;
      _left = e == null ? 60 : 0;
    });
    _t?.cancel();
    if (e == null) {
      _t = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return t.cancel();
        setState(() => _left = _left > 0 ? _left - 1 : 0);
        if (_left == 0) t.cancel();
      });
    }
  }

  Future<void> _activate() async {
    if (appState.deposit < appState.activationFee) {
      showMsg(context, 'Il faut d’abord ${usd(appState.activationFee)} de dépôt : choisissez un moyen de paiement.', error: true);
      return;
    }
    if (_c.text.trim().length < 6) {
      setState(() => _err = 'Saisissez le code à 6 chiffres.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    final e = await appState.verifyActivationCode(_c.text);
    if (e != null) {
      if (mounted) {
        setState(() {
          _busy = false;
          _err = e;
        });
      }
      return;
    }
    final err = await appState.activate();
    if (!mounted) return;
    setState(() => _busy = false);
    showMsg(context, err ?? 'Profil activé ! Bonus de 3 \$ crédité.', error: err != null);
    if (err == null) {
      if (widget.then == null) {
        Navigator.pop(context);
      } else {
        enterProfile(context, widget.then!);
      }
    }
  }

  Widget _pay1(String label, Color c, String? asset) => GestureDetector(
        onTap: () {
          setState(() => _pay = label);
          if (appState.deposit < appState.activationFee) go(context, const MoneyScreen(deposit: true));
        },
        child: Container(
          width: 104,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _pay == label ? c : const Color(0xFFE2E8F0), width: _pay == label ? 2.5 : 1), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3))]),
          child: Column(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: asset != null
                  ? Image.asset(asset, width: 56, height: 56, fit: BoxFit.contain)
                  : Container(width: 56, height: 56, color: c, alignment: Alignment.center, child: const Text('₮', style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900))),
            ),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, maxLines: 1, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF111827))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE0F2FE), Colors.white, Color(0xFFEAF2FF)], stops: [0, .4, 1])),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                  const Center(child: OffimoLogo(size: 84)),
                  const SizedBox(height: 12),
                  const Text('Activez votre compte pour commencer à gagner avec vos filleuls.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: Color(0xFF111111), height: 1.4)),
                  const SizedBox(height: 16),
                  Center(
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const RadialGradient(center: Alignment(-.4, -.4), colors: [Color(0xFFFFE98A), Color(0xFFF5C542), Color(0xFFB8860B), Color(0xFF8A6D1B)], stops: [0, .45, .8, 1]),
                          border: Border.all(color: const Color(0xFFD4AF37), width: 6),
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 22, offset: Offset(0, 10))]),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFFFE98A), Color(0xFFC9A84C)]), borderRadius: BorderRadius.circular(4)),
                            child: const Text('★ OFFRE ★', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF8A6D1B)))),
                        const SizedBox(height: 6),
                        const Text('MONTANT\nD’ACTIVATION :', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF3B2A00), height: 1.1)),
                        FittedBox(child: Text(usd(appState.activationFee), style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w900, color: Colors.white, shadows: [Shadow(color: Color(0xFF5B4308), blurRadius: 6, offset: Offset(0, 2))]))),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                    decoration: BoxDecoration(
                        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE98A), Color(0xFFF5C542), Color(0xFFE6C87A)]),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE6C87A))),
                    child: const Column(children: [
                      Icon(Icons.workspace_premium_rounded, size: 40, color: Color(0xFF8A6D1B)),
                      Text('AFFILIATION', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF8A6D1B), letterSpacing: 1)),
                      Text('Gagnez avec vos filleuls.', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF111111))),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  const Center(child: Text('MOYENS DE PAIEMENT', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1E3A5F), letterSpacing: .5))),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                    _pay1('M-Pesa', const Color(0xFFE60000), 'assets/pay/mpesa.png'),
                    _pay1('Orange Money', const Color(0xFFFF7A00), 'assets/pay/orange.png'),
                    _pay1('Airtel Money', const Color(0xFFE40000), 'assets/pay/airtel.png'),
                    _pay1('Afrimoney', const Color(0xFF9F2272), 'assets/pay/afrimoney.png'),
                    _pay1('USDT', const Color(0xFF26A17B), null),
                  ]),
                  const SizedBox(height: 18),
                  const Text('Code de confirmation', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF111111))),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE6C87A)), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 12, offset: Offset(0, 5))]),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        const Icon(Icons.mark_email_read_rounded, color: Color(0xFFB8860B), size: 22),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_sent ? 'Un code à 6 chiffres a été envoyé à $_masked' : 'Envoi du code à $_masked', style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155), height: 1.35))),
                      ]),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _c,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 10, color: Color(0xFF111111)),
                        decoration: InputDecoration(
                            counterText: '',
                            filled: true,
                            fillColor: const Color(0xFFFFF8E1),
                            hintText: '• • • • • •',
                            hintStyle: const TextStyle(fontSize: 22, letterSpacing: 6, color: Color(0xFFCBB26A)),
                            contentPadding: const EdgeInsets.symmetric(vertical: 16),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE6C87A))),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE6C87A))),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFB8860B), width: 2))),
                      ),
                      if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_err!, style: const TextStyle(color: kErr, fontSize: 13))),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: (_left == 0 && !_busy) ? _send : null,
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: Text(_left > 0 ? 'Renvoyer dans 00:${_left.toString().padLeft(2, '0')}' : 'Renvoyer le code', style: const TextStyle(fontSize: 12)),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE6C87A), Color(0xFFC9A84C), Color(0xFFB8860B)]), borderRadius: BorderRadius.circular(99), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 14, offset: Offset(0, 6))]),
                      child: TextButton(
                        onPressed: _busy ? null : _activate,
                        style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(280, 52)),
                        child: _busy
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                            : const Text('ACTIVER MON COMPTE', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Center(child: Text('OFFIMO • mon bureau mobile', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)))),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Ouvre un profil déjà autorisé (après activation).
void enterProfile(BuildContext c, String p) {
  appState.setProfile(p);
  Navigator.pushAndRemoveUntil(c, fadeRoute(p == 'shop' ? const BoutiqueShell() : const HomeShell()), (_) => false);
}
