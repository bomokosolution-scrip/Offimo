// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth.dart';
import 'core.dart';
import 'games.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _i = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appState.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Au retour de la page de paiement, on recharge les soldes.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) appState.refresh();
  }

  static const _titles = ['Accueil', 'Jeux', 'Réseau', 'Portefeuille', 'Plus'];

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      Dashboard(onTab: (i) => setState(() => _i = i)),
      const GamesHub(),
      const AffiliateTab(),
      const WalletTab(),
      const MoreTab(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_i], style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          ListenableBuilder(
            listenable: appState,
            builder: (_, __) => IconButton(
              tooltip: 'Notifications',
              icon: Badge(
                  isLabelVisible: appState.notifs.isNotEmpty,
                  label: Text('${appState.notifs.length}'),
                  child: const Icon(Icons.notifications_none_rounded)),
              onPressed: () => go(context, const NotificationsScreen()),
            ),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: KeyedSubtree(key: ValueKey(_i), child: pages[_i]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Accueil'),
          NavigationDestination(icon: Icon(Icons.sports_esports_outlined), selectedIcon: Icon(Icons.sports_esports_rounded), label: 'Jeux'),
          NavigationDestination(icon: Icon(Icons.hub_outlined), selectedIcon: Icon(Icons.hub_rounded), label: 'Réseau'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet_rounded), label: 'Portefeuille'),
          NavigationDestination(icon: Icon(Icons.menu_rounded), label: 'Plus'),
        ],
      ),
    );
  }
}

// ───────────────────────── Accueil ─────────────────────────

class _Bal extends StatelessWidget {
  const _Bal(this.label, this.value, this.icon, this.color);
  final String label;
  final double value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Panel(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 10),
            FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(usd(value), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
            Text(label, style: TextStyle(fontSize: 11.5, color: Colors.blueGrey.shade600)),
          ]),
        ),
      );
}

class TxTile extends StatelessWidget {
  const TxTile(this.t, {super.key});
  final Tx t;
  @override
  Widget build(BuildContext context) {
    final plus = t.amount >= 0;
    final d = t.date;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: (plus ? const Color(0xFF2A9D8F) : kErr).withValues(alpha: .12),
        child: Icon(plus ? Icons.south_west_rounded : Icons.north_east_rounded,
            size: 18, color: plus ? const Color(0xFF2A9D8F) : kErr),
      ),
      title: Text(t.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      subtitle: Text('${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} · ${t.kind}',
          style: const TextStyle(fontSize: 12)),
      trailing: Text('${plus ? '+' : '-'}${usd(t.amount.abs())}',
          style: TextStyle(fontWeight: FontWeight.w800, color: plus ? const Color(0xFF2A9D8F) : kErr)),
    );
  }
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key, required this.onTab});
  final ValueChanged<int> onTab;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) => Page2(children: [
          Text('Bonjour, ${appState.username} 👋',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kNavy)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: kNavy, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Solde total', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 6),
              Text(usd(appState.total),
                  style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: PButton('Dépôt', () => go(context, const MoneyScreen(deposit: true)), icon: Icons.add_rounded)),
                const SizedBox(width: 10),
                Expanded(child: PButton('Retrait', () => go(context, const MoneyScreen(deposit: false)), outlined: true, dark: true, icon: Icons.arrow_upward_rounded)),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            _Bal('Dépôt', appState.deposit, Icons.savings_outlined, const Color(0xFF4776C8)),
            const SizedBox(width: 10),
            _Bal('Gains', appState.winnings, Icons.emoji_events_outlined, kGold),
            const SizedBox(width: 10),
            _Bal('Bonus', appState.bonus, Icons.card_giftcard_outlined, const Color(0xFF2A9D8F)),
          ]),
          const SizedBox(height: 22),
          Row(children: [
            const Expanded(child: Text('Dernières transactions', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
            TextButton(onPressed: () => onTab(3), child: const Text('Tout voir')),
          ]),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(children: [for (final t in appState.txs.take(3)) TxTile(t)]),
          ),
        ]),
      );
}

// ───────────────────────── Portefeuille ─────────────────────────

class WalletTab extends StatefulWidget {
  const WalletTab({super.key});
  @override
  State<WalletTab> createState() => _WalletTabState();
}

class _WalletTabState extends State<WalletTab> {
  String _f = 'Tout';
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) {
          final list = appState.txs.where((t) => _f == 'Tout' || t.kind == _f).toList();
          return Page2(children: [
            Row(children: [
              Expanded(child: PButton('Dépôt', () => go(context, const MoneyScreen(deposit: true)), icon: Icons.add_rounded)),
              const SizedBox(width: 10),
              Expanded(child: PButton('Retrait', () => go(context, const MoneyScreen(deposit: false)), outlined: true, icon: Icons.arrow_upward_rounded)),
            ]),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final k in ['Tout', 'Dépôt', 'Retrait', 'Gain', 'Bonus'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(label: Text(k), selected: _f == k, onSelected: (_) => setState(() => _f = k)),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: list.isEmpty
                  ? const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Aucune transaction.')))
                  : Column(children: [for (final t in list) TxTile(t)]),
            ),
          ]);
        },
      );
}

class MoneyScreen extends StatefulWidget {
  const MoneyScreen({super.key, required this.deposit});
  final bool deposit;
  @override
  State<MoneyScreen> createState() => _MoneyState();
}

class _MoneyState extends State<MoneyScreen> {
  final _form = GlobalKey<FormState>();
  final _a = TextEditingController(), _phone = TextEditingController();
  String _m = 'Orange Money';
  bool _busy = false;

  @override
  void dispose() {
    _a.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final v = double.parse(_a.text.replaceAll(',', '.'));
    setState(() => _busy = true);
    if (widget.deposit) {
      final r = await appState.startDeposit(v);
      if (!mounted) return;
      setState(() => _busy = false);
      if (r.error != null) {
        showMsg(context, r.error!, error: true);
        return;
      }
      Navigator.pop(context);
      if (r.url == null) {
        showMsg(context, 'Dépôt enregistré (démo).');
      } else {
        showMsg(context, 'Finalisez le paiement dans la page qui s’ouvre. Votre solde sera mis à jour dès confirmation.');
        await launchUrl(Uri.parse(r.url!), mode: LaunchMode.externalApplication);
      }
      return;
    }
    final err = await appState.withdraw(v, _m, _phone.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      showMsg(context, err, error: true);
      return;
    }
    Navigator.pop(context);
    showMsg(context, 'Demande de retrait envoyée. Elle sera vérifiée puis traitée.');
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.deposit;
    return Scaffold(
      appBar: AppBar(title: Text(d ? 'Dépôt' : 'Retrait')),
      body: Page2(children: [
        Banner2(Backend.enabled ? (d ? 'Vous serez redirigé vers la page de paiement sécurisée. Le solde est crédité après confirmation.' : 'Les retraits sont vérifiés avant d’être versés.') : 'Mode démonstration : aucun paiement réel n’est effectué.'),
        const SizedBox(height: 18),
        if (!d) ...[
          Text('Disponible au retrait : ${usd(appState.winnings)} (solde des gains)',
              style: TextStyle(color: Colors.blueGrey.shade700)),
          const SizedBox(height: 12),
        ],
        Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AppField('Montant (USD)', Icons.payments_outlined, _a,
                validator: vAmount, keyboard: const TextInputType.numberWithOptions(decimal: true), action: TextInputAction.done),
            const SizedBox(height: 14),
            if (d)
              const Panel(
                child: Text(
                  'Vous choisirez votre moyen de paiement (Mobile Money, carte, etc.) sur la page de paiement sécurisée qui s’ouvre ensuite.',
                  style: TextStyle(fontSize: 13, height: 1.4),
                ),
              )
            else
              DropdownButtonFormField<String>(
                initialValue: _m,
                decoration: const InputDecoration(labelText: 'Réseau de réception', prefixIcon: Icon(Icons.account_balance_outlined)),
                items: const [
                  DropdownMenuItem(value: 'Orange Money', child: Text('Orange Money')),
                  DropdownMenuItem(value: 'M-Pesa', child: Text('M-Pesa')),
                  DropdownMenuItem(value: 'Airtel Money', child: Text('Airtel Money')),
                  DropdownMenuItem(value: 'Autre Mobile Money', child: Text('Autre Mobile Money')),
                ],
                onChanged: (v) => setState(() => _m = v ?? _m),
              ),
            if (!d) ...[
              const SizedBox(height: 14),
              AppField('Numéro de réception', Icons.phone_outlined, _phone,
                  validator: (v) => (v ?? '').trim().isEmpty ? 'Saisissez le numéro qui recevra l’argent' : vPhone(v),
                  keyboard: TextInputType.phone, action: TextInputAction.done),
            ],
            const SizedBox(height: 22),
            PButton(d ? 'Confirmer le dépôt' : 'Demander le retrait', _submit, loading: _busy),
          ]),
        ),
      ]),
    );
  }
}

// ───────────────────────── Réseau (affiliation) ─────────────────────────

class AffiliateTab extends StatelessWidget {
  const AffiliateTab({super.key});

  Widget _gen(String title, String sub, List<String> names) => Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
            Text('${names.length}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: kGold)),
          ]),
          Text(sub, style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade600)),
          const SizedBox(height: 8),
          if (names.isEmpty) const Text('Personne pour le moment.', style: TextStyle(fontSize: 13)),
          for (final n in names)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(radius: 15, backgroundColor: kNavy, child: Text(n[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12))),
              title: Text(n),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) {
          final code = appState.referralCode;
          final link = 'https://offimo.app/r/$code'; // TODO : remplacer par votre vrai domaine / lien profond
          final g1 = [for (final m in appState.network) if (m.gen == 1) m.username];
          final g2 = [for (final m in appState.network) if (m.gen == 2) m.username];
          return RefreshIndicator(
            onRefresh: appState.refresh,
            child: Page2(children: [
              Panel(
                color: kNavy,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Votre code de parrainage', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  SelectableText(code, style: const TextStyle(color: kGold, fontWeight: FontWeight.w800, fontSize: 28, letterSpacing: 2)),
                  const SizedBox(height: 4),
                  Text(link, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: PButton('Copier le code', () => copyText(context, code), icon: Icons.copy_rounded, outlined: true, dark: true)),
                    const SizedBox(width: 10),
                    Expanded(child: PButton('Copier le lien', () => copyText(context, link), icon: Icons.link_rounded)),
                  ]),
                ]),
              ),
              const SizedBox(height: 14),
              const Banner2('Vos amis saisissent ce code à l’inscription. Les commissions sont calculées par le serveur et créditées au solde Bonus.'),
              const SizedBox(height: 14),
              _gen('Génération 1', 'Personnes parrainées directement par vous', g1),
              const SizedBox(height: 12),
              _gen('Génération 2', 'Personnes parrainées par vos filleuls', g2),
            ]),
          );
        },
      );
}

// ───────────────────────── Plus ─────────────────────────

class MoreTab extends StatelessWidget {
  const MoreTab({super.key});
  Widget _t(BuildContext c, IconData i, String t, Widget p) => ListTile(
        leading: Icon(i, color: kNavy),
        title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => go(c, p),
      );
  @override
  Widget build(BuildContext context) => Page2(children: [
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(children: [
            _t(context, Icons.notifications_none_rounded, 'Notifications', const NotificationsScreen()),
            _t(context, Icons.support_agent_rounded, 'Assistance', const SupportScreen()),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: kErr),
              title: const Text('Se déconnecter', style: TextStyle(fontWeight: FontWeight.w700, color: kErr)),
              onTap: () async {
                await appState.signOut();
                if (context.mounted) Navigator.pushAndRemoveUntil(context, fadeRoute(const LoginScreen()), (_) => false);
              },
            ),
          ]),
        ),
      ]);
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: ListenableBuilder(
          listenable: appState,
          builder: (_, __) => Page2(children: [
            if (appState.notifs.isEmpty)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: Text('Rien de nouveau pour le moment.'))),
            for (final n in appState.notifs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(child: Row(children: [
                  const Icon(Icons.circle, size: 9, color: kGold),
                  const SizedBox(width: 12),
                  Expanded(child: Text(n)),
                ])),
              ),
          ]),
        ),
      );
}

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});
  @override
  State<SupportScreen> createState() => _SupportState();
}

class _SupportState extends State<SupportScreen> {
  final _m = TextEditingController();
  @override
  void dispose() {
    _m.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Assistance')),
        body: Page2(children: [
          const ExpansionTile(title: Text('Comment fonctionne le retrait ?'), children: [
            Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 12), child: Text('Seul le solde des gains est retirable. La demande est vérifiée puis traitée par notre équipe.')),
          ]),
          const ExpansionTile(title: Text('Comment parrainer un ami ?'), children: [
            Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 12), child: Text('Partagez votre lien personnel depuis l’onglet Réseau.')),
          ]),
          const SizedBox(height: 14),
          TextField(controller: _m, minLines: 4, maxLines: 6, decoration: const InputDecoration(labelText: 'Votre message')),
          const SizedBox(height: 14),
          PButton('Envoyer', () {
            if (_m.text.trim().length < 10) {
              showMsg(context, 'Décrivez votre demande en au moins 10 caractères.', error: true);
              return;
            }
            // TODO : envoyer au service d'assistance via le backend.
            _m.clear();
            showMsg(context, 'Message envoyé. Nous vous répondrons rapidement.');
          }),
        ]),
      );
}
