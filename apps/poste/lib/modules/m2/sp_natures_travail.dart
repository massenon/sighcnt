import 'package:flutter/material.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../../donnees/magasin.dart';
import '../../donnees/tarifs_poste.dart';

/// UN ACTE ET UN TARIF POUR CHAQUE NATURE DE VISITE AJOUTÉE (Direction, 23/11/2026). Une nature saisie par « Autre… » entre au référentiel `elementsReference` (liste `naturesVisiteTravail`) ;
/// ce geste lui ouvre sa prestation (l'« acte ») au catalogue tarifaire, famille consultation, secteur « Médecine du travail », SANS AUCUNE VERSION DE PRIX : « sans prix en vigueur, à valider ».
/// Aucun prix n'est écrit ici, jamais zéro : la Direction le pose par « Tarifs et prix », et la visite génère alors sa pièce de caisse. La DAF est prévenue (une notification par acte).
///
/// Le référentiel des prix s'écrit sur la MÈRE seule (famille R) : sur un poste rattaché l'écriture est refusée, la nature reste sans acte et la mère l'ouvre à la reprise des demandes
/// (même appel, rejouable : une nature déjà dotée de son acte n'est pas touchée). Rend, pour chaque acte ouvert, de quoi le défaire (une visite annulée défait aussi son acte).
List<({String acte, String libelle, VoidCallback annuler})> assurerActesNaturesTravail(Magasin m, {DateTime Function()? horloge}) {
  final h = TarifsPoste.lire(m);
  // Référentiel absent (poste neuf, avant la reprise des prix) : rien n'est inventé.
  if (h.vide) return const [];
  final natures = m.collection(colElementsReference);
  final ouverts = <({String acte, String libelle, VoidCallback annuler})>[];
  for (final f in natures.actives.toList()) {
    if (f['liste'] != refListeNaturesVisiteTravail) continue;
    final deja = '${f['acteCode'] ?? ''}';
    if (deja.isNotEmpty && TarifsPoste.prestationActe(m, deja) != null) continue;
    final libelle = '${f['libelle']}';
    final acte = mdtCodeActeNature(_codesPris(m));
    final annulations = <VoidCallback>[];
    try {
      annulations.add(m.collection(tarCollectionTarifs).inserer(mdtPrestationNature(libelle: libelle, codeActe: acte)).annuler);
      m.journaliser('Nature de visite ajoutée : acte ouvert au catalogue tarifaire', 'CFG', 'prix', acte, null, {'libelle': libelle, 'état': 'sans prix en vigueur, à valider'});
      annulations.add(natures.mettreAJour(f['id'], {'acteCode': acte, 'codeTarif': mdtCodeGrilleNature(acte)}));
      final dejaPrevenue = m.collection('notifications').toutes.any((n) => n['type'] == 'prix_a_tarifer' && n['reference'] == acte && n['statut'] != 'archive');
      if (!dejaPrevenue) {
        annulations.add(m.collection('notifications').inserer({
          'type': 'prix_a_tarifer',
          'poste': 'tous',
          'ecran': 'cfg-tarifs',
          'destinataire': null,
          'libelle': 'Visite de médecine du travail sans prix à tarifer : $libelle',
          'detail': 'La nature « $libelle » vient d’être ajoutée (acte $acte). Ses visites ne génèrent pas de pièce de caisse tant que le prix n’est pas arrêté : « Tarifs et prix », secteur Médecine du travail (« à valider »).',
          'priorite': 'normale',
          'reference': acte,
          'lue': false,
          'creeLe': (horloge ?? DateTime.now)().toUtc().toIso8601String(),
          'statut': 'actif',
        }, prefixe: 'NOT').annuler);
      }
      ouverts.add((
        acte: acte,
        libelle: libelle,
        annuler: () {
          for (final u in annulations.reversed) {
            u();
          }
        }
      ));
    } on EcritureRefusee {
      // Référentiel des prix tenu par la mère : l'acte s'ouvre là-bas ; ce qui a pu s'écrire ici est défait.
      for (final u in annulations.reversed) {
        u();
      }
    }
  }
  return ouverts;
}

/// L'acte de la nature de libellé [libelle] (ajoutée), s'il est ouvert : le code de l'acte et celui de la grille.
({String acte, String codeTarif})? acteDeNatureAjoutee(Magasin m, String libelle) {
  for (final f in m.collection(colElementsReference).actives) {
    if (f['liste'] != refListeNaturesVisiteTravail || refCle(f['libelle']) != refCle(libelle)) continue;
    final acte = '${f['acteCode'] ?? ''}';
    if (acte.isEmpty || TarifsPoste.prestationActe(m, acte) == null) return null;
    return (acte: acte, codeTarif: '${f['codeTarif'] ?? mdtCodeGrilleNature(acte)}');
  }
  return null;
}

/// TOUS les codes déjà pris au référentiel des prix : codes et alias (archivés compris). Un code ne se réutilise jamais.
Set<String> _codesPris(Magasin m) {
  final h = TarifsPoste.lire(m);
  final pris = <String>{...h.parCode.keys};
  for (final p in h.tarifs) {
    for (final k in const ['code', 'codeActe', 'codeGrille', 'codeAnalyse']) {
      if (p[k] != null) pris.add('${p[k]}');
    }
    for (final a in (p['codesAlias'] as List? ?? const [])) {
      pris.add('$a');
    }
  }
  return pris;
}

/// LES PRESTATIONS DE LA MÉDECINE DU TRAVAIL AU CATALOGUE DES PRIX (portage de SIGH-CBG) : les trois visites réglementaires (actes MT01 à MT03, grille MT-EMB, MT-PER, MT-REP) et la fiche d'aptitude
/// (MT04, grille MT-FAP) sont ouvertes SANS AUCUNE VERSION de prix (« à valider », jamais zéro) quand le catalogue ne les connaît pas, et le type de pièce certifiante de la fiche d'aptitude est
/// créé s'il manque. Rien n'est écrasé : l'opération est rejouable ; la MÈRE seule écrit le référentiel des prix (un fileul voit l'écriture refusée, elle s'ouvre à la mère). Rend les codes ouverts.
List<String> assurerPrestationsMedecineTravail(Magasin m, {DateTime Function()? horloge}) {
  final h = TarifsPoste.lire(m);
  // Référentiel absent (poste neuf, avant la reprise des prix) : rien n'est inventé.
  if (h.vide) return const [];
  final ouverts = <String>[];
  final identites = [
    for (final n in mdtNatures) (acte: n.acte, grille: n.codeTarif, libelle: n.libelle, famille: 'CONSULTATION'),
    (acte: 'MT04', grille: mdtCodeTarifFicheAptitude, libelle: 'Fiche d’aptitude', famille: 'CERTIFICAT'),
  ];
  for (final i in identites) {
    if (h.parCode[i.acte] != null || h.parCode[i.grille] != null) continue;
    try {
      m.collection(tarCollectionTarifs).inserer({
        'id': i.acte,
        'code': i.acte,
        'codeActe': i.acte,
        'codeGrille': i.grille,
        'codesAlias': [i.grille],
        'libelle': i.libelle,
        'famille': i.famille,
        'secteur': mdtSecteurActesTravail,
        'statut': 'actif',
        'aValider': true,
        'source': 'Prestation de médecine du travail ouverte sans prix : prix à valider, à poser par « Tarifs et prix » (le logiciel n’en propose aucun).',
      });
      m.journaliser('Médecine du travail : prestation ouverte au catalogue tarifaire', 'CFG', 'prix', i.acte, null, {'libelle': i.libelle, 'état': 'sans prix en vigueur, à valider'});
      ouverts.add(i.acte);
    } on EcritureRefusee {
      // Référentiel des prix tenu par la mère : la prestation s'ouvre là-bas.
    }
  }
  final types = m.collection('typesPiece');
  if (types.toutes.every((t) => '${t['tarifCode'] ?? ''}' != mdtCodeTarifFicheAptitude)) {
    try {
      types.inserer({
        'id': 'TPC-FAP',
        'sigle': 'FAP',
        'libelle': 'Fiche d’aptitude (médecine du travail)',
        'direction': 'DM/DA',
        'tarifCode': mdtCodeTarifFicheAptitude,
        'statut': 'actif',
        'aValider': true,
        'source': 'Type créé pour la fiche d’aptitude : sigle et direction à valider.',
      });
      m.journaliser('Médecine du travail : type de pièce de la fiche d’aptitude créé', 'CFG', 'typesPiece', 'TPC-FAP', null, {'sigle': 'FAP'});
    } on EcritureRefusee {
      // Configuration tenue par la mère.
    }
  }
  return ouverts;
}
