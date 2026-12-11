import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../../core/jetons_shell.dart';
import '../../core/service_parametres.dart';
import '../../donnees/facture_sortie_poste.dart';
import '../../donnees/prestations_sejour_poste.dart';
import '../../donnees/magasin.dart';
import '../../donnees/lecture_factures_poste.dart' show avecServiceDesLignes;
import '../../donnees/session_caisse_poste.dart';
import '../../donnees/tarifs_poste.dart';
import '../../impression/apercu.dart';
import '../../kit/kit.dart';
import '../../shell/contexte_ecran.dart';
import '../../shell/gestes_ecran.dart';
import '../../donnees/normalisation_mecef.dart';
import 'annonce_normalisation.dart';
import 'commun.dart';
import 'engagement.dart';
import 'saisie_versements.dart';
import '../../donnees/parcours_caisse.dart' show RefusCaisse, encaisserFacture;
import 'session_ecrans.dart';
import 'impression.dart';

const _naturesLigne = [
  OptionChamp('acte', 'Acte / consultation'),
  OptionChamp('analyse', 'Analyse de laboratoire'),
  OptionChamp('medicament', 'Médicament'),
  OptionChamp(natureLigneConsommable, 'Consommable'),
  OptionChamp('hospitalisation', 'Journée d’hospitalisation'),
  OptionChamp('libre', 'Ligne libre'),
];

const _libellesNature = {
  'acte': 'Acte',
  'analyse': 'Analyse',
  'medicament': 'Médicament',
  natureLigneConsommable: 'Consommable',
  'hospitalisation': 'Hospitalisation',
  'libre': 'Divers',
};

/// Un article proposé au catalogue : libellé, prix, et ce qui décide de sa catégorie de garantie (secteur) ou de son stock (produit).
typedef _Article = ({
  String libelle,
  num prix,
  String? produitId,
  String? secteur,
  // Le RÉGIME d'hospitalisation (type de chambre) que lit la cascade des taux ; `null` hors journée d'hospitalisation.
  String? regime,
  // Le groupe de taxe DGI de la prestation (Configuration v2, 07/12/2026) : il l'emporte sur la table par catégorie ; `null` tant qu'il n'est pas réglé.
  String? groupeTaxe
});

/// `m8-facturation` — « Nouvelle facture » : patient, prestations, prise en charge (RG-09) par ligne, encaissement.
/// Un patient non assuré reçoit UNE pièce ; un assuré dont les lignes se partagent en reçoit DEUX (`-A` couvert, `-B` non couvert) —
/// la décision vit dans `packages/domaine` (`emettreFacture`), rejouée sur les vecteurs de l'écran réel de la maquette.
class EcranFacturation extends StatefulWidget with EcranMaquette {
  const EcranFacturation({super.key});

  @override
  String get titre => 'Nouvelle facture';

  @override
  String get description =>
      'Établissement d’une facture : sélection du patient, ajout des prestations et médicaments, calcul de la prise en charge et encaissement.';

  @override
  String get regle =>
      'Les médicaments sont ajoutés au prix d’achat, sans marge. La prise en charge assurance n’est appliquée que si la carte est valide à la date de facturation.';

  @override
  State<EcranFacturation> createState() => _EtatFacturation();
}

class _EtatFacturation extends State<EcranFacturation> {
  final List<Fiche> _lignes = [];
  ContexteEcran? _c;

  late ControleurFormulaire _patient;
  late ControleurFormulaire _client;
  static const _idLibre = '__libre__';
  late ControleurFormulaire _nature;
  late ControleurFormulaire _ajout;
  late ControleurFormulaire _reglement;
  // Le N° DE BON / accord de prise en charge (Direction, 06/12/2026) : saisi quand la pièce porte une part assurance, EXIGÉ quand la convention de la compagnie l'exige.
  late ControleurFormulaire _bon;
  // Le bon de l'assurance COMPLÉMENTAIRE (rang 2) : chaque facture de la chaîne porte le sien.
  late ControleurFormulaire _bon2;
  // Le RÈGLEMENT DIFFÉRÉ (Direction, 01/12/2026) : case, date promise, modalité et tranches de l'engagement de paiement posé à l'émission ; réservé au geste `caisse_accorder_differe`.
  late ControleurFormulaire _differe;
  List<Fiche> _patients = const [];
  List<_Article> _articles = const [];
  String _natureVue = '';
  int? _articleVu;

  // Les contrôleurs dépendent du magasin (patients, natures) : ils naissent au premier `build`, quand le contexte existe.
  bool _pret = false;

  /// L'admission dont la FACTURE DE SORTIE est en cours de composition (reprise depuis « Sorties d'hospitalisation ») : la pièce émise la porte, ce qui interdit un second encaissement du séjour.
  String? _sortieAdmissionId;

  /// Les prestations d'un patient SANS admission (bloc ambulatoire, urgences, observation) reprises depuis leur écran : la pièce porte l'origine « prestations », ses lignes marquent leurs sources.
  bool _prestationsSansAdmission = false;

  /// Reprend la proposition déposée par « Sorties d'hospitalisation » : le patient, la nature « Hospitalisation » et les lignes de la facture de sortie, préremplis. Une seule fois.
  void _reprendreSortie(ContexteEcran c) {
    final p = FactureSortiePoste.enAttente.value;
    if (p == null) return;
    FactureSortiePoste.enAttente.value = null;
    if (!_patients.any((x) => '${x['id']}' == '${p['patientId']}')) return;
    // La nature de la pièce suit le parcours : la fin de prise en charge d'un patient sans admission (consultation, urgences, soins ambulatoires) n'est pas une « Hospitalisation ».
    final codeNature = hosTypesPriseEnCharge.where((t) => t.code == '${p['service'] ?? ''}').map((t) => t.natureFacture).firstOrNull ?? 'HOSP';
    final nature = c.magasin.collection('naturesFacture').actives.where((x) => '${x['code']}' == codeNature).firstOrNull;
    _patient.poser('patient', '${p['patientId']}');
    if (nature != null) _nature.poser('nature', '${nature['libelle']}');
    _lignes
      ..clear()
      ..addAll([for (final l in (p['lignes'] as List)) {...(l as Map).cast<String, Object?>()}]);
    _sortieAdmissionId = p['admissionId'] == null ? null : '${p['admissionId']}';
    _prestationsSansAdmission = p['admissionId'] == null && p['origine'] == 'prestations';
    _proposerReglement();
  }

  void _preparer(ContexteEcran c) {
    _pret = true;
    final m = c.magasin;
    _patients = trierPar(m.collection('patients').actives, (p) => p['code']);
    final natures = trierPar(
        m.collection('naturesFacture').actives, (x) => x['ordre']);
    _patient = ControleurFormulaire([
      ChampDef(
          nom: 'patient',
          libelle: 'Patient',
          type: TypeChamp.select,
          col: ColChamp.plein,
          recherche: true,
          indicatif: 'Choisir un patient',
          options: [
            const OptionChamp(_idLibre, 'Client libre (vente sans dossier patient)'),
            for (final p in _patients)
              OptionChamp('${p['id']}', '${p['nom']} ${p['prenom']}')
          ])
    ], {
      'patient': _patients.isEmpty ? '' : '${_patients.first['id']}'
    });
    _client = ControleurFormulaire(const [
      ChampDef(
          nom: 'clientNom',
          libelle: 'Nom du client (facultatif)',
          col: ColChamp.demi,
          aide: 'Laissé vide, la pièce porte « Client libre ». Aucun dossier patient n’est ouvert, aucun code patient consommé.'),
      ChampDef(nom: 'clientTelephone', libelle: 'Téléphone (facultatif)', col: ColChamp.demi),
    ], const {});
    _client.addListener(() => setState(() {}));
    _nature = ControleurFormulaire([
      ChampDef(
          nom: 'nature',
          libelle: 'Nature de la facture',
          type: TypeChamp.select,
          col: ColChamp.plein,
          requis: true,
          indicatif: '— Nature de la facture —',
          options: [
            for (final x in natures)
              OptionChamp('${x['libelle']}', '${x['libelle']}')
          ])
    ]);
    _ajout = ControleurFormulaire([
      const ChampDef(
          nom: 'nature',
          libelle: 'Nature',
          type: TypeChamp.select,
          requis: true,
          col: ColChamp.tiers,
          options: _naturesLigne),
      const ChampDef(
          nom: 'prestation',
          libelle: 'Prestation',
          type: TypeChamp.select,
          col: ColChamp.tiers,
          indicatif: 'Choisir une prestation',
          recherche: true,
          condition: (
            controle: 'nature',
            quand: ['acte', 'analyse', 'medicament', natureLigneConsommable, 'hospitalisation']
          )),
      const ChampDef(
          nom: 'designation',
          libelle: 'Désignation',
          col: ColChamp.tiers,
          indicatif: 'Désignation de la prestation',
          condition: (controle: 'nature', quand: ['libre'])),
      const ChampDef(
          nom: 'quantite', libelle: 'Qté', type: TypeChamp.nombre, col: ColChamp.sixieme),
      const ChampDef(
          nom: 'prix',
          libelle: 'Prix unitaire',
          type: TypeChamp.nombre,
          col: ColChamp.sixieme),
      // « On ne fait pas de remise » (Direction, 01/12/2026) : plus de champs Remise, Type de remise, Motif de remise ; une ligne se saisit sans remise.
    ], {
      'nature': 'acte',
      'quantite': '1',
      'prix': '0',
    });
    _reglement = ControleurFormulaire([
      ChampDef(
          nom: 'mode',
          libelle: 'Mode de règlement',
          type: TypeChamp.select,
          requis: true,
          col: ColChamp.plein,
          options: [
            // Les types de versement EN SERVICE (paramètres de la caisse), jamais une liste écrite ici.
            // Guichet d'un patient : ni chèque ni virement (06/12/2026).
            for (final t in _modesGuichet(m)) OptionChamp(t.code, t.libelle)
          ]),
      const ChampDef(
          nom: 'regle',
          libelle: 'Montant réglé (FCFA)',
          type: TypeChamp.nombre,
          col: ColChamp.plein),
      const ChampDef(
          nom: 'dissocier',
          libelle:
              'Opération de caisse détachée du dossier patient (vente au comptoir)',
          type: TypeChamp.case_,
          col: ColChamp.plein),
      // Le choix du caissier à la vente (02/12/2026) : la facture NORMALISÉE passe par l'API e-MECeF de la DGI ; la facture SIMPLE n'est jamais transmise. Module MECeF fermé : pas de choix.
      if (mecefEnService(m))
        const ChampDef(
            nom: 'typeFacture',
            libelle: 'Type de facture',
            type: TypeChamp.select,
            col: ColChamp.plein,
            options: [
              OptionChamp('normalisee', 'Facture normalisée'),
              OptionChamp('simple', 'Facture simple'),
            ]),
    ], {
      'regle': '0',
      'typeFacture': 'normalisee',
    });
    _bon = ControleurFormulaire(const [
      ChampDef(
          nom: 'bon',
          libelle: 'N° de bon / accord de prise en charge',
          col: ColChamp.plein,
          aide: 'Le numéro du bon remis par le patient. Il est porté sur la pièce, sur chaque ligne couverte et repris au relevé mensuel de la compagnie.'),
    ], {
      'bon': ''
    });
    _bon2 = ControleurFormulaire(const [
      ChampDef(nom: 'bon2', libelle: 'N° de bon de l’assurance complémentaire', col: ColChamp.plein, aide: 'Le bon propre à la facture complémentaire (rang 2).'),
    ], {
      'bon2': ''
    });
    final joursDiffere = seuilClinique(m, cleCaisseDiffereJoursMax, c.aujourdhui);
    const quandDiffere = (controle: 'differe', quand: ['true']);
    _differe = ControleurFormulaire([
      const ChampDef(nom: 'differe', libelle: 'Règlement différé (reste dû à régler plus tard)', type: TypeChamp.case_, col: ColChamp.plein),
      champDateEngagement(libelle: 'Reste dû à régler avant le', condition: quandDiffere),
      champModaliteEngagement(condition: quandDiffere),
      champTranchesEngagement(condition: (controle: 'modalite', quand: ['echeancier'])),
    ], {
      'differe': false,
      'dateEngagement': iso(c.aujourdhui.add(Duration(days: joursDiffere))),
      'tranches': '1',
    });
    _patient.addListener(_majPatient);
    _ajout.addListener(_majAjout);
    _remplirArticles(m);
  }

  @override
  void dispose() {
    if (_pret) {
      _patient.dispose();
      _client.dispose();
      _nature.dispose();
      _ajout.dispose();
      _reglement.dispose();
      _bon.dispose();
      _bon2.dispose();
      _differe.dispose();
    }
    super.dispose();
  }

  /// Le rôle de la session détient-il le geste « Accorder un règlement différé » ? Sans lui, la case n'existe pas (jamais grisée).
  bool _peutDifferer(ContexteEcran c) => gestePeutEcran(c, gesteCaisseAccorderDiffere);

  bool get _clientLibre => '${_patient['patient']}' == _idLibre;

  /// Le client libre n'est PAS un patient : une fiche de passage, sans identifiant, sans code, sans couverture. Il ne s'écrit nulle part au répertoire.
  Fiche? get _patientCourant {
    if (_clientLibre) {
      final nom = '${_client['clientNom'] ?? ''}'.trim();
      return {'id': null, 'code': null, 'nom': nom.isEmpty ? 'Client libre' : nom, 'prenom': ''};
    }
    return _patients.where((p) => '${p['id']}' == '${_patient['patient']}').firstOrNull;
  }

  void _majPatient() => setState(() => _proposerReglement());

  // --- catalogue ---------------------------------------------------------------------------------------------------
  void _remplirArticles(Magasin m) {
    final nature = '${_ajout['nature']}';
    final jour = _c?.aujourdhui ?? DateTime.now();
    final liste = <_Article>[];
    switch (nature) {
      case 'acte':
        // La liste des actes est celle du RÉFÉRENTIEL de prix, au prix EN VIGUEUR le jour de la pièce (PRD-TARIFS, lot T6) : jamais une liste de lecture.
        for (final a in TarifsPoste.actes(m, aujourdhui: jour)) {
          // Un acte SANS prix en vigueur reste LISTÉ, dit « prix à définir » et ne s'ajoute pas (refus nommé à l'ajout) : le taire ferait croire qu'il n'existe pas, le mettre à 0 le donnerait.
          liste.add((
            libelle: a['prix'] == null ? '${a['libelle']} — prix à définir' : '${a['libelle']}',
            prix: a['prix'] == null ? 0 : n(a['prix']),
            produitId: null,
            secteur: a['secteur'] as String?,
            regime: null,
            groupeTaxe: mecefGroupeTaxeDePrestation(a)
          ));
        }
        if (liste.isEmpty) {
          liste.add((
            libelle: 'Aucun acte au référentiel — prix à définir (Tarifs et prix)',
            prix: 0,
            produitId: null,
            secteur: null,
            regime: null,
            groupeTaxe: null
          ));
        }
      case 'analyse':
        for (final a in TarifsPoste.analyses(m, aujourdhui: jour)) {
          liste.add((
            libelle: a['prix'] == null ? '${a['designation']} — prix à définir' : '${a['designation']}',
            prix: a['prix'] == null ? 0 : n(a['prix']),
            produitId: null,
            secteur: null,
            regime: null,
            groupeTaxe: mecefGroupeTaxeDePrestation(a)
          ));
        }
      case 'medicament':
      case natureLigneConsommable:
        // Le stock nomme ses consommables (catégorie de produit) : la nature « Consommable » les propose, « Médicament » ne les propose plus (le brouillard de caisse les ventile à part).
        for (final p in m.collection('produits').actives) {
          if (n(p['stockDetail']) <= 0) continue;
          if (produitEstConsommable(p) != (nature == natureLigneConsommable)) continue;
          liste.add((
            libelle:
                '${p['designation']} (${nombre(p['stockDetail'])} ${p['unite']})',
            prix: n(p['prixVente']),
            produitId: '${p['id']}',
            secteur: null,
            regime: null,
            groupeTaxe: null
          ));
        }
      case 'hospitalisation':
        for (final t in TarifsPoste.typesChambre(m, aujourdhui: jour)) {
          liste.add((
            libelle: 'Journée — chambre ${t['label']}',
            prix: n(t['tarif']),
            produitId: null,
            secteur: null,
            regime: '${t['label']}',
            groupeTaxe: null
          ));
        }
    }
    _articles = liste;
    _natureVue = nature;
    _articleVu = null;
    final champ = _ajout.champs.firstWhere((c) => c.nom == 'prestation');
    _ajout.champs[_ajout.champs.indexOf(champ)] = ChampDef(
        nom: champ.nom,
        libelle: champ.libelle,
        type: TypeChamp.select,
        col: champ.col,
        indicatif: champ.indicatif,
        recherche: true,
        condition: champ.condition,
        options: [
          for (final (i, x) in liste.indexed)
            OptionChamp('$i', x.libelle)
        ]);
    if (liste.isNotEmpty && nature != 'libre') {
      _articleVu = 0;
      _ajout.poser('prestation', '0');
      _ajout.poser('prix', '${liste.first.prix}');
    } else {
      _ajout.poser('prestation', '');
    }
  }

  void _majAjout() {
    final m = _c!.magasin;
    if ('${_ajout['nature']}' != _natureVue) {
      _remplirArticles(m);
      return;
    }
    final i = int.tryParse('${_ajout['prestation']}');
    if (i != null && i != _articleVu && i < _articles.length) {
      _articleVu = i;
      _ajout.poser('prix', '${_articles[i].prix}');
    }
  }

  // --- calcul ------------------------------------------------------------------------------------------------------
  List<Fiche> _liste(String collection) =>
      _c!.magasin.collection(collection).actives;

  TotauxEmission _totaux() => totauxEmission(
        patient: _patientCourant,
        lignes: _lignes,
        date: iso(_c!.aujourdhui),
        couvertures: _liste('couverturesAssurance'),
        souscripteurs: _liste('souscripteurs'),
        garanties: _liste('garanties'),
        // INT-FIN-01 : le plafond par séjour se cumule sur les pièces déjà émises de la même hospitalisation.
        admissionId: _sortieAdmissionId,
        factures: _liste('factures'),
      );

  void _proposerReglement() {
    if (_c == null) return;
    // Un montant entier se saisit sans décimale : « 5000 », jamais « 5000.0 » (la part patient est un double).
    // Avec une assurance complémentaire, le patient ne règle que le reste FINAL de la chaîne.
    // LA CAUTION D'HOSPITALISATION (Direction, 07/12/2026, INT-MAT-04) : sur la facture de sortie, la caution disponible du patient se déduit ; le guichet ne propose que le reste.
    final part = _totaux().resteAPayer - _cautionDeduite();
    _reglement.poser('regle', part == part.roundToDouble() ? '${part.round()}' : '$part');
  }

  /// La caution à imputer sur les pièces émises : celle que [_cautionDeduite] proposait, bornée par ce qui reste dû sur ces pièces (le guichet a pu encaisser davantage).
  num _cautionDeduitePour(List<Fiche> pieces) {
    final c = _c, p = _patientCourant;
    if (c == null || p == null || _sortieAdmissionId == null) return 0;
    final ca = hosCautionDuPatient(p['id'], c.magasin.collection(colMouvementsCaisse).toutes, c.magasin.collection(colVersements).toutes);
    return hosDeduireCaution(total: pieces.fold<num>(0, (a, f) => a + n(f['reliquat'])), disponible: ca.disponible).deduite;
  }

  /// La part de la caution d'hospitalisation que la facture de sortie consomme (`hosDeduireCaution`) : 0 hors facture de sortie, sans patient ou sans caution disponible.
  num _cautionDeduite() {
    final c = _c, p = _patientCourant;
    if (c == null || p == null || _sortieAdmissionId == null) return 0;
    final ca = hosCautionDuPatient(p['id'], c.magasin.collection(colMouvementsCaisse).toutes, c.magasin.collection(colVersements).toutes);
    if (ca.disponible <= 0) return 0;
    return hosDeduireCaution(total: _totaux().resteAPayer, disponible: ca.disponible).deduite;
  }

  // --- gestes ------------------------------------------------------------------------------------------------------
  void _ajouter() {
    final v = _ajout;
    final nature = '${v['nature']}';
    _Article? art;
    String designation;
    if (nature == 'libre') {
      designation = '${v['designation'] ?? ''}'.trim();
      if (designation.isEmpty) {
        ToastsSigh.afficher(context, 'Saisir une désignation.',
            type: TypeToast.erreur);
        return;
      }
    } else {
      final i = int.tryParse('${v['prestation']}');
      art = i == null || i >= _articles.length ? null : _articles[i];
      if (art == null) {
        ToastsSigh.afficher(context, 'Sélectionner une prestation.',
            type: TypeToast.erreur);
        return;
      }
      designation = art.libelle;
    }
    // « Plus aucun montant nul » (16/11/2026) : une prestation sans prix en vigueur se dit « prix à définir » et ne s'ajoute pas ; le prix se propose à « Tarifs et prix ».
    final refusPrix = refusPrixADefinir(designation, v['prix']);
    if (refusPrix != null) {
      ToastsSigh.afficher(context, refusPrix.motif, type: TypeToast.erreur, detail: refusPrix.geste);
      return;
    }
    final produit = art?.produitId == null
        ? null
        : _c!.magasin.collection('produits').parId(art!.produitId);
    final deja = _lignes
        .where((l) => art?.produitId != null && l['produitId'] == art!.produitId)
        .fold<num>(0, (a, l) => a + n(l['quantite']));
    try {
      _lignes.add(ligneSaisie(
        nature: nature,
        designation: designation,
        quantite: nombreOuZero(v['quantite']),
        prixUnitaire: nombreOuZero(v['prix']),
        produitId: art?.produitId,
        secteur: art?.secteur,
        regime: art?.regime,
        groupeTaxePrestation: art?.groupeTaxe,
        stockDetail: produit == null ? null : n(produit['stockDetail']),
        dejaSurLaFacture: deja,
      ));
    } on RefusEmission catch (r) {
      ToastsSigh.afficher(context, r.motif, type: TypeToast.erreur);
      return;
    }
    _ajout.poser('quantite', '1');
    if (nature == 'libre') _ajout.poser('designation', '');
    setState(_proposerReglement);
  }

  ResultatEmission _emettre(bool proforma, {List<VersementSaisi>? versements}) {
    final c = _c!;
    return emettreFacture(
      patient: _patientCourant!,
      lignes: _lignes,
      dateRepartition: iso(c.aujourdhui),
      dateFacture: iso(c.aujourdhui),
      type: '${_nature['nature']}',
      // Réglée en plusieurs modes, la pièce naît sans règlement : chaque versement s'écrit ensuite par le moteur d'encaissement.
      mode: versements == null ? '${_reglement['mode']}' : versements.first.type,
      // E6 (corrigé le 31/10/2026) : le rang est celui de la SÉRIE de l'année (millésime de la date de la pièce), archivées comprises.
      rangDebut: rangSerieFactures(
              prefixeSerieFacture(proforma: proforma, dateFacture: iso(c.aujourdhui)),
              c.magasin.collection('factures').toutes) -
          1,
      reglement: versements == null ? nombreOuZero(_reglement['regle']) : 0,
      proforma: proforma,
      dissocier: _clientLibre || _reglement['dissocier'] == true,
      // L'état du module MECEF, lu dans les fermetures en vigueur et PASSÉ au moteur (P0-5) : fermé, la pièce ne porte aucun champ fiscal.
      mecefActif: mecefEnService(c.magasin),
      couvertures: _liste('couverturesAssurance'),
      souscripteurs: _liste('souscripteurs'),
      garanties: _liste('garanties'),
      assureurs: _liste('assureurs'),
      bonPriseEnCharge: '${_bon['bon'] ?? ''}',
      bonComplementaire: '${_bon2['bon2'] ?? ''}',
      // INT-FIN-01 (Direction, 06/12/2026) : le bon saisi est contrôlé contre sa fiche ; le plafond par séjour se cumule sur les pièces déjà émises de l'hospitalisation.
      bonsPriseEnCharge: _liste(assColBons),
      admissionId: _sortieAdmissionId,
      facturesSejour: _liste('factures'),
      // LE GROUPE DE TAXE PAR LIGNE (06/12/2026) : lu au réglage daté (correspondance catégorie → groupe, à défaut le groupe global) et figé par le moteur sur chaque ligne.
      groupesTaxeParCategorie: mecefLireGroupesTaxeParCategorie(_reglageMecef(mecefCleEmecefGroupesTaxeParCategorie)),
      groupeTaxeDefaut: '${_reglageMecef(mecefCleEmecefGroupeTaxe) ?? ''}'.trim(),
      produits: [
        for (final p in _liste('produits'))
          {'id': p['id'], 'stockDetail': p['stockDetail'], 'stock': p['stock']}
      ],
    );
  }

  /// Un réglage de la famille MECeF en vigueur le jour de la pièce (registre des paramètres, jamais une constante).
  Object? _reglageMecef(String cle) =>
      serviceParametres(_c!.magasin, auteur: () => 'lecture', horloge: () => _c!.aujourdhui).valeur(cle, parametreDateIso(_c!.aujourdhui));

  /// LES MODES DU GUICHET D'UN PATIENT (Direction, 06/12/2026) : espèces, Mobile Money, TPE/carte, crédit patient. Le CHÈQUE et le VIREMENT y sont ABSENTS (jamais grisés) : ils
  /// sont réservés aux règlements des assureurs et des tiers. La liste reste celle des types de versement EN SERVICE (paramètres de la caisse), jamais écrite ici.
  static final _horsGuichet = RegExp('ch[eè]que|virement', caseSensitive: false);
  List<TypeVersement> _modesGuichet(Magasin m) => [
        for (final t in typesVersementEnService(m.collection(colTypesVersement).toutes))
          if (!_horsGuichet.hasMatch(t.code) && !_horsGuichet.hasMatch(t.libelle)) t
      ];

  /// LE PAIEMENT EN PLUSIEURS MODES (Direction, 06/12/2026) : une modale où le caissier saisit un montant par mode de règlement (espèces, TPE/carte, Mobile Money, crédit patient ; ni chèque ni
  /// virement au guichet d'un patient) ; le reste à répartir se recalcule, et la validation n'est admise que lorsque la somme égale la part du patient. Le bloc est CELUI de la caisse
  /// (`SaisieVersements`), pas un second.
  void _reglerPlusieursModes() {
    if (_lignes.isEmpty || _patientCourant == null) {
      ToastsSigh.afficher(context, 'Ajouter au moins une prestation.', type: TypeToast.erreur);
      return;
    }
    final c = _c!;
    final verrou = SessionCaissePoste.verrou(c.magasin);
    if (verrou != null) {
      ToastsSigh.afficher(context, '${verrou.code} : ${verrou.motif}', type: TypeToast.erreur, detail: verrou.geste, duree: const Duration(seconds: 12));
      return;
    }
    final du = _totaux().resteAPayer;
    if (du <= 0) {
      ToastsSigh.afficher(context, 'Rien à encaisser : la part du patient est nulle.', type: TypeToast.attention, detail: 'Utiliser « Enregistrer et encaisser ».');
      return;
    }
    final sv = SaisieVersements(
        magasin: c.magasin,
        aRepartir: () => du,
        guichetPatient: true,
        creditPatient: _clientLibre ? 0 : SessionCaissePoste.creditDuPatient(c.magasin, '${_patientCourant!['id'] ?? ''}'),
        toast: (titre, detail) => ToastsSigh.afficher(context, titre, type: TypeToast.erreur, detail: detail));
    afficherModale<void>(context,
        titre: 'Règlement en plusieurs modes',
        sousTitre: 'Part à la charge du patient : ${money(du)}',
        taille: TailleModale.lg,
        corps: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          const NoteSigh('Saisir un montant par mode de règlement. La facture se valide quand la somme des versements égale la part du patient.', icone: LucideIcons.wallet),
          const SizedBox(height: 12),
          sv.construire(),
        ]),
        pied: (fermer) => [
              BoutonSigh(libelle: 'Annuler', variante: VarianteBouton.secondaire, onPressed: fermer),
              BoutonSigh(
                  key: const Key('multi:valider'),
                  libelle: 'Valider et encaisser',
                  icone: LucideIcons.check,
                  onPressed: () {
                    final saisis = sv.finaliser();
                    if (saisis == null) return;
                    if (sv.reste.abs() > 0.5) {
                      ToastsSigh.afficher(context, 'VERSEMENTS_INCOMPLETS : il reste ${money(sv.reste)} à répartir.',
                          type: TypeToast.erreur, detail: 'Ajouter un versement du reste, ou corriger un montant : la somme doit égaler la part du patient.');
                      return;
                    }
                    fermer();
                    _enregistrer(false, versements: saisis);
                  }),
            ]);
  }

  void _enregistrer(bool proforma, {List<VersementSaisi>? versements}) {
    if (_lignes.isEmpty || _patientCourant == null) {
      ToastsSigh.afficher(context, 'Ajouter au moins une prestation.',
          type: TypeToast.erreur);
      return;
    }
    final c = _c!;
    final m = c.magasin;
    if (_clientLibre && '${_nature['nature']}' == 'hospitalisation') {
      ToastsSigh.afficher(context, 'Une hospitalisation exige un dossier patient.',
          type: TypeToast.erreur, detail: 'Le client libre n’a pas de dossier : choisir un patient du répertoire.');
      return;
    }
    // LE CLIENT LIBRE RÈGLE 100 % AU COMPTANT (Direction, 06/12/2026, RL-CL-01 à 05) : total encaissé = total de la facture, aucun reliquat ni différé ; plusieurs modes
    // permis si leur somme fait 100 % ; ni chèque, ni virement, ni crédit patient, ni avance. Refus nommé avant toute écriture.
    if (!proforma && _clientLibre) {
      final refusLibre = refusReglementClientLibre(
          total: _totaux().total,
          encaisse: versements == null ? nombreOuZero(_reglement['regle']) : versements.fold<num>(0, (a, v) => a + v.montant),
          modes: versements == null ? ['${_reglement['mode']}'] : [for (final v in versements) v.type]);
      if (refusLibre != null) {
        ToastsSigh.afficher(context, '${refusLibre.code} : ${refusLibre.motif}', type: TypeToast.erreur, detail: refusLibre.geste, duree: const Duration(seconds: 12));
        return;
      }
    }
    // AUCUNE REMISE (Direction, 05/12/2026) : ni champ, ni autorisation de remise exceptionnelle ; le formulaire n'en porte aucune.
    // La facture d'un PATIENT ne porte ni acheteur ni AIB (Direction de la Clinique Nassiera Too, E3770) : plus de fenêtre « Facture normalisée » à contrôler.
    // Un refus du moteur d'émission (bon de prise en charge exigé…) se nomme : code, motif, geste ; rien n'est écrit.
    final ResultatEmission r;
    try {
      r = _emettre(proforma, versements: versements);
    } on RefusEmission catch (e) {
      ToastsSigh.afficher(context, '${e.code} : ${e.motif}', type: TypeToast.erreur, detail: e.geste, duree: const Duration(seconds: 12));
      return;
    }
    // LE RÈGLEMENT DIFFÉRÉ : contrôlé AVANT toute écriture ; un refus se nomme (code, motif, geste) et la facture n'est pas émise.
    Map<String, Object?>? differe;
    // RL-CL-02 : aucun différé pour un client libre (la case n'est pas dessinée pour lui).
    if (!proforma && versements == null && !_clientLibre && _peutDifferer(c) && _differe['differe'] == true) {
      differe = _differe.valider();
      if (differe == null) return;
      final refus = refusDiffere(
          gestes: droitsGestesEcran(c),
          role: c.role,
          patientIdentifie: !_clientLibre && _reglement['dissocier'] != true && _patientCourant?['id'] != null,
          resteDu: r.pieces.fold<num>(0, (a, p) => a + n(p['reliquat'])),
          dateFacture: iso(c.aujourdhui),
          dateEcheance: '${differe['dateEngagement']}',
          joursMax: seuilClinique(m, cleCaisseDiffereJoursMax, c.aujourdhui),
          plafond: seuilClinique(m, cleCaisseDifferePlafond, c.aujourdhui));
      if (refus != null) {
        ToastsSigh.afficher(context, '${refus.code} : ${refus.motif}', type: TypeToast.erreur, detail: refus.geste, duree: const Duration(seconds: 12));
        return;
      }
    }
    final annulations = <VoidCallback>[];
    final creees = <Fiche>[];
    final normalisations = <ResultatNormalisation>[];
    final factures = m.collection('factures');
    for (final p in r.pieces) {
      // Le numéro fiscal vient de la NORMALISATION, jamais d'un tirage à l'émission : une vente non soldée n'en porte pas (E2299).
      // FACTURE SIMPLE (choix du caissier) : jamais transmise ; la pièce se déclare « sans objet » au registre fiscal et ne se normalise ni maintenant ni au solde.
      final simple = !proforma && _reglement['typeFacture'] == 'simple' && mecefEnService(m);
      final aNormaliser = p['mecef'] == true && !simple;
      final fiche = {...p}..remove('mecef');
      if (simple) {
        fiche['factureSimple'] = true;
        fiche['statutMecef'] = 'sans_objet';
        fiche.remove('baseMecef');
      }
      if (_clientLibre) {
        fiche['clientLibre'] = true;
        fiche['venteComptoir'] = true;
        fiche['clientNom'] = '${_client['clientNom'] ?? ''}'.trim();
        fiche['clientTelephone'] = '${_client['clientTelephone'] ?? ''}'.trim();
      }
      fiche['statut'] = 'actif';
      // LA FACTURE DE SORTIE porte l'admission qu'elle règle (une sortie ne se facture qu'une fois).
      if (!proforma && _sortieAdmissionId != null) {
        fiche['admissionId'] = _sortieAdmissionId;
        fiche['origine'] = 'sortie';
      } else if (!proforma && _prestationsSansAdmission) {
        fiche['origine'] = 'prestations';
      }
      // L'engagement de paiement du reste dû, posé dans la même opération que la facture (même format qu'à « Reliquats », avec l'auteur du geste : RG-12).
      if (differe != null && n(p['reliquat']) > 0) {
        fiche['engagement'] = engagementDeSaisie(differe,
            montant: n(p['reliquat']), recuPar: acteur(c).nom, accordePar: acteur(c).nom, prisLe: iso(c.aujourdhui), origine: 'emission');
        fiche['insolvable'] = false;
      }
      // LA CHAÎNE DE LA DOUBLE ASSURANCE : la facture de rang 2 porte l'identifiant de sa parente (`factureParenteId`), la parente celui de sa complémentaire.
      final parente = fiche['rangAssurance'] == 2 ? creees.where((x) => x['numero'] == fiche['factureParenteNumero']).firstOrNull : null;
      if (parente != null) fiche['factureParenteId'] = parente['id'];
      final ins = factures.inserer(avecServiceDesLignes(m, fiche), prefixe: 'FAC');
      creees.add(ins.fiche);
      annulations.add(ins.annuler);
      if (parente != null) {
        annulations.add(factures.mettreAJour(parente['id'], {'factureComplementaireId': ins.fiche['id']}));
        creees[creees.indexOf(parente)] = factures.parId(parente['id'])!;
      }
      // LES LIGNES DU SÉJOUR (soins, examens, bloc, maternité…) passent sur cette pièce : leurs enregistrements portent désormais son `factureId` et ne se refactureront jamais.
      if (!proforma) {
        annulations.addAll([
          for (final l in ((ins.fiche['lignes'] as List?) ?? const []).whereType<Map>()) ...PrestationsSejourPoste.marquer(m, [l.cast<String, Object?>()], ins.fiche['id'])
        ]);
      }
      // TOUTE VENTE SOLDÉE EST NORMALISÉE ; le refus de la normalisation ne défait pas l'émission (l'argent est reçu) : la pièce devient refusée.
      if (aNormaliser) {
        final norm = normaliserVente(m, '${ins.fiche['id']}', maintenant: c.aujourdhui);
        annulations.add(norm.annuler);
        normalisations.add(norm);
        creees[creees.length - 1] = factures.parId(ins.fiche['id'])!;
      }
      // LE COMPTABLE EST INFORMÉ DÈS L'ÉMISSION (E2260) : l'écriture du moteur d'encaissement (571 du réglé, 411 de la part assureur, 706 du total),
      // équilibrée (RG-10), en brouillon. Une pro-forma n'est pas une pièce comptable. Annuler l'émission archive ses écritures (RG-14).
      if (!proforma) {
        final ecrs = m.collection('ecritures');
        // Le règlement saisi à l'émission est UN versement du type choisi (journal), avec son écriture sur le compte de ce type ; un mode que nul type en service ne désigne retombe sur l'ancienne écriture.
        final vers = versementALEmission(ins.fiche,
            type: '${_reglement['mode']}',
            aujourdhui: iso(c.aujourdhui),
            maintenant: c.aujourdhui.toIso8601String(),
            utilisateur: m.utilisateur,
            typesFiches: m.collection(colTypesVersement).toutes,
            versementsExistants: m.collection(colVersements).toutes,
            ecritures: ecrs.actives);
        if (vers != null) {
          final colV = m.collection(colVersements);
          final v = colV.inserer(SessionCaissePoste.rattacher(m, vers.versement), prefixe: 'VRS');
          annulations.add(() => colV.sansGardes(v.annuler));
        }
        final lignesEcr = vers?.ecritures ??
            ecritureEncaissement(ins.fiche, n(ins.fiche['montantPaye']).toDouble(), iso(c.aujourdhui), ecrs.actives);
        for (final e in lignesEcr) {
          final pose = ecrs.inserer(e, prefixe: 'ECR');
          annulations.add(pose.annuler);
        }
      }
    }
    // Sortie automatique du stock pour les médicaments facturés (CDCT §10.7) : RG-03, justificatif = numéro de la pièce.
    final produits = m.collection('produits');
    final mouvements = m.collection('mouvements');
    for (final s in r.sorties) {
      annulations.add(produits.mettreAJour(s.produitId, {
        'stockDetail': s.apres.stockDetail,
        'stock': s.apres.stock,
      }));
      final prod = produits.parId(s.produitId);
      final ins = mouvements.inserer({
        'reference': 'M${(mouvements.toutes.length + 1).toString().padLeft(6, '0')}',
        'date': iso(c.aujourdhui),
        'produitId': s.produitId,
        'produit': prod?['designation'],
        'type': 'sortie',
        'typeLabel': 'Sortie',
        'quantite': s.quantite,
        'stockType': 'detail',
        'justificatif': s.justificatif,
        'utilisateur': acteur(c).nom,
        'statut': 'actif',
      }, prefixe: 'MVT');
      annulations.add(ins.annuler);
    }
    // LES VERSEMENTS DE PLUSIEURS MODES s'écrivent par le moteur d'encaissement de la caisse, pièce par pièce (la part patient de chacune), dans l'ordre saisi.
    String? refusVersements;
    if (versements != null) {
      final restes = [for (final v in versements) v.montant];
      for (var k = 0; k < creees.length && refusVersements == null; k++) {
        var duPiece = n(creees[k]['reliquat']);
        final part = <VersementSaisi>[];
        for (var i = 0; i < versements.length && duPiece > 0; i++) {
          final pris = restes[i] < duPiece ? restes[i] : duPiece;
          if (pris <= 0) continue;
          part.add(VersementSaisi(montant: pris, type: versements[i].type, modalite: versements[i].modalite, reference: versements[i].reference));
          restes[i] -= pris;
          duPiece -= pris;
        }
        if (part.isEmpty) continue;
        try {
          final res = encaisserFacture(m, '${creees[k]['id']}', montant: part.fold<num>(0, (a, v) => a + v.montant), versements: part, maintenant: c.aujourdhui);
          annulations.add(res.annuler);
          if (res.normalisation != null) normalisations.add(res.normalisation!);
          creees[k] = factures.parId(creees[k]['id'])!;
        } on RefusCaisse catch (e) {
          refusVersements = '${e.code} : ${e.motif}';
        }
      }
    }
    // LA CAUTION DÉDUITE AU RÈGLEMENT (Direction, 07/12/2026, INT-MAT-04) : la caution consommée devient un VERSEMENT de type `caution_hospitalisation` sur la pièce (moteur
    // d'encaissement, écriture sur le compte du type de versement, que la clinique déclare aux paramètres de la caisse et que le comptable valide). Sans ce type en service, le refus
    // se nomme (`VERSEMENT_TYPE_INCONNU`) et le reste s'encaisse à « Caisse ».
    var caution = proforma || _clientLibre ? 0 : _cautionDeduitePour(creees);
    for (var k = 0; k < creees.length && caution > 0 && refusVersements == null; k++) {
      final du = n(creees[k]['reliquat']);
      final pris = du < caution ? du : caution;
      if (pris <= 0) continue;
      try {
        final res = encaisserFacture(m, '${creees[k]['id']}', montant: pris, versements: [VersementSaisi(montant: pris, type: hosCategorieCaution)], maintenant: c.aujourdhui);
        annulations.add(res.annuler);
        if (res.normalisation != null) normalisations.add(res.normalisation!);
        creees[k] = factures.parId(creees[k]['id'])!;
        caution -= pris;
      } on RefusCaisse catch (e) {
        refusVersements = '${e.code} : ${e.motif} (caution d’hospitalisation : déclarer le type de versement « $hosCategorieCaution » et son compte aux paramètres de la caisse)';
      }
    }
    final encaisse =
        creees.fold<num>(0, (a, f) => a + n(f['montantPaye']));
    final complementaire = creees.where((f) => f['rangAssurance'] == 2).firstOrNull;
    final jumelle = creees.where((f) => f['volet'] == 'non_couvert').firstOrNull;
    for (final nm in normalisations) {
      annoncerNormalisation(context, nm);
    }
    final resteDiffere = creees.fold<num>(0, (a, f) => a + n(f['reliquat']));
    ToastsSigh.afficher(
        context,
        proforma
            ? 'Facture pro-forma établie.'
            : (differe != null
                ? 'Règlement différé accordé : reste dû ${money(resteDiffere)} avant le ${dateDe(differe['dateEngagement'])}.'
                : 'Facture enregistrée — ${money(encaisse)} encaissé.'),
        type: TypeToast.succes,
        detail: refusVersements != null
            ? 'La facture est émise mais un versement a été refusé — $refusVersements. Encaisser le reste à « Caisse ».'
            : complementaire != null
            ? 'Facture complémentaire ${complementaire['numero']} liée à ${complementaire['factureParenteNumero']} : le patient règle sur elle.'
            : jumelle != null
            ? 'Deux pièces : ${creees[0]['numero']} (couvert) et ${jumelle['numero']} (non couvert).'
            : (differe != null
                ? 'Facture enregistrée — ${money(encaisse)} encaissé.'
                : (n(creees[0]['reliquat']) > 0 ? 'Reliquat de ${money(creees[0]['reliquat'])} à régler.' : null)),
        duree: const Duration(seconds: 7),
        annuler: () {
          for (final u in annulations.reversed) {
            u();
          }
          setState(() {});
        });
    imprimerFacture(context, creees[0],
        // La facture complémentaire ne s'imprime pas avec sa parente : chaque pièce ne montre que ses montants (elle se réimprime à « Factures »).
        proforma: proforma, jumelle: jumelle);
    _differe.poser('differe', false);
    if (!proforma) {
      _sortieAdmissionId = null;
      _prestationsSansAdmission = false;
    }
    if (!proforma) {
      _bon.poser('bon', '');
      _bon2.poser('bon2', '');
    }
    setState(() {
      _lignes.clear();
      _proposerReglement();
    });
  }

  void _apercuTicket() {
    if (_lignes.isEmpty || _patientCourant == null) {
      ToastsSigh.afficher(context, 'Ajouter au moins une prestation.',
          type: TypeToast.erreur);
      return;
    }
    final c = _c!;
    final t = _totaux();
    final p = _patientCourant!;
    // Le ticket est un APERÇU de la pièce à venir : il porte le rang de la prochaine facture normalisée (le PLUS GRAND rang de la série de l'année + 1, archives
    // comprises), jamais le nombre de toutes les factures (point 4 du 17/11/2026).
    final rangSuivant = rangMaximal('caisse.factures', date: c.aujourdhui, existants: _c!.magasin.collection('factures').toutes) + 1;
    final assure = t.partAssureur > 0;
    // MECeF fermé (bascule P0-5) : le ticket ne porte ni bloc de certification ni base normalisée.
    final mecefActif = mecefEnService(c.magasin);
    final detail = t.repartition.lignes;
    final nonAssuree = detail.fold<num>(
        0,
        (a, l) =>
            a + (n(l['partAssureur']) > 0 ? 0 : n(l['montant'])));
    afficherApercuTicket(
        context,
        EntreeTicket(
          operateur: acteur(c).nom,
          numeroOperateur: acteur(c).matricule,
          fonctionOperateur: acteur(c).fonction,
          patient: _clientLibre ? null : '${p['nom']} ${p['prenom']}'.trim(),
          service: _lignes.map((l) => '${l['secteur'] ?? l['service'] ?? ''}'.trim()).firstWhere((t) => t.isNotEmpty, orElse: () => acteur(c).secteur ?? ''),
          numero: numeroFormate('caisse.tickets', date: c.aujourdhui, rang: rangSuivant),
          typeVente: assure ? 'ASSURANCE' : 'COMPTANT',
          assureur: assure ? '${p['assureurNom']}' : null,
          assure: assure ? '${p['nom']} ${p['prenom']}' : null,
          dossier: (_clientLibre || _reglement['dissocier'] == true) ? null : '${p['code']}',
          date: c.aujourdhui,
          // Aperçu AVANT l'émission : le NIM, le code MECeF/DGI et les compteurs ne sont connus qu'à la confirmation de l'API e-MECeF ; aucune valeur n'est fabriquée (« — » tant qu'elle manque).
          // Aperçu AVANT normalisation : aucun bloc fiscal (jamais de code inventé) ; le ticket normalisé se réimprime depuis « Factures ».
          mecef: null,
          lignes: [
            for (final l in _lignes)
              LigneArticle(
                  designation: '${l['designation']}'.toUpperCase(),
                  quantite: n(l['quantite']),
                  prixUnitaire: n(l['prixNet'] ?? l['prixUnitaire']),
                  montant: n(l['quantite']) * n(l['prixNet'] ?? l['prixUnitaire']))
          ],
          total: t.total,
          remise: t.remises,
          partAssureur: t.partAssureur,
          partPatient: t.partPatient,
          partNonAssuree: nonAssuree,
          regle: nombreOuZero(_reglement['regle']),
          // La base MECeF est la facture ENTIÈRE (06/12/2026) : le total, part de l'assureur comprise.
          baseMecef: mecefActif ? t.total : null,
        ),
        numeroFormate('caisse.tickets', date: c.aujourdhui, rang: rangSuivant));
  }

  Future<void> _nouvelleNature() async {
    final c = _c!;
    final f = ControleurFormulaire([
      const ChampDef(
          nom: 'libelle',
          libelle: 'Nature de la facture',
          requis: true,
          col: ColChamp.plein),
      ChampDef(
          nom: 'secteur',
          libelle: 'Secteur émetteur',
          type: TypeChamp.select,
          requis: true,
          options: [
            for (final s in ListesReference.valeurs('listes.cfg.secteursActivite'))
              OptionChamp(s)
          ]),
    ]);
    await afficherModale<void>(context,
        titre: 'Nouvelle nature de facture',
        taille: TailleModale.md,
        corps: FormulaireSigh(controleur: f),
        pied: (fermer) => [
              BoutonSigh(
                  libelle: 'Annuler',
                  variante: VarianteBouton.secondaire,
                  onPressed: fermer),
              BoutonSigh(
                  libelle: 'Créer',
                  icone: LucideIcons.plus,
                  onPressed: () {
                    final v = f.valider();
                    if (v == null) return;
                    final col = c.magasin.collection('naturesFacture');
                    final libelle = '${v['libelle']}';
                    final ins = col.inserer({
                      ...v,
                      'code': libelle
                          .substring(0, libelle.length < 4 ? libelle.length : 4)
                          .toUpperCase(),
                      'ordre': col.toutes.length + 1,
                      'source': 'Créée depuis l’émission de facture',
                      'statut': 'actif',
                    }, prefixe: 'NAT');
                    fermer();
                    setState(() {
                      final natures = trierPar(col.actives, (x) => x['ordre']);
                      _nature.champs
                        ..clear()
                        ..add(ChampDef(
                            nom: 'nature',
                            libelle: 'Nature de la facture',
                            type: TypeChamp.select,
                            requis: true,
                            col: ColChamp.plein,
                            options: [
                              for (final x in natures)
                                OptionChamp('${x['libelle']}', '${x['libelle']}')
                            ]));
                      _nature.poser('nature', '${ins.fiche['libelle']}');
                    });
                    ToastsSigh.afficher(context,
                        'Nature « ${ins.fiche['libelle']} » créée et sélectionnée.',
                        type: TypeToast.succes,
                        detail: 'Elle est désormais proposée à toute la caisse.');
                  }),
            ]);
  }

  // --- rendu -------------------------------------------------------------------------------------------------------
  /// La caisse par sessions (23/11/2026) : sans session OUVERTE, aucune commande (voir `GardeSessionCaisse`).
  @override
  Widget build(BuildContext context) => GardeSessionCaisse(enfant: _corps);

  Widget _corps(BuildContext context) {
    final c = ContexteEcran.of(context);
    _c = c;
    if (!_pret) _preparer(c);
    // La reprise écrit dans les contrôleurs (qui notifient) : après le rendu, jamais pendant.
    if (FactureSortiePoste.enAttente.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _reprendreSortie(c));
      });
    }
    return LayoutBuilder(builder: (context, k) {
      final principal = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cartePatient(c),
            const SizedBox(height: 16),
            _cartePrestations(c),
          ]);
      final lateral = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _carteRecap(),
            const SizedBox(height: 16),
            _carteActions(c),
          ]);
      if (k.maxWidth < 1024) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          principal,
          const SizedBox(height: 16),
          lateral,
        ]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 2, child: principal),
        const SizedBox(width: 16),
        Expanded(child: lateral),
      ]);
    });
  }

  Widget _cartePatient(ContexteEcran c) => CarteSigh(
        titre: 'Patient et nature de la facture',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LayoutBuilder(builder: (_, k) {
            final patient = FormulaireSigh(controleur: _patient);
            final nature = Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: FormulaireSigh(controleur: _nature)),
                  const SizedBox(width: 8),
                  if (c.droit.editer)
                    BoutonSigh(
                        libelle: 'Nouvelle nature',
                        icone: LucideIcons.plus,
                        taille: TailleBouton.sm,
                        variante: VarianteBouton.secondaire,
                        onPressed: _nouvelleNature),
                ]);
            return k.maxWidth < 640
                ? Column(children: [patient, const SizedBox(height: 12), nature])
                : Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Expanded(child: patient),
                    const SizedBox(width: 12),
                    Expanded(child: nature),
                  ]);
          }),
          if (_clientLibre) ...[
            const SizedBox(height: 12),
            FormulaireSigh(controleur: _client),
          ],
          const SizedBox(height: 12),
          _infoAssurance(c),
          ..._alerteDebiteur(c),
        ]),
      );

  /// L'ALERTE « DÉBITEUR » (Direction, 06/12/2026) : dès la sélection du patient, le guichet dit qu'il doit une régularisation impayée (facture complémentaire née d'un rejet
  /// de sa compagnie, reportée sur lui par le recouvrement) et son montant. Même source que la fiche du patient (`assDettePatient`) : rien n'est recalculé ici.
  List<Widget> _alerteDebiteur(ContexteEcran c) {
    final p = _patientCourant;
    if (p == null || _clientLibre || p['id'] == null) return const [];
    final factures = _liste('factures');
    final dette = assDettePatient(p['id'], factures);
    if (dette.factures.isEmpty) return const [];
    return [
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.only(top: 10, right: 8), child: BadgeSigh('Débiteur', key: Key('facturation:debiteur'), ton: TonSigh.danger)),
        Expanded(
            child: NoteSigh('${assAlerteDebiteur(p['id'], factures)!} Régularisation impayée : ${money(dette.montant)}.',
                key: const Key('facturation:alerte-debiteur'), ton: TonSigh.danger, icone: LucideIcons.triangleAlert)),
      ]),
    ];
  }

  Widget _infoAssurance(ContexteEcran c) {
    final p = _patientCourant;
    if (p == null) return const SizedBox.shrink();
    if (_clientLibre) {
      return const NoteSigh(
          'Client libre : vente au comptoir sans dossier patient, intégralement à la charge du client. Aucune prise en charge, aucun code patient consommé.',
          icone: LucideIcons.userRound);
    }
    if (!(p['assureur'] != null && p['assureur'] != '')) {
      return const NoteSigh(
          'Patient non assuré : la facturation est intégrale à sa charge.');
    }
    final valide = carteValide(p, _liste('couverturesAssurance'),
        iso(c.aujourdhui));
    final expiration = DateTime.tryParse('${p['carteExpiration'] ?? ''}');
    if (valide) {
      return NoteSigh(
          'Couverture ${p['assureurNom']} — prise en charge ${p['tauxPriseEnCharge']} %. Carte valide jusqu’au ${expiration == null ? '—' : dateFR(expiration)}.',
          ton: TonSigh.succes,
          icone: LucideIcons.shieldCheck);
    }
    return NoteSigh(
        'Carte expirée le ${expiration == null ? '—' : dateFR(expiration)}. La prise en charge ne peut pas être appliquée : la facturation est intégrale au patient.',
        ton: TonSigh.danger,
        icone: LucideIcons.shieldAlert);
  }

  Widget _cartePrestations(ContexteEcran c) => CarteSigh(
        titre: 'Prestations facturées',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FormulaireSigh(controleur: _ajout),
          const SizedBox(height: 12),
          // Sans le droit d'écrire, l'écran de facturation se lit : ajouter une prestation à une pièce qu'on ne pourra pas émettre serait une promesse (RG-13).
          if (c.droit.editer) ...[
            Align(
                alignment: Alignment.centerLeft,
                child: BoutonSigh(
                    libelle: 'Ajouter',
                    icone: LucideIcons.plus,
                    onPressed: _ajouter)),
            const SizedBox(height: 12),
          ],
          _tableauLignes(),
          _tableauPriseEnCharge(),
        ]),
      );

  /// LE RÉCAPITULATIF DE LA PRISE EN CHARGE, ligne par ligne (Direction, 06/12/2026) : la prestation, le service exécutant, le montant, la RÈGLE APPLIQUÉE (le niveau de la cascade
  /// qui a donné le taux, ou le motif de la non-couverture), le taux, la part assurance et la part patient, puis le total. Il n'est dessiné que pour un patient assuré : pour un
  /// patient sans couverture, le tableau des prestations dit déjà tout.
  Widget _tableauPriseEnCharge() {
    final p = _patientCourant;
    if (_lignes.isEmpty || p == null || _clientLibre) return const SizedBox.shrink();
    final t = _totaux();
    if (t.repartition.assureur == null && !(p['assureur'] != null && p['assureur'] != '')) return const SizedBox.shrink();
    const texte = TextStyle(color: JetonsShell.slate700, fontSize: 13);
    const gras = TextStyle(color: JetonsShell.slate800, fontSize: 13, fontWeight: FontWeight.w600);
    Widget cellule(String v, {bool droite = false, TextStyle style = texte}) =>
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Text(v, textAlign: droite ? TextAlign.right : TextAlign.left, style: style));
    Widget entete(String v, {bool droite = false}) => Container(
        color: JetonsShell.slate50,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(v, textAlign: droite ? TextAlign.right : TextAlign.left, style: const TextStyle(color: JetonsShell.slate500, fontSize: 12, fontWeight: FontWeight.w600)));
    return Padding(
      key: const Key('pec:recapitulatif'),
      padding: const EdgeInsets.only(top: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Prise en charge par ligne', style: TextStyle(color: JetonsShell.slate800, fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(border: Border.all(color: JetonsShell.slate200), borderRadius: BorderRadius.circular(8)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 760),
                child: Table(
                  defaultColumnWidth: const IntrinsicColumnWidth(),
                  border: const TableBorder(horizontalInside: BorderSide(color: JetonsShell.slate200)),
                  children: [
                    TableRow(children: [
                      entete('Prestation'),
                      entete('Service'),
                      entete('Montant brut', droite: true),
                      entete('Règle appliquée'),
                      entete('Taux', droite: true),
                      entete('Part assurance', droite: true),
                      entete('Part patient', droite: true),
                    ]),
                    for (final (i, l) in _lignes.indexed)
                      () {
                        final d = i < t.repartition.lignes.length ? t.repartition.lignes[i] : const <String, Object?>{};
                        final regle = i < t.repartition.regles.length ? t.repartition.regles[i] : null;
                        final service = '${l['secteur'] ?? l['service'] ?? ''}'.trim();
                        return TableRow(key: ValueKey('pec:ligne:$i'), children: [
                          cellule('${l['designation']}'),
                          cellule(service.isEmpty ? '—' : service),
                          cellule(m(d['montant'] ?? n(l['quantite']) * n(l['prixNet'] ?? l['prixUnitaire'])), droite: true),
                          // Une ligne non couverte dit POURQUOI (carte non valide, exclusion, aucune garantie) : la part patient entière se justifie toujours au guichet.
                          cellule(regle?.libelle ?? '${d['motif'] ?? '—'}'),
                          cellule(regle == null ? '—' : '${nombre(d['taux'])}\u00A0%', droite: true),
                          cellule(n(d['partAssureur']) > 0 ? m(d['partAssureur']) : '—', droite: true),
                          cellule(m(d['partPatient']), droite: true, style: gras),
                        ]);
                      }(),
                    TableRow(key: const ValueKey('pec:total'), decoration: const BoxDecoration(color: JetonsShell.slate50), children: [
                      cellule('Total', style: gras),
                      cellule(''),
                      cellule(m(t.total), droite: true, style: gras),
                      cellule(''),
                      cellule(''),
                      cellule(m(t.partAssureur), droite: true, style: gras),
                      cellule(m(t.partPatient), droite: true, style: gras),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _tableauLignes() {
    if (_lignes.isEmpty) {
      return const VideSigh('Aucune prestation ajoutée.',
          icone: LucideIcons.receipt);
    }
    final t = _totaux();
    TextStyle style([Color? couleur, bool gras = false]) => TextStyle(
        color: couleur ?? JetonsShell.slate700,
        fontSize: 13,
        fontWeight: gras ? FontWeight.w600 : FontWeight.w400);
    Widget cellule(String texte,
            {bool droite = false, Color? couleur, bool gras = false}) =>
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(texte,
                textAlign: droite ? TextAlign.right : TextAlign.left,
                style: style(couleur, gras)));
    Widget entete(String texte, {bool droite = false}) => Container(
        color: JetonsShell.slate50,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(texte,
            textAlign: droite ? TextAlign.right : TextAlign.left,
            style: const TextStyle(
                color: JetonsShell.slate500,
                fontSize: 12,
                fontWeight: FontWeight.w600)));
    return Container(
      decoration: BoxDecoration(
          border: Border.all(color: JetonsShell.slate200),
          borderRadius: BorderRadius.circular(8)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 760),
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              border: const TableBorder(
                  horizontalInside: BorderSide(color: JetonsShell.slate200)),
              children: [
                TableRow(children: [
                  entete('Désignation'),
                  entete('Qté', droite: true),
                  entete('P.U.', droite: true),
                  entete('Remise', droite: true),
                  entete('P.U net', droite: true),
                  entete('Montant', droite: true),
                  entete('Part ass.', droite: true),
                  entete('Part pat.', droite: true),
                  entete(''),
                ]),
                for (final (i, l) in _lignes.indexed)
                  () {
                    final d = i < t.repartition.lignes.length
                        ? t.repartition.lignes[i]
                        : const <String, Object?>{};
                    final net = n(l['prixNet'] ?? l['prixUnitaire']);
                    final remise = n(l['remiseUnitaire']);
                    return TableRow(children: [
                      Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${l['designation']}',
                                    style: const TextStyle(
                                        color: JetonsShell.slate800,
                                        fontSize: 14)),
                                Text(
                                    '${_libellesNature['${l['nature']}'] ?? l['nature']}${d['motif'] != null ? ' · ${d['motif']}' : ''}',
                                    style: const TextStyle(
                                        color: JetonsShell.slate400,
                                        fontSize: 12)),
                              ])),
                      cellule(nombre(l['quantite']), droite: true),
                      cellule(m(l['prixUnitaire']), droite: true),
                      cellule(
                          remise > 0
                              ? '- ${m(remise)}${l['remisePct'] != null && n(l['remisePct']) > 0 ? ' (${nombre(l['remisePct'])} %)' : ''}'
                              : '—',
                          droite: true,
                          couleur: remise > 0
                              ? JetonsShell.warning700
                              : JetonsShell.slate300),
                      cellule(m(net), droite: true),
                      cellule(m(n(l['quantite']) * net),
                          droite: true, gras: true),
                      cellule(
                          n(d['partAssureur']) > 0 ? m(d['partAssureur']) : '—',
                          droite: true,
                          couleur: n(d['partAssureur']) > 0
                              ? JetonsShell.info600
                              : JetonsShell.slate300),
                      cellule(
                          m(d['partPatient'] != null
                              ? d['partPatient']
                              : n(l['quantite']) * net),
                          droite: true,
                          gras: true),
                      Padding(
                          padding: const EdgeInsets.all(4),
                          child: BoutonIcone(
                              icone: LucideIcons.x,
                              libelle: 'Retirer',
                              onPressed: () => setState(() {
                                    _lignes.removeAt(i);
                                    if (_lignes.isEmpty) _sortieAdmissionId = null;
                                    _proposerReglement();
                                  }))),
                    ]);
                  }(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _carteRecap() {
    final t = _lignes.isEmpty && _patientCourant == null ? null : _totaux();
    final brut = t?.brut ?? 0, remises = t?.remises ?? 0;
    final lignes = <(String, String)>[
      ('Total brut des prestations', money(brut)),
      if (remises > 0) ('Remises accordées', '− ${money(remises)}'),
      ('Total facturé', money(t?.total ?? 0)),
      if ((t?.partAssureur ?? 0) > 0)
        ('Part assureur', '− ${money(t!.partAssureur)}'),
      // LA DOUBLE ASSURANCE : la complémentaire prend sa part sur le ticket modérateur ; le patient ne règle que le reste.
      if ((t?.partComplementaire ?? 0) > 0) ...[
        ('Ticket modérateur', money(t!.partPatient)),
        ('Part assurance complémentaire', '− ${money(t.partComplementaire)}'),
      ],
      ('Part à la charge du patient', money(t?.resteAPayer ?? 0)),
    ];
    final partPatient = t?.resteAPayer ?? 0;
    final ass = t?.partAssureur ?? 0;
    return CarteSigh(
      titre: 'Récapitulatif',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, x) in lignes.indexed)
          Container(
            margin: EdgeInsets.only(top: i == lignes.length - 1 ? 4 : 0),
            padding: EdgeInsets.only(
                top: i == lignes.length - 1 ? 10 : 6, bottom: 6),
            decoration: i == lignes.length - 1
                ? const BoxDecoration(
                    border: Border(top: BorderSide(color: JetonsShell.slate200)))
                : null,
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(x.$1,
                      style: TextStyle(
                          color: i == lignes.length - 1
                              ? JetonsShell.slate800
                              : JetonsShell.slate500,
                          fontSize: i == lignes.length - 1 ? 14 : 12,
                          fontWeight: i == lignes.length - 1
                              ? FontWeight.w600
                              : FontWeight.w400)),
                  Text(x.$2,
                      style: TextStyle(
                          color: i == lignes.length - 1
                              ? JetonsShell.navy900
                              : JetonsShell.slate700,
                          fontSize: i == lignes.length - 1 ? 16 : 14,
                          fontWeight: i == lignes.length - 1
                              ? FontWeight.w700
                              : FontWeight.w400)),
                ]),
          ),
        const SizedBox(height: 12),
        // Point fiscal du dossier (Direction, 06/12/2026) : la FACTURE ENTIÈRE est normalisée ; la part de l'assureur y entre (créance sur la compagnie), pas une réduction.
        NoteSigh(
            'Base MECeF : ${money(t?.total ?? 0)} — la facture entière est normalisée.${ass > 0 ? ' La part assureur (${money(ass)}) y est comprise : elle devient une créance sur la compagnie ; le patient règle ${money(partPatient)}.' : ''}${(t?.partComplementaire ?? 0) > 0 ? ' La facture complémentaire (rang 2) n’est pas normalisée : elle porte le numéro et le code MECeF de la facture n°1.' : ''}',
            key: const Key('mecef:base'),
            icone: LucideIcons.landmark),
        const SizedBox(height: 12),
        // LE BON DE PRISE EN CHARGE : proposé dès qu'une part assurance existe ; quand la convention de la compagnie l'exige, la validation le réclame (refus nommé du moteur).
        if (ass > 0) ...[
          FormulaireSigh(key: const Key('pec:bon'), controleur: _bon),
          if (bonPriseEnChargeExige(_liste('assureurs'), t?.repartition.assureur ?? _patientCourant?['assureur'])) ...[
            const SizedBox(height: 8),
            const NoteSigh('La convention de cette compagnie exige le numéro du bon : sans lui, la facture ne se valide pas.', key: Key('pec:bon-exige'), ton: TonSigh.attention, icone: LucideIcons.ticket),
          ],
          if ((t?.partComplementaire ?? 0) > 0) ...[
            const SizedBox(height: 8),
            FormulaireSigh(key: const Key('pec:bon2'), controleur: _bon2),
            const SizedBox(height: 8),
            NoteSigh('Double assurance : une facture complémentaire liée sera émise sur le ticket modérateur (${money(t!.partPatient)}). Le patient ne règle que ${money(t.resteAPayer)}, sur cette facture.',
                key: const Key('pec:chaine'), icone: LucideIcons.link),
          ],
          const SizedBox(height: 12),
        ],
        FormulaireSigh(controleur: _reglement),
        // Le règlement différé n'existe que pour le rôle qui détient le geste réservé : sans lui, rien n'est dessiné (jamais grisé).
        // RL-CL-02 : pour un client libre, les options de reliquat, de paiement partiel et de différé sont ABSENTES (jamais grisées) ; il règle le total.
        if (_clientLibre)
          const NoteSigh('Client libre : règlement comptant de 100 % de la facture, sans reliquat ni différé ; ni chèque, ni virement, ni crédit patient.',
              key: Key('clientLibre:comptant'), icone: LucideIcons.banknote),
        if (_c != null && _peutDifferer(_c!) && !_clientLibre)
          ListenableBuilder(
              listenable: _differe,
              builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const SizedBox(height: 4),
                    FormulaireSigh(controleur: _differe),
                    if (_differe['differe'] == true) ...[
                      const SizedBox(height: 8),
                      const NoteSigh('Les prestations non réglées restent bloquées jusqu’au paiement de leur ligne.', key: Key('differe:note'), ton: TonSigh.attention, icone: LucideIcons.lock),
                    ],
                  ])),
        // TOUTE VENTE EST NORMALISÉE (E2299), et la facture d'un PATIENT l'est SANS acheteur ni AIB (Direction de la Clinique Nassiera Too, E3770) : le bloc
        // « FACTURE NORMALISÉE » (IFU de l'acheteur, Nom de l'acheteur, Taux d'AIB) a disparu ; le patient paie le total. MECeF fermé (bascule P0-5) : rien à dire.
      ]),
    );
  }

  Widget _carteActions(ContexteEcran c) => CarteSigh(
        titre: 'Actions',
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          // Émettre une facture est une ÉCRITURE : le profil qui ne fait que lire la caisse voit l'écran sans se voir offrir de l'alimenter.
          if (c.droit.editer) ...[
            BoutonSigh(
                libelle: 'Enregistrer et encaisser',
                icone: LucideIcons.check,
                onPressed: () => _enregistrer(false)),
            BoutonSigh(
                key: const Key('multi:ouvrir'),
                libelle: 'Régler en plusieurs modes',
                icone: LucideIcons.wallet,
                variante: VarianteBouton.secondaire,
                onPressed: _reglerPlusieursModes),
            BoutonSigh(
                libelle: 'Facture pro-forma',
                icone: LucideIcons.fileText,
                variante: VarianteBouton.secondaire,
                onPressed: () => _enregistrer(true)),
          ],
          BoutonSigh(
              libelle: 'Ticket de caisse',
              icone: LucideIcons.receipt,
              variante: VarianteBouton.secondaire,
              onPressed: _apercuTicket),
        ]),
      );
}
