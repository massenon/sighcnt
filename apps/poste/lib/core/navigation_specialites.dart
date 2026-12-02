import 'package:sigh_domaine/sigh_domaine.dart';

/// LES ÉCRANS DES SPÉCIALITÉS ET DE LA MÉDECINE DU TRAVAIL, ET LE RUBAN « HOSPITALISATION » (portage de SIGH-CBG, 29/11/2026). Le manifeste engendré n'est jamais modifié à la main : ce fichier
/// l'ADAPTE au chargement (comme `adapterManifesteJson` de SIGH-CBG), de façon idempotente.
///
///  1. deux rangées secondaires du module M2 (domaine Soins) : « Spécialités » (répertoire administrable) et « Médecine du travail » (visites, entreprises clientes, conventions) ;
///  2. le ruban « Hospitalisation » ([nomRubanServicesCliniquesParDefaut], UN SEUL réglage du nom) : il réunit, dans l'ordre, Spécialités, Médecine du travail, Hospitalisation (M3) et Maternité,
///     Naissances & Décès (M4). Le Laboratoire (M5) RESTE dans « Soins ». Seul le RATTACHEMENT change : identifiants d'écrans, modules, rôles et collections restent ceux du manifeste.
class NavigationSpecialites {
  NavigationSpecialites._();

  /// LE NOM DU RUBAN : UN SEUL réglage, lu ici et nulle part ailleurs (les tests, le fil d'Ariane et la matrice le relisent du manifeste adapté).
  static const nomRubanServicesCliniquesParDefaut = 'Hospitalisation';
  static const iconeRubanServicesCliniques = 'heart-pulse';
  static const domaineSourceServicesCliniques = 'Soins';

  /// Ce qui passe au ruban (dans cet ordre) : les rangées secondaires de M2 puis les rangées principales de M3 et M4.
  static const modulesServicesCliniques = {'M3', 'M4'};
  static const moduleRangeesServicesCliniques = 'M2';
  static const rangeesServicesCliniques = ['Spécialités', 'Médecine du travail'];

  static const ecranRepertoire = 'm2-specialites';
  static const ecranMdtVisites = 'm2-mdt-visites';
  static const ecranMdtEntreprises = 'm2-mdt-entreprises';
  static const ecranMdtConventions = 'm2-mdt-conventions';
  static const libelleRangeeMdt = 'Médecine du travail';

  /// Les écrans ajoutés : id, intitulé, icône, rangée. Les rôles du manifeste sont ceux du module M2 ; les DROITS se dérivent de leur écran modèle ([modelesDroits]).
  static const _ecrans = [
    (id: ecranRepertoire, label: 'Spécialités', icone: 'stethoscope', rangee: specRangeeLibelle),
    (id: ecranMdtVisites, label: 'Visites de médecine du travail', icone: 'briefcase', rangee: libelleRangeeMdt),
    (id: ecranMdtEntreprises, label: 'Entreprises clientes et salariés', icone: 'building-2', rangee: libelleRangeeMdt),
    (id: ecranMdtConventions, label: 'Conventions de visites', icone: 'file-check-2', rangee: libelleRangeeMdt),
  ];

  /// Titre et description des quatre écrans ajoutés (les cartes de la page d'accueil du module M2 et le catalogue des écrans les lisent).
  static const descriptions = <String, ({String titre, String description})>{
    ecranRepertoire: (
      titre: 'Spécialités',
      description: 'Les spécialités de la clinique, une fiche chacune : modèle de consultation, praticiens, actes. Une fiche de plus, c’est une spécialité de plus au ruban.'
    ),
    ecranMdtVisites: (
      titre: 'Visites de médecine du travail',
      description: 'Visites d’embauche, périodiques et de reprise ; avis d’aptitude et fiche d’aptitude, pièce certifiante tarifée par la caisse.'
    ),
    ecranMdtEntreprises: (
      titre: 'Entreprises clientes et salariés',
      description: 'Les entreprises qui confient leurs salariés à la clinique, leur convention de visites, et l’échéance de chaque salarié.'
    ),
    ecranMdtConventions: (
      titre: 'Conventions de visites',
      description: 'Les conventions de visites médicales passées avec les entreprises clientes : période, périodicité, visites prévues.'
    ),
  };

  /// Écran dérivé vers écran modèle dont il reçoit les droits, rôle par rôle (la matrice EN FORCE, décisions à chaud comprises) : le répertoire et les visites suivent le dossier de consultation
  /// (clinique : l'accueil n'y entre pas, RG-13), les entreprises et les conventions suivent le registre des visites (l'accueil les tient).
  static const modelesDroits = {
    ecranRepertoire: 'm2-dossiers-consultation',
    ecranMdtVisites: 'm2-dossiers-consultation',
    ecranMdtEntreprises: 'm2-visites',
    ecranMdtConventions: 'm2-visites',
  };

  /// Le répertoire des spécialités se LIT par les rôles du dossier de consultation mais ne s'écrit que par ceux qui règlent la clinique : l'infirmier le consulte sans le modifier.
  static const rolesRepertoireEnLectureSeule = ['infirmier'];

  /// Les droits des écrans ajoutés, dérivés de leurs modèles.
  static MatriceDroits adapterMatrice(MatriceDroits m) {
    var r = m.avecDroitsDerives(modelesDroits);
    r = r.avecLectureSeule(ecranRepertoire, rolesRepertoireEnLectureSeule);
    return r;
  }

  /// Le manifeste JSON adapté : rangées et écrans ajoutés, puis ruban « Hospitalisation ». Idempotent.
  static Map<String, Object?> adapterManifesteJson(Map<String, Object?> j, {String nomRuban = nomRubanServicesCliniquesParDefaut}) {
    Map<String, Object?> copie(Object? m) => {...(m as Map).cast<String, Object?>()};
    final domaines = [for (final d in (j['domaines'] as List)) copie(d)];
    final modules = [for (final m in (j['modules'] as List)) copie(m)];
    final ecrans = [for (final e in (j['ecrans'] as List)) copie(e)];
    // 1. Les rangées et les écrans de M2 (rien n'est ajouté si le module M2 n'est pas au manifeste ou si les écrans y sont déjà).
    final m2 = modules.where((m) => m['code'] == moduleRangeesServicesCliniques && m['alias'] != true && m['secondaire'] != true).firstOrNull;
    if (m2 != null && !ecrans.any((e) => e['id'] == ecranRepertoire)) {
      for (final e in _ecrans) {
        ecrans.add({
          'id': e.id,
          'label': e.label,
          'icone': e.icone,
          'module': moduleRangeesServicesCliniques,
          'moduleLabel': e.rangee,
          'domaine': specDomaine,
          'hub': false,
          'standalone': false,
          'universel': false,
          'servant': null,
          'roles': m2['roles'] ?? '*',
        });
      }
      final dernier = modules.lastIndexWhere((m) => m['domaine'] == specDomaine && m['code'] == moduleRangeesServicesCliniques);
      var pos = dernier >= 0 ? dernier + 1 : modules.length;
      for (final lib in rangeesServicesCliniques) {
        modules.insert(pos++, {
          'domaine': specDomaine,
          'code': moduleRangeesServicesCliniques,
          'label': lib,
          'icone': lib == libelleRangeeMdt ? 'briefcase' : 'stethoscope',
          'alias': false,
          'secondaire': true,
          'roles': m2['roles'],
          'ecrans': [for (final e in _ecrans) if (e.rangee == lib) e.id],
        });
      }
    }
    // 2. Le ruban : le domaine des rangées et de leurs écrans devient le nouveau domaine, inséré après « Soins », réordonné (Spécialités, Médecine du travail, M3, M4).
    bool deplace(Map<String, Object?> m) =>
        m['domaine'] == domaineSourceServicesCliniques &&
        m['alias'] != true &&
        (modulesServicesCliniques.contains(m['code']) || (m['code'] == moduleRangeesServicesCliniques && m['secondaire'] == true && rangeesServicesCliniques.contains(m['label'])));
    final deplacees = [for (final m in modules) if (deplace(m)) m];
    if (deplacees.isNotEmpty) {
      final libelles = {for (final m in deplacees) '${m['code']}|${m['label']}'};
      for (final m in deplacees) {
        m['domaine'] = nomRuban;
      }
      for (final e in ecrans) {
        if (e['domaine'] == domaineSourceServicesCliniques && libelles.contains('${e['module']}|${e['moduleLabel']}')) e['domaine'] = nomRuban;
      }
      if (!domaines.any((d) => d['nom'] == nomRuban)) {
        final i = domaines.indexWhere((d) => d['nom'] == domaineSourceServicesCliniques);
        domaines.insert(i >= 0 ? i + 1 : domaines.length, {'nom': nomRuban, 'icone': iconeRubanServicesCliniques});
      }
      int rang(Map<String, Object?> m) {
        final i = rangeesServicesCliniques.indexOf('${m['label']}');
        if (m['code'] == moduleRangeesServicesCliniques && i >= 0) return i;
        return rangeesServicesCliniques.length + ['M3', 'M4'].indexOf('${m['code']}');
      }

      final cibles = [for (final m in modules) if (m['domaine'] == nomRuban) m]..sort((a, b) => rang(a).compareTo(rang(b)));
      var k = 0;
      for (var p = 0; p < modules.length; p++) {
        if (modules[p]['domaine'] == nomRuban) modules[p] = cibles[k++];
      }
    }
    return {...j, 'domaines': domaines, 'modules': modules, 'ecrans': ecrans};
  }
}
