// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:url_launcher/url_launcher.dart';

import 'assistant.dart';
import 'auth.dart';
import 'core.dart';
import 'games.dart';
import 'online.dart';
import 'push.dart';
import 'design.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.tab = 0, this.open});
  final int tab;
  final Widget? open;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  late int _i = widget.tab;
  final _key = GlobalKey<ScaffoldState>();
  Timer? _beat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appState.refresh();
    Push.register();
    if (widget.open != null) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) go(context, widget.open!); });
    _beat = Timer.periodic(const Duration(seconds: 150), (_) => appState.refresh());
  }

  @override
  void dispose() {
    _beat?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Au retour de la page de paiement, on recharge les soldes.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) appState.refresh();
  }

  void _tap(int i) {
    if (i == 2) {
      go(context, const SupportScreen());
    } else {
      setState(() => _i = i);
    }
  }

  bool get _aff => appState.profile == 'aff';
  List<String> get _titles => ['', _aff ? 'Réseau' : 'Tournois', '', _aff ? 'Portefeuille' : 'Amis', 'Profil'];

  @override
  Widget build(BuildContext context) {
    final sc = _scaffold(context);
    return (_aff && appState.dark) ? Theme(data: buildTheme(webFonts: false), child: sc) : sc;
  }

  Widget _scaffold(BuildContext context) {
    final pages = <Widget>[
      _aff ? const AffDashboard() : const Dashboard(),
      _aff ? const AffiliateTab() : const TournamentsScreen(embedded: true),
      const SizedBox.shrink(),
      _aff ? const WalletTab() : const FriendsTab(),
      const ProfileTab(),
    ];
    return Scaffold(
      key: _key,
      drawer: const _AppDrawer(),
      appBar: AppBar(
        backgroundColor: surfaceOf(context),
        leading: IconButton(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu_rounded, size: 28),
            onPressed: () => _key.currentState?.openDrawer()),
        centerTitle: true,
        title: Text(_titles[_i], style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          ListenableBuilder(
            listenable: appState,
            builder: (_, __) => IconButton(
              tooltip: 'Notifications',
              icon: Badge(
                  isLabelVisible: appState.unread > 0,
                  label: Text('${appState.unread}'),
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
      bottomNavigationBar: _BottomNav(index: _i, onTap: _tap, aff: _aff),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onTap, this.aff = true});
  final bool aff;
  final int index;
  final ValueChanged<int> onTap;

  Widget _item(int i, IconData ic, String label) {
    final on = index == i;
    final col = on ? (appState.dark ? kGold : kNavy) : const Color(0xFF94A3B8);
    return Expanded(
      child: InkWell(
        onTap: () => onTap(i),
        child: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(children: [
            Icon(ic, color: col, size: 24),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: col)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        color: surfaceOf(context),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 84,
            child: Stack(children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 62,
                child: Container(
                  decoration: BoxDecoration(
                      color: surfaceOf(context), border: Border(top: BorderSide(color: lineOf(context)))),
                  child: Row(children: [
                    _item(0, Icons.home_rounded, 'Accueil'),
                    aff ? _item(1, Icons.hub_rounded, 'Réseau') : _item(1, Icons.emoji_events_rounded, 'Tournoi'),
                    const Expanded(child: SizedBox()),
                    aff ? _item(3, Icons.account_balance_wallet_rounded, 'Portefeuille') : _item(3, Icons.groups_rounded, 'Amis'),
                    _item(4, Icons.person_rounded, 'Profil'),
                  ]),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 84,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    onTap: () => onTap(2),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: const Color(0xFF059669),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .15), blurRadius: 8)],
                        ),
                        child: const Icon(Icons.headset_mic_rounded, color: Colors.white, size: 25),
                      ),
                      const SizedBox(height: 4),
                      const Text('Service Client',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF059669))),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer();
  Widget _t(BuildContext c, IconData i, String t, Widget Function() p) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          tileColor: Theme.of(c).brightness == Brightness.dark ? const Color(0xFF182238) : const Color(0xFFF8FAFC),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          leading: Icon(i, color: inkOf(c)),
          title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          onTap: () {
            Navigator.pop(c);
            go(c, p());
          },
        ),
      );
  Widget _h(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 0, 8),
        child: Text(t, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1, color: Color(0xFF94A3B8))),
      );

  @override
  Widget build(BuildContext context) => Drawer(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: appState,
            builder: (_, __) => ListView(padding: const EdgeInsets.all(16), children: [
              const Text('Menu', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFFFF4DC), borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    CircleAvatar(radius: 24, backgroundColor: kNavy, child: m.Text(appState.username.isEmpty ? '?' : appState.username[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Mon compte', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF111111))),
                        const Text('Profil Affiliation • 👑 Premium', style: TextStyle(fontSize: 12, color: Color(0xFF7A5200), fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  m.Text('Solde : ${usd(appState.bonus)}', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF111111))),
                  m.Text('Taux : 1 \$ = ${fcFmt(appState.fcRate)} FC', style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
                ]),
              ),
              const SizedBox(height: 10),
              ListTile(
                tileColor: const Color(0xFFFFF4DC),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                leading: const Icon(Icons.swap_horiz_rounded, color: Color(0xFF111111)),
                title: const Text('Changer de profil', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF111111))),
                onTap: () => Navigator.pushAndRemoveUntil(context, fadeRoute(const ProfileChoiceScreen()), (_) => false),
              ),
              _h('MON ACTIVITÉ'),
              _t(context, Icons.groups_rounded, 'Équipe', () => const _Framed('Équipe', FriendsTab())),
              _t(context, Icons.account_balance_wallet_rounded, 'Finance', () => const _Framed('Finance', WalletTab())),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  tileColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF182238) : const Color(0xFFF8FAFC),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  leading: Icon(Icons.share_rounded, color: inkOf(context)),
                  title: const Text('Partager mon lien', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  onTap: () {
                    Navigator.pop(context);
                    showShareLink(context, 'https://offimo.app/r/${appState.referralCode}', appState.referralCode);
                  },
                ),
              ),
              _t(context, Icons.notifications_none_rounded, 'Notifications', () => const NotificationsScreen()),
              _h('AIDE'),
              _t(context, Icons.smart_toy_rounded, 'Assistant OFFIMO', () => const AssistantScreen()),
              _t(context, Icons.support_agent_rounded, 'Nous contacter', () => const SupportScreen()),
              const Padding(padding: EdgeInsets.only(left: 6, bottom: 8), child: Text('Service client et communauté', style: TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)))),
              _t(context, Icons.info_outline_rounded, 'À propos d’OFFIMO', () => const AboutScreen()),
              const SizedBox(height: 6),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: const Icon(Icons.logout_rounded, color: kErr),
                title: const Text('Se déconnecter', style: TextStyle(fontWeight: FontWeight.w700, color: kErr)),
                onTap: () => _logout(context),
              ),
              const SizedBox(height: 10),
              const Center(child: Text('OFFIMO • Travail • Gain • Réussite', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)))),
            ]),
          ),
        ),
      );
}

Future<void> _logout(BuildContext context) async {
  await appState.signOut();
  if (context.mounted) Navigator.pushAndRemoveUntil(context, fadeRoute(const LoginScreen()), (_) => false);
}

class _Framed extends StatelessWidget {
  const _Framed(this.title, this.child);
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))), body: child);
}

// ───────────────────────── Accueil ─────────────────────────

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
  const Dashboard({super.key});

  Widget _quick(BuildContext c, IconData i, String t, String sub, Widget p) => Expanded(
        child: GestureDetector(
          onTap: () => go(c, p),
          child: Container(
            height: 112,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: surfaceOf(c),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Icon(i, color: inkOf(c), size: 26),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF0F172A))),
                Text(sub, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              ]),
            ]),
          ),
        ),
      );

  Widget _gold(String t, IconData i, VoidCallback f) => Expanded(
        child: SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: f,
            icon: Icon(i, size: 18),
            label: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
            style: FilledButton.styleFrom(
                backgroundColor: kGold,
                foregroundColor: const Color(0xFF0F172A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) => Page2(children: [
          const Center(child: OffimoLogo(size: 96)),
          const SizedBox(height: 4),
          Center(
            child: Text('${tr('Bonjour')} ${appState.username}',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: inkOf(context))),
          ),
          const SizedBox(height: 12),
          _BalanceCard(onDeposit: () => go(context, const MoneyScreen(deposit: true))),
          const SizedBox(height: 12),
          const AssistantCard(),
          const SizedBox(height: 12),
          _BoardCard(onPlay: () => go(context, const _Framed('Jeux', GamesHub()))),
          const SizedBox(height: 12),
          Row(children: [
            _gold('Jouer avec un ami', Icons.people_alt_rounded,
                () => go(context, const FriendsScreen())),
            const SizedBox(width: 10),
            _gold('Tournois', Icons.emoji_events_rounded, () => go(context, const TournamentsScreen())),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _quick(context, Icons.north_east_rounded, 'Retrait', 'Retirer mes gains', const MoneyScreen(deposit: false)),
            const SizedBox(width: 10),
            _quick(context, Icons.add_card_rounded, 'Dépôt', 'Recharger', const MoneyScreen(deposit: true)),
            const SizedBox(width: 10),
            _quick(context, Icons.receipt_long_rounded, 'Finance', 'Privé, que vous', const _Framed('Finance', WalletTab())),
          ]),
        ]),
      );
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.onDeposit});
  final VoidCallback onDeposit;
  Widget _mini(String l, double v) => Expanded(
        child: Column(children: [
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(usd(v), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14))),
          Text(l, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 10.5)),
        ]),
      );
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF5B301), Color(0xFFF97316)]),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 14, offset: const Offset(0, 6))]),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('👑 Affiliation • Solde disponible',
                    style: TextStyle(color: Color(0xCCFFFFFF), fontWeight: FontWeight.w700, fontSize: 12.5)),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(usd(appState.total),
                      style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
                ),
              ]),
            ),
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), shape: BoxShape.circle),
              child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 24),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _mini('Dépôt', appState.deposit),
            _mini('Gains', appState.winnings),
            _mini('Bonus', appState.bonus),
            TextButton(
              onPressed: onDeposit,
              style: TextButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0F172A),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
              child: const Text('+ Dépôt', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
            ),
          ]),
        ]),
      );
}

class _BoardCard extends StatelessWidget {
  const _BoardCard({required this.onPlay});
  final VoidCallback onPlay;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: surfaceOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 12, offset: const Offset(0, 4))]),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Jeu de dames', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(20)),
              child: const Text('● EN LIGNE',
                  style: TextStyle(color: Color(0xFF059669), fontSize: 10, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onPlay,
            child: AspectRatio(
              aspectRatio: 646 / 630,
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('assets/images/damier_profil.jpg', fit: BoxFit.cover, filterQuality: FilterQuality.medium)),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: PButton('Jouer maintenant', onPlay, icon: Icons.play_arrow_rounded),
          ),
        ]),
      );
}

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) => Page2(children: [
          Center(
            child: CircleAvatar(
              radius: 38,
              backgroundColor: kNavy,
              child: Text(appState.username.isEmpty ? '?' : appState.username[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: 10),
          Center(child: Text(appState.username, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
          const SizedBox(height: 18),
          Panel(
            child: Column(children: [
              _row('Solde total', usd(appState.total)),
              Row(children: [
            Expanded(child: _row('Code de parrainage', appState.referralCode)),
            IconButton(tooltip: 'Copier', visualDensity: VisualDensity.compact, icon: const Icon(Icons.copy_rounded, size: 19), onPressed: () => copyText(context, appState.referralCode)),
          ]),
              _row('Filleuls', '${appState.network.length}'),
              _row('Profil activé', appState.activated ? 'Oui ✓ · Premium' : 'Non'),
              _row('Taux du réseau', '1 \$ = ${fcFmt(appState.fcRate)} CDF'),
            ]),
          ),
          const SizedBox(height: 10),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
              title: const Text('Afficher les montants en Francs Congolais', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              subtitle: Text('Taux : 1 \$ = ${appState.fcRate.round()} FC', style: const TextStyle(fontSize: 12)),
              value: appState.showFc,
              onChanged: appState.setShowFc,
            ),
          ),
          const SizedBox(height: 10),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: SwitchListTile(
              title: const Text('Mode sombre', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              secondary: const Icon(Icons.dark_mode_rounded),
              value: appState.dark,
              onChanged: appState.setDark,
            ),
          ),
          const SizedBox(height: 10),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Langue', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final l in const [('fr', 'Français'), ('en', 'English'), ('ln', 'Lingala'), ('sw', 'Kiswahili')])
                  ChoiceChip(label: m.Text(l.$2), selected: appState.lang == l.$1, onSelected: (_) => appState.setLang(l.$1)),
              ]),
            ]),
          ),
          const SizedBox(height: 10),
          if (appState.isAdmin) ...[
            const SizedBox(height: 10),
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: ListTile(
                leading: Icon(Icons.admin_panel_settings_rounded, color: inkOf(context)),
                title: const Text('Administration : retraits', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => go(context, const AdminScreen()),
              ),
            ),
          ],
          const SizedBox(height: 14),
          const MoreTab(),
        ]),
      );
  Widget _row(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Expanded(child: Text(a, style: const TextStyle(color: Color(0xFF64748B)))),
          Text(b, style: const TextStyle(fontWeight: FontWeight.w800)),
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
  static const _gold = Color(0xFFF5B301);

  Future<void> _toShop() async {
    final ctl = TextEditingController();
    final v = await showDialog<double>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Envoyer vers la Boutique'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          m.Text('Solde disponible : ${usd(appState.bonus)}', style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 10),
          TextField(controller: ctl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Montant (USD)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(d, double.tryParse(ctl.text.replaceAll(',', '.'))), child: const Text('Envoyer')),
        ],
      ),
    );
    ctl.dispose();
    if (v == null || !mounted) return;
    final err = await appState.sendToShop(v);
    if (!mounted) return;
    showMsg(context, err ?? 'Montant envoyé vers votre solde Boutique.', error: err != null);
  }

  bool _match(Tx t) {
    if (_f == 'Tout') return t.kind == 'Bonus' || t.kind == 'Gain' || t.kind == 'Retrait' || t.kind == 'Boutique';
    if (_f == 'Gain') return t.kind == 'Bonus' || t.kind == 'Gain';
    return t.kind == _f;
  }

  Widget _row(Tx t) {
    final plus = t.amount >= 0;
    final d = t.date;
    final act = t.label.toLowerCase().contains('activation');
    final col = t.kind == 'Retrait' ? kErr : (t.kind == 'Boutique' ? const Color(0xFF7C3AED) : const Color(0xFF16A34A));
    final icon = act || t.kind == 'Bonus' ? Icons.card_giftcard_rounded : (t.kind == 'Retrait' ? Icons.arrow_upward_rounded : (t.kind == 'Boutique' ? Icons.storefront_rounded : Icons.trending_up_rounded));
    final date = '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: surfaceOf(context), borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Row(children: [
        CircleAvatar(backgroundColor: col.withValues(alpha: .13), child: Icon(icon, color: col, size: 20)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            m.Text(act ? 'Activation Premium 15 \$ · Effectué' : 'Effectué', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            m.Text(date, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
          ]),
        ),
        m.Text('${plus ? '+' : '-'}${usd(t.amount.abs())}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: plus ? const Color(0xFF16A34A) : col)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) {
          final list = appState.txs.where(_match).toList();
          return Page2(children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF5B301), Color(0xFFFFD86B)]),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [BoxShadow(color: _gold.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 8))]),
              child: Row(children: [
                const Icon(Icons.account_balance_wallet_rounded, color: Colors.white70, size: 34),
                Expanded(
                  child: Column(children: [
                    const Text('Solde disponible', style: TextStyle(color: Color(0xFF3B2A00), fontWeight: FontWeight.w700, fontSize: 14)),
                    FittedBox(fit: BoxFit.scaleDown, child: m.Text(usd(appState.bonus), style: const TextStyle(color: Color(0xFF1B1300), fontSize: 38, fontWeight: FontWeight.w900))),
                  ]),
                ),
                const Icon(Icons.account_balance_wallet_rounded, color: Colors.white70, size: 34),
              ]),
            ),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => go(context, const MoneyScreen(deposit: false, affiliation: true)),
                  style: FilledButton.styleFrom(backgroundColor: kNavy, foregroundColor: Colors.white, minimumSize: const Size(0, 64), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: const FittedBox(child: Text('+ Retrait', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _toShop,
                  style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: const Color(0xFF1B1300), minimumSize: const Size(0, 64), padding: const EdgeInsets.symmetric(horizontal: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('Envoyer vers la Boutique', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
                    Text('Utilise ton solde pour acheter des produits digitaux', textAlign: TextAlign.center, style: TextStyle(fontSize: 9.5, height: 1.15)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Center(child: m.Text('Solde Boutique : ${usd(appState.shopBalance)}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final k in ['Tout', 'Retrait', 'Gain', 'Boutique'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(k),
                      avatar: _f == k ? const Icon(Icons.check_rounded, size: 16) : null,
                      selected: _f == k,
                      showCheckmark: false,
                      shape: const StadiumBorder(),
                      selectedColor: const Color(0xFFE5DEFF),
                      onSelected: (_) => setState(() => _f = k),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            if (list.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Aucune transaction.'))) else for (final t in list) _row(t),
          ]);
        },
      );
}

class MoneyScreen extends StatefulWidget {
  const MoneyScreen({super.key, required this.deposit, this.affiliation = false});
  final bool deposit, affiliation;
  @override
  State<MoneyScreen> createState() => _MoneyState();
}

class _MoneyState extends State<MoneyScreen> {
  final _form = GlobalKey<FormState>();
  final _a = TextEditingController(), _phone = TextEditingController();
  String _m = 'Orange Money';
  final String _src = 'affiliation';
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
    if (!widget.deposit) {
      final h = DateTime.now().toUtc().add(const Duration(hours: 1)).hour; // heure de Kinshasa
      if (h < 8 || h >= 20) {
        showMsg(context, 'Les demandes de retrait se font de 08h00 à 20h00.', error: true);
        return;
      }
      if (v < 15) {
        showMsg(context, 'Le retrait minimum est de 15,00 \$.', error: true);
        return;
      }
      if (v > appState.bonus) {
        showMsg(context, 'Solde insuffisant.', error: true);
        return;
      }
    }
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
        await launchUrl(Uri.parse(r.url!), mode: LaunchMode.inAppBrowserView);
      }
      return;
    }
    final err = await appState.withdraw(v, _m, _phone.text.trim(), source: _src);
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
      appBar: AppBar(title: Text(d ? 'Dépôt' : 'Retrait'), actions: d ? null : [Center(child: Padding(padding: const EdgeInsets.only(right: 16), child: m.Text('Solde : ${usd(appState.bonus)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))))]),
      body: Page2(children: [
        Banner2(Backend.enabled ? (d ? 'Vous serez redirigé vers la page de paiement sécurisée. Le solde est crédité après confirmation.' : 'Les retraits sont vérifiés avant d’être versés.') : 'Mode démonstration : aucun paiement réel n’est effectué.'),
        const SizedBox(height: 18),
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
                  DropdownMenuItem(value: 'Africell', child: Text('Africell')),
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
            if (!d) ...[
              const SizedBox(height: 18),
              const Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Informations importantes', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  SizedBox(height: 8),
                  Text('• Retrait minimum : \$15.00.\n• Heures de demande de retrait : de 08h00 à 20h00.\n• Traitement : les retraits sont vérifiés avant d’être versés, délai de traitement de 24h à 48h ouvrables.\n• ⚠️ Vérifie bien ton numéro de réception avant de valider, un numéro incorrect peut entraîner la perte du retrait.', style: TextStyle(fontSize: 12.5, height: 1.5)),
                ]),
              ),
            ],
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

  Widget _gain(String t, String v, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withValues(alpha: .5))),
          child: Column(children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700))),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: m.Text(v, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: c))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) {
          final code = appState.referralCode;
          final link = 'https://offimo.app/r/$code'; // TODO : remplacer par votre vrai domaine / lien profond
          final g1 = [for (final m in appState.network) if (m.gen == 1) m.username];
          final g2 = [for (final m in appState.network) if (m.gen == 2) m.username];
          final g3 = [for (final m in appState.network) if (m.gen == 3) m.username];
          return RefreshIndicator(
            onRefresh: appState.refresh,
            child: Page2(children: [
              Panel(
                color: kNavy,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Votre code de parrainage', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  SelectableText(code, style: const TextStyle(color: kGold, fontWeight: FontWeight.w800, fontSize: 28, letterSpacing: 2)),
                  const SizedBox(height: 8),
                  PButton('Copier le code', () => copyText(context, code), icon: Icons.copy_rounded, outlined: true, dark: true),
                  const SizedBox(height: 16),
                  const Text('Votre lien d’inscription', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 6),
                  SelectableText(link, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  PButton('Partager le lien', () => showShareLink(context, link, code), icon: Icons.share_rounded),
                ]),
              ),
              const SizedBox(height: 14),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Comment gagner ?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 4),
                  const Text('À chaque activation de profil (15 \$) dans votre réseau :', style: TextStyle(fontSize: 12.5)),
                  const SizedBox(height: 10),
                  Row(children: [
                    _gain('Génération 1', '7 \$', const Color(0xFF16A34A)),
                    const SizedBox(width: 8),
                    _gain('Génération 2', '2 \$', const Color(0xFF2563EB)),
                    const SizedBox(width: 8),
                    _gain('Génération 3', '1 \$', const Color(0xFFF59E0B)),
                  ]),
                  const SizedBox(height: 10),
                  const Text('Partagez votre lien ou votre code : votre filleul s’inscrit et active son profil. Retrait minimum : 15 \$ (Accueil → Retirer).', style: TextStyle(fontSize: 12.5, height: 1.4)),
                ]),
              ),
              const SizedBox(height: 12),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Niveau ${lvlLabel(appState.levelName)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(
                      appState.nextLevel == null
                          ? 'Niveau maximum atteint 🎉 · ${appState.activeRefs} filleuls actifs'
                          : '${appState.activeRefs} filleul(s) actif(s) · prochain niveau ${lvlLabel(appState.nextLevel!)} : encore ${appState.levelNeed}',
                      style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 8),
                  const Text('Votre niveau grandit avec le nombre de filleuls actifs (ceux qui ont activé leur profil) : Zéro au départ, puis Argent (25), Or (75) et Platine (150).', style: TextStyle(fontSize: 12.5, height: 1.4)),
                ]),
              ),
              const SizedBox(height: 14),
              _gen('Génération 1', 'Personnes parrainées directement par vous', g1),
              const SizedBox(height: 12),
              _gen('Génération 2', 'Personnes parrainées par vos filleuls', g2),
              const SizedBox(height: 12),
              _gen('Génération 3', 'Personnes parrainées par vos filleuls de génération 2', g3),
            ]),
          );
        },
      );
}

// ───────────────────────── Plus ─────────────────────────

class MoreTab extends StatelessWidget {
  const MoreTab({super.key});
  Widget _t(BuildContext c, IconData i, String t, Widget p) => ListTile(
        leading: Icon(i, color: inkOf(c)),
        title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => go(c, p),
      );
  @override
  Widget build(BuildContext context) => Column(children: [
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

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsState();
}

class _NotificationsState extends State<NotificationsScreen> {
  // Les messages non lus à l'ouverture restent mis en évidence pendant la visite.
  late final Set<int> _fresh = {for (final n in appState.notifs) if (!n.read) n.id};

  @override
  void initState() {
    super.initState();
    appState.markNotifsRead();
  }

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} à ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  void _open(Notif n) {
    final i = n.body.indexOf(' — ');
    final title = i > 0 ? n.body.substring(0, i) : 'Notification';
    final text = i > 0 ? n.body.substring(i + 3) : n.body;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text),
          const SizedBox(height: 14),
          Text(_date(n.at), style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ]),
        actions: [
          TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                appState.deleteNotif(n.id);
              },
              child: const Text('Supprimer')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fermer')),
        ],
      ),
    );
  }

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
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _open(n),
                  child: Panel(
                      child: Row(children: [
                    Icon(Icons.circle, size: 9, color: _fresh.contains(n.id) ? kGold : Colors.black26),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(n.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: _fresh.contains(n.id) ? FontWeight.w700 : FontWeight.w400))),
                    const Icon(Icons.chevron_right_rounded, color: Colors.black38),
                  ])),
                ),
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
  List<Map<String, dynamic>> _hist = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _m.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!Backend.enabled) return;
    try {
      final r = await Backend.c.rpc('my_support') as List;
      if (mounted) setState(() => _hist = [for (final x in r) Map<String, dynamic>.from(x as Map)]);
    } catch (_) {}
  }

  Future<void> _send() async {
    if (_m.text.trim().length < 5) {
      showMsg(context, 'Décrivez votre demande en quelques mots.', error: true);
      return;
    }
    if (!Backend.enabled) {
      _m.clear();
      showMsg(context, 'Mode démonstration : message non envoyé.');
      return;
    }
    setState(() => _busy = true);
    try {
      await Backend.c.rpc('send_support', params: {'p_body': _m.text.trim()});
      _m.clear();
      if (mounted) showMsg(context, 'Message envoyé. Nous vous répondrons rapidement.');
      await _load();
    } catch (e) {
      if (mounted) showMsg(context, friendly(e), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  static const _faq = [
    ('Comment fonctionne le retrait ?', 'Depuis Accueil → Retirer : choisissez votre moyen (Mobile Money), le montant et votre numéro. Retrait minimum : 15 \$. Chaque demande est vérifiée puis traitée par notre équipe.'),
    ('Comment parrainer un ami ?', 'Depuis l’onglet Réseau, partagez votre lien d’inscription ou votre code de parrainage (WhatsApp, Facebook, TikTok…).'),
    ('Comment activer mon profil ?', 'Payez 15 \$ avec un moyen de paiement automatique. Votre code d’activation arrive ensuite automatiquement : saisissez-le puis validez.'),
    ('Combien puis-je gagner ?', 'À chaque activation dans votre réseau : 7 \$ (génération 1), 2 \$ (génération 2) et 1 \$ (génération 3).'),
    ('Mon paiement n’est pas confirmé, que faire ?', 'Patientez quelques minutes puis ouvrez vos notifications. Si rien n’arrive, écrivez-nous sur Telegram avec le numéro utilisé pour payer.'),
    ('Comment fonctionnent les niveaux ?', 'Plus vous avez de filleuls actifs, plus votre niveau monte : Zéro, Argent (25 actifs), Or (75), Platine (150).'),
    ('Comment voir mes gains ?', 'Dans l’onglet Portefeuille et dans « Activité du jour » sur l’accueil : touchez Jour, Semaine ou Mois pour le détail.'),
    ('Comment changer de profil (Affiliation / Boutique) ?', 'Ouvrez le menu (trois barres) puis « Changer de profil ».'),
  ];

  Future<void> _open(String u) async {
    try {
      await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) showMsg(context, 'Impossible d’ouvrir le lien.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Assistance')),
        body: RefreshIndicator(
          onRefresh: _load,
          child: Page2(children: [
            PButton('Service client sur Telegram', () => _open(kTelegramSupport), icon: Icons.send_rounded),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: PButton('Groupe Telegram', () => _open(kTelegramGroup), icon: Icons.groups_rounded, outlined: true)),
              const SizedBox(width: 8),
              Expanded(child: PButton('Chaîne WhatsApp', () => _open(kWhatsappChannel), icon: Icons.phone_in_talk_rounded, outlined: true)),
            ]),
            const SizedBox(height: 14),
            const Text('Questions fréquentes', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            for (final q in _faq)
              ExpansionTile(title: Text(q.$1), children: [Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Text(q.$2))]),
            const SizedBox(height: 14),
            TextField(controller: _m, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Votre message')),
            const SizedBox(height: 12),
            PButton('Envoyer', _send, loading: _busy),
            const SizedBox(height: 18),
            if (_hist.isNotEmpty) const Text('Vos échanges', style: TextStyle(fontWeight: FontWeight.w800)),
            for (final h in _hist)
              Align(
                alignment: h['from_admin'] == true ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(10),
                  constraints: const BoxConstraints(maxWidth: 320),
                  decoration: BoxDecoration(
                      color: h['from_admin'] == true ? kGold.withValues(alpha: .2) : kLine, borderRadius: BorderRadius.circular(12)),
                  child: Text((h['from_admin'] == true ? 'Service client : ' : '') + (h['body'] as String)),
                ),
              ),
          ]),
        ),
      );
}


// ───────────────────────── Accueil Affiliation ─────────────────────────

class AffDashboard extends StatefulWidget {
  const AffDashboard({super.key});
  @override
  State<AffDashboard> createState() => _AffDashState();
}

class _AffDashState extends State<AffDashboard> {
  int _tab = 0;

  void _detail(BuildContext c, int i) {
    final now = DateTime.now();
    bool inRange(DateTime d) => i == 0 ? (d.year == now.year && d.month == now.month && d.day == now.day) : i == 1 ? now.difference(d).inDays < 7 : (d.year == now.year && d.month == now.month);
    final rows = [for (final t in appState.txs) if (inRange(t.date)) t];
    final inc = rows.where((t) => t.amount > 0).fold<double>(0, (a, t) => a + t.amount);
    final out = rows.where((t) => t.amount < 0).fold<double>(0, (a, t) => a + t.amount);
    final title = ['Activité du jour', 'Activité de la semaine', 'Activité du mois'][i];
    showDialog<void>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            m.Text('${tr('Revenus')} : ${usd(inc)}   ·   ${tr('Sorties')} : ${usd(-out)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 8),
            if (rows.isEmpty) const Text('Aucune activité sur cette période.'),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final t in rows)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: m.Text(t.label, style: const TextStyle(fontSize: 13)),
                    subtitle: m.Text('${t.date.day.toString().padLeft(2, '0')}/${t.date.month.toString().padLeft(2, '0')} ${t.date.hour.toString().padLeft(2, '0')}:${t.date.minute.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 11)),
                    trailing: m.Text(usd(t.amount), style: TextStyle(fontWeight: FontWeight.w800, color: t.amount >= 0 ? const Color(0xFF16A34A) : kErr)),
                  ),
              ]),
            ),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Fermer'))],
      ),
    );
  }

  double _today() => [for (final t in appState.txs) if (t.kind == 'Bonus' && t.amount > 0 && t.date.day == DateTime.now().day && t.date.month == DateTime.now().month) t.amount].fold<double>(0, (a, b) => a + b);

  Widget _stat(BuildContext c, String l, String v, Color col) => Expanded(
        child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .07), blurRadius: 12, offset: const Offset(0, 5))]),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              color: surfaceOf(c),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(height: 4, color: col),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                    const SizedBox(height: 6),
                    FittedBox(fit: BoxFit.scaleDown, child: m.Text(v, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: inkOf(c)))),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) {
          final link = 'https://offimo.app/r/${appState.referralCode}';
          return Page2(children: [
            const Center(child: OffimoLogo(size: 100)),
            const SizedBox(height: 4),
            Center(child: Text('${tr('Salut')}, ${appState.username}', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: inkOf(context)))),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF97316), Color(0xFFFBBF24)]),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [BoxShadow(color: const Color(0xFFF97316).withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 8))]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Solde total', style: TextStyle(color: Colors.white, fontSize: 14)),
                      FittedBox(fit: BoxFit.scaleDown, child: m.Text(usd(appState.unlocked ? appState.bonus : 0), style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900))),
                      Text('${tr('Gains du jour')} : ${usd(_today())}', style: const TextStyle(color: Colors.white, fontSize: 13)),
                    ]),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(20)),
                    child: const Column(children: [Text('👑 Affiliation', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF111111))), Text('Premium', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5, color: Color(0xFF16A34A), letterSpacing: 1))]),
                  ),
                ]),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: FilledButton(
                        onPressed: () => go(context, const MoneyScreen(deposit: false, affiliation: true)),
                        style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF111111), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: const FittedBox(child: Text('Retirer', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: FilledButton(
                        onPressed: () => showShareLink(context, link, appState.referralCode),
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF111111), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: const FittedBox(child: Text('Partager mon lien', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15))),
                      ),
                    ),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            Row(children: [
              _stat(context, 'Retrait total', usd(-[for (final t in appState.txs) if (t.kind == 'Retrait') t.amount].fold<double>(0, (a, b) => a + b)), const Color(0xFF14B8A6)),
              const SizedBox(width: 12),
              _stat(context, 'Revenu journalier', usd([for (final t in appState.txs) if (t.kind == 'Bonus' && t.amount > 0 && t.date.day == DateTime.now().day && t.date.month == DateTime.now().month) t.amount].fold<double>(0, (a, b) => a + b)), const Color(0xFFEAB308)),
            ]),
            const SizedBox(height: 14),
            _ActivityCard(tab: _tab, onTab: (i) {
              setState(() => _tab = i);
              _detail(context, i);
            }),
            const SizedBox(height: 14),
            const _AssistantStrip(),
          ]);
        },
      );
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.tab, required this.onTab});
  final int tab;
  final ValueChanged<int> onTab;
  static const _series = [
    [0.12, 0.35, 0.8, 0.25, 0.85, 0.3],
    [0.3, 0.5, 0.45, 0.7, 0.6, 0.9],
    [0.2, 0.4, 0.55, 0.65, 0.8, 0.95],
  ];
  static const _labels = [
    ['08h', '10h', '12h', '15h', '18h', '21h'],
    ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam'],
    ['S1', 'S2', 'S3', 'S4', 'S5', 'S6'],
  ];
  Widget _chip(int i, String t) => GestureDetector(
        onTap: () => onTab(i),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          margin: const EdgeInsets.only(right: 6),
          decoration: BoxDecoration(color: tab == i ? const Color(0xFFF97316) : const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
          child: Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: tab == i ? Colors.white : const Color(0xFF64748B))),
        ),
      );
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: surfaceOf(context), borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .07), blurRadius: 12, offset: const Offset(0, 5))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.show_chart_rounded, color: Color(0xFF14B8A6), size: 20),
            const SizedBox(width: 6),
            const Expanded(child: Text('Activité du jour', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5))),
            const Text('Exemple', style: TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8))),
          ]),
          const SizedBox(height: 8),
          Row(children: [_chip(0, 'Jour'), _chip(1, 'Semaine'), _chip(2, 'Mois')]),
          const SizedBox(height: 10),
          SizedBox(height: 105, width: double.infinity, child: CustomPaint(painter: _CurvePainter(_series[tab], _labels[tab]))),
        ]),
      );
}

class _CurvePainter extends CustomPainter {
  _CurvePainter(this.v, this.labels);
  final List<double> v;
  final List<String> labels;
  @override
  void paint(Canvas c, Size s) {
    final h = s.height - 22, dx = s.width / (v.length - 1);
    final pts = [for (var i = 0; i < v.length; i++) Offset(i * dx, 8 + (1 - v[i]) * (h - 14))];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final p = pts[i - 1], q = pts[i], mx = (p.dx + q.dx) / 2;
      path.cubicTo(mx, p.dy, mx, q.dy, q.dx, q.dy);
    }
    final fill = Path.from(path)..lineTo(pts.last.dx, h)..lineTo(pts.first.dx, h)..close();
    c.drawPath(fill, Paint()..color = const Color(0xFFF97316).withValues(alpha: .12));
    c.drawPath(path, Paint()..color = const Color(0xFFF97316)..style = PaintingStyle.stroke..strokeWidth = 3);
    for (var i = 0; i < pts.length; i++) {
      c.drawCircle(pts[i], 4, Paint()..color = v[i] > .6 ? const Color(0xFF16A34A) : (v[i] > .35 ? const Color(0xFFF97316) : const Color(0xFFDC2626)));
      final tp = TextPainter(text: TextSpan(text: labels[i], style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))), textDirection: TextDirection.ltr)..layout();
      tp.paint(c, Offset((pts[i].dx - tp.width / 2).clamp(0, s.width - tp.width), s.height - 14));
    }
  }

  @override
  bool shouldRepaint(_CurvePainter o) => o.v != v;
}

class _AssistantStrip extends StatelessWidget {
  const _AssistantStrip();
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => go(context, const AssistantScreen()),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF0B1B3F), Color(0xFF1E3A8A)]), borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            Container(width: 46, height: 46, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.smart_toy_rounded, color: Color(0xFF0B1B3F))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('ASSISTANT OFFIMO', style: TextStyle(color: Color(0xFF93C5FD), fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1)),
                Text('${tr('Je suis ton assistant')}, ${appState.username}.', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                const Text('Pose-moi toutes tes questions sur la plateforme.', style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5)),
              ]),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF0EA5E9)]), borderRadius: BorderRadius.circular(20)),
              child: const Text('💬 Préoccupation', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
            ),
          ]),
        ),
      );
}


String lvlLabel(String n) => n == 'Bronze' ? 'Zéro' : n;

// À renseigner : vos vrais liens
const kTelegramSupport = 'https://t.me/offimo_support';
const kTelegramGroup = 'https://t.me/offimo_groupe';
const kWhatsappChannel = 'https://whatsapp.com/channel/offimo';

String fcFmt(double v) {
  final s = v.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return b.toString();
}

void showShareLink(BuildContext c, String link, String code) {
  final msg = 'Rejoins-moi sur OFFIMO ! Inscris-toi avec mon lien : $link (code de parrainage : $code)';
  final e = Uri.encodeComponent(msg), l = Uri.encodeComponent(link);
  Future<void> open(String u, {bool copyFirst = false}) async {
    if (copyFirst) copyText(c, link);
    try {
      await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
    } catch (_) {
      copyText(c, link);
    }
  }

  Widget tile(Widget i, Color col, String t, VoidCallback f) => GestureDetector(
        onTap: () {
          Navigator.pop(c);
          f();
        },
        child: SizedBox(
          width: 78,
          child: Column(children: [
            Container(width: 54, height: 54, decoration: BoxDecoration(color: col, shape: BoxShape.circle), child: Center(child: i)),
            const SizedBox(height: 6),
            Text(t, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      );

  showModalBottomSheet<void>(
    context: c,
    showDragHandle: true,
    builder: (s) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Partager mon lien', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          const SizedBox(height: 4),
          m.Text(link, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 14, alignment: WrapAlignment.center, children: [
            tile(const WaIcon(size: 32), const Color(0xFF25D366), 'WhatsApp', () => open('https://wa.me/?text=$e')),
            tile(const Icon(Icons.facebook_rounded, color: Colors.white, size: 30), const Color(0xFF1877F2), 'Facebook', () => open('https://www.facebook.com/sharer/sharer.php?u=$l')),
            tile(const Icon(Icons.music_note_rounded, color: Colors.white, size: 28), const Color(0xFF111111), 'TikTok', () => open('https://www.tiktok.com/', copyFirst: true)),
            tile(const Icon(Icons.send_rounded, color: Colors.white, size: 26), const Color(0xFF229ED9), 'Telegram', () => open('https://t.me/share/url?url=$l&text=${Uri.encodeComponent('Rejoins-moi sur OFFIMO ! Code : $code')}')),
            tile(const Icon(Icons.sms_rounded, color: Colors.white, size: 26), const Color(0xFF7C3AED), 'SMS', () => open('sms:?body=$e')),
            tile(const Icon(Icons.copy_rounded, color: Colors.white, size: 26), const Color(0xFF475569), 'Copier le lien', () => copyText(c, link)),
          ]),
        ]),
      ),
    ),
  );
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Widget _card(Color bg, IconData i, Color ic, String t, String d) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, color: ic),
            const SizedBox(height: 6),
            Text(t, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: Color(0xFF111111))),
            const SizedBox(height: 4),
            Text(d, style: const TextStyle(fontSize: 11.5, height: 1.35, color: Color(0xFF334155))),
          ]),
        ),
      );

  Widget _g(String t, String v, Color c) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: c.withValues(alpha: .13), borderRadius: BorderRadius.circular(10)),
          child: Row(children: [Expanded(child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF111111)))), m.Text(v, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: c))]),
        ),
      );

  Widget _link(IconData i, Color c, String t, String url) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            icon: Icon(i, size: 20),
            label: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)),
            style: FilledButton.styleFrom(backgroundColor: c, foregroundColor: Colors.white, minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('À propos d’OFFIMO')),
        body: Page2(children: [
          const Center(child: OffimoLogo(size: 96)),
          const SizedBox(height: 6),
          const Center(child: Text('OFFIMO', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900))),
          const Center(child: Text('mon bureau mobile', style: TextStyle(fontSize: 14, color: Color(0xFF428CFA), fontWeight: FontWeight.w700))),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _card(const Color(0xFFDDF5E8), Icons.groups_rounded, const Color(0xFF16A34A), 'Affiliation', 'Invite tes proches, suis ton équipe sur trois générations et gagne à chaque activation.'),
            const SizedBox(width: 10),
            _card(const Color(0xFFEBE3FF), Icons.storefront_rounded, const Color(0xFF7C3AED), 'Boutique', 'Accède à des produits digitaux : ebooks, formations, templates.'),
          ]),
          const SizedBox(height: 14),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Comment gagner ?', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              const SizedBox(height: 8),
              const Text('1. Partage ton lien ou ton code.\n2. Ton filleul s’inscrit et active son profil Premium à 15 \$.\n3. Tu gagnes :', style: TextStyle(fontSize: 13, height: 1.5)),
              _g('Génération 1', '7 \$', const Color(0xFF16A34A)),
              _g('Génération 2', '2 \$', const Color(0xFF2563EB)),
              _g('Génération 3', '1 \$', const Color(0xFFF59E0B)),
              const SizedBox(height: 10),
              const Text('Retrait minimum : 15 \$ (Accueil → Retirer)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(height: 12),
          const Center(child: Text('Travail • Gain • Réussite.', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
          const SizedBox(height: 12),
          const Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Où nous trouver ?', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              SizedBox(height: 6),
              Text('OFFIMO est situé en République Démocratique du Congo (RDC). Plateforme 100% mobile, utilisable partout en RDC depuis ton téléphone.', style: TextStyle(fontSize: 13, height: 1.45)),
            ]),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Informations importantes :', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              const SizedBox(height: 6),
              m.Text(
                  '• Inscription réservée aux 18 ans et plus.\n• Activation Premium obligatoire pour débloquer les gains d’affiliation.\n• Paiements et retraits par Mobile Money.\n• Retrait minimum : \$15.00, demandes de 08h00 à 20h00, traitement de 24h à 48h ouvrables.\n• Taux du réseau : 1 \$ = ${fcFmt(appState.fcRate)} FC.\n• Un seul compte par personne.\n• Ne partage jamais ton mot de passe.',
                  style: const TextStyle(fontSize: 13, height: 1.55)),
            ]),
          ),
          const SizedBox(height: 12),
          const Text('Contact :', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          const SizedBox(height: 4),
          const Text('Service client uniquement sur Telegram, chaîne WhatsApp et groupe Telegram pour les annonces.', style: TextStyle(fontSize: 13, height: 1.45)),
          const SizedBox(height: 10),
          _link(Icons.send_rounded, const Color(0xFF229ED9), 'Telegram · Service client', kTelegramSupport),
          _link(Icons.phone_in_talk_rounded, const Color(0xFF25D366), 'WhatsApp · Chaîne officielle', kWhatsappChannel),
          _link(Icons.campaign_rounded, const Color(0xFF0F7FB5), 'Telegram · Groupe d’annonces', kTelegramGroup),
          const SizedBox(height: 10),
          const Center(child: Text('Ensemble, vers un avenir meilleur.', style: TextStyle(fontStyle: FontStyle.italic, color: Color(0xFF64748B)))),
        ]),
      );
}

/// Logo WhatsApp dessiné (bulle avec queue + combiné), sans dépendance externe.
class WaIcon extends StatelessWidget {
  const WaIcon({super.key, this.size = 30});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _WaPainter()));
}

class _WaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .09
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final c = Offset(w / 2, w / 2);
    final r = w * .43;
    final path = Path()
      ..moveTo(w * .12, w * .92)
      ..lineTo(w * .2, w * .68)
      ..arcTo(Rect.fromCircle(center: c, radius: r), 2.55, 5.9, false)
      ..close();
    canvas.drawPath(path, p);
    final ph = Paint()..color = Colors.white;
    final h = Path()
      ..moveTo(w * .36, w * .3)
      ..cubicTo(w * .31, w * .3, w * .27, w * .37, w * .31, w * .46)
      ..cubicTo(w * .36, w * .58, w * .45, w * .67, w * .57, w * .71)
      ..cubicTo(w * .66, w * .74, w * .72, w * .7, w * .72, w * .65)
      ..lineTo(w * .62, w * .58)
      ..lineTo(w * .56, w * .62)
      ..cubicTo(w * .5, w * .59, w * .43, w * .52, w * .4, w * .46)
      ..lineTo(w * .44, w * .4)
      ..close();
    canvas.drawPath(h, ph);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
