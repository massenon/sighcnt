import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sigh_domaine/sigh_domaine.dart'
    show Agent, collectionInstantanesStock, colModelesRapports, gardeModeleRapport, colFichesAide, gardeFicheAide, blocGardeIntervention, blocGardeConsentement, blocGardeTexteConsentement, colModelesCertificat, patGardeModele, patGardePiece, DocumentsFiscaux, ElementsReference, colElementsReference, FonctionsClinique, ServicesClinique, colDocumentsFiscaux, cpaDoublonsDuPlan, gardeCommandeRg04, cpcGardeArchives, cpcGardeBudgets, cpcGardeClotures, cpcGardeEcritures, gardePlanningPersonnaliseRh, gardePresenceValideeRh, gardeRegimeIndividuelRh, leverValeursAttenteRh, tarChampsPrixLecture, tarGardeLecture, tarGardeProduitRg02, tarGardeVersion;

import 'package:sigh_domaine/sigh_domaine.dart' as constantes show hosMigrerConstantes, RapportMigrationConstantes;
import 'package:sigh_domaine/sigh_domaine.dart' as seuils show gardeSeuil;

import 'circuit_cloture_poste.dart';
import 'persistance.dart';
import 'plan_annuel_poste.dart' show gardePlanAnnuelPoste;
import 'tiers_poste.dart' show gardeFactureTiersPoste, gardeFigeePoste;
import 'versements_poste.dart' show gardeModaliteVersementPoste, gardePointageMobileMoneyPoste, gardeVersementPoste;
import 'session_caisse_poste.dart' show SessionCaissePoste;

typedef Fiche = Map<String, Object?>;

/// Refus NOMMÉ d'une écriture par une GARDE posée sur la collection (`S.garder` de la maquette) : un exercice clos refuse toute écriture, d'où
/// qu'elle vienne. Rien n'a été écrit ; le refus est journalisé (RG-12).
class EcritureRefusee implements Exception {
  const EcritureRefusee(this.collection, this.operation, this.motif);
  final String collection;
  final String operation;
  final String motif;
  @override
  String toString() => motif;
}

/// Une collection du magasin (`S.collection(nom)` de la maquette) : fiches actives / archivées, archivage LOGIQUE annulable (RG-14 : jamais de
/// suppression physique). Lecture SYNCHRONE — c'est ce qui permet aux écrans de se composer comme ceux de la maquette.
///
/// C'est la COUTURE vers la persistance : ce magasin est en mémoire, hydraté depuis le jeu de démonstration ; la base locale et le journal
/// d'opérations (plan S4) viendront derrière la même interface sans toucher aux écrans.
class CollectionMagasin extends ChangeNotifier {
  CollectionMagasin(this.nom, Iterable<Fiche> fiches,
      {this.journal, this.module = '—', this.entite})
      : _fiches = [
          for (final f in fiches) {...f}
        ];
  final String nom;
  final List<Fiche> _fiches;

  /// RG-12 : toute écriture est journalisée (qui, quand, quoi, valeurs avant / après) — aucune action anonyme. `null` : collection de journal.
  final void Function(String action, String module, String entite,
      String reference, Object? avant, Object? apres)? journal;
  final String module;
  final String? entite;

  /// POINT D'EXTENSION (additif) : des gardes de lecture seule posées SUR la collection — `garde(operation, fiche)` rend le motif du refus ou
  /// `null`. Opérations : `inserer`, `modifier` (la fiche telle qu'elle serait après la mise à jour), `archiver`. Une garde refusée journalise et lève
  /// [EcritureRefusee] AVANT toute écriture : masquer un bouton ne protège rien.
  final List<String? Function(String operation, Fiche fiche)> _gardes = [];
  void garder(String? Function(String operation, Fiche fiche) garde) =>
      _gardes.add(garde);

  /// Un correctif posé SUR la collection avant toute modification (lot PLAN-INDIV, `S.avantModifier` de la maquette) : rend le patch à écrire, complété. La mention
  /// « valeur d'attente » d'un champ du personnel tombe avec la modification de ce champ, d'où que vienne l'écriture. La réception d'une fiche de la mère ne passe pas par là.
  Fiche Function(Fiche avant, Fiche patch)? avantModifier;

  void _controler(String operation, Fiche fiche) {
    for (final g in _gardes) {
      final motif = g(operation, fiche);
      if (motif != null) {
        journal?.call('Écriture refusée', '—', nom,
            '${fiche['id'] ?? fiche['numero'] ?? ''}', null, {'op': operation, 'motif': motif});
        throw EcritureRefusee(nom, operation, motif);
      }
    }
  }

  static String _ref(Fiche f) =>
      '${f['numero'] ?? f['reference'] ?? f['code'] ?? f['id']}';

  /// Insère une fiche (`col.insert`) : un identifiant `<PREFIXE><rang>` est attribué s'il manque ; rend la fiche et la fonction qui l'ARCHIVE
  /// (une insertion ne se défait pas par suppression physique, RG-14).
  ({Fiche fiche, VoidCallback annuler}) inserer(Fiche f,
      {String prefixe = 'ID'}) {
    final nouvelle = {...f};
    if (_gardes.isNotEmpty) _controler('inserer', nouvelle);
    nouvelle['id'] ??=
        '$prefixe${(_fiches.length + 1).toString().padLeft(5, '0')}';
    // La maquette insère EN TÊTE (`db[name].unshift`) : l'ordre d'une collection se voit (tris à égalité, ordre d'un lot transmis à la MECeF).
    _fiches.insert(0, nouvelle);
    journal?.call(
        'Création', module, entite ?? nom, _ref(nouvelle), null, null);
    notifyListeners();
    return (fiche: nouvelle, annuler: () => archiver(nouvelle['id']));
  }

  /// Ajoute une fiche À LA FIN, sans journal : l'amorçage de démonstration d'un écran (`db[nom].push` de la maquette, sans `log`). Jamais pour une écriture
  /// de l'agent : celle-là passe par [inserer] et se journalise (RG-12).
  void ajouterSansJournal(Fiche f, {bool enTete = false}) {
    if (enTete) {
      _fiches.insert(0, {...f});
    } else {
      _fiches.add({...f});
    }
    notifyListeners();
  }

  /// Applique une fiche REÇUE d'un autre poste (la mère) : insérée si elle manque, remplacée sinon. Sans journal local (la mère l'a déjà écrit), sans garde
  /// (la garde protège contre l'écriture de l'agent, pas contre la mère) et sans prendre la tête de la collection. Rend vrai si quelque chose a changé.
  bool appliquerDistante(Fiche f) {
    final id = f['id'];
    final i = _fiches.indexWhere((x) => x['id'] == id);
    if (i < 0) {
      _fiches.add({...f});
    } else {
      if (_memeContenu(_fiches[i], f)) return false;
      _fiches[i]
        ..clear()
        ..addAll(f);
    }
    notifyListeners();
    return true;
  }

  static bool _memeContenu(Fiche a, Fiche b) => jsonEncode(a) == jsonEncode(b);

  static bool estArchivee(Fiche f) => f['statut'] == 'archive';

  /// SUPPRIMÉE DÉFINITIVEMENT (parité CBG ; décision de la Direction de CBG du 29/11/2026, NON accordée à CNT : réglage `securite.suppressionDefinitive`, « non » par défaut) : la « pierre
  /// tombale » d'une fiche archivée que l'administrateur a supprimée. Elle ne garde que son identité (`id`, `idSync`, `_creeLe`) et les marques de la suppression (date, auteur, motif) : toutes
  /// les données ont été effacées. Elle reste dans la collection pour VOYAGER par la synchronisation (sans elle, un autre poste rendrait la fiche à la mère) et pour ne jamais réattribuer son
  /// identifiant ; aucune liste, aucun compteur ni aucune recherche ne la voit ([actives], [archivees], [toutes], [parId]). RG-14 reste la règle : rien ne s'efface sans ce geste réservé.
  static const statutSupprime = 'supprime';
  static bool estSupprimee(Fiche f) => f['statut'] == statutSupprime;

  List<Fiche> get actives => [
        for (final f in _fiches)
          if (!estArchivee(f) && !estSupprimee(f)) f
      ];
  List<Fiche> get archivees => [
        for (final f in _fiches)
          if (estArchivee(f)) f
      ];

  /// Toutes les fiches que les écrans peuvent voir : les pierres tombales des suppressions définitives n'en font pas partie.
  List<Fiche> get toutes => List.unmodifiable([
        for (final f in _fiches)
          if (!estSupprimee(f)) f
      ]);

  /// Toutes les fiches, pierres tombales comprises : RÉSERVÉ à la persistance, à l'export portable et au pont de synchronisation, qui doivent porter une suppression définitive aux autres postes.
  List<Fiche> get toutesAvecSupprimees => List.unmodifiable(_fiches);
  Fiche? parId(Object? id) => _fiches.where((f) => f['id'] == id && !estSupprimee(f)).firstOrNull;

  /// Plafonne le tampon : seules les `max` fiches les plus RÉCENTES (en tête) sont gardées (réservé au journal d'audit, dont le plafond est celui de la maquette).
  void plafonner(int max) {
    if (_fiches.length > max) _fiches.removeRange(max, _fiches.length);
  }

  /// Remplace TOUT le contenu de la collection (CFG › « Jeux de test » : vider les données d'activité, régénérer le jeu de démonstration). Aucun journal ici :
  /// l'appelant inscrit le geste dans le journal conservé (RG-12). Les gardes de la collection ne jouent pas — c'est une remise à neuf, non une écriture de fiche.
  void remplacerContenu(Iterable<Fiche> fiches) {
    _fiches
      ..clear()
      ..addAll([
        for (final f in fiches) {...f}
      ]);
    notifyListeners();
  }

  /// Met à jour des champs de la fiche (`col.update`) et rend la fonction qui RESTITUE l'état d'avant. Rien n'est supprimé : un champ ajouté
  /// par la mise à jour est retiré à l'annulation.
  VoidCallback mettreAJour(Object? id, Fiche patch, {bool journaliser = true}) {
    final f = parId(id);
    if (f == null) return () {};
    if (avantModifier != null) patch = avantModifier!(f, patch);
    if (_gardes.isNotEmpty) _controler('modifier', {...f, ...patch});
    final avant = <String, Object?>{for (final k in patch.keys) k: f[k]};
    final existait = {for (final k in patch.keys) k: f.containsKey(k)};
    f.addAll(patch);
    if (journaliser) {
      journal?.call('Modification', module, entite ?? nom, _ref(f), avant, {for (final k in patch.keys) k: patch[k]});
    }
    notifyListeners();
    return () {
      for (final k in patch.keys) {
        existait[k]! ? f[k] = avant[k] : f.remove(k);
      }
      journal?.call('Annulation', module, entite ?? nom, _ref(f), null, null);
      notifyListeners();
    };
  }

  /// Retire un CHAMP d'une fiche sans passer par les gardes ni le journal : l'entretien d'un marquage posé par le poste lui-même (le « en attente de la mère » de l'import d'un fileul,
  /// lot IMP-D). Jamais pour une donnée métier : [mettreAJour] est le geste qui se journalise.
  void retirerChamp(Object? id, String champ) {
    final f = parId(id);
    if (f == null || !f.containsKey(champ)) return;
    f.remove(champ);
    notifyListeners();
  }

  /// Archive la fiche (`statut: 'archive'`, ancien statut conservé) et rend la fonction qui ANNULE — une annulation doit être possible
  /// et visible (CLAUDE.md, « quatre pièges »).
  ///
  /// [journaliser] `false` : l'appelant écrit lui-même la ligne de journal (l'archivage d'un poste y porte son motif et sa cible, lot ORG3).
  VoidCallback archiver(Object? id, {bool journaliser = true}) {
    final f = parId(id);
    if (f == null || estArchivee(f)) return () {};
    if (_gardes.isNotEmpty) _controler('archiver', f);
    f['statutAvantArchivage'] = f['statut'];
    f['statut'] = 'archive';
    if (journaliser) {
      journal?.call('Archivage', module, entite ?? nom, _ref(f),
          {'statut': f['statutAvantArchivage']}, {'statut': 'archive'});
    }
    notifyListeners();
    return () => restaurer(id);
  }

  /// SUPPRIME DÉFINITIVEMENT des fiches ARCHIVÉES : jamais une fiche active. Chaque fiche est remplacée par sa pierre tombale (voir [estSupprimee]) : ses données sont EFFACÉES, seules
  /// l'identité et les marques (`_supprimeLe`, `_supprimePar`, `_motifSuppression`) restent. Le journal (RG-12) garde le motif et l'auteur, jamais les valeurs effacées. Les gardes de la
  /// collection ne jouent pas : le geste (droit, réglage accordé, motif, sauvegarde, références) est contrôlé de bout en bout par `kit/suppression_definitive.dart`. Rend le nombre de fiches
  /// supprimées ; une fiche non archivée est ignorée.
  int supprimerDefinitivement(Iterable<Object?> ids, {required String motif, required String par, required DateTime quand}) {
    var n = 0;
    for (final id in ids.toList()) {
      final i = _fiches.indexWhere((x) => x['id'] == id);
      if (i < 0) continue;
      final f = _fiches[i];
      if (!estArchivee(f)) continue;
      final ref = _ref(f);
      // Chaque champ de la fiche est mis à `null` (et non retiré) : la synchronisation fusionne champ par champ, un champ absent resterait à sa dernière valeur chez les autres postes ; le `null` EFFACE partout.
      final tombale = <String, Object?>{
        for (final k in f.keys)
          if (k != 'id' && k != 'idSync' && k != '_creeLe') k: null,
        'id': f['id'],
        if ('${f['idSync'] ?? ''}'.isNotEmpty) 'idSync': f['idSync'],
        if ('${f['_creeLe'] ?? ''}'.isNotEmpty) '_creeLe': f['_creeLe'],
        'statut': statutSupprime,
        '_supprimeLe': quand.toUtc().toIso8601String(),
        '_supprimePar': par,
        '_motifSuppression': motif.trim(),
      };
      _fiches[i] = tombale;
      journal?.call('Suppression définitive', module, entite ?? nom, ref, {'statut': 'archive'}, {'statut': statutSupprime, 'motif': motif.trim()});
      n++;
    }
    if (n > 0) notifyListeners();
    return n;
  }

  void restaurer(Object? id) {
    final f = parId(id);
    if (f == null || !estArchivee(f)) return;
    final avant = f.remove('statutAvantArchivage');
    if (avant == null) {
      f.remove('statut');
    } else {
      f['statut'] = avant;
    }
    journal?.call('Restauration', module, entite ?? nom, _ref(f),
        {'statut': 'archive'}, {'statut': avant});
    notifyListeners();
  }
}

class Magasin {
  Magasin([
    Map<String, Iterable<Fiche>> jeux = const {},
    this.poste = 'POSTE',
    this.referentiels = const {},
  ])  : _jeux = {for (final e in jeux.entries) e.key: e.value},
        _origine = {for (final e in jeux.entries) e.key: e.value},
        _idsOrigine = {
          for (final e in jeux.entries) e.key: {for (final f in e.value) '${f['id']}'}
        } {
    // La liasse déposée et le classeur de baseline sont des DONNÉES de la base (import daté) : le registre du domaine les lit dans la collection de ce magasin (parité CBG).
    if (jeux.containsKey(colDocumentsFiscaux)) DocumentsFiscaux.brancher(() => collection(colDocumentsFiscaux).toutes);
    // LES FONCTIONS des agents : la semence du domaine, complétée par la collection `fonctions` (onglet « Fonctions » de l'Organisation).
    FonctionsClinique.brancher(() => collection('fonctions').toutes);
    // LES SERVICES de la clinique : l'organisation (`secteurs`) et les spécialités actives, jamais une liste écrite dans le code (parité CBG, `optionsServices`).
    ServicesClinique.brancher(() => collection('secteurs').actives, () => collection('specialites').actives);
  }

  /// Le jeu d'origine tel que livré (jamais modifié : les collections en tiennent des COPIES) et son index par identifiant, construit à la demande.
  final Map<String, Iterable<Fiche>> _origine;
  final Map<String, Map<String, Fiche>> _indexOrigine = {};

  /// La fiche du jeu d'origine d'identifiant [id], ou `null` (fiche créée depuis). Sert de point de départ commun aux compteurs (stock, règlements).
  Fiche? ficheOrigine(String nom, String id) =>
      (_indexOrigine[nom] ??= {for (final f in (_origine[nom] ?? const <Fiche>[])) '${f['id']}': f})[id];

  /// Les identifiants des fiches du jeu D'ORIGINE livré avec le poste, par collection (avant toute fusion avec le disque). Ces fiches existent à l'identique sur
  /// TOUS les postes : leur identité de synchronisation est leur identifiant même.
  final Map<String, Set<String>> _idsOrigine;
  Set<String> idsOrigine(String nom) => _idsOrigine[nom] ?? const <String>{};

  /// Référentiels STATIQUES de la maquette (`D.ANALYSES`, `D.TYPES_CHAMBRE`…) : ils ne sont pas des collections, on ne les écrit pas.
  final Map<String, Object?> referentiels;

  List<Fiche> referentiel(String nom) => [
        for (final f in (referentiels[nom] as List? ?? const []))
          (f as Map).cast<String, Object?>()
      ];
  final Map<String, Iterable<Fiche>> _jeux;
  final Map<String, CollectionMagasin> _c = {};

  /// Identifiant du poste, porté par chaque entrée du journal.
  final String poste;

  /// Agent connecté, posé par la coque : le journal ne connaît jamais d'action anonyme.
  String utilisateur = 'Système';

  /// L'agent NOMINATIF de la session (A1) : quand il est posé, chaque entrée du journal porte aussi son identifiant de compte et son matricule, pas
  /// seulement un nom. `null` : aucune session nominative (le journal garde alors [utilisateur] seul, comme avant).
  Agent? acteur;

  /// La clé d'identité de l'acteur courant (compte nominatif, sinon le nom du journal) : celle de l'agent d'une session de caisse (jamais saisie, RG-12).
  String get cleActeur => acteur?.utilisateurId.isNotEmpty == true ? acteur!.utilisateurId : utilisateur;

  /// La coque pose l'acteur de la session : le nom du journal en découle. Un seul geste, pour que le nom et l'identifiant ne divergent jamais.
  void poserActeur(Agent a) {
    acteur = a;
    utilisateur = a.nom;
  }

  // --- Persistance -------------------------------------------------------------------------------------------------------------------------------
  Persistance? _persistance;
  final Set<String> _sales = {};
  Timer? _minuterie;
  Duration _delaiEcriture = const Duration(milliseconds: 400);
  Future<void> _enCours = Future.value();

  /// Les problèmes de relecture du dernier démarrage (fichier illisible mis de côté), à dire à l'écran.
  List<String> get problemesPersistance => _persistance?.problemes ?? const [];

  /// BRANCHE LE DISQUE. Ce qui a été écrit lors d'un démarrage précédent REMPLACE le jeu d'origine, collection par collection ; une collection jamais
  /// écrite reste celle du jeu. Ensuite chaque écriture marque sa collection, et une minuterie (400 ms après le dernier geste) ne réécrit que celles
  /// qui ont changé : sérialiser tout le magasin à chaque geste serait quadratique. À appeler UNE fois, avant la première lecture d'une collection.
  Future<void> brancherPersistance(Persistance p,
      {Duration delai = const Duration(milliseconds: 400), Set<String> fusionnables = const {}}) async {
    if (_persistance != null) throw StateError('La persistance est déjà branchée.');
    if (_c.isNotEmpty) throw StateError('La persistance se branche avant la première lecture d\'une collection.');
    _delaiEcriture = delai;
    final ecrit = await p.lireTout();
    var meta = await p.lireMeta();
    // LA FORME DES CONSTANTES (lot B, parité SIGH-CBG) : un poste d'avant porte la tension en texte « 12/8 » et la diurèse d'accueil en litres. Une fois, au démarrage : la tension est
    // scindée en deux nombres (un texte illisible reste tel quel), la diurèse d'accueil passe en millilitres (seulement sans marque, 2 mL et 2 L se confondent), puis la marque est écrite.
    if (meta['formeConstantes'] != formeConstantes) {
      if (ecrit.isNotEmpty) {
        final r = constantes.hosMigrerConstantes(
            releves: ecrit['releves'] ?? const [],
            observations: ecrit['observations'] ?? const [],
            constantes: ecrit['constantes'] ?? const [],
            diureseAccueilEnLitres: meta['formeConstantes'] == null);
        for (final e in r.modifiees.entries) {
          ecrit[e.key] = [for (final f in e.value) Map<String, Object?>.from(f)];
          await p.ecrire(e.key, ecrit[e.key]!);
        }
        migrationConstantes = r;
      }
      meta = {...meta, 'formeConstantes': formeConstantes};
      await p.ecrireMeta(meta);
    }
    // UN JEU D'ORIGINE QUI CHANGE NE SE PERD PAS (Direction, 03/11/2026) : quand le jeu livré avec le poste a changé depuis le dernier lancement, les fiches
    // des collections de [fusionnables] (référentiels, paramétrage) qui MANQUENT au magasin enregistré y sont ajoutées. On n'écrase rien, on ne retire rien :
    // ce que l'agent a saisi ou modifié reste, ce que la nouvelle version apporte arrive. L'activité de démonstration, elle, n'est jamais rajoutée.
    final empreinte = _empreinteJeu(fusionnables);
    final fusionnees = <String, List<Fiche>>{};
    if (ecrit.isNotEmpty && meta['jeu'] != empreinte) {
      for (final n in fusionnables) {
        final present = ecrit[n];
        if (present == null) continue;
        final ids = {for (final f in present) f['id']};
        final manquantes = [
          for (final f in (_jeux[n] ?? const <Fiche>[]))
            if (!ids.contains(f['id'])) {...f}
        ];
        if (manquantes.isNotEmpty) fusionnees[n] = [...present, ...manquantes];
      }
    }
    for (final e in ecrit.entries) {
      _jeux[e.key] = fusionnees[e.key] ?? e.value;
    }
    collectionsLuesDuDisque = {...ecrit.keys};
    for (final e in fusionnees.entries) {
      await p.ecrire(e.key, e.value);
    }
    if (meta['jeu'] != empreinte) await p.ecrireMeta({...meta, 'jeu': empreinte});
    jeuxFusionnes = fusionnees.map((k, v) => MapEntry(k, v.length - (ecrit[k]?.length ?? 0)));
    _persistance = p;
  }

  /// La forme des constantes que ce poste écrit : 2 = tension en deux nombres (cmHg), diurèse en millilitres (lot B). À incrémenter si cette forme change encore.
  static const int formeConstantes = 2;

  /// Ce que la migration des constantes a fait à ce démarrage (nul : rien à faire), pour que le poste le DISE.
  constantes.RapportMigrationConstantes? migrationConstantes;

  /// Les collections que ce démarrage a relues DU DISQUE (celles que le poste avait déjà écrites) : c'est ce qui distingue un magasin d'AVANT une nouvelle collection du
  /// jeu livré (reprise des prix : un poste qui avait des actes enregistrés mais pas de référentiel de prix).
  Set<String> collectionsLuesDuDisque = const {};

  /// Le jeu d'origine tel que livré avec le poste, pour une collection (jamais modifié).
  List<Fiche> jeuDOrigine(String nom) => [for (final f in (_origine[nom] ?? const <Fiche>[])) {...f}];

  /// Les collections dont des fiches nouvelles du jeu d'origine ont été ajoutées au démarrage, et combien (vide si le jeu n'a pas changé).
  Map<String, int> jeuxFusionnes = const {};

  /// L'empreinte du jeu d'origine : les identifiants des fiches des collections fusionnables (FNV-1a). Elle change quand une version livre de nouvelles fiches.
  String _empreinteJeu(Set<String> noms) {
    var h = 0x811c9dc5;
    for (final n in (noms.toList()..sort())) {
      for (final c in '$n:'.codeUnits) {
        h = ((h ^ c) * 0x01000193) & 0xffffffff;
      }
      for (final f in (_jeux[n] ?? const <Fiche>[])) {
        for (final c in '${f['id']},'.codeUnits) {
          h = ((h ^ c) * 0x01000193) & 0xffffffff;
        }
      }
    }
    return h.toRadixString(16);
  }

  void _marquerSale(String nom) {
    _sales.add(nom);
    _minuterie ??= Timer(_delaiEcriture, () {
      _minuterie = null;
      ecrireMaintenant();
    });
  }

  /// Écrit tout de suite les collections modifiées (fermeture du poste, perte du focus, test). Rend quand c'est écrit.
  Future<void> ecrireMaintenant() {
    final p = _persistance;
    if (p == null) return Future.value();
    _minuterie?.cancel();
    _minuterie = null;
    final noms = _sales.toList();
    _sales.clear();
    _enCours = _enCours.then((_) async {
      var echec = false;
      for (final n in noms) {
        final col = _c[n];
        if (col == null) continue;
        try {
          await p.ecrire(n, col.toutesAvecSupprimees);
        } catch (e) {
          // Une écriture qui échoue est REPROGRAMMÉE, jamais perdue en silence ; la coque la dit par [erreurPersistance].
          echec = true;
          erreurPersistance.value = 'Écriture de « $n » impossible sur le disque : $e';
          _marquerSale(n);
        }
      }
      if (!echec) erreurPersistance.value = null;
    });
    return _enCours;
  }

  /// Le dernier échec d'écriture sur le disque (`null` : tout va bien). La coque le montre ; un poste qui ne sait plus écrire doit le dire.
  final ValueNotifier<String?> erreurPersistance = ValueNotifier<String?>(null);

  /// Horloge du journal (fixable par un test).
  DateTime Function() horloge = DateTime.now;

  /// LOT IMP-D : les collections de configuration qu'un FILEUL peut écrire chez lui dans le geste d'import en cours (et dans celui-là seulement). Une pile : les gestes ne se
  /// chevauchent pas, mais un geste qui en appelle un autre (restitution dans une annulation) ne doit pas lever l'autorisation de l'autre.
  final List<Set<String>> _importsAutorises = [];

  /// Vrai quand la collection [nom] est celle d'un import du fileul en cours : la garde « réglé sur la mère » (`ApplicateurConfiguration`) la laisse passer, et elle seule.
  bool importAutorise(String nom) => _importsAutorises.any((s) => s.contains(nom));

  /// Ouvre, le temps de [geste], l'autorisation d'écrire les collections [collections] chez un fileul (import direct, annulation, restitution). L'autorisation est LEVÉE à la sortie,
  /// même sur exception : une écriture de référentiel hors de ce chemin reste refusée.
  T pendantImportFileul<T>(Set<String> collections, T Function() geste) {
    _importsAutorises.add({...collections});
    try {
      return geste();
    } finally {
      _importsAutorises.removeLast();
    }
  }

  static const _modules = {
    'factures': 'M8',
    'avoirs': 'M8',
    'taches': 'SOCLE',
    'patients': 'M1',
    'ordonnances': 'M2',
    'demandesAnalyses': 'M5',
    'demandesImagerie': 'M2',
    'ecritures': 'M12',
    'naturesFacture': 'CFG',
    'actes': 'CFG',
    'produits': 'M6',
    'mouvements': 'M6',
    'remboursements': 'M8',
    'facturesMere': 'M9',
    'dispensations': 'M6',
    'emplacements': 'M6',
    'inventaires': 'M6',
    'lots': 'M6',
    'instantanesStock': 'M6',
    'transferts': 'M6',
    'valorisationsSage': 'M6',
    'besoins': 'M7',
    'commandes': 'M7',
    'facturesFournisseurs': 'M7',
    'fournisseurs': 'M7',
    'livraisons': 'M7',
    'pvReceptions': 'M7',
    'catalogueTarifs': 'M8',
    // Lot T6 : le référentiel de prix unique (famille R : la mère seule écrit) et les demandes d'un fileul (famille B : ajout seul, la mère applique).
    'tarifs': 'CFG',
    'versionsTarif': 'CFG',
    'propositionsTarif': 'CFG',
    // Lot IMP-C : les DEMANDES d'import d'un fileul à la mère (fiche descriptive : le fileul dépose, la mère complète du verdict).
    'demandesImport': 'IMP',
    // Lot CONT : les DÉCISIONS de validation d'un fileul (signées), que la mère applique mécaniquement.
    'demandesValidation': 'CFG',
    // Lot IDENT : les demandes d'identité d'un fileul habilité et les options d'impression de la clinique (famille R, voyagent avec l'identité).
    'demandesIdentite': 'CFG',
    // Lot MECEF-CAISSE : les demandes de réglage MECeF (mode, imprimante) d'un fileul habilité.
    'demandesMecef': 'M8',
    'optionsImpression': 'CFG',
    'visitesHospi': 'M3',
    'appels': 'M2',
    'reunions': 'M13',
    'courriers': 'M13',
    'fichiers': 'M13',
    // Lot OCR-prep : les lectures OCR des scans (synchronisées) et leur file (locale au poste).
    'lecturesOcr': 'M13',
    'fileOcr': 'M13',
    'evenementsEtablissement': 'M13',
    'planAnnuel': 'M13',
    'adoptionsPlan': 'M13',
    'referentielsPlan': 'M13',
    'reglagesPlan': 'M13',
    'modalitesVersement': 'M8',
    'versementsCaisse': 'M8',
    'pointagesMobileMoney': 'M8',
    // Lot SESS-CAISSE : la caisse par sessions (sessions, journal des mouvements, bons de retour, coupures du franc).
    'sessionsCaisse': 'M8',
    'mouvementsCaisse': 'M8',
    'bonsRetour': 'M8',
    'coupuresCaisse': 'M8',
    'ambulance': 'M13',
    'ambulances': 'M13',
    'materiel': 'M13',
    'contreReferences': 'M1',
    'documentsPatient': 'M1',
    'fichesReference': 'M1',
    'pieces': 'M1',
    'secteurs': 'CFG',
    'fonctions': 'CFG',
    'postes': 'CFG',
    'analyses': 'M5',
    'typesPiece': 'CFG',
    'modelesCertificat': 'CFG',
    'modelesMessage': 'CFG',
    'rappels': 'CFG',
    'certificats': 'CFG',
    'ressources': 'CFG',
    'fileAttente': 'M2',
    'soins': 'M2',
    'administrations': 'M3',
    'admissions': 'M3',
    'checklistsBloc': 'M3',
    'cpa': 'M3',
    'crOperatoires': 'M3',
    'crAnesthesie': 'M3',
    'observations': 'M3',
    'rapportsMedicaux': 'M3',
    'releves': 'M3',
    'scoresGlasgow': 'M3',
    'surveillancesTransfusion': 'M3',
    'accouchements': 'M4',
    'cpon': 'M4',
    'crMaternite': 'M4',
    'deces': 'M4',
    'dossiersObstetricaux': 'M4',
    'grossesses': 'M4',
    'naissances': 'M4',
    'partogrammes': 'M4',
    'planificationFamiliale': 'M4',
    'ptme': 'M4',
    'registreSONU': 'M4',
    'soinsCuratifsMaternite': 'M4',
    'suiviMaternite': 'M4',
    'chambres': 'M3',
    'lits': 'M3',
    'rendezvous': 'M2',
    'visites': 'M2',
    'antecedents': 'M1',
    'documents': 'GED',
    'examensLabo': 'M5',
    'unitesLabo': 'M5',
    'variablesLabo': 'M5',
    'plagesReactif': 'M5',
    // Lot A2 : une fiche par VERSION de seuil de variation brutale (aucun seuil semé, hors du jeu livré).
    'seuilsDelta': 'M5',
    'donneurs': 'M5',
    'poches': 'M5',
    'personnel': 'M10',
    'contrats': 'M10',
    'conges': 'M10',
    'missions': 'M10',
    'prestataires': 'M10',
    'fichesPoste': 'M10',
    'planning': 'M10',
    'presences': 'M10',
    'evaluations': 'M10',
    'assurancesPersonnel': 'M10',
    'grillePrimes': 'M10',
    'historiquePrimes': 'M10',
    'beneficiairesPrimes': 'M10',
    'regimesTravail': 'M10',
    'regimesIndividuels': 'M10',
    'modelesRapports': 'RAP',
    'sallesBloc': 'M3',
    'interventionsBloc': 'M3',
    'consentementsBloc': 'M3',
    'textesConsentementBloc': 'M3',
    'fichesAide': 'CFG',
    'planningsPersonnalises': 'M10',
    'baremeNS131': 'M10',
    'historiqueBareme': 'M10',
    'examensImagerie': 'M2',
    'variablesImagerie': 'M2',
    'clichesImagerie': 'M2',
    'resultatsImagerie': 'M2',
    'consultations': 'M2',
    'dossiersConsultation': 'M2',
    'prescriptions': 'M2',
    'constantes': 'M1',
    'pathologies': 'M2',
    // Les validations des artefacts que le code porte (check-listes du bloc, répartition des charges, barème de l'ITS, jeu d'import) : une fiche par cible.
    'validationsReferentiels': 'CFG',
    // Lot L0 : une fiche par VERSION de paramètre (immuable) et une ligne par usage d'une valeur par une pièce (ajout seul).
    'parametres': 'CFG',
    'usagesParametres': 'CFG',
    'soignants': 'M2',
    'notifications': 'M14',
    'souscripteurs': 'M9',
    'garanties': 'M9',
    'couverturesAssurance': 'M9',
    'enquetes': 'M13',
    'reponsesEnquetes': 'M13',
    'jetonsEnquete': 'M13',
    'echeancesFiscales': 'M12',
    // Spécialités et médecine du travail (portage de SIGH-CBG) : le répertoire des spécialités (une fiche = un service et une entrée du ruban) et les conventions de visites des entreprises clientes.
    'specialites': 'M2',
    'conventionsVisites': 'M2',
    // Éléments de référence enrichissables : allergies, antécédents, natures de visite de médecine du travail (fiches descriptives).
    'elementsReference': 'M1',
    'comptes': 'M12',
    'banques': 'M12',
    'budgets': 'M12',
    'immobilisations': 'M12',
    'rapprochements': 'M12',
    'depenses': 'M12',
    'centresCouts': 'M12',
    'assureurs': 'M9',
    'relances': 'M9',
    'utilisateurs': 'M14',
    'identifiants': 'M14',
    'rbac': 'M14',
    'tentativesConnexion': 'M14',
    'sessionsUtilisateur': 'M14',
    'politiqueSecurite': 'M14',
    'fichiersSauvegarde': 'M14',
    'tachesPlanifiees': 'M14',
    'executionsTaches': 'M14',
    'rolesBase': 'M14',
    'modulesManifeste': 'M14',
    'participations': 'M10',
    'evenements': 'M10',
    'badges': 'M10',
    'modelesBadge': 'M10',
    'pretsEtudes': 'M11',
    'avances': 'M11',
    'heuresSup': 'M11',
    'bulletins': 'M11',
    'exercices': 'M12',
    'documentsFiscaux': 'M12',
    // Lot numérotation (parité CBG, 29/11/2026) : le référentiel de numérotation des pièces (une fiche par version datée de série, famille R).
    'seriesNumerotation': 'CFG',
    'objectifsPilotage': 'M12',
    'modulesActifs': 'CFG',
    'reglages': 'CFG',
    'identiteLegale': 'CFG',
    'obligationsFiscales': 'CFG',
    'historiqueObligations': 'CFG',
    'situationsAib': 'CFG',
    'baremeAib': 'CFG',
    'parametresAib': 'CFG',
    'support': 'SUP',
  };

  /// Les noms de toutes les collections connues du magasin : celles que le manifeste des modules déclare et celles déjà ouvertes (la suppression définitive y cherche qui utilise une fiche).
  List<String> get nomsCollections => {..._modules.keys, ..._c.keys}.toList();

  /// Une collection absente est VIDE, jamais une erreur : l'écran dit « aucun enregistrement » (état vide), comme la maquette.
  CollectionMagasin collection(String nom) {
    final neuve = !_c.containsKey(nom);
    final col = _collection(nom);
    // La liasse déposée et le classeur de baseline importés (parité CBG) sont lus par le registre du domaine : la collection, créée à l'usage (premier import), le branche.
    if (neuve && nom == colDocumentsFiscaux) DocumentsFiscaux.brancher(() => col.toutes);
    // Les listes d'allergies, d'antécédents et de natures de visite se lisent aussi à cette collection (23/11/2026) : créée à l'usage, elle se branche.
    if (neuve && nom == colElementsReference) ElementsReference.brancher(() => col.toutes);
    // E724/E725 : le plan du jeu porte deux fiches au même numéro (244100, 631810). Comme la maquette (`assainirPlan`, une fois au premier accès), on garde la
    // fiche du document et on ARCHIVE le doublon (RG-14). Fait APRÈS la création de la collection : l'archivage journalise, donc ouvre `audit`.
    if (neuve && nom == 'comptes') {
      for (final d in cpaDoublonsDuPlan(col.actives)) {
        col.archiver(d.$1);
      }
    }
    return col;
  }

  CollectionMagasin _collection(String nom) => _c.putIfAbsent(nom, () {
        final c = CollectionMagasin(nom, _jeux[nom] ?? const [],
            // `identifiants` (hachés des mots de passe) : le journal inscrit le GESTE et la référence, JAMAIS les valeurs avant / après.
            journal: nom == 'audit'
                ? null
                : (nom == 'identifiants'
                    ? (a, m, e, r, avant, apres) => journaliser(a, m, e, r, null, null)
                    : journaliser),
            module: _modules[nom] ?? '—');
        if (_persistance != null) c.addListener(() => _marquerSale(nom));
        // `S.garder('ecritures', …)` de la maquette : la lecture seule d'un exercice clos est tenue AU MOTEUR, sur la collection — masquer un bouton ne
        // protège rien. La garde relit les exercices À CHAQUE écriture (une clôture validée ferme aussitôt).
        if (nom == 'ecritures') {
          c.garder((op, f) => cpcGardeEcritures(collection('exercices').toutes, f['date'],
              op: op, origineCloture: f['origineCloture'], origine: f['origine'], journal: f['journal'], role: acteur?.role ?? '', circuit: circuitClotureDe(this)));
        }
        // LE BUDGET D'UN EXERCICE CLOS EST EN LECTURE SEULE (lot IMP-B2 de la maquette, porté au lot 8b) : tenu AU MOTEUR, d'où que l'écriture vienne (écran « Budgets », importation) ;
        // masquer un bouton ne protège rien. La garde relit les exercices À CHAQUE écriture.
        if (nom == 'budgets') c.garder((op, f) => cpcGardeBudgets(collection('exercices').toutes, f['exercice']));
        // Un instantané du stock est FIGÉ : il ne se réécrit jamais (parité CBG, décision AC) ; l'archivage (RG-14) reste permis.
        if (nom == 'instantanesStock') c.garder((op, f) => op == 'modifier' ? 'INSTANTANE_FIGE : un instantané du stock est figé, il ne se modifie pas. Geste : attendre l’instantané du jour suivant.' : null);
        // Lot PTA : le plan annuel (contrôle d'une action, plan adopté figé) et l'adoption (jamais réécrite) sont tenus AU MOTEUR : masquer un bouton ne protège rien.
        // Lot A2 (parité SIGH-CBG) : une version de seuil de variation brutale VALIDÉE est immuable (la modifier ajoute une version), tenu AU MOTEUR : masquer un bouton ne protège rien.
        if (nom == 'seuilsDelta') c.garder((op, f) => seuils.gardeSeuil(op, f, collection('seuilsDelta').parId(f['id'])));
        if (nom == 'planAnnuel') c.garder((op, f) => gardePlanAnnuelPoste(this, op, f));
        // Parité CBG : une version de modèle de rapport ne se réécrit ni ne s'archive physiquement (une nouvelle version porte tout changement, RG-14).
        if (nom == colModelesRapports) c.garder((op, f) => gardeModeleRapport(op));
        // Parité CBG : une fiche d'aide VALIDÉE ne se réécrit pas (son contenu), tenu AU MOTEUR : masquer un bouton ne protège rien. L'archivage et la validation passent.
        if (nom == colFichesAide) c.garder((op, f) => gardeFicheAide(op, f, c.parId(f['id'])));
        // LA PROGRAMMATION DU BLOC (portage de SIGH-CBG) : une intervention terminée ou annulée ne se réécrit pas ; un consentement signé non plus (seule la révocation motivée se pose) ;
        // un texte de consentement VALIDÉ ne se réécrit pas (une nouvelle version porte la modification).
        if (nom == 'interventionsBloc') c.garder((op, f) => blocGardeIntervention(op, f, c.parId(f['id'])));
        if (nom == 'consentementsBloc') c.garder((op, f) => blocGardeConsentement(op, f, c.parId(f['id'])));
        if (nom == 'textesConsentementBloc') c.garder((op, f) => blocGardeTexteConsentement(op, f, c.parId(f['id'])));
        // Lot TIERS : la facture à un tiers payeur émise ne se réécrit jamais ; versions de tiers, avoirs, règlements et lettrages non plus (tenu AU MOTEUR, comme `S.garder`).
        if (nom == 'facturesTiers') c.garder((op, f) => gardeFactureTiersPoste(this, op, f));
        if (nom == 'tiersPayeurs') c.garder((op, f) => gardeFigeePoste(nom, this, op, f, const ['code', 'version', 'dateEffet', 'nom', 'ifu', 'type', 'adresse', 'contact', 'delaiPaiementJours', 'conditions']));
        if (nom == 'avoirsTiers') c.garder((op, f) => gardeFigeePoste(nom, this, op, f, const ['numero', 'factureTiersId', 'montant', 'motif', 'date']));
        if (nom == 'reglementsTiers') c.garder((op, f) => gardeFigeePoste(nom, this, op, f, const ['numero', 'tiersCode', 'montant', 'date', 'referencePaiement', 'mode']));
        if (nom == 'lettragesTiers') c.garder((op, f) => gardeFigeePoste(nom, this, op, f, const ['reglementId', 'factureTiersId', 'montant', 'date']));
        // Lot PAIE-V : un versement enregistré ne se réécrit jamais et une insertion directe est contrôlée comme le moteur (dû, référence, modalité archivée, part d'un assureur) ;
        // une version de modalité de versement est figée (tenu AU MOTEUR, comme `S.garder`).
        if (nom == 'versementsCaisse') c.garder((op, f) => gardeVersementPoste(this, op, f));
        if (nom == 'modalitesVersement') c.garder((op, f) => gardeModaliteVersementPoste(this, op, f));
        // Lot PAIE-V2 : un pointage mobile money signé ne se réécrit jamais et une insertion incohérente (référence, écart, version, signature) est refusée.
        if (nom == 'pointagesMobileMoney') c.garder((op, f) => gardePointageMobileMoneyPoste(this, op, f));
        // Lot SESS-CAISSE : une session close ne se réécrit jamais, le journal des mouvements est en ajout seul, un bon décidé est figé (tenu AU MOTEUR).
        if (nom == 'sessionsCaisse') c.garder((op, f) => SessionCaissePoste.gardeSession(op, f, c.parId(f['id'])));
        if (nom == 'mouvementsCaisse') c.garder((op, f) => SessionCaissePoste.gardeMouvement(op, f));
        if (nom == 'bonsRetour') c.garder((op, f) => SessionCaissePoste.gardeBon(op, f, c.parId(f['id'])));
        // Parité CBG : une pièce certifiante délivrée ne se réécrit pas (CERTIFICAT_FIGE) et une version du texte en vigueur d'un type est figée (MODELE_FIGE), tenu AU MOTEUR.
        if (nom == 'pieces') c.garder((op, f) => patGardePiece(op, f, c.parId(f['id'])));
        if (nom == colModelesCertificat) c.garder((op, f) => patGardeModele(op, f, c.parId(f['id'])));
        if (nom == 'adoptionsPlan') {
          c.garder((op, f) => op == 'inserer' ? null : 'ADOPTION_FIGEE : une adoption ne se réécrit pas ni ne s’annule ; le contenu du plan évolue par version datée.');
        }
        // L'archive d'une clôture est IMMUABLE et le registre des clôtures est une piste d'audit (arbitrage du 05/11/2026).
        if (nom == 'archivesExercice') c.garder((op, f) => cpcGardeArchives(collection('archivesExercice').toutes, op, f['reference']));
        if (nom == 'clotures') c.garder((op, f) => cpcGardeClotures(op));
        // Lots L4 et L5 (planning individuel, circuit de validation) : une version de régime individuel est FIGÉE (elle explique des vacations déjà posées) et un
        // pointage validé ne se modifie pas directement, il se régularise. Tenus AU MOTEUR (`S.garder` de la maquette) : masquer un bouton ne protège rien.
        if (nom == 'regimesIndividuels') c.garder((op, f) => gardeRegimeIndividuelRh(op));
        // Lot PLAN-INDIV : une version de planning personnalisé est figée comme une version de régime ; la mention « valeur d'attente » du personnel tombe avec le champ modifié.
        if (nom == 'planningsPersonnalises') c.garder((op, f) => gardePlanningPersonnaliseRh(op));
        if (nom == 'personnel') c.avantModifier = (avant, patch) => leverValeursAttenteRh(avant, patch) ?? patch;
        if (nom == 'presences') c.garder((op, f) => gardePresenceValideeRh(op, collection('presences').parId(f['id']), f));
        // Lot L0 : une version de paramètre ne se réécrit jamais (on en ajoute une, avec sa date d'effet) et un usage est un journal : seule l'insertion passe, tenue
        // AU MOTEUR (masquer un bouton ne protège rien). La réception d'une fiche de la mère (`appliquerDistante`) ne passe pas par les gardes.
        if (nom == 'parametres' || nom == 'usagesParametres') {
          c.garder((op, f) => op == 'inserer' ? null : 'Une version de paramètre ne se réécrit jamais : ajouter une version avec sa date d’effet (rien n’est supprimé).');
        }
        // Lot CLO-3 (RG-04) : un statut validé ne naît que du geste réservé « Valider une commande de stock gros », une validation posée ne se réécrit pas : tenu AU MOTEUR.
        // (Une création déjà validée avec son validateur passe ici : c'est la mère qui la refuse au rejeu, lot CLO-3 point 2.)
        if (nom == 'commandes') c.garder((op, f) => gardeCommandeRg04(op, f, c.parId(f['id'])));
        // Lot T6 (PRD-TARIFS) : une version de prix est IMMUABLE (une correction AJOUTE une version) et `actes`, `analyses`, `catalogueTarifs` ne s'éditent plus pour un prix :
        // elles reflètent le référentiel (la projection les réécrit par `appliquerDistante`, qui ne passe pas par les gardes). Tenu AU MOTEUR : masquer un bouton ne protège rien.
        if (nom == 'versionsTarif') c.garder((op, f) => tarGardeVersion(op, f, c.parId(f['id'])));
        // Lot TFIN (RG-02) : un médicament ne naît ni ne devient jamais avec une marge, tenu AU MOTEUR (import, outil, écran) ; la réception d'une fiche de la mère ne passe pas par les gardes.
        if (nom == 'produits') c.garder((op, f) => tarGardeProduitRg02(op, f, c.parId(f['id'])));
        if (tarChampsPrixLecture.containsKey(nom)) {
          c.garder((op, f) => tarGardeLecture(nom, op, f, c.parId(f['id']), referentielPresent: collection('versionsTarif').toutes.isNotEmpty));
        }
        return c;
      });

  /// Journal d'audit (RG-12), plafonné à 400 entrées comme la maquette ; les anciennes sont écartées du tampon, jamais réécrites.
  void journaliser(String action, String module, String entite,
      String reference, Object? avant, Object? apres,
      {bool succes = true}) {
    final a = collection('audit');
    final n = a.toutes.length + 1;
    a.inserer({
      'id': 'LOG${n.toString().padLeft(5, '0')}',
      'dateHeure': horloge().toIso8601String(),
      'utilisateur': utilisateur,
      if (acteur != null) ...{'utilisateurId': acteur!.utilisateurId, if (acteur!.matricule.isNotEmpty) 'matricule': acteur!.matricule},
      'action': action,
      'module': module,
      'entite': entite,
      'reference': reference,
      'poste': poste,
      'succes': succes,
      if (avant != null) 'avant': avant,
      if (apres != null) 'apres': apres,
    });
    a.plafonner(400);
  }

  static List<Fiche> _lire(String json) => [
        for (final f in jsonDecode(json) as List)
          (f as Map).cast<String, Object?>()
      ];

  static Future<Magasin> depuisAssets(List<String> noms,
          [String dossier = 'assets/donnees/jeu']) async =>
      Magasin({
        for (final n in noms)
          n: _lire(await rootBundle.loadString('$dossier/$n.json'))
      }, 'POSTE', {
        ...(jsonDecode(await rootBundle.loadString('$dossier/referentiels.json'))
                as Map)
            .cast<String, Object?>()
      });

  /// Pour les tests : mêmes fichiers, lus sur le disque.
  static Magasin depuisDossier(List<String> noms,
          [String dossier = 'test/fixtures/jeu_demo']) =>
      Magasin({
        for (final n in noms)
          n: _lire(File('$dossier/$n.json').readAsStringSync())
      }, 'POSTE', {
        ...(jsonDecode(File('$dossier/referentiels.json').readAsStringSync())
                as Map)
            .cast<String, Object?>()
      });

  /// Collections que les écrans portés lisent (le jeu est engendré par `prototype_html/build/gen-poste-jeu.js`).
  static const collectionsDuJeu = [
    'factures',
    'patients',
    'avoirs',
    'taches',
    'demandesAnalyses',
    'demandesImagerie',
    'ordonnances',
    'ecritures',
    'audit',
    'naturesFacture',
    'actes',
    'produits',
    'souscripteurs',
    'garanties',
    'couverturesAssurance',
    'mouvements',
    'facturesMere',
    'remboursements',
    'dispensations',
    'emplacements',
    'inventaires',
    'lots',
    'transferts',
    'valorisationsSage',
    'besoins',
    'commandes',
    'facturesFournisseurs',
    'fournisseurs',
    'livraisons',
    'pvReceptions',
    'catalogueTarifs',
    'tarifs',
    'versionsTarif',
    'examensLabo',
    'unitesLabo',
    'variablesLabo',
    'plagesReactif',
    'donneurs',
    'poches',
    'personnel',
    'contrats',
    'conges',
    'missions',
    'prestataires',
    'fichesPoste',
    'planning',
    'presences',
    'evaluations',
    'assurancesPersonnel',
    'grillePrimes',
    'historiquePrimes',
    'regimesTravail',
    'baremeNS131',
    'historiqueBareme',
    'examensImagerie',
    'variablesImagerie',
    'clichesImagerie',
    'resultatsImagerie',
    'consultations',
    'dossiersConsultation',
    'prescriptions',
    'constantes',
    'pathologies',
    'validationsReferentiels',
    'soignants',
    'notifications',
    'visitesHospi',
    'appels',
    'reunions',
    'courriers',
    'evenementsEtablissement',
    'planAnnuel',
    'adoptionsPlan',
    'referentielsPlan',
    'reglagesPlan',
    // Lot PAIE-V : les types, modalités et opérateurs de mobile money de la caisse (versions datées, semés au socle).
    'modalitesVersement',
    'ambulance',
    'ambulances',
    'materiel',
    'contreReferences',
    'documentsPatient',
    'fichesReference',
    'pieces',
    'secteurs',
    'fonctions',
    'postes',
    'analyses',
    'typesPiece',
    'modelesMessage',
    'rappels',
    'certificats',
    'ressources',
    'fileAttente',
    'soins',
    'administrations',
    'admissions',
    'checklistsBloc',
    'cpa',
    'crOperatoires',
    'crAnesthesie',
    'observations',
    'rapportsMedicaux',
    'releves',
    'scoresGlasgow',
    'surveillancesTransfusion',
    'accouchements',
    'cpon',
    'crMaternite',
    'deces',
    'dossiersObstetricaux',
    'grossesses',
    'naissances',
    'partogrammes',
    'planificationFamiliale',
    'ptme',
    'registreSONU',
    'soinsCuratifsMaternite',
    'suiviMaternite',
    'chambres',
    'lits',
    'rendezvous',
    'visites',
    'antecedents',
    'documents',
    'enquetes',
    'reponsesEnquetes',
    'jetonsEnquete',
    'echeancesFiscales',
    'documentsFiscaux',
    'specialites',
    'conventionsVisites',
    'comptes',
    'banques',
    'budgets',
    'immobilisations',
    'rapprochements',
    'depenses',
    'centresCouts',
    'assureurs',
    'relances',
    'utilisateurs',
    'rbac',
    'tentativesConnexion',
    'fichiersSauvegarde',
    'tachesPlanifiees',
    'executionsTaches',
    'rolesBase',
    'modulesManifeste',
    'participations',
    'evenements',
    'badges',
    'modelesBadge',
    'pretsEtudes',
    'avances',
    'heuresSup',
    'bulletins',
    'exercices',
    'objectifsPilotage',
    'modulesActifs',
    'identiteLegale',
    'obligationsFiscales',
    'historiqueObligations',
    'support'
  ];
}
