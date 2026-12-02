/// LES GESTES RÉSERVÉS DE LA CAISSE PAR SESSIONS (lot SESS-CAISSE, PRD EX-25, section BK de la Direction du 23/11/2026 ; parité SIGH-CBG, 29/11/2026).
///
/// Sept droits de la fiche RBAC, déclarés au manifeste de la maquette (`N.GESTES`) et exportés dans la section `gestes` de `rbac.json` : ce fichier ne porte AUCUN nom de rôle de décision,
/// `DroitsGestes` LIT la fiche RBAC. Les listes ci-dessous ne sont que le DÉFAUT d'origine du manifeste (aucune fiche branchée) ; un test les compare à `rbac.json`. Les origines sont celles du
/// PRD (section 8), PROPOSÉES à la Direction ; une fiche de rôle accorde ou retire.
library;

/// Ouvrir sa session de caisse (fond déclaré par billetage), payer un remboursement sur bon validé, rendre ou conserver un trop-perçu dans SA session. Origine : le Caissier.
const String gesteOuvrirSessionCaisse = 'ouvrir_session_caisse';

/// Clôturer sa session de caisse (comptage, écart, motif). Origine : le Caissier.
const String gesteCloturerSessionCaisse = 'cloturer_session_caisse';

/// Valider la clôture d'une session (EN_ATTENTE_VALIDATION devient CLOTUREE), jamais celle de son propre agent, comptable compris (Direction, 23/11/2026, Q1). Origine : le Comptable et la
/// Directrice Administrative.
const String gesteValiderClotureCaisse = 'valider_cloture_caisse';

/// VALIDER UN REMBOURSEMENT (bon de retour ou d'avoir) : sans bon validé, la caisse ne rembourse pas (EX-19). Retour de médicament : ce geste suffit ; les autres motifs exigent aussi la
/// validation financière ([gesteValiderClotureCaisse]). Origine : le Gestionnaire de stock, la Directrice Administrative, le Comptable et le Pharmacien (rôle rouvert, section BL 3).
const String gesteValiderRemboursement = 'valider_remboursement';

/// APPROVISIONNER LA CAISSE depuis le coffre : mouvement interne tracé, signé, équilibré (EX-13). Origine : la Directrice Administrative et le Comptable.
const String gesteApprovisionnerCaisse = 'approvisionner_caisse';

/// QUALIFIER ET VALIDER UN ÉCART DE CAISSE (EX-18) : manquant ou excédent, par une écriture de régularisation datée et motivée du comptable. Origine : le Comptable.
const String gesteQualifierEcartCaisse = 'qualifier_ecart_caisse';

/// RÉGLER LES COUPURES ET LES SEUILS DE LA CAISSE (EX-06, EX-26) : coupures du franc, fond fixe, seuils d'écart et de liquidité, compte du coffre, comptes d'écart. Origine : l'administrateur et
/// la Directrice Administrative.
const String gesteReglerCoupuresCaisse = 'regler_coupures_caisse';

/// Le défaut d'origine de chaque geste (celui du manifeste).
const Map<String, List<String>> gestesCaisseDefaut = {
  gesteOuvrirSessionCaisse: ['caissier'],
  gesteCloturerSessionCaisse: ['caissier'],
  gesteValiderClotureCaisse: ['comptable', 'da'],
  gesteValiderRemboursement: ['stock', 'da', 'comptable', 'pharmacien'],
  gesteApprovisionnerCaisse: ['da', 'comptable'],
  gesteQualifierEcartCaisse: ['comptable'],
  gesteReglerCoupuresCaisse: ['admin', 'da'],
};
