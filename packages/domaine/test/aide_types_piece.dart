// Les QUATORZE types de pièce du jeu de la maquette (`store.seed()`, extraits par `vecteurs-m1.js`) : une AIDE DE TEST. Le code du domaine n'en porte plus aucun (Direction, parité CBG,
// 29/11/2026 : « aucune liste de types en dur ») ; les types vivent dans la collection `typesPiece` (jeu livré `typesPiece.json`, import « types-piece », écran « Types de pièces certifiantes »).
import 'package:sigh_domaine/sigh_domaine.dart';

const typesPieceDeLaMaquette = <PatTypePiece>[
  PatTypePiece('TPC01', 'ATG', 'Attestation de grossesse', 'DG/DE', 'CERT-ATG', null, null),
  PatTypePiece('TPC02', 'CMNI', 'Certificat médical de non-infirmité', 'DG/DE', null, null, null),
  PatTypePiece('TPC03', 'CMA', 'Certificat médical d’accouchement', 'DG/DE', null, 'Le sigle CMA désigne aussi le certificat médical d’aptitude.', null),
  PatTypePiece('TPC04', 'CMA', 'Certificat médical d’aptitude', 'DG/DE', 'CERT-APT', 'Le sigle CMA désigne aussi le certificat médical d’accouchement.', null),
  PatTypePiece('TPC05', 'CMH', 'Certificat médical d’hospitalisation (garde-malade)', 'DG/DE', null, null, null),
  PatTypePiece('TPC06', 'CMD', 'Certificat médical de décès', 'DA', 'CERT-DEC', 'Le sigle CMD désigne aussi le certificat de genre de mort.', null),
  PatTypePiece('TPC07', 'CMD', 'Certificat médical de genre de mort', 'DA', null, 'Le sigle CMD désigne aussi le certificat médical de décès.', null),
  PatTypePiece('TPC08', 'CMP', 'Certificat médical prénuptial', 'CN', null, null, ['LAB-GSRH', 'LAB-HEPB', 'LAB-HEPC', 'LAB-TPHA', 'LAB-HIV', 'LAB-EPHB']),
  PatTypePiece('TPC09', 'CMCBV', 'Certificat médical de coups et blessures volontaires', 'CN', 'CERT-CBV', null, null),
  PatTypePiece('TPC10', 'CMDPS', 'Certificat médical de dispense aux activités physiques et sportives', 'DG/DE', 'CERT-DPS', null, null),
  PatTypePiece('TPC11', 'CMNCI', 'Certificat médical de non contre-indication aux activités physiques et sportives', 'DM/DA', null, null, null),
  PatTypePiece('TPC12', 'CMVC', 'Certificat médical de visite et de contre-visite', 'DG/DE', 'CERT-VC', null, null),
  PatTypePiece('TPC13', 'CMR-H', 'Certificat médical d’arrêt de travail et/ou d’hospitalisation', 'DG/DA', null, null, null),
  PatTypePiece('TPC14', 'SCAM', 'Sortie contre avis médical', 'CN', null, null, null),
];

/// Les mêmes types, sous la forme de fiches de la collection `typesPiece`.
List<Map<String, Object?>> fichesTypesPieceDeLaMaquette() => [
      for (final t in typesPieceDeLaMaquette)
        {
          'id': t.id,
          'sigle': t.sigle,
          'libelle': t.libelle,
          'direction': t.direction,
          if (t.tarifCode != null) 'tarifCode': t.tarifCode,
          if (t.collision != null) 'collision': t.collision,
          if (t.examens != null) 'examens': t.examens,
          'statut': 'actif',
        }
    ];
