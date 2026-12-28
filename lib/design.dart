import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import 'core.dart';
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
  String? _err;
  bool _busy = false, _fc = false, _got = false;
  String _pay = '';
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _check();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _check());
  }

  Future<void> _check() async {
    if (_got) return;
    await appState.refresh();
    final code = await appState.myActivationCode();
    if (!mounted || code == null) return;
    setState(() {
      _got = true;
      _c.text = code;
    });
    _poll?.cancel();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _c.dispose();
    super.dispose();
  }

  String _fmt(double v) {
    final s = v.round().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
      b.write(s[i]);
    }
    return b.toString();
  }

  Future<void> _activate() async {
    if (_c.text.trim().length < 4) {
      setState(() => _err = 'Saisissez votre code d’activation.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    final e = await appState.redeemCode(_c.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _err = e;
    });
    if (e != null) return;
    showMsg(context, 'Profil activé ! Bonus de 3 \$ crédité.');
    if (widget.then == null) {
      Navigator.pop(context);
    } else {
      enterProfile(context, widget.then!);
    }
  }

  Widget _pay1(String label, Color c, String asset) => GestureDetector(
        onTap: () {
          setState(() => _pay = label);
          go(context, const MoneyScreen(deposit: true));
        },
        child: Container(
          width: 104,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _pay == label ? c : const Color(0xFFE2E8F0), width: _pay == label ? 2.5 : 1), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3))]),
          child: Column(children: [
            ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset(asset, width: 56, height: 56, fit: BoxFit.contain)),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, maxLines: 1, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF111827))),
          ]),
        ),
      );

  Widget _cur(String t, bool fc) => GestureDetector(
        onTap: () => setState(() => _fc = fc),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
          decoration: BoxDecoration(color: _fc == fc ? const Color(0xFF1E3A5F) : Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF1E3A5F))),
          child: m.Text(t, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: _fc == fc ? Colors.white : const Color(0xFF1E3A5F))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final amount = _fc ? '${_fmt(appState.activationFee * appState.fcRate)} FC' : usd(appState.activationFee);
    return Scaffold(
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
                const SizedBox(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [_cur('USD', false), const SizedBox(width: 8), _cur('FC', true)]),
                const SizedBox(height: 14),
                Center(
                  child: Container(
                    width: 210,
                    height: 210,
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
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: FittedBox(child: m.Text(amount, style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: Colors.white, shadows: [Shadow(color: Color(0xFF5B4308), blurRadius: 6, offset: Offset(0, 2))]))),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE98A), Color(0xFFF5C542), Color(0xFFE6C87A)]), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE6C87A))),
                  child: const Column(children: [
                    Icon(Icons.workspace_premium_rounded, size: 38, color: Color(0xFF8A6D1B)),
                    Text('AFFILIATION', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF8A6D1B), letterSpacing: 1)),
                    Text('Gagnez avec vos filleuls.', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF111111))),
                  ]),
                ),
                const SizedBox(height: 18),
                const Center(child: Text('1. PAYEZ VOTRE ACTIVATION', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF1E3A5F), letterSpacing: .4))),
                const SizedBox(height: 6),
                const Center(child: Text('⚡ Paiement automatique (API) • USD ou FC', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF16A34A)))),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                  _pay1('M-Pesa', const Color(0xFFE60000), 'assets/pay/mpesa.png'),
                  _pay1('Orange Money', const Color(0xFFFF7A00), 'assets/pay/orange.png'),
                  _pay1('Airtel Money', const Color(0xFFE40000), 'assets/pay/airtel.png'),
                  _pay1('Afrimoney', const Color(0xFF9F2272), 'assets/pay/afrimoney.png'),
                ]),
                const SizedBox(height: 20),
                const Center(child: Text('2. CODE D’ACTIVATION', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF1E3A5F), letterSpacing: .4))),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE6C87A)), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 12, offset: Offset(0, 5))]),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Row(children: [
                      Icon(Icons.vpn_key_rounded, color: Color(0xFFB8860B), size: 22),
                      SizedBox(width: 8),
                      Expanded(child: Text('Dès que votre paiement est confirmé, votre code d’activation arrive automatiquement ici (et dans vos notifications).', style: TextStyle(fontSize: 12.5, color: Color(0xFF334155), height: 1.35))),
                    ]),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _c,
                      textCapitalization: TextCapitalization.characters,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 3, color: Color(0xFF111111)),
                      decoration: InputDecoration(
                          filled: true,
                          fillColor: const Color(0xFFFFF8E1),
                          hintText: 'OFF-XXXXXXXX',
                          hintStyle: const TextStyle(fontSize: 18, letterSpacing: 2, color: Color(0xFFCBB26A)),
                          contentPadding: const EdgeInsets.symmetric(vertical: 16),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE6C87A))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE6C87A))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFB8860B), width: 2))),
                    ),
                    if (_got) const Padding(padding: EdgeInsets.only(top: 8), child: Text('✅ Paiement confirmé : votre code est rempli automatiquement.', style: TextStyle(color: Color(0xFF16A34A), fontSize: 12.5, fontWeight: FontWeight.w700))),
                    if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_err!, style: const TextStyle(color: kErr, fontSize: 13))),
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
}

/// Ouvre un profil déjà autorisé (après activation).
void enterProfile(BuildContext c, String p) {
  appState.setProfile(p);
  Navigator.pushAndRemoveUntil(c, fadeRoute(p == 'shop' ? const BoutiqueShell() : const HomeShell()), (_) => false);
}
