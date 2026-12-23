import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import 'core.dart';
import 'design.dart';
import 'shell.dart' show SupportScreen, NotificationsScreen, WalletTab;

const _pink = Color(0xFFEC4899);
const _violet = Color(0xFF8B5CF6);
const _grad = LinearGradient(colors: [_pink, _violet]);

class _Product {
  const _Product(this.name, this.kind, this.price, this.old, this.tag, this.icon, this.c1, this.c2);
  final String name, kind, tag;
  final double price, old;
  final IconData icon;
  final Color c1, c2;
}

// Produits d’exemple (aucun catalogue en ligne pour l’instant).
const _products = [
  _Product('L’Art de Vendre en Ligne', 'Ebook • PDF', 14.99, 24.99, 'NOUVEAU', Icons.menu_book_rounded, Color(0xFFFBCFE8), Color(0xFFF9A8D4)),
  _Product('Instagram Rentable', 'Formation • 6h30 vidéo', 39.99, 66.99, '-40 %', Icons.play_circle_rounded, Color(0xFF6D28D9), Color(0xFF4C1D95)),
  _Product('Planner Organisation 2025', 'Template • Canva', 19.99, 29.99, 'POPULAIRE', Icons.grid_view_rounded, Color(0xFFFDE68A), Color(0xFFFCD34D)),
  _Product('Guide Pinterest Débutantes', 'Guide PDF • 85 pages', 9.99, 14.99, '', Icons.push_pin_rounded, Color(0xFFFECACA), Color(0xFFFDA4AF)),
];

class BoutiqueShell extends StatefulWidget {
  const BoutiqueShell({super.key});
  @override
  State<BoutiqueShell> createState() => _BoutiqueState();
}

class _BoutiqueState extends State<BoutiqueShell> {
  int _i = 0, _cart = 0;
  int _cat = 0;

  Widget _head() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: Row(children: [
          const OffimoLogo(size: 46, tagline: false),
          const SizedBox(width: 10),
          const Expanded(child: Text('mon bureau mobile', style: TextStyle(color: Color(0xFF64748B), fontSize: 12))),
          IconButton(onPressed: () => go(context, const NotificationsScreen()), icon: const Icon(Icons.notifications_none_rounded)),
          Badge(isLabelVisible: _cart > 0, label: m.Text('$_cart'), child: IconButton(onPressed: () => showMsg(context, _cart == 0 ? 'Votre panier est vide.' : 'Paiement des produits : bientôt disponible.'), icon: const Icon(Icons.shopping_cart_outlined))),
        ]),
      );

  Widget _banner() => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFFBCFE8), Color(0xFFC4B5FD)]), borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          Container(width: 54, height: 54, decoration: const BoxDecoration(gradient: _grad, shape: BoxShape.circle), child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              m.Text(appState.username.isEmpty ? 'Boutique OFFIMO' : 'Boutique de ${appState.username}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF111111))),
              const Text('● Profil actif', style: TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w700, fontSize: 12.5)),
            ]),
          ),
          TextButton(
            onPressed: () => Navigator.pushAndRemoveUntil(context, fadeRoute(const ProfileChoiceScreen()), (_) => false),
            style: TextButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF111111), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
            child: const Text('Changer ›', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ]),
      );

  Widget _cats() {
    const c = [('Ebooks', Icons.menu_book_rounded, _pink), ('Formations', Icons.play_circle_rounded, _violet), ('Templates', Icons.grid_view_rounded, Color(0xFFF97316)), ('Audio', Icons.headphones_rounded, Color(0xFF10B981))];
    return Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      for (var i = 0; i < c.length; i++)
        GestureDetector(
          onTap: () => setState(() => _cat = i),
          child: Column(children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(color: c[i].$3.withValues(alpha: _cat == i ? .25 : .12), shape: BoxShape.circle, border: _cat == i ? Border.all(color: c[i].$3, width: 2) : null),
              child: Icon(c[i].$2, color: c[i].$3, size: 28),
            ),
            const SizedBox(height: 4),
            Text(c[i].$1, style: TextStyle(fontSize: 12, fontWeight: _cat == i ? FontWeight.w800 : FontWeight.w500)),
          ]),
        ),
    ]);
  }

  Widget _card(_Product p) => Container(
        decoration: BoxDecoration(color: surfaceOf(context), borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .07), blurRadius: 10, offset: const Offset(0, 4))]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              height: 92,
              width: double.infinity,
              decoration: BoxDecoration(gradient: LinearGradient(colors: [p.c1, p.c2])),
              child: Stack(children: [
                Center(child: Icon(p.icon, size: 46, color: Colors.white.withValues(alpha: .9))),
                if (p.tag.isNotEmpty) Positioned(left: 8, top: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: _violet, borderRadius: BorderRadius.circular(6)), child: Text(p.tag, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800)))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                Text(p.kind, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                const SizedBox(height: 4),
                Row(children: [
                  m.Text('\$${p.price.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF5B21B6))),
                  const SizedBox(width: 6),
                  m.Text('\$${p.old.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough)),
                ]),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () => setState(() => _cart++),
                  child: Container(
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(gradient: _grad, borderRadius: BorderRadius.circular(10)),
                    child: const FittedBox(child: Text('🛒 Ajouter au panier', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12))),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      );

  Widget _grid() => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: .66,
        children: [for (final p in _products) _card(p)],
      );

  Widget _home() => ListView(padding: const EdgeInsets.only(bottom: 16), children: [
        _head(),
        _banner(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: TextField(decoration: InputDecoration(hintText: 'Rechercher un produit…', prefixIcon: const Icon(Icons.search_rounded), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
        ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _cats()),
        const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 2), child: Text('Produits digitaux', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17))),
        const Padding(padding: EdgeInsets.only(left: 16, bottom: 8), child: Text('Produits d’exemple : le catalogue arrive bientôt.', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _grid()),
        Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFF9A8D4), Color(0xFFA78BFA)]), borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Mon Solde 👑', style: TextStyle(color: Colors.white, fontSize: 15)),
                FittedBox(fit: BoxFit.scaleDown, child: Text(usd(appState.total), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900))),
              ]),
            ),
            TextButton(
              onPressed: () => go(context, const _Plain('Portefeuille', WalletTab())),
              style: TextButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF5B21B6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
              child: const Text('Voir mes gains ›', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
      ]);

  Widget _shop() => ListView(padding: const EdgeInsets.all(16), children: [_grid()]);

  Widget _empty(String t, IconData i) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(i, size: 56, color: const Color(0xFFC4B5FD)), const SizedBox(height: 10), Text(t, style: const TextStyle(fontWeight: FontWeight.w700))]));

  Widget _profile() => ListView(padding: const EdgeInsets.all(16), children: [
        _banner(),
        const SizedBox(height: 14),
        Panel(child: Column(children: [
          ListTile(leading: const Icon(Icons.swap_horiz_rounded), title: const Text('Changer de profil'), onTap: () => Navigator.pushAndRemoveUntil(context, fadeRoute(const ProfileChoiceScreen()), (_) => false)),
          ListTile(leading: const Icon(Icons.support_agent_rounded), title: const Text('Service client'), onTap: () => go(context, const SupportScreen())),
        ])),
      ]);

  Widget _nav(int i, IconData ic, String l) {
    final on = _i == i;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _i = i),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(ic, color: on ? _pink : const Color(0xFF94A3B8)),
            Text(l, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: on ? _pink : const Color(0xFF94A3B8))),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_home(), _shop(), _empty('Aucun achat pour le moment', Icons.folder_open_rounded), _profile()];
    final idx = _i > 1 ? _i - 1 : _i;
    return Scaffold(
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
            _nav(3, Icons.folder_open_rounded, 'Mes achats'),
            _nav(4, Icons.person_outline_rounded, 'Profil'),
          ]),
        ),
      ),
    );
  }
}

class _Plain extends StatelessWidget {
  const _Plain(this.title, this.child);
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)), body: child);
}
