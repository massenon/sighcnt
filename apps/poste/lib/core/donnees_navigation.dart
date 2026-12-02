import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:sigh_domaine/sigh_domaine.dart';

import '../donnees/magasin.dart';
import 'navigation_bloc.dart';
import 'navigation_specialites.dart';
import 'referentiel_barre.dart';

/// Ce que la coque sait de la maquette : le manifeste de navigation, la matrice des droits et l'état de parité de chaque
/// écran. Tout est ENGENDRÉ (`prototype_html/build/gen-poste-assets.js`) ; rien n'est écrit à la main.
class DonneesNavigation {
  /// « Synchronisation » (écran de détail ouvert depuis la fenêtre de la barre supérieure) : côté MÈRE (rangée de la supervision) et côté FILEUL (rangée « Ce poste »), ids du manifeste.
  static const String prefixeIdEcranReferenceFinanciere = NavigationBloc.prefixeIdEcranReferenceFinanciere;
  static const String libelleEcranReferenceFinanciere = NavigationBloc.libelleEcranReferenceFinanciere;
  static const String ecranSynchronisationMere = 'mere-synchronisation';
  static const String ecranSynchronisationFileul = 'cfg-synchronisation';

  DonneesNavigation(
      {required this.manifeste,
      required this.matrice,
      required Map<String, Map<String, Object?>> parite,
      this.referenceRbac,
      this.referenceModules,
      this.barre = const ReferentielBarre(),
      Map<String, Map<String, bool>> modulesVoir = const {},
      Map<String, ({String titre, String description})> descriptions = const {}})
      : _parite = parite,
        _modulesVoir = modulesVoir,
        _descriptions = descriptions;

  /// Droit de VOIR un module, par rôle, tel que la matrice engendrée le porte (`matriceModules` de `rbac.json`). Sert à décider si la page d'accueil d'un module
  /// (hub) est ouverte au rôle ; une décision prise à chaud sur un module n'y est pas relue (les écrans, eux, suivent la matrice à chaud).
  final Map<String, Map<String, bool>> _modulesVoir;

  /// Le module est-il ouvert au rôle ? Inconnu (matrice sans modules) : réputé ouvert, ce sont alors les écrans qui décident.
  bool moduleVisible(String role, String code) => _modulesVoir.isEmpty ? true : (_modulesVoir[role]?[code] ?? false);

  /// Rubriques de la recherche globale et actions rapides de la barre supérieure (engendrées depuis `nav.js`).
  final ReferentielBarre barre;
  final Manifeste manifeste;

  /// La matrice EN FORCE : celle de `rbac.json` (engendrée), ou la matrice superposée à chaud par [aChaud].
  final MatriceDroits matrice;
  final Map<String, Map<String, Object?>> _parite;

  /// Titre et description de chaque écran, repris de la déclaration de l'écran dans la maquette (`ecrans-descriptions.json`, engendré) : les cartes
  /// des pages d'accueil de module (hubs) les affichent.
  final Map<String, ({String titre, String description})> _descriptions;

  /// Titre de la déclaration de l'écran (vide si la maquette n'en donne pas : on retombe sur l'intitulé du manifeste).
  String? titreDeclare(String id) {
    final t = _descriptions[id]?.titre;
    return t == null || t.isEmpty ? null : t;
  }

  /// Description de la déclaration de l'écran, `null` si la maquette n'en porte aucune.
  String? descriptionDeclaree(String id) {
    final d = _descriptions[id]?.description;
    return d == null || d.isEmpty ? null : d;
  }

  /// Les fiches que la matrice engendrée a connues au jour de l'extraction (le jeu livré : collections `rbac` et `modulesActifs`). Elles sont la
  /// RÉFÉRENCE de la superposition : seul ce qui a changé depuis elles remplace la matrice engendrée. `null` = inconnues, aucune superposition.
  final List<Map<String, Object?>>? referenceRbac, referenceModules;

  /// Les mêmes données de navigation sous une autre matrice (manifeste, parité et références partagés).
  DonneesNavigation avecMatrice(MatriceDroits m) =>
      DonneesNavigation(manifeste: manifeste, matrice: m, parite: _parite, referenceRbac: referenceRbac, referenceModules: referenceModules, barre: barre, modulesVoir: _modulesVoir, descriptions: _descriptions);

  /// DROITS À CHAUD (A4) : la matrice engendrée reste la BASE ; les fiches de la collection `rbac` (surcharges par rôle, module et écran, rôles
  /// archivés ou créés) et de `modulesActifs` (activités fermées) du magasin la superposent, comme `N.can()` de la maquette, pour tout ce qui a changé
  /// depuis les fiches de l'extraction (`superposerDroits`). Fiches inchangées, matrice inchangée ; une décision saisie depuis m14-roles ou cfg-modules
  /// (ou rechargée du magasin persisté) est effective aussitôt. Références inconnues ou collections vides : la matrice engendrée reste en force.
  /// LE CALCUL EST MÉMORISÉ (30/11/2026, cause racine du blocage « ne répond pas » après la création de l'administrateur) : les droits à chaud sont lus à CHAQUE vérification de geste (`gesRoles`, `gesDroit`, notifications
  /// par article), et `superposerDroits` recompose toute la matrice. Sans mémoire, une alerte de stock par produit rappelait la composition des dizaines de fois par image : le fil de l'interface restait occupé des minutes.
  /// Le résultat est gardé tant que la navigation est la même et qu'aucune des trois collections qui le déterminent (`rbac`, `modulesActifs`, `specialites`) n'a notifié un changement : une fiche modifiée vaut aussitôt.
  DonneesNavigation aChaud(Magasin m) {
    final c = _memoires[m] ??= _MemoireAChaud();
    if (!c.ecoute) {
      c.ecoute = true;
      for (final nom in const ['rbac', 'modulesActifs', 'specialites']) {
        m.collection(nom).addListener(() => c.valeur = null);
      }
    }
    final gardee = c.valeur;
    if (gardee != null && identical(c.source, this)) return gardee;
    final v = _aChaudCalcule(m);
    c.source = this;
    c.valeur = v;
    return v;
  }

  static final Expando<_MemoireAChaud> _memoires = Expando<_MemoireAChaud>('aChaud');

  DonneesNavigation _aChaudCalcule(Magasin m) {
    final rbac = m.collection('rbac').toutes;
    final modules = m.collection('modulesActifs').toutes;
    final surposee = ((referenceRbac == null && referenceModules == null) || (rbac.isEmpty && modules.isEmpty))
        ? this
        : avecMatrice(superposerDroits(matrice, manifeste,
            rbac: rbac, modulesActifs: modules, referenceRbac: referenceRbac ?? const [], referenceModules: referenceModules ?? const []));
    // Les écrans ajoutés (spécialités, médecine du travail) copient les droits que la matrice EN FORCE donne à leur écran modèle : dérivés APRÈS la superposition, une décision saisie
    // dans m14-roles ou cfg-modules les suit sans qu'on les nomme. Aucune fiche de spécialité : la navigation est rendue telle quelle.
    // Sans superposition, la matrice engendrée est déjà adaptée au chargement (`depuisDossier`) : on la rend telle quelle, sans recalcul ni nouvelle instance.
    final base = identical(surposee, this) ? this : surposee.avecMatrice(NavigationBloc.adapterMatrice(NavigationSpecialites.adapterMatrice(surposee.matrice)));
    return base.avecSpecialites(m.collection('specialites').actives);
  }

  /// LES SPÉCIALITÉS (portage de SIGH-CBG) : une fiche de la collection `specialites` = une entrée du ruban (rangée « Spécialités », au manifeste adapté) et quatre écrans génériques (hub, consultation,
  /// agenda et file, statistiques), SANS une ligne de code par spécialité. Les droits de chaque écran sont ceux de son écran modèle ([specModelesDroits]) : un rôle qui n'a pas le module n'a pas la
  /// spécialité. Aucune fiche : la navigation est rendue telle quelle.
  DonneesNavigation avecSpecialites(Iterable<Map<String, Object?>> fiches) {
    final actives = [for (final f in fiches) if (f['statut'] != 'archive' && '${f['code'] ?? ''}'.isNotEmpty) f];
    if (actives.isEmpty) return this;
    // Le domaine où la rangée « Spécialités » se trouve au manifeste ADAPTÉ (le ruban « Hospitalisation ») ; à défaut, celui de la maquette.
    final domaineSpec = manifeste.rangees.where((r) => r.code == specModule && r.label == specRangeeLibelle).map((r) => r.domaine).firstOrNull ?? specDomaine;
    final ecrans = <EcranNav>[];
    final descriptions = {..._descriptions};
    final modeles = <String, String>{};
    for (final f in actives) {
      final code = '${f['code']}';
      final libelle = '${f['libelle'] ?? code}';
      for (final v in SpecVue.values) {
        final id = specIdEcran(code, v);
        final modele = manifeste.ecran(specModelesDroits[v]!);
        ecrans.add(EcranNav(
            id: id,
            label: v == SpecVue.hub ? libelle : '$libelle, ${v.libelle}',
            icone: v == SpecVue.hub ? '${f['icone'] ?? 'stethoscope'}' : ['clipboard-list', 'calendar-days', 'chart-column'][v.index - 1],
            module: specModule,
            moduleLabel: specRangeeLibelle,
            domaine: domaineSpec,
            hub: false,
            standalone: false,
            roles: modele?.roles));
        modeles[id] = specModelesDroits[v]!;
        descriptions[id] = (
          titre: v == SpecVue.hub ? libelle : '$libelle, ${v.libelle}',
          description: v == SpecVue.hub ? '${f['description'] ?? ''}' : '${v.libelle} de la spécialité ${libelle.toLowerCase()}.'
        );
      }
    }
    return DonneesNavigation(
        manifeste: manifeste.avecEcrans(
            ecrans: ecrans,
            domaine: domaineSpec,
            code: specModule,
            libelleRangee: specRangeeLibelle,
            icone: 'stethoscope',
            idsRangee: [for (final f in actives) specIdEcran('${f['code']}')],
            apres: NavigationSpecialites.ecranRepertoire),
        matrice: matrice.avecDroitsDerives(modeles),
        parite: _parite,
        referenceRbac: referenceRbac,
        referenceModules: referenceModules,
        barre: barre,
        modulesVoir: _modulesVoir,
        descriptions: descriptions);
  }

  /// Tranche de portage (1 à 6) d'un écran, ou `null`.
  int? tranche(String id) => (_parite[id]?['tranche'] as num?)?.toInt();
  String statut(String id) => '${_parite[id]?['statut'] ?? 'non commencé'}';

  static List<Map<String, Object?>>? _fiches(String? json) =>
      json == null ? null : [for (final f in (jsonDecode(json) as List)) (f as Map).cast<String, Object?>()];

  /// `fichesRbac` / `fichesModules` : le jeu livré (`jeu/rbac.json`, `jeu/modulesActifs.json`), RÉFÉRENCE de la superposition à chaud.
  /// Les fermetures PROPRES AU POSTE (`proprePoste`, quatre écrans de la maquette que le poste ne porte pas encore) sont dans le jeu livré mais PAS dans la
  /// référence : `rbac.json` est extrait de la maquette, qui ne les ferme pas. Dans la référence, la superposition les croirait déjà cuites dans la matrice
  /// engendrée et ne retirerait rien ; hors référence, elle ferme les écrans pour tous les rôles et une réouverture à l'écran les rend.
  static DonneesNavigation depuisJson(
      {required String manifeste,
      required String rbac,
      required String parite,
      String? fichesRbac,
      String? fichesModules,
      String? rubriques,
      String? descriptions}) {
    final p = <String, Map<String, Object?>>{
      for (final e in ((jsonDecode(parite) as Map)['ecrans'] as List))
        '${(e as Map)['id']}': e.cast<String, Object?>(),
    };
    return DonneesNavigation(
      manifeste: Manifeste.depuisJson(NavigationBloc.adapterManifesteJson(NavigationSpecialites.adapterManifesteJson((jsonDecode(manifeste) as Map).cast<String, Object?>()))),
      matrice: NavigationBloc.adapterMatrice(NavigationSpecialites.adapterMatrice(MatriceDroits.depuisJson((jsonDecode(rbac) as Map).cast<String, Object?>()))),
      modulesVoir: _modulesVoirDe(rbac),
      parite: p,
      referenceRbac: _fiches(fichesRbac),
      referenceModules: _fiches(fichesModules)?.where((f) => f['proprePoste'] != true).toList(),
      barre: rubriques == null ? const ReferentielBarre() : ReferentielBarre.depuisJson(rubriques),
      descriptions: {
        ...NavigationSpecialites.descriptions,
        ...NavigationBloc.descriptions,
        if (descriptions != null)
          for (final e in ((jsonDecode(descriptions) as Map)['ecrans'] as Map).entries)
            '${e.key}': (titre: '${(e.value as Map)['titre'] ?? ''}', description: '${(e.value as Map)['description'] ?? ''}')
      },
    );
  }

  /// La configuration des activités AVEC laquelle `rbac.json` a été engendré (banque de sang et donneurs fermés, MOD01 et MOD02), RÉFÉRENCE de la superposition à chaud :
  /// le jeu livré (`jeu/modulesActifs.json`) ne les ferme plus, donc elles sont ROUVERTES (parité SIGH-CBG). Engendré par `gen-poste-jeu.js`, jamais écrit à la main.
  static const fichierReferenceModules = 'modulesActifs.reference.json';

  static Future<DonneesNavigation> chargerAssets() async => depuisJson(
        manifeste: await rootBundle.loadString('assets/donnees/manifeste.json'),
        rbac: await rootBundle.loadString('assets/donnees/rbac.json'),
        parite: await rootBundle.loadString('assets/donnees/parite.json'),
        fichesRbac: await rootBundle.loadString('assets/donnees/jeu/rbac.json'),
        fichesModules: await rootBundle.loadString('assets/donnees/$fichierReferenceModules'),
        rubriques: await rootBundle.loadString('assets/donnees/rubriques.json'),
        descriptions: await rootBundle.loadString('assets/donnees/ecrans-descriptions.json'),
      );

  /// Pour les tests : lit les mêmes fichiers engendrés sur le disque.
  static DonneesNavigation depuisDossier([String dossier = 'assets/donnees']) =>
      depuisJson(
        manifeste: File('$dossier/manifeste.json').readAsStringSync(),
        rbac: File('$dossier/rbac.json').readAsStringSync(),
        parite: File('$dossier/parite.json').readAsStringSync(),
        fichesRbac: _lireSiPresent('$dossier/jeu/rbac.json'),
        fichesModules: _lireSiPresent('$dossier/$fichierReferenceModules') ?? _lireSiPresent('$dossier/jeu/modulesActifs.json'),
        rubriques: _lireSiPresent('$dossier/rubriques.json'),
        descriptions: _lireSiPresent('$dossier/ecrans-descriptions.json'),
      );

  static Map<String, Map<String, bool>> _modulesVoirDe(String rbac) {
    final m = (jsonDecode(rbac) as Map)['matriceModules'];
    if (m is! Map) return const {};
    return {
      for (final r in m.entries)
        '${r.key}': {
          for (final c in (r.value as Map).entries) '${c.key}': (c.value as Map)['voir'] == true || (c.value as Map)['horsMatrice'] == true
        }
    };
  }

  static String? _lireSiPresent(String chemin) => File(chemin).existsSync() ? File(chemin).readAsStringSync() : null;
}

/// La dernière navigation à chaud d'un magasin et l'état de son écoute (voir [DonneesNavigation.aChaud]).
class _MemoireAChaud {
  DonneesNavigation? source;
  DonneesNavigation? valeur;
  bool ecoute = false;
}
