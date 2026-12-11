// LES DONNÉES DE DÉMONSTRATION DE CNT (décision de l'utilisateur du 10/12/2026) : quelques fiches FICTIVES pour les écrans récents (maternité, soins, laboratoire, bloc,
// imagerie, banque de sang, pharmacie, achats, caisse).
//
// Règles :
//  - AUCUNE donnée réelle : noms inventés et marqués « DÉMO », aucun numéro composable (« 00 00 00 00 0n »), aucune adresse réelle de personne, aucun assureur (les patients
//    de démonstration ne sont pas assurés : aucun nom d'assureur ne s'attache à une personne fictive), aucun agent nommé (les soignants sont « de démonstration »).
//  - Aucun tarif inventé : un prix vient du référentiel de la base (actes, analyses, produits) ; sans prix au référentiel, la ligne n'a pas de prix.
//  - Les NUMÉROS sortent des séries du domaine (`numeroFormate`) : codes patients `CNT/001/26`, accouchements `A/001/26`, naissances `N/0001/26` et N° d'ordre
//    `N/1/2026`, factures `FN-2026-00001`, bons `BEB-2026-0001`, `BC-2026-0001`…
//  - Rien n'est écrit dans une collection qui porte déjà des fiches dans la base (la démonstration ne se mêle jamais à des données de la clinique) ; idempotent.
import 'package:sigh_domaine/sigh_domaine.dart';

import 'jeu.dart';

/// Le jour de référence de la démonstration (aucune horloge).
const String jourDemo = '2026-12-09';
const String sourceDemo = 'Donnée fictive de démonstration (générateur du jeu de CNT, 10/12/2026), à archiver par la clinique';
const String sageFemmeDemo = 'Sage-femme de démonstration (fictive)';
const String medecinDemo = 'Médecin de démonstration (fictif)';
const String infirmierDemo = 'Infirmier de démonstration (fictif)';
const String laborantinDemo = 'Laborantin de démonstration (fictif)';

/// Les patients fictifs : (nom, prénom, sexe, date de naissance, groupe sanguin, date de création).
const List<(String, String, String, String, String, String)> patientsDemo = [
  ('DÉMO-UN', 'Awa', 'F', '1996-03-14', 'O+', '2026-11-02'),
  ('DÉMO-DEUX', 'Mariam', 'F', '1992-07-21', 'A+', '2026-11-03'),
  ('DÉMO-TROIS', 'Salamatou', 'F', '2001-01-09', 'B+', '2026-11-05'),
  ('DÉMO-QUATRE', 'Issifou', 'M', '1984-10-30', 'O-', '2026-11-12'),
  ('DÉMO-CINQ', 'Rachidatou', 'F', '1978-05-02', 'AB+', '2026-11-18'),
  ('DÉMO-SIX', 'Ousmane', 'M', '2012-09-17', 'A-', '2026-11-25'),
];

void generer(JeuCnt jeu) {
  IdentiteClinique.appliquer(jeu.collection('identiteLegale').first);
  final cibles = [
    'patients', 'grossesses', 'suiviMaternite', 'accouchements', 'naissances', 'registreSONU', 'cpon', 'planificationFamiliale', 'soins', 'demandesAnalyses',
    'demandesImagerie', 'crOperatoires', 'checklistsBloc', 'donneurs', 'poches', 'besoins', 'fournisseurs', 'commandes', 'factures',
  ];
  final occupees = [for (final c in cibles) if (!jeu.estVide(c)) c];
  if (occupees.isNotEmpty) {
    jeu.notes.add('démonstration : rien d’ajouté, la base porte déjà des fiches dans ${occupees.join(', ')}');
    return;
  }
  final patients = _patients(jeu);
  _maternite(jeu, patients);
  _soins(jeu, patients[3]);
  _laboratoire(jeu, patients[4]);
  _imagerie(jeu, patients[2]);
  _bloc(jeu, patients[3]);
  _banqueSang(jeu);
  _pharmacieAchats(jeu);
  jeu.notes.add('démonstration : ${[for (final c in cibles) '${jeu.collection(c).length} $c'].join(', ')}');
}

String _nomComplet(Fiche p) => '${p['nom']} ${p['prenom']}';

Fiche _lienPatient(Fiche p) => {'patientId': p['id'], 'patient': _nomComplet(p), 'patientCode': p['code']};

List<Fiche> _patients(JeuCnt jeu) {
  final col = jeu.collection('patients');
  for (var i = 0; i < patientsDemo.length; i++) {
    final (nom, prenom, sexe, naissance, groupe, creation) = patientsDemo[i];
    col.add({
      'id': 'PAT${(i + 1).toString().padLeft(4, '0')}',
      'statut': 'actif',
      'code': numeroFormate(serieDossiersPatients, date: creation, rang: i + 1),
      'nom': nom,
      'prenom': prenom,
      'sexe': sexe,
      'dateNaissance': naissance,
      'telephone': '00 00 00 00 0${i + 1}',
      'adresse': 'Adresse fictive de démonstration',
      'dateCreation': creation,
      'groupeSanguin': groupe,
      'antecedents': '',
      'allergies': '',
      'assure': false,
      'fictif': true,
      'source': 'Patient fictif de démonstration',
    });
  }
  return col;
}

void _maternite(JeuCnt jeu, List<Fiche> p) {
  // Grossesses suivies (CPN) : la première et la deuxième ont accouché, la troisième est en cours.
  final grossesses = jeu.collection('grossesses');
  for (final (i, patiente, ddr, dpa, terme, visite) in [
    (1, p[0], '2026-02-10', '2026-11-17', 40, '2026-10-20'),
    (2, p[1], '2026-02-25', '2026-12-02', 39, '2026-11-04'),
    (3, p[2], '2026-05-20', '2027-02-24', 29, '2026-12-08'),
  ]) {
    grossesses.add({
      'statut': 'actif',
      'reference': numeroFormate('maternite.cpn', date: visite, rang: i),
      ..._lienPatient(patiente),
      'ddr': ddr,
      'dpa': dpa,
      'termeSA': terme,
      'groupeSanguin': patiente['groupeSanguin'],
      'sageFemme': sageFemmeDemo,
      'visites': [
        {'n': 1, 'date': visite, 'prestataire': sageFemmeDemo, 'terme': '$terme SA', 'ta': '11/7', 'pouls': 82, 'temperature': '36.8', 'poids': 64, 'plaintes': 'Aucune'},
      ],
      'fictif': true,
      'source': sourceDemo,
      'id': 'GRO${i.toString().padLeft(4, '0')}',
    });
  }
  jeu.collection('suiviMaternite').add({
    'statut': 'actif',
    ..._lienPatient(p[2]),
    'date': '2026-12-08',
    'dpa': '2027-02-24',
    'termeSA': 29,
    'poids': 66,
    'cpn': 3,
    'groupeSanguin': p[2]['groupeSanguin'],
    'risque': 'Normal',
    'sageFemme': sageFemmeDemo,
    'observations': 'Grossesse évolutive (donnée fictive de démonstration)',
    'grossesseId': 'GRO0003',
    'fictif': true,
    'id': 'SUI00001',
  });
  // Accouchements : une voie basse, une césarienne (qui prérempli une fiche SONU, comme l'écran).
  final accouchements = jeu.collection('accouchements');
  final naissances = jeu.collection('naissances');
  for (final (i, patiente, dateHeure, type, sexe, poids) in [
    (1, p[0], '2026-11-16T08:40:00.000Z', 'Eutocique', 'F', '3.10'),
    (2, p[1], '2026-12-02T15:20:00.000Z', 'Césarienne', 'M', '3.45'),
  ]) {
    final acc = {
      'statut': 'actif',
      'reference': numeroFormate('maternite.accouchements', date: dateHeure, rang: i),
      ..._lienPatient(patiente),
      'dateHeure': dateHeure,
      'type': type,
      'voie': type == 'Césarienne' ? 'Césarienne' : 'Voie basse',
      'actes': <Object?>[],
      'sageFemme': sageFemmeDemo,
      'duree': type == 'Césarienne' ? '—' : '9 h',
      'complications': 'Aucune',
      'issue': 'Favorable',
      'modeDelivrance': 'Assistée (GATPA)',
      'hemorragie': false,
      'quantiteSang': type == 'Césarienne' ? 450 : 300,
      'grossesseId': 'GRO${i.toString().padLeft(4, '0')}',
      'fictif': true,
      'source': sourceDemo,
      'id': 'ACC${i.toString().padLeft(4, '0')}',
    };
    accouchements.add(acc);
    final ordre = matNumeroNaissance(naissances, DateTime.parse(dateHeure));
    naissances.add({
      'statut': 'actif',
      'reference': numeroFormate('maternite.naissances', date: dateHeure, rang: i),
      'numeroOrdre': ordre.numero,
      'rangOrdre': ordre.rang,
      'anneeOrdre': ordre.annee,
      'accouchementId': acc['id'],
      'dateHeure': dateHeure,
      'mere': _nomComplet(patiente),
      'mereCode': patiente['code'],
      'mereId': patiente['id'],
      'sexe': sexe,
      'poids': poids,
      'taille': 50,
      'apgar1': 8,
      'apgar5': 9,
      'apgar10': 10,
      'reanimation': false,
      'vivant': true,
      'declare': false,
      'fictif': true,
      'source': sourceDemo,
      'id': 'NAI${i.toString().padLeft(4, '0')}',
    });
    final sonu = matSonuDepuisAccouchement(acc);
    if (sonu != null) {
      final reg = jeu.collection('registreSONU');
      reg.add({
        'statut': 'actif',
        ...sonu,
        'reference': numeroFormate('maternite.sonu', date: dateHeure, rang: reg.length + 1),
        'fictif': true,
        'id': 'SON${(reg.length + 1).toString().padLeft(5, '0')}',
      });
    }
  }
  jeu.collection('cpon').add({
    'statut': 'actif',
    'reference': numeroFormate('maternite.cpon', date: '2026-11-23', rang: 1),
    ..._lienPatient(p[0]),
    'accouchementRef': accouchements.first['reference'],
    'date': '2026-11-23',
    'type': 'cpon1',
    'hemorragieAntePartum': false,
    'hpp': false,
    'examen': 'Involution utérine normale (donnée fictive de démonstration)',
    'conseilPF': true,
    'etatNouveauNe': 'Bon état, allaitement établi',
    'sageFemme': sageFemmeDemo,
    'fictif': true,
    'id': 'CPO0001',
  });
  // Planification familiale : la méthode et le prochain rendez-vous se calculent comme à l'écran (durées de la graine).
  final codes = [for (final m in matMethodesPf) '${m['code']}'];
  final methode = codes.contains('depo_im') ? 'depo_im' : codes.first;
  jeu.collection('planificationFamiliale').add({
    'statut': 'actif',
    'reference': numeroFormate('maternite.planification', date: '2026-11-23', rang: 1),
    ..._lienPatient(p[0]),
    'date': '2026-11-23',
    'methode': methode,
    'methodeLabel': matMethodePf(methode)?['label'] ?? methode,
    'acceptante': 'nouvelle',
    'rdv': matDateRenouvellementPf('2026-11-23', methode, matPfDureesGraine),
    'rdvCalcule': true,
    'sageFemme': sageFemmeDemo,
    'fictif': true,
    'id': 'PF0001',
  });
}

void _soins(JeuCnt jeu, Fiche patient) {
  final soins = jeu.collection('soins');
  for (final (i, heure, acte) in [(1, '08:00', 'Injection intramusculaire'), (2, '14:00', 'Pansement')]) {
    soins.add({
      'statut': 'actif',
      'date': jourDemo,
      'heure': heure,
      ..._lienPatient(patient),
      'acte': acte,
      'produit': '',
      'quantite': 0,
      'soignant': infirmierDemo,
      'observations': 'Donnée fictive de démonstration',
      'etat': i == 1 ? 'realise' : 'prevu',
      'id': 'SOI${i.toString().padLeft(5, '0')}',
    });
  }
}

void _laboratoire(JeuCnt jeu, Fiche patient) {
  final analyses = [for (final a in jeu.collection('analyses')) if ('${a['statut']}'.toLowerCase() == 'actif') a];
  final demandes = jeu.collection('demandesAnalyses');
  for (var i = 0; i < 2 && i < analyses.length; i++) {
    final a = analyses[i];
    demandes.add({
      'statut': 'actif',
      'reference': numeroFormate('labo.demandes', date: jourDemo, rang: i + 1),
      ..._lienPatient(patient),
      'analyseCode': a['code'],
      'analyse': a['designation'],
      'categorie': a['categorie'],
      'echantillon': a['echantillon'],
      'delai': a['delai'],
      if (a['prix'] is num) 'prix': a['prix'],
      'dateHeure': '${jourDemo}T09:${(10 * (i + 1)).toString().padLeft(2, '0')}:00.000Z',
      'prescripteur': medecinDemo,
      'urgent': false,
      'etatAnalyse': i == 0 ? 'attente_prelevement' : 'en_attente',
      'origine': 'ordonnance',
      'bloqueParPaiement': false,
      'fictif': true,
      'id': 'DEM${(i + 1).toString().padLeft(5, '0')}',
    });
  }
}

void _imagerie(JeuCnt jeu, Fiche patient) {
  final examens = [for (final e in jeu.collection('examensImagerie')) if (e['statut'] == 'actif') e];
  if (examens.isEmpty) return;
  final e = examens.firstWhere((x) => '${x['label']}'.toLowerCase().contains('obst'), orElse: () => examens.first);
  jeu.collection('demandesImagerie').add({
    'statut': 'demandee',
    'reference': numeroFormate('imagerie.demandes', date: jourDemo, rang: 1),
    'dateHeure': '${jourDemo}T10:30:00.000Z',
    ..._lienPatient(patient),
    'examenCode': e['code'],
    'examen': e['label'],
    'modalite': e['modalite'],
    'prescripteur': sageFemmeDemo,
    'indication': 'Suivi de grossesse (donnée fictive de démonstration)',
    'urgent': false,
    'origine': 'consultation',
    'bloqueParPaiement': false,
    'fictif': true,
    'id': 'IME00001',
  });
}

void _bloc(JeuCnt jeu, Fiche patient) {
  final items = blocChecklistEntree;
  if (items.isNotEmpty) {
    jeu.collection('checklistsBloc').add({
      'statut': 'actif',
      'reference': numeroFormate('bloc.checklists', date: '2026-12-04', rang: 1),
      'moment': 'entree',
      'dateHeure': '2026-12-04T08:30:00.000Z',
      'patientId': patient['id'],
      'patient': _nomComplet(patient),
      'responsable': infirmierDemo,
      'items': [for (final l in items) {'label': l, 'coche': true}],
      'fictif': true,
      'id': 'CKL0001',
    });
  }
  jeu.collection('crOperatoires').add({
    'statut': 'actif',
    'dateOperation': '2026-12-04',
    'patientCode': patient['code'],
    'nip': patient['code'],
    'diagnosticPeroperatoire': 'Abcès collecté (donnée fictive de démonstration)',
    'intervention': 'Incision et drainage d’un abcès',
    'anesthesie': 'Anesthésie locale',
    'cro': 'Compte rendu fictif de démonstration : asepsie, incision, évacuation, lavage, mèche, pansement. Pas d’incident.',
    'fictif': true,
    'reference': numeroFormate('bloc.cro', date: '2026-12-04', rang: 1),
    'patientId': patient['id'],
    'patient': _nomComplet(patient),
    'operateur': 'Chirurgien de démonstration (fictif)',
    'id': 'CRO0001',
  });
}

void _banqueSang(JeuCnt jeu) {
  final donneurs = jeu.collection('donneurs');
  for (final (i, groupe) in [(1, 'O+'), (2, 'A+')]) {
    donneurs.add({
      'statut': 'actif',
      'reference': numeroFormate('labo.donneurs', date: jourDemo, rang: i),
      'nom': 'DÉMO Donneur ${i == 1 ? 'un' : 'deux'}',
      'telephone': '',
      'groupe': groupe,
      'type': 'Compensation',
      'nbDons': 1,
      'dernierDon': '2026-11-28',
      'eligible': true,
      'fictif': true,
      'source': 'Donneur fictif de démonstration',
      'id': 'DON${i.toString().padLeft(4, '0')}',
    });
  }
  final poches = jeu.collection('poches');
  for (final (i, groupe, donneur) in [(1, 'O+', 'DÉMO Donneur un'), (2, 'A+', 'DÉMO Donneur deux'), (3, 'O+', 'DÉMO Donneur un')]) {
    poches.add({
      'statut': 'actif',
      'reference': 'PSL-DEMO-${i.toString().padLeft(4, '0')}',
      'groupe': groupe,
      'volume': 450,
      'datePrelevement': '2026-11-28',
      'datePeremption': '2027-01-02',
      'donneur': donneur,
      'observations': 'Poche fictive de démonstration',
      'etat': 'actif',
      'reserve': false,
      'fictif': true,
      'id': 'POC${i.toString().padLeft(4, '0')}',
    });
  }
}

void _pharmacieAchats(JeuCnt jeu) {
  final produits = [for (final x in jeu.collection('produits')) if (x['statut'] == 'actif' && x['prixAchat'] is num && (x['prixAchat'] as num) > 0) x];
  if (produits.length < 2) return;
  final choisis = produits.take(2).toList();
  final lignesBesoin = [
    for (final x in choisis) {'produitId': x['id'], 'produit': x['designation'], 'unite': x['unite'], 'quantiteDemandee': 10, 'prixAchat': x['prixAchat']}
  ];
  jeu.collection('besoins').add({
    'date': '2026-12-07',
    'service': 'Pharmacie',
    'demandeur': 'Pharmacien de démonstration (fictif)',
    'motif': 'Dotation de service',
    'etape': 'soumis',
    'lignes': lignesBesoin,
    'montantEstime': lignesBesoin.fold<num>(0, (s, l) => s + (l['prixAchat'] as num) * 10),
    'reference': numeroFormate('achats.besoins', date: '2026-12-07', rang: 1),
    'fictif': true,
    'source': sourceDemo,
    'id': 'BEB0001',
    'statut': 'actif',
  });
  jeu.collection('fournisseurs').add({
    'code': 'FDEMO',
    'nom': 'Fournisseur fictif de démonstration',
    'type': 'Grossiste pharmaceutique',
    'ville': '',
    'tel': '',
    'delai': 7,
    'habilite': true,
    'fictif': true,
    'source': 'Fournisseur fictif de démonstration : sans téléphone, IFU, compte ni agrément',
    'id': 'F001',
    'statut': 'actif',
  });
  final lignes = [
    for (final x in choisis)
      {'produitId': x['id'], 'produit': x['designation'], 'unite': x['unite'], 'quantite': 20, 'prixUnitaire': x['prixAchat'], 'montant': (x['prixAchat'] as num) * 20}
  ];
  jeu.collection('commandes').add({
    'date': '2026-12-08',
    'fournisseur': 'FDEMO',
    'statutCommande': 'validee',
    'fournisseurNom': 'Fournisseur fictif de démonstration',
    'delaiLivraison': 7,
    'lignes': lignes,
    'montant': lignes.fold<num>(0, (s, l) => s + (l['montant'] as num)),
    'reference': numeroFormate('achats.commandes', date: '2026-12-08', rang: 1),
    'fictif': true,
    'source': sourceDemo,
    'id': 'CMD0001',
    'statut': 'actif',
  });
  // Caisse : la facture de l'accouchement de démonstration, émise et NON réglée, PRO-FORMA tant que la MECeF n'est pas active (règle du 10/12/2026). Prix : celui du référentiel.
  final acte = jeu.collection('actes').where((a) => a['statut'] == 'actif' && a['libelle'] == 'Accouchement' && a['prix'] is num).firstOrNull;
  final acc = jeu.collection('accouchements').firstOrNull;
  if (acte == null || acc == null) return;
  final prix = acte['prix'] as num;
  jeu.collection('factures').add({
    'statut': 'actif',
    'numero': numeroFormate('caisse.factures', date: '2026-11-16', rang: 1),
    'patientId': acc['patientId'],
    'patient': acc['patient'],
    'patientCode': acc['patientCode'],
    'date': '2026-11-16',
    'type': 'Maternité',
    'lignes': [
      {'id': 'L001', 'nature': 'acte', 'designation': 'Accouchement', 'quantite': 1, 'prixUnitaire': prix, 'prixNet': prix, 'categorie': 'maternite', 'secteur': 'Maternité', 'montant': prix, 'partAssureur': 0, 'partPatient': prix, 'statutPaiement': 'du', 'montantRegle': 0}
    ],
    'montantHT': prix,
    'montantTTC': prix,
    'montantRemises': 0,
    'tauxPriseEnCharge': 0,
    'partAssurance': 0,
    'partPatient': prix,
    'montantPaye': 0,
    'reliquat': prix,
    'statutPaiement': 'impayee',
    'statutMecef': 'en_attente',
    'proforma': true,
    'accouchementId': acc['id'],
    'fictif': true,
    'id': 'FAC00001',
  });
}
