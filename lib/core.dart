// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

const kNavy = Color(0xFF17233D);
const kGold = Color(0xFFD9A441);
const kIvory = Color(0xFFF7F5F0);
const kLine = Color(0xFFE5E1D8);
const kErr = Color(0xFFB3402F);

String usd(double v) => '\$${v.toStringAsFixed(2)}';

ThemeData buildTheme({bool webFonts = true}) {
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c, width: w));
  final base = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: kIvory,
    colorScheme: ColorScheme.fromSeed(
        seedColor: kNavy, primary: kNavy, secondary: kGold, surface: const Color(0xFFFFFEFC)),
    appBarTheme: const AppBarTheme(
        backgroundColor: kIvory, foregroundColor: kNavy, elevation: 0, scrolledUnderElevation: 0),
    navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: kGold.withValues(alpha: .25),
        labelTextStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      border: b(kLine),
      enabledBorder: b(kLine),
      focusedBorder: b(kNavy, 1.5),
      errorBorder: b(kErr),
      focusedErrorBorder: b(kErr, 1.5),
    ),
  );
  return webFonts ? base.copyWith(textTheme: GoogleFonts.manropeTextTheme(base.textTheme)) : base;
}

/// Transition discrète : fondu + léger glissement.
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      pageBuilder: (_, __, ___) => page,
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      transitionsBuilder: (_, a, __, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: SlideTransition(
              position: Tween(begin: const Offset(0, .03), end: Offset.zero).animate(c),
              child: child),
        );
      },
    );

void go(BuildContext c, Widget page) => Navigator.push(c, fadeRoute(page));

void showMsg(BuildContext c, String text, {bool error = false}) {
  final m = ScaffoldMessenger.of(c);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: error ? kErr : kNavy,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    content: Row(children: [
      Icon(error ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(text)),
    ]),
  ));
}

// ───────────────────────── État (simulé, à remplacer par l'API) ─────────────────────────

class Tx {
  const Tx(this.label, this.amount, this.date, this.kind);
  final String label, kind; // kind : Dépôt, Retrait, Gain, Bonus
  final double amount;
  final DateTime date;
}

class AppState extends ChangeNotifier {
  String username = 'joueur';
  double deposit = 50, winnings = 120, bonus = 15;
  final List<Tx> txs = [
    Tx('Dépôt Mobile Money', 50, DateTime.now().subtract(const Duration(days: 3)), 'Dépôt'),
    Tx('Gain – Dames', 70, DateTime.now().subtract(const Duration(days: 2)), 'Gain'),
    Tx('Gain – Tournoi Ludo', 50, DateTime.now().subtract(const Duration(days: 1)), 'Gain'),
    Tx('Bonus affiliation G1', 15, DateTime.now().subtract(const Duration(hours: 9)), 'Bonus'),
  ];
  final List<String> notifs = [
    'Bienvenue sur OFFIMO ! Complétez votre profil.',
    'Le tournoi Dames du week-end ouvre ses inscriptions.',
    'Un filleul vient de rejoindre votre réseau.',
  ];
  double get total => deposit + winnings + bonus;

  String? addDeposit(double a) {
    if (a < 1) return 'Le montant minimum est de ${usd(1)}.';
    deposit += a;
    txs.insert(0, Tx('Dépôt', a, DateTime.now(), 'Dépôt'));
    notifs.insert(0, 'Dépôt de ${usd(a)} enregistré.');
    notifyListeners();
    return null;
  }

  String? withdraw(double a) {
    if (a < 5) return 'Le retrait minimum est de ${usd(5)}.';
    if (a > winnings) return 'Solde des gains insuffisant (${usd(winnings)} disponibles).';
    winnings -= a;
    txs.insert(0, Tx('Retrait', -a, DateTime.now(), 'Retrait'));
    notifs.insert(0, 'Demande de retrait de ${usd(a)} en cours.');
    notifyListeners();
    return null;
  }
}

final appState = AppState();

// ───────────────────────── Validation ─────────────────────────

String? vUser(String? v) {
  final s = (v ?? '').trim();
  if (s.length < 3) return 'Au moins 3 caractères';
  if (!RegExp(r'^[a-zA-Z0-9_.]+$').hasMatch(s)) return 'Lettres, chiffres, _ et . uniquement';
  return null;
}

String? vEmail(String? v) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return 'Saisissez votre adresse e-mail';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) return 'Adresse e-mail invalide';
  return null;
}

String? vPass(String? v) {
  final s = v ?? '';
  if (s.length < 8) return 'Minimum 8 caractères';
  if (!RegExp(r'\d').hasMatch(s)) return 'Ajoutez au moins un chiffre';
  return null;
}

String? vPhone(String? v) {
  final s = (v ?? '').replaceAll(RegExp(r'[\s+\-]'), '');
  if (s.isEmpty) return null;
  if (!RegExp(r'^\d{8,15}$').hasMatch(s)) return 'Numéro invalide';
  return null;
}

String? vAmount(String? v) {
  final a = double.tryParse((v ?? '').replaceAll(',', '.'));
  if (a == null || a <= 0) return 'Saisissez un montant valide';
  return null;
}

// ───────────────────────── Widgets communs ─────────────────────────

class OffimoLogo extends StatelessWidget {
  const OffimoLogo({super.key, this.size = 90});
  final double size;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(size * .22),
          child: Image.asset('assets/images/offimo_logo.jpg',
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.phone_iphone, size: size, color: kNavy)),
        ),
        const SizedBox(height: 5),
        Text('OFFIMO',
            style: TextStyle(
                fontSize: size * .25,
                fontWeight: FontWeight.w900,
                letterSpacing: size * .025,
                color: kNavy)),
        Text('mon bureau mobile', style: TextStyle(fontSize: size * .105, color: Colors.blueGrey)),
      ]);
}

class PButton extends StatelessWidget {
  const PButton(this.label, this.onTap, {super.key, this.outlined = false, this.loading = false, this.icon});
  final String label;
  final VoidCallback? onTap;
  final bool outlined, loading;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    final child = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: outlined ? kNavy : Colors.white))
        : Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 8)],
            Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
          ]);
    final cb = loading ? null : onTap;
    return SizedBox(
      height: 54,
      child: outlined
          ? OutlinedButton(
              onPressed: cb,
              style: OutlinedButton.styleFrom(
                  foregroundColor: kNavy, side: const BorderSide(color: kGold), shape: shape),
              child: child)
          : FilledButton(
              onPressed: cb,
              style: FilledButton.styleFrom(
                  backgroundColor: kNavy, foregroundColor: Colors.white, shape: shape),
              child: child),
    );
  }
}

class AppField extends StatefulWidget {
  const AppField(this.label, this.icon, this.ctrl,
      {super.key, this.validator, this.password = false, this.keyboard, this.action, this.onChanged});
  final String label;
  final IconData icon;
  final TextEditingController ctrl;
  final String? Function(String?)? validator;
  final bool password;
  final TextInputType? keyboard;
  final TextInputAction? action;
  final ValueChanged<String>? onChanged;
  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  bool _hide = true;
  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.ctrl,
        obscureText: widget.password && _hide,
        keyboardType: widget.keyboard,
        textInputAction: widget.action ?? TextInputAction.next,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: widget.validator,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          labelText: widget.label,
          prefixIcon: Icon(widget.icon),
          suffixIcon: widget.password
              ? IconButton(
                  tooltip: _hide ? 'Afficher' : 'Masquer',
                  icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _hide = !_hide))
              : null,
        ),
      );
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color});
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
            color: color ?? Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kLine)),
        child: child,
      );
}

class Banner2 extends StatelessWidget {
  const Banner2(this.text, {super.key, this.error = false});
  final String text;
  final bool error;
  @override
  Widget build(BuildContext context) {
    final c = error ? kErr : kNavy;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: c.withValues(alpha: .08), borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Icon(error ? Icons.error_outline : Icons.info_outline, color: c, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(color: c, fontSize: 13, height: 1.35))),
      ]),
    );
  }
}

/// Mise en page centrée, adaptée petits et grands écrans.
class Page2 extends StatelessWidget {
  const Page2({super.key, required this.children, this.max = 520});
  final List<Widget> children;
  final double max;
  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: max),
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: children),
        ),
      );
}

Future<void> copyText(BuildContext c, String t) async {
  await Clipboard.setData(ClipboardData(text: t));
  if (c.mounted) showMsg(c, 'Copié dans le presse-papiers.');
}
