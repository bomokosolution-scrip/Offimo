// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart' hide Text;

import 'auth.dart';
import 'boutique.dart';
import 'core.dart';
import 'design.dart';
import 'push.dart';
import 'shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Backend.init();
  await appState.loadPrefs();
  await Push.init();
  runApp(const OffimoApp());
}

class OffimoApp extends StatelessWidget {
  const OffimoApp({super.key, this.webFonts = true});
  final bool webFonts;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: appState,
      builder: (_, __) => MaterialApp(
        title: 'OFFIMO',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(webFonts: webFonts),
        darkTheme: buildTheme(dark: true),
        themeMode: appState.dark ? ThemeMode.dark : ThemeMode.light,
        home: SplashScreen(next: Backend.signedIn ? (appState.profile == 'shop' ? const BoutiqueShell() : const HomeShell()) : const OnboardingScreen()),
      ));
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;
  final _slides = const [
    _OnboardingSlide(
      eyebrow: 'VOTRE BUREAU, PARTOUT',
      title: 'Tout commence\nsur votre téléphone.',
      body: 'Retrouvez votre portefeuille, votre réseau d’affiliation et votre boutique dans une expérience simple et élégante.',
      icon: Icons.phone_iphone_rounded,
      accent: Color(0xFF2A9D8F),
    ),
    _OnboardingSlide(
      eyebrow: 'AFFILIATION ET BOUTIQUE',
      title: 'Développez votre réseau,\nvendez à votre rythme.',
      body: 'Invitez vos proches, gagnez sur 3 générations et découvrez des produits digitaux dans la boutique OFFIMO.',
      icon: Icons.hub_rounded,
      accent: Color(0xFFD9A441),
    ),
    _OnboardingSlide(
      eyebrow: 'UN ESPACE QUI VOUS RASSEMBLE',
      title: 'Votre activité,\nclaire et organisée.',
      body: 'Gérez votre profil, consultez votre historique et gardez votre espace OFFIMO à portée de main.',
      icon: Icons.account_balance_wallet_rounded,
      accent: Color(0xFF4776C8),
    ),
  ];

  void _finish() => Navigator.pushReplacement(context, fadeRoute(const WelcomeScreen()));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 22),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const OffimoLogo(size: 54),
                  TextButton(
                    onPressed: _finish,
                    child: Text('Passer', style: TextStyle(
                      color: const Color(0xFF17233D).withValues(alpha: .65),
                      fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => _OnboardingPage(slide: _slides[i]),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length, (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == _index ? 26 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == _index ? const Color(0xFFD9A441) : const Color(0xFFD9DDE3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                )),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: FilledButton(
                  onPressed: () {
                    if (last) {
                      _finish();
                    } else {
                      _controller.nextPage(duration: const Duration(milliseconds: 420),
                          curve: Curves.easeInOutCubic);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF17233D),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(last ? 'Découvrir OFFIMO' : 'Continuer',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(width: 10),
                    const Icon(Icons.arrow_forward_rounded, size: 19),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              Text('Travail • Gain • Réussite',
                style: TextStyle(color: const Color(0xFF9B7A3B).withValues(alpha: .9),
                  fontWeight: FontWeight.w700, letterSpacing: 1.1, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({required this.eyebrow, required this.title,
    required this.body, required this.icon, required this.accent});
  final String eyebrow, title, body;
  final IconData icon;
  final Color accent;
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.slide});
  final _OnboardingSlide slide;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final s = (constraints.maxHeight * .36 / 250).clamp(.55, 1.0).toDouble();
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Center(
       child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
         width: constraints.maxWidth,
         child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 250 * s, height: 250 * s,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                slide.accent.withValues(alpha: .18), slide.accent.withValues(alpha: .035), Colors.transparent
              ]),
            ),
            child: Transform.scale(scale: s, child: SizedBox(width: 250, height: 250, child: Stack(alignment: Alignment.center, children: [
              Container(width: 188, height: 188,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: slide.accent.withValues(alpha: .25), width: 1.4),
                )),
              Container(width: 148, height: 148,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(42),
                  boxShadow: [BoxShadow(color: slide.accent.withValues(alpha: .12),
                    blurRadius: 32, offset: const Offset(0, 14))],
                ),
                child: Icon(slide.icon, size: 72, color: slide.accent)),
              Positioned(right: 30, top: 38,
                child: Container(width: 38, height: 38,
                  decoration: BoxDecoration(color: const Color(0xFFFFFEFC),
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 12)]),
                  child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFD9A441), size: 20))),
              Positioned(left: 28, bottom: 42,
                child: Container(width: 46, height: 46,
                  decoration: BoxDecoration(color: const Color(0xFFFFFEFC),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 12)]),
                  child: Icon(Icons.check_rounded, color: slide.accent, size: 24))),
            ]))),
          ),
          const SizedBox(height: 20),
          Text(slide.eyebrow, textAlign: TextAlign.center,
            style: TextStyle(color: slide.accent, fontSize: 11,
              letterSpacing: 1.8, fontWeight: FontWeight.w800)),
          const SizedBox(height: 15),
          Text(slide.title, textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF17233D), fontSize: 30,
              height: 1.18, fontWeight: FontWeight.w800, letterSpacing: -.7)),
          const SizedBox(height: 15),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(slide.body, textAlign: TextAlign.center,
              style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 15,
                height: 1.65, fontWeight: FontWeight.w500)),
          ),
        ],
         ),
        ),
       ),
      ),
    );
  });
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(children: [
                  const OffimoLogo(size: 118),
                  const SizedBox(height: 28),
                  Text('Bienvenue sur OFFIMO',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: kNavy)),
                  const SizedBox(height: 8),
                  Text('Votre bureau mobile, partout avec vous.',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.blueGrey.shade600)),
                  const SizedBox(height: 32),
                  SizedBox(width: double.infinity, child: PButton('Se connecter', () => go(context, const LoginScreen()))),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: PButton('Créer un compte', () => go(context, const SignupScreen()), outlined: true)),
                  const SizedBox(height: 24),
                  const Text('Travail • Gain • Réussite',
                      style: TextStyle(color: Color(0xFF9B7A3B), fontWeight: FontWeight.w700, letterSpacing: 1.1)),
                ]),
              ),
            ),
          ),
        ),
      );
}
