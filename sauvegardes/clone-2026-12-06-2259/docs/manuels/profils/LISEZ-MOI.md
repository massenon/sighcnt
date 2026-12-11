# Manuels d'utilisation par profil

Un manuel PDF par profil de poste : première connexion, journée type pas à pas (scénarios avec captures de l'écran **tel que ce rôle le voit**), refus fréquents, synchronisation hors ligne, ce qu'on ne fait jamais, aide-mémoire. Chaque manuel ne décrit que les écrans et les gestes que le rôle du profil détient par défaut ; les droits se règlent dans **Rôles et permissions**. Le manuel complet reste `docs/manuels/Manuel-utilisateur-SIGH-CNT.pdf`. Chaque PDF est aussi placé À PLAT dans `docs/manuels/` (même nom, même source : voir `docs/manuels/LISEZ-MOI.md`).

| Profil | Rôle(s) (matrice des droits) | Écrans principaux | Pages | Fichier |
|---|---|---|---|---|
| Comptable | Comptable | Comptabilité SYSCOHADA ; Facturation & Caisse ; Assurances & Créances ; Pharmacie & Stocks ; Paie & Primes | 49 | `Manuel-Comptable-SIGH-CNT.pdf` |
| Gestionnaire de stock | Gestionnaire de Stock | Pharmacie & Stocks ; Achats & Fournisseurs ; Facturation & Caisse | 30 | `Manuel-Gestionnaire-de-stock-SIGH-CNT.pdf` |
| Ressources humaines | Responsable RH ; Directrice administrative (DA) | Ressources humaines ; Paie & Primes | 54 | `Manuel-RH-SIGH-CNT.pdf` |
| Direction | Direction / Gérance | Configuration Clinique ; Ressources humaines ; Administration & Ambulance ; Hospitalisation ; Comptabilité SYSCOHADA | 44 | `Manuel-Direction-SIGH-CNT.pdf` |
| Accueil | Réception / Accueil | Hospitalisation ; Patients & Dossier médical ; RDV, Visites & Consultations ; Imagerie médicale ; Administration & Ambulance | 31 | `Manuel-Accueil-SIGH-CNT.pdf` |
| Caisse-Pharmacie | Caissier — Dispensaire (Pharmacie) | Facturation & Caisse ; Pharmacie & Stocks ; Assurances & Créances ; MECeF — Facture normalisée ; Patients & Dossier médical | 51 | `Manuel-Caisse-Pharmacie-SIGH-CNT.pdf` |
| Laborantin et biologiste | Biologiste médical | Laboratoire ; Achats & Fournisseurs ; Patients & Dossier médical ; Administration & Ambulance ; Configuration Clinique | 25 | `Manuel-Laboratoire-SIGH-CNT.pdf` |
| Médecin | Médecin | Hospitalisation ; Patients & Dossier médical ; Maternité, Naissances & Décès ; RDV, Visites & Consultations ; Imagerie médicale | 38 | `Manuel-Medecin-SIGH-CNT.pdf` |
| Sage-femme | Responsable Maternité (sage-femme) | Maternité, Naissances & Décès ; Patients & Dossier médical ; RDV, Visites & Consultations ; Consultations & prescriptions ; Laboratoire | 31 | `Manuel-Sage-femme-SIGH-CNT.pdf` |
| Infirmier | Infirmier / Sage-femme | Hospitalisation ; Maternité, Naissances & Décès ; Patients & Dossier médical ; RDV, Visites & Consultations ; Imagerie médicale | 31 | `Manuel-Infirmier-SIGH-CNT.pdf` |
| Administration | Agent Administratif | Administration & Ambulance ; Gestion documentaire ; Patients & Dossier médical ; Achats & Fournisseurs ; Hospitalisation | 34 | `Manuel-Administration-SIGH-CNT.pdf` |
| Responsable Radiologie | Responsable Radiologie | Imagerie médicale ; Laboratoire ; RDV, Visites & Consultations ; Patients & Dossier médical ; Configuration Clinique | 35 | `Manuel-Responsable-Radiologie-SIGH-CNT.pdf` |
| Responsable Assurance | Responsable Assurance | Assurances & Créances ; Facturation & Caisse ; Patients & Dossier médical ; Achats & Fournisseurs | 40 | `Manuel-Responsable-Assurance-SIGH-CNT.pdf` |
| Responsable Bloc Opératoire | Responsable Bloc Opératoire | Hospitalisation ; Patients & Dossier médical ; Achats & Fournisseurs ; Ressources humaines ; Administration & Ambulance | 38 | `Manuel-Responsable-Bloc-Operatoire-SIGH-CNT.pdf` |
| **Guide général simplifié** | Tous les métiers (découverte) | Connexion, navigation, journée type de chaque métier, gestes de base, glossaire | 36 (plafond 100) | `Guide-general-simplifie-SIGH-CNT.pdf` |

## Produire les PDF

```bash
node docs/manuels/generer-profils.mjs --plan                  # liste des captures à refaire avec le rôle du profil
cd apps/poste && SIGH_PROFILS=1 SIGH_CAPTURES=../../docs/manuels/src/profils/captures flutter test test/capture_manuel_test.dart
node docs/manuels/generer-profils.mjs [profil…]               # assemble, rend le PDF, compte les pages, contrôle
```

La table profil -> rôle(s) est `docs/manuels/profils.json` (seule source : le générateur ne code aucun rôle). Le texte propre à chaque profil est `docs/manuels/src/profils/<profil>/profil.html` ; les chapitres communs sont `docs/manuels/src/profils/commun/` ; les sections détaillées sont reprises par identifiant du manuel complet (`docs/manuels/src/utilisateur/manuel.html`) : une source, jamais deux.
