import 'dart:math';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import 'auth.dart';
import 'core.dart';
import 'design.dart';
import 'shell.dart' show SupportScreen, NotificationsScreen, AboutScreen;

const _blue = Color(0xFF428CFA);
const _green = Color(0xFF22C58C);
const _navy = Color(0xFF17213F);
const _bg = Color(0xFFF8FBFF);
const _grad = LinearGradient(colors: [_blue, _green]);

// ───────────────────────── Données (exemples : prix et textes à confirmer) ─────────────────────────

class _Product {
  const _Product(this.id, this.domain, this.tag, this.title, this.sub, this.price, this.old, this.c1, this.c2, this.icons, {this.from = false, this.desc = ''});
  final String id, domain, tag, title, sub, desc;
  final double price, old;
  final bool from;
  final Color c1, c2;
  final List<IconData> icons;
}

const _domains = [
  ('Ebooks', Icons.menu_book_rounded, Color(0xFF428CFA)),
  ('Formations', Icons.movie_rounded, Color(0xFF8B5CF6)),
  ('Templates', Icons.dashboard_customize_rounded, Color(0xFFF59E0B)),
  ('Comptes monétisables', Icons.smartphone_rounded, Color(0xFFEC4899)),
  ('Serveurs', Icons.dns_rounded, Color(0xFF0EA5E9)),
  ('Panels', Icons.view_quilt_rounded, Color(0xFFEF4444)),
  ('VPN', Icons.lock_rounded, Color(0xFF22C58C)),
];

const _products = [
  _Product('cm', 'Comptes monétisables', 'COMPTES', 'Comptes monétisables', 'Création • Spécial Afrique', 89.99, 0, Color(0xFFDBEAFE), Color(0xFFBFDBFE), [Icons.play_arrow_rounded, Icons.facebook_rounded, Icons.music_note_rounded, Icons.camera_alt_rounded], from: true, desc: 'Création de comptes monétisables adaptés à l’Afrique : YouTube, Facebook, TikTok, Instagram…'),
  _Product('cm1', 'Comptes monétisables', 'COMPTES', 'Compte YouTube monétisable', 'Création • Spécial Afrique', 119.99, 149.99, Color(0xFFFEE2E2), Color(0xFFFECACA), [Icons.play_arrow_rounded], desc: 'Création et préparation d’une chaîne YouTube prête à être monétisée.'),
  _Product('cm2', 'Comptes monétisables', 'COMPTES', 'Compte Facebook monétisable', 'Création • Spécial Afrique', 89.99, 109.99, Color(0xFFDBEAFE), Color(0xFFBFDBFE), [Icons.facebook_rounded], desc: 'Page Facebook configurée pour la monétisation.'),
  _Product('cm3', 'Comptes monétisables', 'COMPTES', 'Compte TikTok monétisable', 'Création • Spécial Afrique', 99.99, 0, Color(0xFFE5E7EB), Color(0xFFD1D5DB), [Icons.music_note_rounded], desc: 'Compte TikTok préparé pour la monétisation.'),
  _Product('cm4', 'Comptes monétisables', 'COMPTES', 'Compte Instagram monétisable', 'Création • Spécial Afrique', 94.99, 0, Color(0xFFFCE7F3), Color(0xFFFBCFE8), [Icons.camera_alt_rounded], desc: 'Compte Instagram professionnel prêt à monétiser.'),
  _Product('tp', 'Templates', 'TEMPLATE', 'Modèles & guide d’affiches', 'Template • Toutes les affiches', 19.99, 29.99, Color(0xFFFEF3C7), Color(0xFFFDE68A), [Icons.church_rounded, Icons.favorite_rounded, Icons.cake_rounded, Icons.celebration_rounded], desc: 'Tous les modèles d’affiches Canva (église, mariage, anniversaire…) avec le guide de création.'),
  _Product('tp1', 'Templates', 'TEMPLATE', 'Affiches d’église', 'Template • Canva', 9.99, 14.99, Color(0xFFEDE9FE), Color(0xFFDDD6FE), [Icons.church_rounded], desc: 'Modèles d’affiches pour cultes, concerts et conférences.'),
  _Product('tp2', 'Templates', 'TEMPLATE', 'Affiches de mariage', 'Template • Canva', 9.99, 0, Color(0xFFFCE7F3), Color(0xFFFBCFE8), [Icons.favorite_rounded], desc: 'Faire-part et affiches de mariage modifiables.'),
  _Product('tp3', 'Templates', 'TEMPLATE', 'Affiches d’anniversaire', 'Template • Canva', 7.99, 0, Color(0xFFFFEDD5), Color(0xFFFED7AA), [Icons.cake_rounded], desc: 'Affiches d’anniversaire prêtes à personnaliser.'),
  _Product('sv', 'Serveurs', 'SERVICE', 'Serveurs & panels', 'Déploiement • Création de panels', 49.99, 0, Color(0xFFE0F2FE), Color(0xFFBAE6FD), [Icons.dns_rounded, Icons.bar_chart_rounded], from: true, desc: 'Déploiement de serveurs et création de panels clé en main.'),
  _Product('sv1', 'Serveurs', 'SERVICE', 'Déploiement de serveur', 'Service • Installation complète', 59.99, 0, Color(0xFFE0F2FE), Color(0xFFBAE6FD), [Icons.dns_rounded], desc: 'Installation et configuration complète de votre serveur.'),
  _Product('pn1', 'Panels', 'SERVICE', 'Création de panel', 'Service • Panel d’administration', 39.99, 0, Color(0xFFFEE2E2), Color(0xFFFECACA), [Icons.view_quilt_rounded, Icons.bar_chart_rounded], desc: 'Création d’un panel d’administration sur mesure.'),
  _Product('vp', 'VPN', 'SERVICE', 'Configuration VPN', 'Service • Sécurisé et fiable', 24.99, 0, Color(0xFFD1FAE5), Color(0xFFA7F3D0), [Icons.shield_rounded], from: true, desc: 'Configuration complète d’un VPN sécurisé.'),
  _Product('eb1', 'Ebooks', 'EBOOK', 'L’Art de Vendre en Ligne', 'Ebook • PDF • 120 pages', 14.99, 24.99, Color(0xFFFBCFE8), Color(0xFFF9A8D4), [Icons.menu_book_rounded], desc: 'Les bases pour vendre vos produits sur Internet.'),
  _Product('eb2', 'Ebooks', 'EBOOK', 'Guide Pinterest pour Débutantes', 'Ebook • PDF • 85 pages', 9.99, 14.99, Color(0xFFFECACA), Color(0xFFFDA4AF), [Icons.push_pin_rounded], desc: 'Démarrer et grandir sur Pinterest pas à pas.'),
  _Product('fm1', 'Formations', 'FORMATION', 'Instagram Rentable', 'Formation vidéo • 6h30', 39.99, 66.99, Color(0xFFEDE9FE), Color(0xFFC4B5FD), [Icons.camera_alt_rounded, Icons.play_circle_rounded], desc: 'Formation vidéo complète pour rendre votre compte Instagram rentable.'),
  _Product('fm2', 'Formations', 'FORMATION', 'Marketing digital pour l’Afrique', 'Formation vidéo • 5h', 29.99, 49.99, Color(0xFFE0E7FF), Color(0xFFC7D2FE), [Icons.trending_up_rounded, Icons.play_circle_rounded], desc: 'Les stratégies de marketing digital adaptées au marché africain.'),
];

const _featured = ['cm', 'tp', 'sv', 'vp'];

class _Order {
  _Order(this.no, this.items, this.total, this.method, this.date);
  final String no, method;
  final List<_Product> items;
  final double total;
  final DateTime date;
}

class _Shop extends ChangeNotifier {
  final Map<String, int> cart = {};
  final Set<String> fav = {};
  final List<_Order> orders = [];
  int get count => cart.values.fold(0, (a, b) => a + b);
  List<_Product> get cartItems => [for (final p in _products) if (cart.containsKey(p.id)) p];
  double get total => cartItems.fold(0.0, (a, p) => a + p.price * cart[p.id]!);
  void add(_Product p) {
    cart[p.id] = (cart[p.id] ?? 0) + 1;
    notifyListeners();
  }

  void remove(_Product p) {
    cart.remove(p.id);
    notifyListeners();
  }

  void toggleFav(_Product p) {
    fav.contains(p.id) ? fav.remove(p.id) : fav.add(p.id);
    notifyListeners();
  }

  _Order place(List<_Product> items, double total, String method) {
    final r = Random().nextInt(9000) + 1000;
    final d = DateTime.now();
    final o = _Order('CMD-${d.year % 100}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}-$r', items, total, method, d);
    orders.insert(0, o);
    for (final p in items) {
      cart.remove(p.id);
    }
    notifyListeners();
    return o;
  }
}

final _shop = _Shop();

String _usd(double v) => '\$${v.toStringAsFixed(2)}';

// ───────────────────────── Carte produit ─────────────────────────

class _Art extends StatelessWidget {
  const _Art(this.p);
  final _Product p;
  @override
  Widget build(BuildContext context) => Container(
        height: 96,
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(10, 22, 10, 8),
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [p.c1, p.c2])),
        child: Row(children: [
          Expanded(child: Text(p.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: _navy, height: 1.15))),
          const SizedBox(width: 6),
          SizedBox(
            width: 56,
            child: Wrap(spacing: 4, runSpacing: 4, alignment: WrapAlignment.end, children: [
              for (final i in p.icons.take(4))
                Container(
                  width: p.icons.length == 1 ? 52 : 25,
                  height: p.icons.length == 1 ? 52 : 25,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)]),
                  child: Icon(i, size: p.icons.length == 1 ? 30 : 16, color: _blue),
                ),
            ]),
          ),
        ]),
      );
}

class _Card extends StatelessWidget {
  const _Card(this.p);
  final _Product p;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _shop,
        builder: (_, __) => GestureDetector(
          onTap: () => go(context, _ProductPage(p)),
          child: Container(
            decoration: BoxDecoration(color: surfaceOf(context), borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .07), blurRadius: 10, offset: const Offset(0, 4))]),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Stack(children: [
                  _Art(p),
                  Positioned(left: 8, top: 6, child: Text(p.tag, style: const TextStyle(color: Color(0xFF059669), fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: .4))),
                  Positioned(
                    right: 4,
                    top: 0,
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      iconSize: 19,
                      onPressed: () => _shop.toggleFav(p),
                      icon: Icon(_shop.fav.contains(p.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: _shop.fav.contains(p.id) ? const Color(0xFFEF4444) : const Color(0xFF64748B)),
                    ),
                  ),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                    Text(p.sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                    const SizedBox(height: 4),
                    Row(children: [
                      m.Text('${p.from ? 'Dès ' : ''}${_usd(p.price)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: _blue)),
                      if (p.old > 0) ...[const SizedBox(width: 5), m.Text(_usd(p.old), style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough))],
                    ]),
                    const SizedBox(height: 6),
                    Row(children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => go(context, _CheckoutPage([p], p.price)),
                          child: Container(height: 32, alignment: Alignment.center, decoration: BoxDecoration(gradient: _grad, borderRadius: BorderRadius.circular(10)), child: const Text('Acheter', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          _shop.add(p);
                          showMsg(context, 'Ajouté au panier.');
                        },
                        child: Container(width: 32, height: 32, decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: _blue)), child: const Icon(Icons.shopping_cart_outlined, size: 17, color: _blue)),
                      ),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
}

Widget _grid(List<_Product> l) => GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: .62,
      children: [for (final p in l) _Card(p)],
    );

// ───────────────────────── Pages secondaires ─────────────────────────

class _ListPage extends StatelessWidget {
  const _ListPage(this.title, this.items);
  final String title;
  final List<_Product> items;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: items.isEmpty ? Center(child: Text('Aucun produit.')) : ListView(padding: const EdgeInsets.all(16), children: [_grid(items)]),
      );
}

class _ProductPage extends StatelessWidget {
  const _ProductPage(this.p);
  final _Product p;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(p.domain)),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          ClipRRect(borderRadius: BorderRadius.circular(18), child: Stack(children: [_Art(p), Positioned(left: 10, top: 6, child: Text(p.tag, style: const TextStyle(color: Color(0xFF059669), fontSize: 10, fontWeight: FontWeight.w900)))])),
          const SizedBox(height: 14),
          Text(p.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          Text(p.sub, style: const TextStyle(color: Color(0xFF64748B))),
          const SizedBox(height: 10),
          m.Text('${p.from ? 'Dès ' : ''}${_usd(p.price)}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: _blue)),
          const SizedBox(height: 10),
          Text(p.desc, style: const TextStyle(height: 1.5)),
          const SizedBox(height: 18),
          PButton('Acheter maintenant', () => go(context, _CheckoutPage([p], p.price))),
          const SizedBox(height: 8),
          PButton('Ajouter au panier', () {
            _shop.add(p);
            showMsg(context, 'Ajouté au panier.');
          }, outlined: true),
        ]),
      );
}

class _CartPage extends StatelessWidget {
  const _CartPage();
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _shop,
        builder: (_, __) => Scaffold(
          appBar: AppBar(title: const Text('Mon panier')),
          body: _shop.cartItems.isEmpty
              ? const Center(child: Text('Votre panier est vide.'))
              : ListView(padding: const EdgeInsets.all(16), children: [
                  for (final p in _shop.cartItems)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(width: 46, height: 46, decoration: BoxDecoration(gradient: LinearGradient(colors: [p.c1, p.c2]), borderRadius: BorderRadius.circular(10)), child: Icon(p.icons.first, color: _blue)),
                      title: Text(p.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: m.Text('${_usd(p.price)} × ${_shop.cart[p.id]}'),
                      trailing: IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: () => _shop.remove(p)),
                    ),
                  const Divider(),
                  Row(children: [const Expanded(child: Text('Total', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))), m.Text(_usd(_shop.total), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: _blue))]),
                  const SizedBox(height: 14),
                  PButton('Commander', () => go(context, _CheckoutPage(_shop.cartItems, _shop.total))),
                ]),
        ),
      );
}

class _CheckoutPage extends StatefulWidget {
  const _CheckoutPage(this.items, this.total);
  final List<_Product> items;
  final double total;
  @override
  State<_CheckoutPage> createState() => _CheckoutState();
}

class _CheckoutState extends State<_CheckoutPage> {
  String _m = 'Solde Boutique';
  static const _methods = [('Solde Boutique', Icons.account_balance_wallet_rounded), ('Mobile Money', Icons.phone_android_rounded), ('Carte bancaire', Icons.credit_card_rounded), ('PayPal', Icons.payments_rounded), ('Crypto (à confirmer)', Icons.currency_exchange_rounded)];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Récapitulatif')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Panel(
            child: Column(children: [
              for (final p in widget.items) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [Expanded(child: Text(p.title)), m.Text(_usd(p.price))])),
              const Divider(),
              Row(children: [const Expanded(child: Text('Total', style: TextStyle(fontWeight: FontWeight.w800))), m.Text(_usd(widget.total), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: _blue))]),
            ]),
          ),
          const SizedBox(height: 14),
          const Text('Moyen de paiement', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 6),
          for (final x in _methods)
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              value: x.$1,
              groupValue: _m,
              onChanged: (v) => setState(() => _m = v!),
              title: x.$1 == 'Solde Boutique' ? m.Text('Solde Boutique (${usd(appState.shopBalance)})') : Text(x.$1),
              secondary: Icon(x.$2, color: _blue),
            ),
          const SizedBox(height: 10),
          const Text('Le Solde Boutique se recharge depuis votre Portefeuille (profil Affiliation). Les autres moyens de paiement seront confirmés prochainement : aucun montant n’est prélevé pour eux.', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
          const SizedBox(height: 14),
          PButton('Confirmer l’achat', () {
            () async {
              if (_m == 'Solde Boutique') {
                final err = await appState.shopPay(widget.total, 'Achat boutique');
                if (err != null) {
                  if (mounted) showMsg(context, err, error: true);
                  return;
                }
              }
              if (!mounted) return;
              final o = _shop.place(widget.items, widget.total, _m);
              Navigator.pushReplacement(context, fadeRoute(_DonePage(o)));
            }();
          }),
        ]),
      );
}

class _DonePage extends StatelessWidget {
  const _DonePage(this.o);
  final _Order o;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 90, height: 90, decoration: const BoxDecoration(gradient: _grad, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, color: Colors.white, size: 54)),
                const SizedBox(height: 18),
                const Text('Achat confirmé', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text('Votre numéro de commande', style: TextStyle(color: Color(0xFF64748B))),
                SelectableText(o.no, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _blue, letterSpacing: 1)),
                const SizedBox(height: 6),
                m.Text('${_usd(o.total)} • ${o.method}'),
                const SizedBox(height: 22),
                PButton('Voir mes achats', () => Navigator.pushAndRemoveUntil(context, fadeRoute(const BoutiqueShell(tab: 3)), (_) => false)),
                TextButton(onPressed: () => Navigator.pushAndRemoveUntil(context, fadeRoute(const BoutiqueShell()), (_) => false), child: const Text('Retour à la boutique')),
              ]),
            ),
          ),
        ),
      );
}

// ───────────────────────── Paramètres ─────────────────────────

class _ProfileCard extends StatelessWidget {
  const _ProfileCard();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFDDEBFF), Color(0xFFD6F5E8)]), borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          Container(width: 46, height: 46, decoration: const BoxDecoration(gradient: _grad, shape: BoxShape.circle), child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 26)),
          const SizedBox(width: 10),
          const Expanded(child: Text('Boutique OFFIMO', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: _navy))),
          GestureDetector(
            onTap: () => Navigator.pushAndRemoveUntil(context, fadeRoute(const ProfileChoiceScreen()), (_) => false),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [Text('👑', style: TextStyle(fontSize: 14)), SizedBox(width: 4), Text('Changer ›', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: _navy))]),
            ),
          ),
        ]),
      );
}

class SettingsBody extends StatefulWidget {
  const SettingsBody({super.key});
  @override
  State<SettingsBody> createState() => _SettingsBodyState();
}

class _SettingsBodyState extends State<SettingsBody> {
  bool _notif = true;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) => ListView(padding: const EdgeInsets.all(16), children: [
          const _ProfileCard(),
          const SizedBox(height: 16),
          const Text('Apparence', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(children: [
              SwitchListTile(title: const Text('Mode sombre'), secondary: const Icon(Icons.dark_mode_rounded), value: appState.dark, onChanged: appState.setDark),
              ListTile(
                leading: const Icon(Icons.language_rounded),
                title: const Text('Langue'),
                trailing: DropdownButton<String>(
                  value: appState.lang,
                  underline: const SizedBox.shrink(),
                  items: const [DropdownMenuItem(value: 'fr', child: m.Text('Français')), DropdownMenuItem(value: 'en', child: m.Text('English')), DropdownMenuItem(value: 'ln', child: m.Text('Lingala')), DropdownMenuItem(value: 'sw', child: m.Text('Kiswahili'))],
                  onChanged: (v) => appState.setLang(v ?? 'fr'),
                ),
              ),
              const ListTile(leading: Icon(Icons.attach_money_rounded), title: Text('Devise'), trailing: m.Text('Dollar \$')),
            ]),
          ),
          const SizedBox(height: 14),
          const Text('Notifications', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(children: [
              SwitchListTile(title: const Text('Notifications'), secondary: const Icon(Icons.notifications_none_rounded), value: _notif, onChanged: (v) => setState(() => _notif = v)),
              ListTile(leading: const Icon(Icons.inbox_rounded), title: const Text('Voir mes notifications'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => go(context, const NotificationsScreen())),
            ]),
          ),
          const SizedBox(height: 14),
          const Text('Aide', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(children: [
              ListTile(leading: const Icon(Icons.support_agent_rounded), title: const Text('Service Client'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => go(context, const SupportScreen())),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Conditions et confidentialité'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showDialog<void>(context: context, builder: (d) => AlertDialog(title: const Text('Conditions et confidentialité'), content: const Text('En utilisant OFFIMO, vous acceptez nos conditions d’utilisation. Vos données personnelles servent uniquement au fonctionnement du service et ne sont pas revendues. Le texte juridique complet sera publié prochainement.'), actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Fermer'))])),
              ),
              ListTile(leading: const Icon(Icons.info_outline_rounded), title: const Text('À propos d’OFFIMO'), subtitle: const Text('Version 1.0'), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => go(context, const AboutScreen())),
            ]),
          ),
          const SizedBox(height: 18),
          PButton('Se déconnecter', () async {
            await appState.signOut();
            if (context.mounted) Navigator.pushAndRemoveUntil(context, fadeRoute(const LoginScreen()), (_) => false);
          }, outlined: true),
        ]),
      );
}

class _SettingsPage extends StatelessWidget {
  const _SettingsPage();
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Paramètres')), body: const SettingsBody());
}

// ───────────────────────── Boutique ─────────────────────────

class BoutiqueShell extends StatefulWidget {
  const BoutiqueShell({super.key, this.tab = 0});
  final int tab;
  @override
  State<BoutiqueShell> createState() => _BoutiqueState();
}

class _BoutiqueState extends State<BoutiqueShell> {
  late int _i = widget.tab;
  String _q = '';
  String? _dom;

  Widget _head() => Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
        child: Row(children: [
          IconButton(onPressed: () => go(context, const _SettingsPage()), icon: const Icon(Icons.menu_rounded, size: 28)),
          const Spacer(),
          IconButton(onPressed: () => go(context, const NotificationsScreen()), icon: const Icon(Icons.notifications_none_rounded)),
          ListenableBuilder(
            listenable: _shop,
            builder: (_, __) => Badge(isLabelVisible: _shop.count > 0, label: m.Text('${_shop.count}'), child: IconButton(onPressed: () => go(context, const _CartPage()), icon: const Icon(Icons.shopping_cart_outlined))),
          ),
        ]),
      );

  void _filter() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (s) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Filtrer par domaine', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                ChoiceChip(label: const Text('Tous'), selected: _dom == null, onSelected: (_) { setState(() => _dom = null); Navigator.pop(s); }),
                for (final d in _domains) ChoiceChip(label: Text(d.$1), selected: _dom == d.$1, onSelected: (_) { setState(() => _dom = d.$1); Navigator.pop(s); }),
              ]),
            ]),
          ),
        ),
      );

  Widget _home() {
    final searching = _q.trim().isNotEmpty || _dom != null;
    final list = searching
        ? [for (final p in _products) if ((_dom == null || p.domain == _dom) && (_q.trim().isEmpty || '${p.title} ${p.sub} ${p.domain}'.toLowerCase().contains(_q.trim().toLowerCase()))) p]
        : [for (final id in _featured) _products.firstWhere((p) => p.id == id)];
    return ListView(padding: const EdgeInsets.only(bottom: 16), children: [
      _head(),
      Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 10), child: const _ProfileCard()),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          Expanded(child: TextField(onChanged: (v) => setState(() => _q = v), decoration: InputDecoration(hintText: 'Rechercher un produit…', prefixIcon: const Icon(Icons.search_rounded), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))))),
          const SizedBox(width: 8),
          GestureDetector(onTap: _filter, child: Container(width: 46, height: 46, decoration: BoxDecoration(gradient: _grad, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.tune_rounded, color: Colors.white))),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 14, 10, 4),
        child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 10, children: [
          for (final d in _domains)
            GestureDetector(
              onTap: () => go(context, _ListPage(d.$1, [for (final p in _products) if (p.domain == d.$1) p])),
              child: SizedBox(
                width: 80,
                child: Column(children: [
                  Container(width: 50, height: 50, decoration: BoxDecoration(color: d.$3.withValues(alpha: .14), shape: BoxShape.circle), child: Icon(d.$2, color: d.$3, size: 26)),
                  const SizedBox(height: 4),
                  Text(d.$1, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
        ]),
      ),
      const Center(child: Padding(padding: EdgeInsets.only(top: 4), child: Text('Touchez un domaine pour voir tous ses produits', style: TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8))))),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Row(children: [
          Expanded(child: Text(searching ? 'Résultats' : 'Produits digitaux', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
          if (!searching) TextButton(onPressed: () => go(context, const _ListPage('Tous les produits', _products)), child: const Text('Tout voir ›')),
        ]),
      ),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: list.isEmpty ? const Center(child: Text('Aucun produit trouvé.')) : _grid(list)),
      const Padding(padding: EdgeInsets.fromLTRB(16, 10, 16, 0), child: Text('Produits et prix d’exemple, à confirmer.', style: TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8)))),
    ]);
  }

  Widget _all() => ListView(padding: const EdgeInsets.all(16), children: [_head(), _grid(_products)]);

  Widget _orders() => ListenableBuilder(
        listenable: _shop,
        builder: (_, __) => ListView(padding: const EdgeInsets.all(16), children: [
          _head(),
          const Text('Mes achats', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          const SizedBox(height: 8),
          if (_shop.orders.isEmpty) const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: Text('Aucun achat pour le moment.'))),
          for (final o in _shop.orders)
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Text(o.no, style: const TextStyle(fontWeight: FontWeight.w900))), m.Text(_usd(o.total), style: const TextStyle(fontWeight: FontWeight.w900, color: _blue))]),
                const SizedBox(height: 4),
                for (final p in o.items) Text('• ${p.title}', style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 4),
                m.Text('${o.date.day.toString().padLeft(2, '0')}/${o.date.month.toString().padLeft(2, '0')}/${o.date.year} • ${o.method}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              ]),
            ),
        ]),
      );

  Widget _nav(int i, IconData ic, String l) {
    final on = _i == i;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _i = i),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(ic, color: on ? _blue : const Color(0xFF94A3B8)),
            Text(l, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: on ? _blue : const Color(0xFF94A3B8))),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pages = [_home(), _all(), _orders(), const SettingsBody()];
    final idx = _i > 2 ? _i - 1 : _i;
    return Scaffold(
      backgroundColor: dark ? null : _bg,
      body: SafeArea(child: pages[idx]),
      bottomNavigationBar: SafeArea(
        child: Container(
          decoration: BoxDecoration(color: surfaceOf(context), border: Border(top: BorderSide(color: lineOf(context)))),
          child: Row(children: [
            _nav(0, Icons.home_rounded, 'Accueil'),
            _nav(1, Icons.grid_view_rounded, 'Boutique'),
            Expanded(
              child: GestureDetector(
                onTap: () => go(context, const SupportScreen()),
                child: Container(margin: const EdgeInsets.symmetric(vertical: 4), height: 50, decoration: const BoxDecoration(gradient: _grad, shape: BoxShape.circle), child: const Icon(Icons.headset_mic_rounded, color: Colors.white)),
              ),
            ),
            _nav(3, Icons.inventory_2_outlined, 'Mes achats'),
            _nav(4, Icons.person_outline_rounded, 'Profil'),
          ]),
        ),
      ),
    );
  }
}
