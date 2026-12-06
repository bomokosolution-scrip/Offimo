import 'package:flutter/material.dart' hide Text;

import 'core.dart';
import 'shell.dart' show SupportScreen;
import 'state.dart';

/// Assistant OFFIMO : réponses instantanées (sans IA payante), basées sur les vraies règles et les chiffres du joueur.
class Reply {
  const Reply(this.text, [this.chips = const []]);
  final String text;
  final List<String> chips;
}

class Brain {
  static const menu = ['Mon compte', 'Activation', 'Mon lien', 'Mes filleuls', 'Niveaux', 'Gains', 'Retrait', 'Dépôt', 'Jeux', 'Tournois', 'Amis et duels', 'Simulateur', 'Service client'];

  static String _n(String s) {
    const a = 'àâäáãçéèêëíìîïñóòôöõúùûüýÿœ';
    const b = 'aaaaaceeeeiiiinooooouuuuyyo';
    var r = s.toLowerCase();
    for (var i = 0; i < a.length; i++) {
      r = r.replaceAll(a[i], b[i]);
    }
    return r;
  }

  static bool _has(String n, List<String> ks) => ks.any(n.contains);

  static String get _salut {
    final h = DateTime.now().hour;
    return (h >= 18 || h < 5) ? 'Bonsoir' : 'Bonjour';
  }

  static const _enc = ['Bravo, vous avancez bien ! 👏', 'Chaque filleul compte 💪', 'Courage, le prochain niveau est proche 🚀', 'Réfléchis. Ose. Choisis bien 🌟'];

  static Reply start() => Reply(
      '$_salut ${appState.username} ! Je suis l\'assistant OFFIMO, disponible 24h/24.\n\nQuelle est votre préoccupation ?',
      ['Mon compte', 'Gains', 'Retrait', 'Mon lien', 'Menu complet']);

  static Reply answer(String raw) {
    final n = _n(raw.trim());
    final s = appState;
    if (n.isEmpty) return start();
    if (_has(n, ['merci', 'thanks'])) return const Reply('Avec plaisir ! 😊 Avez-vous une autre préoccupation ?', ['Menu complet']);
    if (_has(n, ['au revoir', 'bye', 'a bientot'])) return const Reply('Au revoir ! Je reste disponible 24h/24. 👋');
    if (_has(n, ['ca va', 'comment vas', 'comment allez'])) return const Reply('Très bien, merci ! 😊 Quelle est votre préoccupation ?', ['Menu complet']);
    if (_has(n, ['qui es', 'qui etes'])) return const Reply('Je suis l\'assistant virtuel d\'OFFIMO, « mon bureau mobile ». Je réponds sur le compte, l\'affiliation, les jeux et les retraits.', ['Menu complet']);
    if (RegExp(r'^(bonjour|bonsoir|salut|slt|hello|hi|coucou|cc|bjr|bsr|hey)\b').hasMatch(n) && n.split(' ').length <= 2) return start();
    if (_has(n, ['menu', 'rubrique', 'tout voir'])) return const Reply('Voici les rubriques. Choisissez-en une ou posez votre question.', menu);

    if (_has(n, ['simul', 'estim', 'combien je peux gagner'])) {
      final m = RegExp(r'(\d+)').firstMatch(n);
      if (m == null) return const Reply('Combien de filleuls voulez-vous simuler ? Écrivez un nombre, par exemple : simulateur 20');
      final x = int.parse(m.group(1)!);
      final g1 = x * 7.0;
      return Reply(
          'Simulation pour $x filleuls actifs (génération 1) :\n• Commissions d\'activation : ${usd(g1)} (7 \$ par filleul)\n• Chaque filleul de vos filleuls (génération 2) vous rapporte 2 \$, et la génération 3 : 1 \$.\n\n⚠️ Simple estimation, pas une promesse : un gain n\'est versé que lorsqu\'un filleul active réellement son profil.',
          ['Niveaux', 'Mes filleuls']);
    }
    if (_has(n, ['niveau', 'palier', 'bronze', 'argent', 'platine'])) {
      final nx = s.nextLevel == null ? 'Niveau maximum atteint 🎉' : 'Prochain : ${s.nextLevel} → il vous manque ${s.levelNeed} filleul(s) actif(s).';
      return Reply(
          'Niveaux d\'affiliation (filleuls directs actifs) :\n• Bronze : 0 → 10 %\n• Argent : 25 → 15 %\n• Or : 75 → 20 %\n• Platine : 150 → 25 %\n\nVotre niveau : ${s.levelName} (${s.levelRate} %) avec ${s.activeRefs} filleul(s) actif(s).\n$nx\n\nLe taux s\'applique à la part d\'OFFIMO (${(s.houseRate * 100).round()} %) sur les gains de vos invités : votre profit actuel est de ${(s.giftPct * 100).toStringAsFixed(1)} % de leurs gains. Seuls les filleuls actifs (profil activé) comptent.',
          ['Mes filleuls', 'Gains']);
    }
    if (_has(n, ['activ'])) {
      return Reply(
          s.activated
              ? 'Votre profil est déjà activé ✅. Vous touchez les commissions de vos 3 générations.'
              : 'L\'activation coûte ${usd(s.activationFee)}. Vous recevez 3 \$ de bonus et vous gagnez sur 3 générations : 7 \$ (génération 1), 2 \$ (génération 2) et 1 \$ (génération 3) à chaque activation.\n\nDéposez ${usd(s.activationFee)} puis touchez « Activer » sur l\'accueil.',
          ['Dépôt', 'Niveaux']);
    }
    if (_has(n, ['lien', 'parrain', 'code', 'invit', 'partag'])) {
      return Reply(
          'Votre code de parrainage : ${s.referralCode}.\nOuvrez l\'onglet Réseau pour copier ou partager votre lien en entier, sans le modifier.\n\nPaliers d\'invitations directes : 16 = affiliation débloquée + 1 tournoi sans miser · 32 = 2 · 64 = 4 · 128 = 8. Vous avez ${s.invites} invitation(s) et ${s.credits} tournoi(s) sans miser disponible(s).',
          ['Mes filleuls', 'Niveaux']);
    }
    if (_has(n, ['filleul', 'reseau', 'equipe', 'generation'])) {
      final g = [for (var i = 1; i <= 3; i++) s.network.where((m) => m.gen == i).length];
      return Reply(
          'Votre réseau :\n• Génération 1 : ${g[0]}\n• Génération 2 : ${g[1]}\n• Génération 3 : ${g[2]}\n\nUn filleul n\'apparaît pas si : il ne s\'est pas inscrit avec votre lien/code, ou son inscription n\'est pas terminée. ${_enc[DateTime.now().second % _enc.length]}',
          ['Mon lien', 'Gains']);
    }
    if (_has(n, ['retrait', 'retirer', 'sortir', 'cash'])) {
      return Reply(
          'Retraits :\n• Gains de jeu : minimum 5 \$ (il faut avoir déjà joué).\n• Affiliation / bonus : minimum 15 \$.\n• Mobile Money.\n\nVos soldes : dépôt ${usd(s.deposit)}, gains ${usd(s.winnings)}, bonus ${usd(s.bonus)}.\nAllez dans Finance > Retrait. L\'équipe valide votre demande avant paiement.',
          ['Gains', 'Dépôt']);
    }
    if (_has(n, ['depot', 'deposer', 'recharger', 'airtel', 'mpesa', 'm-pesa', 'orange', 'paiement'])) {
      return const Reply(
          'Pour déposer : Finance > Dépôt, choisissez le montant puis le moyen de paiement (Mobile Money). Le solde est crédité automatiquement après confirmation.\n\nSi votre dépôt n\'apparaît pas après quelques minutes, contactez le service client avec votre numéro de transaction.',
          ['Retrait', 'Service client']);
    }
    if (_has(n, ['gain', 'solde', 'commission', 'argent', 'bonus', 'combien'])) {
      return Reply(
          'Vos soldes :\n• Dépôt : ${usd(s.deposit)}\n• Gains de jeu : ${usd(s.winnings)}\n• Bonus (affiliation) : ${usd(s.bonus)}\n• Total : ${usd(s.deposit + s.winnings + s.bonus)}\n\nLes mises sont prélevées sur vos gains d\'abord, puis sur votre dépôt. Aucun gain n\'est garanti.',
          ['Retrait', 'Simulateur']);
    }
    if (_has(n, ['tournoi'])) {
      return const Reply(
          'Tournois :\n• Dames : 6 tournois (4 à 128 équipes), parties à 2 en élimination.\n• Ludo : 3 tournois (4, 16, 64), groupes de 4.\n• Seuls les rangs payés gagnent. Délai par coup : 30 secondes, sinon le système joue à votre place.\n• Tournois gratuits : déposez au moins 2 \$ ; l\'équipe OFFIMO les lance.\n\nMenu Tournois pour vous inscrire.',
          ['Jeux', 'Amis et duels']);
    }
    if (_has(n, ['ami', 'duel', 'defi'])) {
      return const Reply('Jouer avec un ami : onglet Amis > ajoutez-le par son nom d\'utilisateur, puis lancez un duel avec ou sans mise. Un chat est disponible pendant la partie. OFFIMO retient 12 % sur les duels payants.', ['Jeux', 'Tournois']);
    }
    if (_has(n, ['dame', 'ludo', 'jeu', 'jouer', 'robot', 'bot', 'entrain'])) {
      return const Reply(
          'Jeux :\n• Dames 10×10 : prise obligatoire, dame volante, recours possible.\n• Ludo : sortez un pion avec un 6, capturez, 6 = on rejoue.\n• Contre le robot : entraînement seulement, jamais de mise.\n• Contre un ami ou en tournoi : au payant.',
          ['Tournois', 'Amis et duels']);
    }
    if (_has(n, ['fc', 'franc', 'devise', 'dollar'])) {
      return Reply('Les soldes sont en dollars. Dans Profil, activez « Afficher en FC » pour voir les montants en francs congolais (1 \$ = ${s.fcRate.round()} FC).');
    }
    if (_has(n, ['compte', 'profil', 'moi', 'statut'])) {
      return Reply(
          'Profil de ${s.username} :\n• Profil : ${s.activated ? 'activé ✅' : 'non activé'}\n• Niveau : ${s.levelName} (${s.levelRate} %)\n• Code parrain : ${s.referralCode}\n• Solde total : ${usd(s.deposit + s.winnings + s.bonus)}\n• Invitations directes : ${s.invites}',
          ['Activation', 'Niveaux', 'Mon lien']);
    }
    if (_has(n, ['bloque', 'probleme', 'bug', 'erreur', 'aide', 'assistance', 'humain', 'agent', 'service client', 'whatsapp', 'contact'])) {
      return const Reply('Je vous mets en contact avec l\'équipe : le service client vous répond sous 24 h. Touchez le bouton ci-dessous pour ouvrir la messagerie.', ['Ouvrir le service client']);
    }
    return const Reply('Je n\'ai pas bien compris. Choisissez une rubrique, ou écrivez par exemple : « retrait », « mon lien », « niveaux ».', ['Menu complet', 'Service client']);
  }
}

class _Msg {
  _Msg(this.text, this.mine, [this.chips = const []]);
  final String text;
  final bool mine;
  final List<String> chips;
}

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantState();
}

class _AssistantState extends State<AssistantScreen> {
  final _msgs = <_Msg>[];
  final _in = TextEditingController();
  final _sc = ScrollController();

  @override
  void initState() {
    super.initState();
    final r = Brain.start();
    _msgs.add(_Msg(r.text, false, r.chips));
  }

  @override
  void dispose() {
    _in.dispose();
    _sc.dispose();
    super.dispose();
  }

  void _send(String t) {
    final txt = t.trim();
    if (txt.isEmpty) return;
    _in.clear();
    if (txt == 'Ouvrir le service client' || txt == 'Service client') {
      setState(() => _msgs.add(_Msg(txt, true)));
      go(context, const SupportScreen());
      return;
    }
    final r = Brain.answer(txt == 'Menu complet' ? 'menu' : txt);
    setState(() {
      _msgs.add(_Msg(txt, true));
      _msgs.add(_Msg(r.text, false, r.chips));
    });
    Future.delayed(const Duration(milliseconds: 60), () {
      if (_sc.hasClients) _sc.animateTo(_sc.position.maxScrollExtent + 200, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Row(children: [Icon(Icons.smart_toy_rounded, color: kGold), SizedBox(width: 10), Text('Assistant OFFIMO')])),
        body: Column(children: [
          Expanded(
            child: ListView.builder(
              controller: _sc,
              padding: const EdgeInsets.all(14),
              itemCount: _msgs.length,
              itemBuilder: (_, i) {
                final m = _msgs[i];
                final last = i == _msgs.length - 1;
                return Column(crossAxisAlignment: m.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .82),
                    decoration: BoxDecoration(
                        color: m.mine ? kNavy : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: m.mine ? null : Border.all(color: kLine)),
                    child: Text(m.text, style: TextStyle(color: m.mine ? Colors.white : kNavy, height: 1.4)),
                  ),
                  if (last && m.chips.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Wrap(spacing: 8, runSpacing: 6, children: [
                        for (final c in m.chips) ActionChip(label: Text(c), onPressed: () => _send(c)),
                      ]),
                    ),
                ]);
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _in,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    decoration: const InputDecoration(hintText: 'Posez votre question…'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: kNavy),
                    onPressed: () => _send(_in.text),
                    icon: const Icon(Icons.send_rounded)),
              ]),
            ),
          ),
        ]),
      );
}

class AssistantCard extends StatelessWidget {
  const AssistantCard({super.key});
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => go(context, const AssistantScreen()),
        child: Panel(
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: kNavy, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.smart_toy_rounded, color: kGold),
            ),
            const SizedBox(width: 12),
            const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Assistant OFFIMO', style: TextStyle(fontWeight: FontWeight.w800)),
              Text('Posez vos questions, 24h/24', style: TextStyle(fontSize: 12.5, color: Colors.black54)),
            ])),
            const Icon(Icons.chevron_right_rounded),
          ]),
        ),
      );
}
