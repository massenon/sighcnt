import 'package:sigh_domaine/sigh_domaine.dart';

/// LA PROGRAMMATION DU BLOC, LE DOSSIER OPÉRATOIRE ET LES DEUX DÉPLACEMENTS DU RUBAN (portage de SIGH-CBG, 29/11/2026). Le manifeste engendré n'est jamais modifié à la main : ce fichier
/// l'ADAPTE au chargement (comme `NavigationSpecialites`), de façon idempotente.
///
///  1. deux écrans ajoutés au module M3 : « Programmation du bloc » (avant la consultation pré-anesthésique) et « Dossier opératoire » (après les check-listes) ; leurs DROITS sont ceux de la
///     consultation pré-anesthésique (`m3-cpa`), dérivés de la matrice EN FORCE ([modelesDroits]) ;
///  2. « Personnel de soins » : « Prescripteurs et exécutants de soins » et sa fiche quittent le ruban Système pour le ruban RH, dans une rangée secondaire du module M14 ;
///  3. « Hospitalisés et lits » : visites, sorties, sortie contre avis médical, plan des lits et chambres passent au ruban Accueil, dans une rangée secondaire du module M3.
/// Seul le RATTACHEMENT change : identifiants d'écrans, rôles et collections restent ceux du manifeste.
class NavigationBloc {
  NavigationBloc._();

  static const ecranProgrammation = 'm3-bloc-programmation';
  static const ecranDossier = 'm3-bloc-dossier';
  static const ecranModele = 'm3-cpa';
  static const ecranApresProgrammation = 'm3-cpa';
  static const ecranApresDossier = 'm3-bloc-checklist';

  /// « Mon service (poste de soins) » (portage de SIGH-CBG) : la vue unique des patients hospitalisés d'un service. Il LIT la feuille de soins, les administrations, le plan des lits et les ordres
  /// (aucune donnée dupliquée) ; il reçoit les DROITS de la feuille de soins et se range après les admissions.
  static const ecranPosteSoins = 'm3-poste-soins';
  static const ecranModelePosteSoins = 'm3-soins';
  static const ecranApresPosteSoins = 'm3-admissions';

  /// « Éléments médicaux » (portage de SIGH-CBG) : les référentiels d'allergies et d'antécédents, rangés juste après « Antécédents & allergies » dont il reçoit les droits.
  static const ecranElementsMedicaux = 'm1-elements-medicaux';
  static const ecranModeleElementsMedicaux = 'm1-antecedents';

  /// « Tarifs de consultation » (Direction, 21/11/2026, portage de SIGH-CBG) : le prix de chaque type de consultation, choisi par « Nouvelle consultation » au lieu d'être saisi. Il n'est pas au manifeste
  /// de la maquette : il entre au ruban à côté de « Consultations » (RDV, Visites & Consultations) et dans la « Configuration Clinique ». Ses droits de LECTURE sont ceux de « Consultations » et de
  /// « Tarifs et prix » (le profil qui ouvre l'un ou l'autre) ; PROPOSER un prix est le geste réservé « décider un prix », que l'écran relit lui-même.
  static const ecranTarifsConsultation = 'm2-tarifs-consultation';
  static const libelleTarifsConsultation = 'Tarifs de consultation';
  static const ecranModeleTarifsConsultation = 'm2-consultations';
  static const ecranPrixTarifsConsultation = 'cfg-tarifs';

  /// Le lien unique « Importation de données » du ruban Administration ouvre la page d'accueil du module d'import.
  static const ecranAccueilImport = 'imp-accueil';
  static const libelleLienImport = 'Importation de données';

  /// L'écran « Baseline 2025 » de la maquette s'appelle « Exercice de référence » (Direction, 26/11/2026) : l'identifiant reste celui de la maquette (`m12-baseline-2025`), seul le libellé change.
  static const prefixeIdEcranReferenceFinanciere = 'm12-baseline';
  static const libelleEcranReferenceFinanciere = 'Exercice de référence';

  static const ecranSoignants = 'm14-soignants';
  static const moduleSoignants = 'M14';
  static const domaineRubanRh = 'RH';
  static const libelleRangeePersonnelSoins = 'Personnel de soins';

  static const ecransHospitalises = ['m3-visites-patients', 'm3-sorties', 'm3-sortie-avis-medical', 'm3-plan-lits', 'm3-chambres'];
  static const moduleHospitalises = 'M3';
  static const domaineRubanAccueil = 'Accueil';
  static const libelleRangeeHospitalises = 'Hospitalisés et lits';

  static const _ecrans = [
    (id: ecranProgrammation, label: 'Programmation du bloc', icone: 'calendar-clock'),
    (id: ecranDossier, label: 'Dossier opératoire', icone: 'clipboard-list'),
  ];

  static const descriptions = <String, ({String titre, String description})>{
    ecranTarifsConsultation: (
      titre: libelleTarifsConsultation,
      description: 'Le prix en vigueur de chaque type de consultation (généraliste, domicile, spécialités), choisi par « Nouvelle consultation » au lieu d’être saisi.'
    ),
    ecranElementsMedicaux: (
      titre: 'Éléments médicaux',
      description: 'Les listes d’allergies et d’antécédents proposées à l’ouverture du dossier patient : créer, modifier, archiver.'
    ),
    ecranPosteSoins: (
      titre: 'Mon service (poste de soins)',
      description: 'Les patients hospitalisés de votre service : dernière constante, soins à faire, ordres médicaux à exécuter et traitements à administrer, avec les alertes nommées. Exécuter et administrer passent par les écrans des soins.'
    ),
    ecranProgrammation: (
      titre: 'Programmation du bloc',
      description: 'Le programme des interventions, les salles et leur occupation, et les textes de consentement éclairé (à rédiger et à faire valider par le médecin responsable).'
    ),
    ecranDossier: (
      titre: 'Dossier opératoire',
      description: 'Pour chaque intervention : avant (consentement, consultation pré-anesthésique), pendant (check-listes, compte rendu d’anesthésie), après (compte rendu opératoire).'
    ),
  };

  /// Les droits des écrans ajoutés, dérivés de la consultation pré-anesthésique.
  static const modelesDroits = {ecranProgrammation: ecranModele, ecranDossier: ecranModele, ecranPosteSoins: ecranModelePosteSoins, ecranElementsMedicaux: ecranModeleElementsMedicaux};

  /// Les droits des écrans ajoutés : un modèle chacun, sauf « Tarifs de consultation » qui lit l'UNION de « Consultations » et de « Tarifs et prix » (le premier modèle vu l'emporte).
  static MatriceDroits adapterMatrice(MatriceDroits m) =>
      m.avecDroitsDerives(modelesDroits).avecDroitDeriveDeModeles(ecranTarifsConsultation, [ecranModeleTarifsConsultation, ecranPrixTarifsConsultation]);

  static Map<String, Object?> adapterManifesteJson(Map<String, Object?> j) {
    Map<String, Object?> copie(Object? m) => {...(m as Map).cast<String, Object?>()};
    final domaines = [for (final d in (j['domaines'] as List)) copie(d)];
    final modules = [for (final m in (j['modules'] as List)) copie(m)];
    final ecrans = [for (final e in (j['ecrans'] as List)) copie(e)];
    // 0. « Exercice de référence » (ex « Baseline 2025 ») : ruban, fil d'Ariane, recherche, plan du site et hub lisent ce libellé.
    for (final e in ecrans) {
      if ('${e['id']}'.startsWith(prefixeIdEcranReferenceFinanciere)) e['label'] = libelleEcranReferenceFinanciere;
    }

    // 1. Les deux écrans du bloc, dans la rangée principale de M3 (jamais ajoutés deux fois).
    final m3 = modules.indexWhere((m) => m['code'] == 'M3' && m['alias'] != true && m['secondaire'] != true);
    final modele = ecrans.where((e) => e['id'] == ecranModele).firstOrNull;
    if (m3 >= 0 && modele != null && !ecrans.any((e) => e['id'] == ecranProgrammation)) {
      for (final e in _ecrans) {
        ecrans.add({...modele, 'id': e.id, 'label': e.label, 'icone': e.icone, 'hub': false, 'standalone': false, 'universel': false, 'servant': null});
      }
      final liste = [for (final x in (modules[m3]['ecrans'] as List)) '$x'];
      final iCpa = liste.indexOf(ecranApresProgrammation);
      liste.insert(iCpa >= 0 ? iCpa : liste.length, ecranProgrammation);
      final iCl = liste.indexOf(ecranApresDossier);
      liste.insert(iCl >= 0 ? iCl + 1 : liste.length, ecranDossier);
      modules[m3] = {...modules[m3], 'ecrans': liste};
    }

    // 1 bis. « Mon service (poste de soins) » : juste après les admissions, droits de la feuille de soins. Idempotent.
    final modeleSoins = ecrans.where((e) => e['id'] == ecranModelePosteSoins).firstOrNull;
    final mAdm = modules.indexWhere((m) => m['alias'] != true && m['secondaire'] != true && ((m['ecrans'] as List?) ?? const []).contains(ecranApresPosteSoins));
    if (mAdm >= 0 && modeleSoins != null && !ecrans.any((e) => e['id'] == ecranPosteSoins)) {
      ecrans.add({...modeleSoins, 'id': ecranPosteSoins, 'label': 'Mon service (poste de soins)', 'icone': 'clipboard-list', 'hub': false, 'standalone': false, 'universel': false, 'servant': null});
      final liste = [for (final x in (modules[mAdm]['ecrans'] as List)) '$x'];
      liste.insert(liste.indexOf(ecranApresPosteSoins) + 1, ecranPosteSoins);
      modules[mAdm] = {...modules[mAdm], 'ecrans': liste};
    }

    // 1 ter. « Éléments médicaux » : juste après « Antécédents & allergies », droits de ce modèle. Idempotent.
    final modeleEl = ecrans.where((e) => e['id'] == ecranModeleElementsMedicaux).firstOrNull;
    final mEl = modules.indexWhere((m) => m['alias'] != true && m['secondaire'] != true && ((m['ecrans'] as List?) ?? const []).contains(ecranModeleElementsMedicaux));
    if (mEl >= 0 && modeleEl != null && !ecrans.any((e) => e['id'] == ecranElementsMedicaux)) {
      ecrans.add({...modeleEl, 'id': ecranElementsMedicaux, 'label': 'Éléments médicaux', 'icone': 'list-checks', 'hub': false, 'standalone': false, 'universel': false, 'servant': null});
      final liste = [for (final x in (modules[mEl]['ecrans'] as List)) '$x'];
      liste.insert(liste.indexOf(ecranModeleElementsMedicaux) + 1, ecranElementsMedicaux);
      modules[mEl] = {...modules[mEl], 'ecrans': liste};
    }

    // 2. « Personnel de soins » au ruban RH. Idempotent.
    final source = modules.indexWhere((m) => m['code'] == moduleSoignants && m['domaine'] != domaineRubanRh && m['alias'] != true && m['secondaire'] != true && ((m['ecrans'] as List?) ?? const []).contains(ecranSoignants));
    final dejaLa = modules.any((m) => m['code'] == moduleSoignants && m['domaine'] == domaineRubanRh && m['label'] == libelleRangeePersonnelSoins);
    if (source >= 0 && !dejaLa && domaines.any((d) => d['nom'] == domaineRubanRh)) {
      final m14 = modules[source];
      modules[source] = {...m14, 'ecrans': [for (final id in (m14['ecrans'] as List)) if (id != ecranSoignants) id]};
      final dernierRh = modules.lastIndexWhere((m) => m['domaine'] == domaineRubanRh && m['code'] == 'M10' && m['alias'] != true && m['secondaire'] != true);
      modules.insert(dernierRh >= 0 ? dernierRh + 1 : modules.length, {
        'domaine': domaineRubanRh,
        'code': moduleSoignants,
        'label': libelleRangeePersonnelSoins,
        'icone': 'user-round-cog',
        'alias': false,
        'secondaire': true,
        'roles': m14['roles'],
        'ecrans': [ecranSoignants],
      });
      for (final e in ecrans) {
        if (e['id'] == ecranSoignants) {
          e['domaine'] = domaineRubanRh;
          e['moduleLabel'] = libelleRangeePersonnelSoins;
        }
      }
    }

    // 3. « Hospitalisés et lits » au ruban Accueil. Idempotent.
    final sourceM3 = modules.indexWhere((m) =>
        m['code'] == moduleHospitalises && m['domaine'] != domaineRubanAccueil && m['alias'] != true && m['secondaire'] != true && ((m['ecrans'] as List?) ?? const []).contains(ecransHospitalises.first));
    final dejaM3 = modules.any((m) => m['code'] == moduleHospitalises && m['domaine'] == domaineRubanAccueil && m['label'] == libelleRangeeHospitalises);
    if (sourceM3 >= 0 && !dejaM3 && domaines.any((d) => d['nom'] == domaineRubanAccueil)) {
      final m3m = modules[sourceM3];
      final presents = [for (final id in ecransHospitalises) if (((m3m['ecrans'] as List?) ?? const []).contains(id)) id];
      modules[sourceM3] = {...m3m, 'ecrans': [for (final id in (m3m['ecrans'] as List)) if (!presents.contains(id)) id]};
      final dernierAccueil = modules.lastIndexWhere((m) => m['domaine'] == domaineRubanAccueil && m['alias'] != true);
      modules.insert(dernierAccueil >= 0 ? dernierAccueil + 1 : modules.length, {
        'domaine': domaineRubanAccueil,
        'code': moduleHospitalises,
        'label': libelleRangeeHospitalises,
        'icone': 'bed-double',
        'alias': false,
        'secondaire': true,
        'roles': m3m['roles'],
        'ecrans': presents,
      });
      for (final e in ecrans) {
        if (presents.contains(e['id'])) {
          e['domaine'] = domaineRubanAccueil;
          e['moduleLabel'] = libelleRangeeHospitalises;
        }
      }
    }

    // 3 bis. « Tarifs de consultation » (Direction, 21/11/2026) : un écran de plus à côté de « Consultations » (RDV, Visites & Consultations) et dans la « Configuration Clinique ». Ses droits de lecture
    //    sont dérivés (« Consultations » et « Tarifs et prix »), voir [adapterMatrice]. Idempotent.
    final consult = ecrans.where((e) => e['id'] == ecranModeleTarifsConsultation).firstOrNull;
    if (consult != null && !ecrans.any((e) => e['id'] == ecranTarifsConsultation)) {
      final prix = ecrans.where((e) => e['id'] == ecranPrixTarifsConsultation).firstOrNull;
      ecrans.add({
        ...consult,
        'id': ecranTarifsConsultation,
        'label': libelleTarifsConsultation,
        'icone': 'tag',
        'hub': false,
        'standalone': false,
        'universel': false,
        'servant': null,
        // Aucun rôle n'« ouvre » l'écran au manifeste : sinon l'union des rôles de « Consultations » et de « Tarifs et prix » ouvrirait AUSSI le module M2 (et CFG) en entier à un profil qui n'a que
        // l'un des deux. Sa visibilité vient seulement des droits dérivés de la matrice.
        'roles': <String>[],
      });
      for (var i = 0; i < modules.length; i++) {
        final m = modules[i];
        final porteConsult = ((m['ecrans'] as List?) ?? const []).contains(ecranModeleTarifsConsultation);
        final portePrix = prix != null && m['domaine'] == prix['domaine'] && m['code'] == prix['module'] && m['label'] == prix['moduleLabel'];
        if (porteConsult || portePrix) modules[i] = {...m, 'ecrans': [...((m['ecrans'] as List?) ?? const []), ecranTarifsConsultation]};
      }
    }

    // 4. « Importation de données » (Direction, 21/11/2026, portage de SIGH-CBG) : plus de méga-menu à vingt-six écrans au ruban Système. UN SEUL LIEN du domaine Administration ouvre la page
    //    « Jeux d'import et historique des lots » (`imp-accueil`) ; la rangée de Système RESTE au manifeste (la page d'accueil du module, le plan du site et la recherche la composent) mais n'est
    //    plus dessinée au ruban (`auRuban: false`). Idempotent.
    final iImp = modules.indexWhere((m) => m['code'] == 'IMP' && m['domaine'] == 'Système' && m['auRuban'] != false);
    if (iImp >= 0 && ecrans.any((e) => e['id'] == ecranAccueilImport) && domaines.any((d) => d['nom'] == 'Administration')) {
      final imp = {...modules[iImp], 'auRuban': false};
      modules[iImp] = imp;
      final dernierAdm = modules.lastIndexWhere((m) => m['domaine'] == 'Administration');
      modules.insert(dernierAdm >= 0 ? dernierAdm + 1 : modules.length, {
        'domaine': 'Administration',
        'code': 'IMP',
        'label': libelleLienImport,
        'icone': imp['icone'],
        'alias': true,
        'secondaire': false,
        'roles': imp['roles'],
        'ecrans': [ecranAccueilImport],
        'libellesEcrans': {ecranAccueilImport: libelleLienImport},
        'libellesRuban': {ecranAccueilImport: libelleLienImport},
      });
    }
    return {...j, 'domaines': domaines, 'modules': modules, 'ecrans': ecrans};
  }
}
