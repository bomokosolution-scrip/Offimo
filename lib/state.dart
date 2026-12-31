// ignore_for_file: deprecated_member_use
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'push.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core.dart';

/// Clés publiques injectées à la compilation :
/// flutter build apk --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// Sans elles, l'application tourne en mode démonstration (données simulées).
class Backend {
  // Valeurs publiques (URL du projet + clé « publishable »), sûres dans l'application.
  // Ne JAMAIS mettre ici la clé « secret » / service_role.
  static const url = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://rqirbgfnecjtckdisbss.supabase.co');
  static const anon = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: 'sb_publishable_X_zgTawfJqPTThLvAFyl6g_VBPdsWHb');
  static bool _ready = false;
  static bool get configured => url.isNotEmpty && anon.isNotEmpty;

  /// Vrai seulement une fois Supabase initialisé (faux dans les tests => mode démo).
  static bool get enabled => _ready;
  static SupabaseClient get c => Supabase.instance.client;
  static Future<void> init() async {
    if (!configured) return;
    await Supabase.initialize(url: url, anonKey: anon);
    _ready = true;
  }

  static bool get signedIn => _ready && c.auth.currentSession != null;
}

class Notif {
  const Notif(this.id, this.body, this.at, this.read);
  final int id;
  final String body;
  final DateTime at;
  final bool read;
}

class Tx {
  const Tx(this.label, this.amount, this.date, this.kind);
  final String label, kind; // Dépôt, Retrait, Gain, Bonus, Mise
  final double amount;
  final DateTime date;
}

class Member {
  const Member(this.gen, this.username);
  final int gen;
  final String username;
}

double _d(Object? v) => (v as num?)?.toDouble() ?? 0;

String friendly(Object e) {
  if (e is PostgrestException) return e.message;
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('already') || m.contains('registered')) return 'Un compte existe déjà avec cette adresse e-mail.';
    if (m.contains('database error')) return 'Ce nom d’utilisateur est déjà pris ou invalide.';
    if (m.contains('rate limit') || m.contains('too many')) return 'Trop de tentatives. Patientez quelques minutes puis réessayez.';
    if (m.contains('password')) return 'Mot de passe refusé : choisissez-en un plus robuste.';
    if (m.contains('confirm')) return 'Confirmez d’abord votre adresse e-mail (lien reçu par e-mail).';
    if (m.contains('sending') && m.contains('email')) return 'Envoi de l’e-mail de confirmation impossible (limite du service e-mail de Supabase). Détail : ${e.message}';
    if (m.contains('signups not allowed') || m.contains('disabled')) return 'Les inscriptions sont désactivées dans Supabase.';
    return 'Opération impossible (${e.statusCode ?? '?'}) : ${e.message}';
  }
  if (e is FunctionException) {
    final d = e.details;
    if (d is Map && d['error'] != null) return '${d['error']}';
    return 'Le service est momentanément indisponible. Réessayez.';
  }
  return 'Connexion impossible. Vérifiez votre réseau puis réessayez.';
}

class AppState extends ChangeNotifier {
  AppState() {
    if (!live) _seedDemo();
  }
  bool get live => Backend.enabled;

  String username = 'joueur', referralCode = '';
  double deposit = 0, winnings = 0, bonus = 0, shopBalance = 0;
  List<Tx> txs = [];
  List<Notif> notifs = [];
  int get unread => notifs.where((n) => !n.read).length;

  Future<void> markNotifsRead() async {
    if (!live || unread == 0) return;
    notifs = [for (final n in notifs) Notif(n.id, n.body, n.at, true)];
    notifyListeners();
    try {
      await Backend.c.rpc('mark_notifications_read');
    } catch (_) {}
  }

  Future<void> deleteNotif(int id) async {
    notifs = notifs.where((n) => n.id != id).toList();
    notifyListeners();
    if (!live) return;
    try {
      await Backend.c.rpc('delete_my_notification', params: {'p_id': id});
    } catch (_) {}
  }
  List<Member> network = [];
  double get total => deposit + winnings + bonus;
  bool activated = false, hasPlayed = false, isAdmin = false, showFc = false, unlocked = false;
  int invites = 0, credits = 0, boardTheme = 0;
  String profile = 'aff'; // 'aff' | 'dames' | 'ludo'
  double giftPct = 0, houseRate = .12;
  String levelName = 'Bronze';
  String? nextLevel;
  int levelRate = 10, activeRefs = 0, levelNeed = 25;
  double fcRate = 2445, activationFee = 15;

  void setBoard(int i) {
    boardTheme = i;
    notifyListeners();
  }

  bool dark = false;
  String lang = 'fr';

  Future<void> loadPrefs() async {
    try {
      final p = await SharedPreferences.getInstance();
      dark = p.getBool('dark') ?? false;
      lang = p.getString('lang') ?? 'fr';
      showFc = p.getBool('showFc') ?? false;
      profile = p.getString('profile') == 'shop' ? 'shop' : 'aff';
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setProfile(String v) async {
    profile = v;
    notifyListeners();
    try {
      (await SharedPreferences.getInstance()).setString('profile', v);
    } catch (_) {}
  }

  Future<void> setDark(bool v) async {
    dark = v;
    notifyListeners();
    try {
      (await SharedPreferences.getInstance()).setBool('dark', v);
    } catch (_) {}
  }

  Future<void> setLang(String l) async {
    lang = l;
    notifyListeners();
    try {
      (await SharedPreferences.getInstance()).setString('lang', l);
    } catch (_) {}
  }

  String? get email => live ? Backend.c.auth.currentUser?.email : 'demo@offimo.app';

  Future<String?> sendActivationCode() async {
    if (!live) return null;
    try {
      await Backend.c.auth.signInWithOtp(email: email!, shouldCreateUser: false);
      return null;
    } catch (e) {
      return 'Envoi impossible pour le moment. Réessayez dans une minute.';
    }
  }

  Future<String?> verifyActivationCode(String code) async {
    if (!live) return code == '123456' ? null : 'Code incorrect (démo : 123456).';
    try {
      await Backend.c.auth.verifyOTP(email: email!, token: code.trim(), type: OtpType.email);
      return null;
    } catch (_) {
      return 'Code incorrect ou expiré.';
    }
  }

  void setShowFc(bool v) {
    showFc = v;
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setBool('showFc', v)).catchError((_) => false);
  }

  void _seedDemo() {
    deposit = 50;
    winnings = 120;
    bonus = 15;
    referralCode = 'demo';
    hasPlayed = true;
    final n = DateTime.now();
    txs = [
      Tx('Bonus affiliation G1', 15, n.subtract(const Duration(hours: 9)), 'Bonus'),
      Tx('Gain – Tournoi Ludo', 50, n.subtract(const Duration(days: 1)), 'Gain'),
      Tx('Gain – Dames', 70, n.subtract(const Duration(days: 2)), 'Gain'),
      Tx('Dépôt Mobile Money', 50, n.subtract(const Duration(days: 3)), 'Dépôt'),
    ];
    notifs = [Notif(0, 'Bienvenue sur OFFIMO ! (mode démonstration)', DateTime.now(), false)];
    network = const [
      Member(1, 'amani'), Member(1, 'grace_k'), Member(1, 'jonathan'),
      Member(2, 'esther'), Member(2, 'patrick'), Member(2, 'ruth'),
    ];
  }

  Future<void> refresh() async {
    if (!live) return;
    final c = Backend.c;
    final uid = c.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final p = await c.from('profiles').select('username,referral_code').eq('id', uid).single();
      final w = await c.from('wallets').select().eq('user_id', uid).single();
      final t = await c.from('transactions').select().order('created_at', ascending: false).limit(100);
      final n = await c.from('notifications').select().order('created_at', ascending: false).limit(50);
      final net = await c.rpc('my_network');
      username = p['username'] as String;
      referralCode = p['referral_code'] as String;
      deposit = _d(w['deposit_balance']);
      winnings = _d(w['winnings_balance']);
      bonus = _d(w['bonus_balance']);
      shopBalance = _d(w['shop_balance']);
      txs = [for (final r in t) Tx(r['label'] as String, _d(r['amount']), DateTime.parse(r['created_at'] as String).toLocal(), r['kind'] as String)];
      notifs = [for (final r in n) Notif((r['id'] as num).toInt(), r['body'] as String, DateTime.parse(r['created_at'] as String).toLocal(), r['read'] == true)];
      network = [for (final r in (net as List)) Member(r['gen'] as int, r['username'] as String)];
      final st = await c.rpc('my_status') as Map;
      activated = st['activated'] == true;
      hasPlayed = st['has_played'] == true;
      isAdmin = st['is_admin'] == true;
      unlocked = st['unlocked'] == true;
      invites = _d(st['invites']).round();
      credits = _d(st['credits']).round();
      giftPct = _d(st['pct']);
      houseRate = _d(st['house_rate']) > 0 ? _d(st['house_rate']) : .12;
      final lv = st['level'];
      if (lv is Map) {
        levelName = lv['name'] as String;
        levelRate = _d(lv['rate']).round();
        activeRefs = _d(lv['active']).round();
        levelNeed = _d(lv['need']).round();
        nextLevel = lv['next'] as String?;
      }
      fcRate = _d(st['fc_per_usd']) > 0 ? _d(st['fc_per_usd']) : 2445;
      activationFee = _d(st['activation_fee']) > 0 ? _d(st['activation_fee']) : 15;
      await c.rpc('touch');
      notifyListeners();
    } catch (e) {
      debugPrint('refresh: $e');
    }
  }

  Future<bool> usernameAvailable(String u) async {
    if (!live) return true;
    try {
      return await Backend.c.rpc('username_available', params: {'u': u}) as bool;
    } catch (_) {
      return true; // la vérification finale se fait à l'inscription
    }
  }

  /// Retourne null si OK, 'CONFIRM' si un e-mail de confirmation est requis, sinon un message d'erreur.
  Future<String?> signUp({required String name, required String email, required String phone, required String password, required String ref}) async {
    if (!live) {
      username = name;
      return null;
    }
    try {
      final r = await Backend.c.auth.signUp(email: email, password: password, data: {'username': name, 'phone': phone, 'ref': ref.trim()});
      if (r.session == null) return 'CONFIRM';
      await refresh();
      return null;
    } catch (e) {
      return friendly(e);
    }
  }

  Future<String?> signIn(String id, String password) async {
    if (!live) {
      username = id.contains('@') ? id.split('@').first : id;
      return null;
    }
    try {
      final r = await Backend.c.functions.invoke('login', body: {'identifier': id, 'password': password});
      final d = r.data as Map;
      await Backend.c.auth.setSession(d['refresh_token'] as String);
      await refresh();
      return null;
    } catch (e) {
      return friendly(e);
    }
  }

  Future<String?> forgot(String email) async {
    if (!live) return null;
    try {
      await Backend.c.auth.resetPasswordForEmail(email.trim());
      return null;
    } catch (e) {
      return friendly(e);
    }
  }

  Future<void> signOut() async {
    if (live) await Push.unregister();
    if (live) await Backend.c.auth.signOut();
    username = 'joueur';
    if (live) {
      deposit = winnings = bonus = 0;
      activated = hasPlayed = isAdmin = unlocked = false;
      invites = credits = 0;
      txs = [];
      notifs = [];
      network = [];
    }
    notifyListeners();
  }

  /// Dépôt : en mode réel, renvoie l'URL de paiement Afrisend ; le solde n'est crédité
  /// qu'à la réception du webhook signé (jamais sur la simple réponse de cette étape).
  Future<({String? error, String? url})> startDeposit(double a) async {
    if (!live) {
      if (a < 1) return (error: 'Le montant minimum est de ${usd(1)}.', url: null);
      deposit += a;
      txs.insert(0, Tx('Dépôt (démo)', a, DateTime.now(), 'Dépôt'));
      notifyListeners();
      return (error: null, url: null);
    }
    try {
      final r = await Backend.c.functions.invoke('create-payment', body: {'amount': a});
      final u = (r.data as Map)['payment_url'] as String?;
      return u == null ? (error: 'Paiement indisponible, réessayez.', url: null) : (error: null, url: u);
    } catch (e) {
      return (error: friendly(e), url: null);
    }
  }

  Future<String?> activate() async {
    if (!live) {
      if (deposit < activationFee) return 'Déposez d’abord ${usd(activationFee)} pour activer votre profil.';
      deposit -= activationFee;
      bonus += 3;
      activated = true;
      unlocked = true;
      notifyListeners();
      return null;
    }
    try {
      await Backend.c.rpc('activate_profile');
      await refresh();
      return null;
    } catch (e) {
      return friendly(e);
    }
  }

  Future<String?> myActivationCode() async {
    if (!live) return null;
    try {
      final r = await Backend.c.rpc('my_activation_code');
      return r is String && r.isNotEmpty ? r : null;
    } catch (_) {
      return null;
    }
  }

  Future<String?> redeemCode(String code) async {
    if (!live) {
      final e = await verifyActivationCode(code);
      return e ?? await activate();
    }
    try {
      await Backend.c.rpc('redeem_activation_code', params: {'p_code': code.trim()});
      await refresh();
      return null;
    } catch (e) {
      return friendly(e);
    }
  }

  Future<String?> sendToShop(double a) async {
    if (a <= 0) return 'Montant invalide.';
    if (a > bonus) return 'Solde Affiliation insuffisant.';
    if (!live) {
      bonus -= a;
      shopBalance += a;
      txs.insert(0, Tx('Envoi vers la Boutique', -a, DateTime.now(), 'Boutique'));
      notifyListeners();
      return null;
    }
    try {
      await Backend.c.rpc('send_to_shop', params: {'p_amount': a});
      await refresh();
      return null;
    } catch (e) {
      return friendly(e);
    }
  }

  Future<String?> shopPay(double a, String label) async {
    if (a > shopBalance) return 'Solde Boutique insuffisant. Envoyez d’abord de l’argent depuis votre Portefeuille (profil Affiliation).';
    if (!live) {
      shopBalance -= a;
      txs.insert(0, Tx(label, -a, DateTime.now(), 'Boutique'));
      notifyListeners();
      return null;
    }
    try {
      await Backend.c.rpc('shop_pay', params: {'p_amount': a, 'p_label': label});
      await refresh();
      return null;
    } catch (e) {
      return friendly(e);
    }
  }

  Future<String?> withdraw(double a, String method, String account, {String source = 'jeu'}) async {
    if (!live) {
      if (source == 'affiliation') {
        if (a < 15) return 'Le retrait minimum d’affiliation est de ${usd(15)}.';
        if (a > bonus) return 'Solde d’affiliation insuffisant.';
        bonus -= a;
      } else {
        if (a < 5) return 'Le retrait minimum est de ${usd(5)}.';
        if (!hasPlayed) return 'Participez d’abord à un duel ou à un tournoi.';
        if (a > winnings + deposit) return 'Solde de jeu insuffisant.';
        winnings -= a;
      }
      txs.insert(0, Tx('Retrait (démo)', -a, DateTime.now(), 'Retrait'));
      notifyListeners();
      return null;
    }
    try {
      await Backend.c.rpc('request_withdrawal', params: {'p_amount': a, 'p_method': method, 'p_account': account, 'p_source': source});
      await refresh();
      return null;
    } catch (e) {
      return friendly(e);
    }
  }
}

final appState = AppState();
