import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

void main() => runApp(const OffimoApp());

class OffimoApp extends StatelessWidget {
  const OffimoApp({super.key});

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF17233D);
    const gold = Color(0xFFD9A441);
    return MaterialApp(
      title: 'OFFIMO',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F5F0),
        colorScheme: ColorScheme.fromSeed(seedColor: navy, primary: navy,
          secondary: gold, surface: const Color(0xFFFFFEFC)),
        textTheme: GoogleFonts.manropeTextTheme(),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF7F5F0),
          foregroundColor: navy, elevation: 0, centerTitle: false),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE5E1D8))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE5E1D8))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: navy, width: 1.5)),
        ),
      ),
      home: const OnboardingScreen(),
    );
  }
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
      body: 'Retrouvez vos jeux, votre espace personnel et votre réseau dans une expérience simple et élégante.',
      icon: Icons.phone_iphone_rounded,
      accent: Color(0xFF2A9D8F),
    ),
    _OnboardingSlide(
      eyebrow: 'JOUEZ AVEC STRATÉGIE',
      title: 'Le plaisir du jeu,\nà votre rythme.',
      body: 'Défiez vos amis aux Dames et au Ludo, participez aux tournois et suivez vos parties.',
      icon: Icons.grid_4x4_rounded,
      accent: Color(0xFFD9A441),
    ),
    _OnboardingSlide(
      eyebrow: 'UN ESPACE QUI VOUS RESSEMBLE',
      title: 'Votre activité,\nclaire et organisée.',
      body: 'Gérez votre profil, consultez votre historique et gardez votre espace OFFIMO à portée de main.',
      icon: Icons.account_balance_wallet_rounded,
      accent: Color(0xFF4776C8),
    ),
  ];

  void _finish() => Navigator.pushReplacement(context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()));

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
                      color: const Color(0xFF17233D).withOpacity(.65),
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
              Text('Réfléchis. Ose. Gagne.',
                style: TextStyle(color: const Color(0xFF9B7A3B).withOpacity(.9),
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
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(height: constraints.maxHeight * .025),
          Container(
            width: 250, height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                slide.accent.withOpacity(.18), slide.accent.withOpacity(.035), Colors.transparent
              ]),
            ),
            child: Stack(alignment: Alignment.center, children: [
              Container(width: 188, height: 188,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: slide.accent.withOpacity(.25), width: 1.4),
                )),
              Container(width: 148, height: 148,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(42),
                  boxShadow: [BoxShadow(color: slide.accent.withOpacity(.12),
                    blurRadius: 32, offset: const Offset(0, 14))],
                ),
                child: Icon(slide.icon, size: 72, color: slide.accent)),
              Positioned(right: 30, top: 38,
                child: Container(width: 38, height: 38,
                  decoration: BoxDecoration(color: const Color(0xFFFFFEFC),
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 12)]),
                  child: Icon(Icons.auto_awesome_rounded, color: const Color(0xFFD9A441), size: 20))),
              Positioned(left: 28, bottom: 42,
                child: Container(width: 46, height: 46,
                  decoration: BoxDecoration(color: const Color(0xFFFFFEFC),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 12)]),
                  child: Icon(Icons.check_rounded, color: slide.accent, size: 24))),
            ]),
          ),
          const SizedBox(height: 24),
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
          const SizedBox(height: 18),
        ],
      ),
    );
  });
}


class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24), child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(children: [
          const OffimoLogo(size: 118),
          const SizedBox(height: 28),
          Text('Bienvenue sur OFFIMO', textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800, color: const Color(0xFF17233D))),
          const SizedBox(height: 8),
          Text('Votre bureau mobile, partout avec vous.', textAlign: TextAlign.center,
            style: TextStyle(color: Colors.blueGrey.shade600)),
          const SizedBox(height: 32),
          _ActionButton(label: 'Se connecter', onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AuthScreen(isSignup: false)))),
          const SizedBox(height: 12),
          _ActionButton(label: 'Créer un compte', outlined: true, onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AuthScreen(isSignup: true)))),
          const SizedBox(height: 24),
          const Text('Réfléchis. Ose. Gagne.', style: TextStyle(
            color: Color(0xFF9B7A3B), fontWeight: FontWeight.w700, letterSpacing: 1.1)),
        ]),
      ),
    ))),
  );
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.isSignup});
  final bool isSignup;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}
class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  bool _obscure = true;
  bool _accepted = false;
  @override
  Widget build(BuildContext context) {
    final signup = widget.isSignup;
    return Scaffold(appBar: AppBar(title: Text(signup ? 'Inscription' : 'Connexion')),
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24), child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440), child: Form(key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const OffimoLogo(size: 76), const SizedBox(height: 22),
              Text(signup ? 'Créer votre compte' : 'Heureux de vous revoir',
                textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800, color: const Color(0xFF17233D))),
              const SizedBox(height: 24),
              if (signup) ...[
                TextFormField(decoration: const InputDecoration(labelText: "Nom d'utilisateur", prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Saisissez au moins 3 caractères' : null),
                const SizedBox(height: 14),
                TextFormField(keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Adresse e-mail', prefixIcon: Icon(Icons.email_outlined)),
                  validator: (v) => (v == null || !v.contains('@')) ? 'Adresse e-mail invalide' : null),
                const SizedBox(height: 14),
                TextFormField(keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Numéro de téléphone', prefixIcon: Icon(Icons.phone_outlined))),
                const SizedBox(height: 14),
              ] else ...[
                TextFormField(decoration: const InputDecoration(labelText: 'E-mail ou nom utilisateur', prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Ce champ est obligatoire' : null),
                const SizedBox(height: 14),
              ],
              TextFormField(obscureText: _obscure,
                decoration: InputDecoration(labelText: 'Mot de passe', prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure))),
                validator: (v) => (v == null || v.length < 8) ? '8 caractères minimum' : null),
              if (signup) ...[
                const SizedBox(height: 14),
                CheckboxListTile(contentPadding: EdgeInsets.zero, value: _accepted,
                  onChanged: (v) => setState(() => _accepted = v ?? false),
                  title: const Text("J'accepte les conditions et la politique de confidentialité", style: TextStyle(fontSize: 13))),
              ] else Align(alignment: Alignment.centerRight, child: TextButton(
                onPressed: () => _message('La récupération sera reliée au service backend.'),
                child: const Text('Mot de passe oublié ?'))),
              const SizedBox(height: 12),
              _ActionButton(label: signup ? "S'inscrire" : 'Se connecter', onTap: () {
                if (_form.currentState!.validate() && (!signup || _accepted)) {
                  _message('Écran prêt : connexion à relier à votre API sécurisée.');
                } else if (signup && !_accepted) _message('Veuillez accepter les conditions.');
              }),
              const SizedBox(height: 16),
              TextButton(onPressed: () => Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (_) => AuthScreen(isSignup: !signup))),
                child: Text(signup ? 'Déjà un compte ? Se connecter' : 'Pas encore de compte ? S’inscrire')),
            ])),
        ),
      ))));
  }
  void _message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
}

class OffimoLogo extends StatelessWidget {
  const OffimoLogo({super.key, this.size = 90});
  final double size;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    ClipRRect(borderRadius: BorderRadius.circular(size * .22),
      child: Image.asset('assets/images/offimo_logo.jpg', width: size, height: size,
        fit: BoxFit.cover, errorBuilder: (_, __, ___) => Icon(Icons.phone_iphone, size: size, color: const Color(0xFF17233D)))),
    const SizedBox(height: 5),
    Text('OFFIMO', style: TextStyle(fontSize: size * .25, fontWeight: FontWeight.w900,
      letterSpacing: size * .025, color: const Color(0xFF17233D))),
    Text('mon bureau mobile', style: TextStyle(fontSize: size * .105, color: Colors.blueGrey)),
  ]);
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.label, required this.onTap, this.outlined = false});
  final String label;
  final VoidCallback onTap;
  final bool outlined;
  @override
  Widget build(BuildContext context) => SizedBox(height: 54, child: outlined
    ? OutlinedButton(onPressed: onTap, style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF17233D), side: const BorderSide(color: Color(0xFFD9A441)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)))
    : FilledButton(onPressed: onTap, style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF17233D), foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))));
}
