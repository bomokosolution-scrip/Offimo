// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/services.dart';

import 'i18n.dart';
import 'state.dart';

export 'state.dart';
export 'i18n.dart';

/// Texte qui se traduit automatiquement (Français / English / Lingala).
class Text extends StatelessWidget {
  const Text(this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow, this.softWrap});
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  @override
  Widget build(BuildContext context) => m.Text(tr(data), style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow, softWrap: softWrap);
}

Color surfaceOf(BuildContext c) => Theme.of(c).colorScheme.surface;
Color inkOf(BuildContext c) => Theme.of(c).colorScheme.onSurface;
Color lineOf(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? const Color(0xFF2A3550) : kLine;

const kNavy = Color(0xFF17233D);
const kGold = Color(0xFFD9A441);
const kIvory = Color(0xFFF7F5F0);
const kLine = Color(0xFFE5E1D8);
const kErr = Color(0xFFB3402F);

String usd(double v) {
  if (appState.showFc) {
    final n = (v * appState.fcRate).round().toString();
    return '${n.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ')} FC';
  }
  return '\$${v.toStringAsFixed(2)}';
}

ThemeData buildTheme({bool webFonts = true, bool dark = false}) {
  if (dark) return _darkTheme();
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
  return base.copyWith(textTheme: base.textTheme.apply(fontFamily: 'Manrope'));
}

ThemeData _darkTheme() {
  const bg = Color(0xFF0F1626), sf = Color(0xFF182238), ln = Color(0xFF2A3550);
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c, width: w));
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    colorScheme: ColorScheme.fromSeed(seedColor: kGold, brightness: Brightness.dark, primary: kGold, onPrimary: kNavy, secondary: kGold, surface: sf),
    appBarTheme: const AppBarTheme(backgroundColor: bg, foregroundColor: Colors.white, elevation: 0, scrolledUnderElevation: 0),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: sf,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      border: b(ln),
      enabledBorder: b(ln),
      focusedBorder: b(kGold, 1.5),
      errorBorder: b(kErr),
      focusedErrorBorder: b(kErr, 1.5),
    ),
  );
  return base.copyWith(textTheme: base.textTheme.apply(fontFamily: 'Manrope'));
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
  const OffimoLogo({super.key, this.size = 90, this.tagline = true});
  final double size;
  final bool tagline;
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        CustomPaint(size: Size(size, size), painter: _MarkPainter()),
        SizedBox(height: size * .04),
        Text('OFFIMO',
            style: TextStyle(
                fontSize: size * .29,
                fontWeight: FontWeight.w900,
                letterSpacing: size * .036,
                color: Colors.black)),
        if (tagline)
          Text('mon bureau mobile',
              style: TextStyle(fontSize: size * .12, color: const Color(0xFF94A3B8))),
      ]);
}

/// Pastille du logo seule (sans le texte OFFIMO).
class OffimoMark extends StatelessWidget {
  const OffimoMark({super.key, this.size = 46});
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size), painter: _MarkPainter());
}

/// Logo : anneau vert/bleu, téléphone, personnage (d'après la maquette).
class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 110;
    final center = Offset(55 * k, 55 * k);
    final ringR = 46 * k, th = 17 * k;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = th
      ..shader = const SweepGradient(
        colors: [Color(0xFF00C853), Color(0xFF2962FF), Color(0xFF00C853)],
      ).createShader(Rect.fromCircle(center: center, radius: ringR));
    canvas.drawCircle(center, ringR - th / 2, ring);
    final phone = RRect.fromRectAndRadius(
        Rect.fromLTWH(26 * k, 4 * k, 58 * k, 82 * k), Radius.circular(12 * k));
    canvas.drawRRect(phone, Paint()..color = Colors.white);
    canvas.drawRRect(
        phone,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * k
          ..color = const Color(0xFF111111));
    // personnage (viewBox 50×40 → 28 px, posé en 38,52)
    final u = 28 * k / 50;
    Offset p(double x, double y) => Offset((38 * k) + x * u, (52 * k) + y * u);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * u
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.black;
    canvas.drawCircle(p(17, 10), 4.5 * u, Paint()..color = Colors.white);
    canvas.drawCircle(p(17, 10), 4.5 * u, line);
    final body = Path()
      ..moveTo(p(12, 16).dx, p(12, 16).dy)
      ..lineTo(p(12, 32).dx, p(12, 32).dy)
      ..lineTo(p(22, 32).dx, p(22, 32).dy)
      ..lineTo(p(22, 28).dx, p(22, 28).dy)
      ..lineTo(p(14, 28).dx, p(14, 28).dy)
      ..lineTo(p(14, 16).dx, p(14, 16).dy);
    canvas.drawPath(body, line);
    final seat = Path()
      ..moveTo(p(22, 22).dx, p(22, 22).dy)
      ..lineTo(p(35, 22).dx, p(35, 22).dy)
      ..lineTo(p(32, 28).dx, p(32, 28).dy)
      ..lineTo(p(22, 28).dx, p(22, 28).dy);
    canvas.drawPath(seat, line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class PButton extends StatelessWidget {
  const PButton(this.label, this.onTap, {super.key, this.outlined = false, this.loading = false, this.icon, this.dark = false});
  final String label;
  final VoidCallback? onTap;
  final bool outlined, loading, dark;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    final child = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: outlined && !dark ? kNavy : Colors.white))
        : Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 8)],
            Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.w800)))),
          ]);
    final cb = loading ? null : onTap;
    return SizedBox(
      height: 54,
      child: outlined
          ? OutlinedButton(
              onPressed: cb,
              style: OutlinedButton.styleFrom(
                  foregroundColor: dark ? Colors.white : inkOf(context), side: const BorderSide(color: kGold), shape: shape),
              child: child)
          : FilledButton(
              onPressed: cb,
              style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).brightness == Brightness.dark ? kGold : kNavy,
                  foregroundColor: Theme.of(context).brightness == Brightness.dark ? kNavy : Colors.white,
                  shape: shape),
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
        validator: widget.validator == null ? null : (v) {
          final r = widget.validator!(v);
          return r == null ? null : tr(r);
        },
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          labelText: tr(widget.label),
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
            color: color ?? surfaceOf(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: lineOf(context))),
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

/// Modèles de plateau (chacun choisit le sien avant de jouer).
class BoardTheme {
  const BoardTheme(this.name, this.dark, this.light);
  final String name;
  final Color dark, light;
}

const kBoards = [
  BoardTheme('Classique', Color(0xFF8B5A2B), Color(0xFFF1DFC0)),
  BoardTheme('Ébène', Color(0xFF3E3E3E), Color(0xFFD9D9D9)),
  BoardTheme('Vert', Color(0xFF2E7D4F), Color(0xFFE8F3E3)),
  BoardTheme('Bleu', Color(0xFF2F5D9E), Color(0xFFDCE8F7)),
];
