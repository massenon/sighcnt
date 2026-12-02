/// LE BARÈME DE L'AIB, VU PAR LA RETENUE SUR FACTURE FOURNISSEUR ET PAR L'AIB SUBI (M7 vers M12) : une lecture du barème de la clinique (lot FISC-2), jamais un second barème.
///
/// Le barème est celui de `aib.dart` : `situationsAib` (le code, le libellé, le déclencheur, la FAMILLE `acheteur` ou `retenue_tiers`) et `baremeAib` (une fiche par version datée et
/// par situation, `aValider` tant que la Direction ne l'a pas arrêtée). Ce fichier ne porte AUCUN taux, AUCUNE date, AUCUN code de situation : il lit ces deux collections et rend
/// la réponse sous la forme que les pièces d'achat consomment ([CpdTauxAib]).
///
/// Une version est ARRÊTÉE (`aValider` n'est pas vrai) ou NON ARRÊTÉE (marquée à valider). Seule une version arrêtée s'applique à une retenue : un taux non arrêté est proposé à la
/// Direction, il ne sert jamais à retenir quoi que ce soit. Sans version arrêtée en vigueur, le moteur rend un taux absent (jamais zéro), le code nommé `AIB_SANS_BAREME` ET le motif.
/// Le logiciel PROPOSE, le comptable DÉCIDE : le barème et la catégorie de la retenue se choisissent à chaque opération (aucun défaut silencieux).
library;

import '../referentiels/versions_datees.dart';
import 'aib.dart';
import 'cpd_parametres_aib.dart' show CpdFiche, cpaCompteAibImputationGraine, cpaCompteAibRetenuGraine, cpaCompteAibSubiGraine;

/// Les trois comptes d'AIB de la GRAINE (jamais lus par un moteur : les pièces lisent la rubrique `comptes` des paramètres, `cpaComptesALaDate`) : l'AIB retenu (dette envers
/// l'État), l'AIB subi (créance sur l'État), l'imputation sur l'impôt sur les bénéfices.
const String cpdCompteAibRetenu = cpaCompteAibRetenuGraine;
const String cpdCompteAibSubi = cpaCompteAibSubiGraine;
const String cpdCompteAibImputation = cpaCompteAibImputationGraine;

/// Le code du refus nommé quand aucune version arrêtée ne couvre la situation à la date (un tiret n'est pas un zéro).
const String cpdCodeAibSansBareme = 'AIB_SANS_BAREME';

/// LES DEUX BARÈMES (lot FISC-2) : la retenue sur la facture d'un tiers, et le barème par situation de l'acheteur. Les codes sont ceux du champ `famille` d'une situation.
const String cpdBaremeRetenueTiers = 'retenue_tiers';
const String cpdBaremeSituationAcheteur = 'acheteur';

const List<(String, String)> cpdBaremesAib = [
  (cpdBaremeRetenueTiers, 'Retenue sur la facture d’un tiers'),
  (cpdBaremeSituationAcheteur, 'Barème par situation de l’acheteur'),
];

/// Le libellé d'un barème (son code à défaut).
String cpdLibelleBareme(String? code) => [for (final b in cpdBaremesAib) if (b.$1 == code) b.$2].firstOrNull ?? '${code ?? ''}';

/// Le barème d'une situation : son champ `famille`. Une situation SANS ce champ appartient au barème par situation de l'acheteur, le seul qui existait avant FISC-2.
String cpdBaremeDeSituation(CpdFiche s) => '${s['famille'] ?? ''}'.isEmpty ? cpdBaremeSituationAcheteur : '${s['famille']}';

/// Une version est-elle arrêtée ? Elle l'est tant que la fiche n'est pas marquée `aValider`.
bool cpdEstArretee(CpdFiche f) => f['aValider'] != true;

String _pct(num t) => t == t.roundToDouble() ? '${t.toInt()}' : '$t'.replaceAll('.', ',');

String _dateFr(String iso) => '${iso.substring(8, 10)}/${iso.substring(5, 7)}/${iso.substring(0, 4)}';

/// Ce que le moteur répond pour une situation à une date : le taux (absent si rien ne s'applique), la version retenue, et toujours un MOTIF.
class CpdTauxAib {
  const CpdTauxAib({required this.taux, required this.motif, this.version, this.enAttente = const [], this.code});

  /// Le taux en vigueur (en %), `null` si aucune version arrêtée ne couvre la date.
  final num? taux;
  final String motif;

  /// La version arrêtée qui s'applique (`null` si aucune).
  final CpdFiche? version;

  /// Les versions non arrêtées de la situation : proposées à la Direction, jamais appliquées.
  final List<CpdFiche> enAttente;

  /// `AIB_SANS_BAREME` quand [taux] est absent, `null` sinon.
  final String? code;

  bool get ok => taux != null;
}

/// Les situations ACTIVES, dans l'ordre déclaré (puis par code), tous barèmes confondus.
List<CpdFiche> cpdSituationsActives(Iterable<CpdFiche> situations) => aibSituationsActives(AibDonnees(situations: situations.toList()), famille: 'tous');

/// Le taux de la situation [situation] en vigueur à [date] : la version ARRÊTÉE et ACTIVE du barème de la clinique (`aibTauxALaDate`). Une version non arrêtée est ignorée et
/// nommée au motif ; une situation absente ou archivée est refusée en le disant.
CpdTauxAib cpdTauxAibALaDate(Iterable<CpdFiche> versions, String situation, DateTime date, {Iterable<CpdFiche>? situations}) {
  // Sans les situations (calcul de taux seul, sans pièce), la situation est celle que nomment les versions.
  final d = AibDonnees(situations: situations?.toList() ?? [{'code': situation, 'libelle': situation}], bareme: versions.toList());
  final jour = isoJour(date);
  final enAttente = [for (final v in aibVersionsBareme(d, situation)) if (!cpdEstArretee(v)) v];
  final r = aibTauxALaDate(d, situation, jour);
  if (r['ok'] != true) {
    return CpdTauxAib(taux: null, enAttente: enAttente, code: cpdCodeAibSansBareme, motif: '${r['motif']}');
  }
  final libelle = '${r['libelle'] ?? situation}';
  if (r['arrete'] != true) {
    return CpdTauxAib(
        taux: null,
        enAttente: enAttente,
        code: cpdCodeAibSansBareme,
        motif: 'Aucune version arrêtée pour la situation « $libelle » au ${_dateFr(jour)} : ${_pct(r['taux'] as num)} % figure au barème mais n’est pas arrêté, à valider par la Direction.');
  }
  final v = [for (final x in versions) if (x['id'] == r['versionId']) x].firstOrNull;
  final effet = '${r['dateEffet'] ?? ''}';
  return CpdTauxAib(
      taux: r['taux'] as num,
      version: v,
      enAttente: enAttente,
      motif: 'Taux de ${_pct(r['taux'] as num)} % arrêté${effet.isEmpty ? '' : ', en vigueur depuis le ${_dateFr(effet.substring(0, 10))}'}.');
}

/// Le barème tel qu'il s'applique à [date] : une ligne par situation ACTIVE (code, libellé, réponse du moteur). [bareme] : seulement les situations de ce barème
/// (`cpdBaremesAib`) ; absent, toutes.
List<({String code, String libelle, CpdTauxAib reponse})> cpdBaremeEnVigueur(Iterable<CpdFiche> situations, Iterable<CpdFiche> versions, DateTime date, {String? bareme}) => [
      for (final s in cpdSituationsActives(situations))
        if (bareme == null || cpdBaremeDeSituation(s) == bareme)
          (
            code: '${s['code']}',
            libelle: '${s['libelle'] ?? s['code']}',
            reponse: cpdTauxAibALaDate(versions, '${s['code']}', date, situations: situations),
          )
    ];

/// Le refus nommé du CHOIX DU BARÈME d'une opération où l'AIB s'applique, ou `null` : le barème est OBLIGATOIRE (`AIB_BAREME_REQUIS`, aucun défaut silencieux), connu
/// (`AIB_BAREME_INCONNU`), et la situation choisie lui appartient (`AIB_SITUATION_HORS_BAREME`).
String? cpdRefusChoixBareme(String? bareme, String? situation, Iterable<CpdFiche> situations) {
  final b = (bareme ?? '').trim();
  if (b.isEmpty) {
    return 'AIB_BAREME_REQUIS : choisir le barème de l’AIB de cette opération (retenue sur la facture d’un tiers, ou barème par situation de l’acheteur). Aucun barème n’est supposé.';
  }
  if (!cpdBaremesAib.any((x) => x.$1 == b)) return 'AIB_BAREME_INCONNU : le barème « $b » n’existe pas.';
  final s = (situation ?? '').trim();
  if (s.isEmpty) return 'AIB_SITUATION_INCONNUE : la catégorie de la retenue est obligatoire.';
  final sit = [for (final x in cpdSituationsActives(situations)) if ('${x['code']}' == s) x].firstOrNull;
  if (sit == null) return 'AIB_SITUATION_INCONNUE : la situation « $s » n’existe pas au barème de l’AIB.';
  if (cpdBaremeDeSituation(sit) != b) {
    return 'AIB_SITUATION_HORS_BAREME : « ${sit['libelle'] ?? s} » relève du barème « ${cpdLibelleBareme(cpdBaremeDeSituation(sit))} », pas de « ${cpdLibelleBareme(b)} ».';
  }
  return null;
}

/// Le montant de l'acompte retenu sur [base] au [taux] (en %), arrondi au franc : `base * taux / 100`.
int cpdMontantAib(num base, num taux) => (base * taux / 100).round();
