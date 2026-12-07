// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import 'core.dart';
import 'design.dart';
import 'shell.dart';

class _AuthFrame extends StatelessWidget {
  const _AuthFrame({required this.title, required this.subtitle, required this.children});
  final String title, subtitle;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Center(child: OffimoLogo(size: 72)),
                  const SizedBox(height: 22),
                  Text(title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800, color: kNavy)),
                  const SizedBox(height: 6),
                  Text(subtitle,
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.blueGrey.shade600)),
                  const SizedBox(height: 24),
                  ...children,
                ]),
              ),
            ),
          ),
        ),
      );
}

void _enter(BuildContext c) =>
    Navigator.pushAndRemoveUntil(c, fadeRoute(const ProfileChoiceScreen()), (_) => false);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController(), _pw = TextEditingController();
  bool _busy = false, _failed = false;

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    super.dispose();
  }

  String? _vId(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Saisissez votre e-mail ou nom d’utilisateur';
    return s.contains('@') ? vEmail(s) : vUser(s);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) {
      setState(() => _failed = true);
      return;
    }
    setState(() {
      _failed = false;
      _busy = true;
    });
    final err = await appState.signIn(_id.text.trim(), _pw.text);
    if (!mounted) return;
    if (err != null) {
      setState(() => _busy = false);
      showMsg(context, err, error: true);
      return;
    }
    _enter(context);
  }

  @override
  Widget build(BuildContext context) => _AuthFrame(
        title: 'Heureux de vous revoir',
        subtitle: 'Connectez-vous avec votre e-mail ou votre nom d’utilisateur.',
        children: [
          Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_failed) ...[
                const Banner2('Quelques champs demandent votre attention. Vérifiez-les puis réessayez.',
                    error: true),
                const SizedBox(height: 14),
              ],
              AppField('E-mail ou nom d’utilisateur', Icons.person_outline, _id,
                  validator: _vId, keyboard: TextInputType.emailAddress),
              const SizedBox(height: 14),
              AppField('Mot de passe', Icons.lock_outline, _pw,
                  password: true,
                  validator: (v) => (v == null || v.isEmpty) ? 'Saisissez votre mot de passe' : null,
                  action: TextInputAction.done),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                    onPressed: () => go(context, const ForgotScreen()),
                    child: const Text('Mot de passe oublié ?')),
              ),
              PButton('Se connecter', _submit, loading: _busy),
              const SizedBox(height: 10),
              TextButton(
                  onPressed: () => Navigator.pushReplacement(context, fadeRoute(const SignupScreen())),
                  child: const Text('Pas encore de compte ? S’inscrire')),
            ]),
          ),
        ],
      );
}

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupState();
}

class _SignupState extends State<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _u = TextEditingController(),
      _e = TextEditingController(),
      _p = TextEditingController(),
      _pw = TextEditingController(),
      _pw2 = TextEditingController(),
      _ref = TextEditingController();
  bool _ok = false, _busy = false, _tried = false, _taken = false;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in [_u, _e, _p, _pw, _pw2, _ref]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _form.currentState!.validate();
    if (!valid || !_ok) {
      setState(() => _tried = true);
      if (valid && !_ok) showMsg(context, 'Veuillez accepter les conditions pour continuer.', error: true);
      return;
    }
    setState(() => _busy = true);
    final err = await appState.signUp(
        name: _u.text.trim(), email: _e.text.trim(), phone: _p.text.trim(), password: _pw.text, ref: _ref.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err == 'CONFIRM') {
      Navigator.pushReplacement(context, fadeRoute(const LoginScreen()));
      showMsg(context, 'Compte créé. Confirmez votre adresse e-mail (lien reçu), puis connectez-vous.');
    } else if (err != null) {
      showMsg(context, err, error: true);
    } else {
      _enter(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strength = _pw.text.isEmpty
        ? 0.0
        : ((_pw.text.length >= 8 ? .4 : .15) +
            (RegExp(r'\d').hasMatch(_pw.text) ? .3 : 0) +
            (RegExp(r'[A-Z]').hasMatch(_pw.text) && RegExp(r'[^\w\s]').hasMatch(_pw.text) ? .3 : 0));
    return _AuthFrame(
      title: 'Créer votre compte',
      subtitle: 'Quelques informations suffisent pour commencer.',
      children: [
        Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AppField('Nom d’utilisateur', Icons.person_outline, _u,
                validator: (v) => vUser(v) ?? (_taken ? 'Ce nom d’utilisateur est déjà pris' : null),
                onChanged: (v) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 500), () async {
                    if (vUser(v) != null) return;
                    final free = await appState.usernameAvailable(v.trim());
                    if (mounted) {
                      setState(() => _taken = !free);
                      _form.currentState?.validate();
                    }
                  });
                }),
            const SizedBox(height: 14),
            AppField('Adresse e-mail', Icons.email_outlined, _e,
                validator: vEmail, keyboard: TextInputType.emailAddress),
            const SizedBox(height: 14),
            AppField('Téléphone (facultatif)', Icons.phone_outlined, _p,
                validator: vPhone, keyboard: TextInputType.phone),
            const SizedBox(height: 14),
            AppField('Mot de passe', Icons.lock_outline, _pw,
                password: true, validator: vPass, onChanged: (_) => setState(() {})),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                  value: strength,
                  minHeight: 5,
                  backgroundColor: kLine,
                  color: strength < .5 ? kErr : (strength < .9 ? kGold : const Color(0xFF2A9D8F))),
            ),
            const SizedBox(height: 14),
            AppField('Confirmer le mot de passe', Icons.lock_reset_outlined, _pw2,
                password: true,
                validator: (v) => v != _pw.text ? 'Les mots de passe ne correspondent pas' : null),
            const SizedBox(height: 14),
            AppField('Code de parrainage (facultatif)', Icons.card_giftcard_outlined, _ref,
                action: TextInputAction.done),
            const SizedBox(height: 6),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _ok,
              onChanged: (v) => setState(() => _ok = v ?? false),
              title: Text('J’accepte les conditions et la politique de confidentialité',
                  style: TextStyle(fontSize: 13, color: _tried && !_ok ? kErr : null)),
            ),
            const SizedBox(height: 8),
            PButton('S’inscrire', _submit, loading: _busy),
            const SizedBox(height: 10),
            TextButton(
                onPressed: () => Navigator.pushReplacement(context, fadeRoute(const LoginScreen())),
                child: const Text('Déjà un compte ? Se connecter')),
          ]),
        ),
      ],
    );
  }
}

class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});
  @override
  State<ForgotScreen> createState() => _ForgotState();
}

class _ForgotState extends State<ForgotScreen> {
  final _form = GlobalKey<FormState>();
  final _e = TextEditingController();
  bool _busy = false, _sent = false;

  @override
  void dispose() {
    _e.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final err = await appState.forgot(_e.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      showMsg(context, err, error: true);
    } else {
      setState(() => _sent = true);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthFrame(
        title: 'Mot de passe oublié',
        subtitle: 'Nous vous enverrons un lien pour en choisir un nouveau.',
        children: [
          if (_sent)
            const Banner2('Si un compte existe pour cette adresse, un e-mail de réinitialisation vient d’être envoyé.')
          else
            Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                AppField('Adresse e-mail', Icons.email_outlined, _e,
                    validator: vEmail, keyboard: TextInputType.emailAddress, action: TextInputAction.done),
                const SizedBox(height: 18),
                PButton('Envoyer le lien', _submit, loading: _busy),
              ]),
            ),
        ],
      );
}
