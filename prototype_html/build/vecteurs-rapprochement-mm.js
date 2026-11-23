/* =============================================================================
 * VECTEURS DU LOT PAIE-V2 (Direction, 23/11/2026, point 12) : le rapprochement mobile money par la référence
 * -----------------------------------------------------------------------------
 * Le MOTEUR RÉEL de la maquette (SIGH.rapprochementMM) est piloté dans Chrome sur la base jetable, jamais recopié :
 *   contrôle  : RM.controler (versement, pointages existants, relevé saisi à la main) : refus nommés (code, motif, geste, écart) ;
 *   séquence  : RM.pointer sur de VRAIS versements de mobile money (posés par PR.encaisser) : droit réservé, rapproché, écart motivé, régularisation, version suivante, jamais repointé ;
 *   lecture   : RM.versements (filtres opérateur, période, référence, état) et RM.totaux (par opérateur).
 * Horloge d'extraction : 30/10/2026 midi.
 *   SIGH_PORT_PHP=<port libre> SIGH_BASE_TEST=<base à soi> node build/vecteurs-rapprochement-mm.js   →   packages/domaine/test/vecteurs/rapprochement_mm.json
 * Rejoués par packages/domaine/test/rapprochement_mm_test.dart.
 * ========================================================================== */
'use strict';
const { ouvrirMaquette, ecrire } = require('./extraire');

(async () => {
  console.log('▶ Vecteurs du lot PAIE-V2 (rapprochement mobile money)');
  const m = await ouvrirMaquette();
  try {
    const sortie = await m.page.evaluate(() => {
      const S = window.SIGH.store, C = window.SIGH.core, PR = window.SIGH.parcours, RM = window.SIGH.rapprochementMM, N = window.SIGH.nav;
      const propre = (x) => JSON.parse(JSON.stringify(x === undefined ? null : x));
      const SESSION = { role: 'admin', fonction: 'admin', nom: 'Admin Vecteur', nomComplet: 'Admin Vecteur', identifiant: 'admin.vecteur', secteur: 'DIR' };
      S.setSession(SESSION);
      const sous = (role, f) => { const avant = S.session(); S.setSession(Object.assign({}, SESSION, { role, nom: 'Acteur ' + role, nomComplet: 'Acteur ' + role })); try { return f(); } finally { S.setSession(avant); } };
      const out = { _doc: 'ENGENDRÉ par prototype_html/build/vecteurs-rapprochement-mm.js : le rapprochement mobile money piloté dans Chrome, ne pas éditer. Horloge : 30/10/2026 midi.' };
      out.aujourdhui = C.iso(C.aujourdhui()); out.geste = RM.GESTE; out.detenteurs = N.rolesAvecGeste(RM.GESTE).slice().sort();
      /* 1. le contrôle pur */
      const v = (o) => Object.assign({ id: 'V1', modalite: 'mobile_money', operateur: 'mtn', referenceTransaction: 'MTN-123', montant: 15000, factureNumero: 'F1', operateurLibelle: 'MTN Mobile Money' }, o || {});
      const rel = (o) => Object.assign({ releveMontant: 15000, releveReference: 'MTN-123', releveDate: '2026-10-30', motif: '' }, o || {});
      const rap = { etat: 'rapproche', version: 1 }, eca = { etat: 'ecart', version: 1 };
      const cas = [['relevé égal', v(), [], rel()], ['référence du relevé avec espaces et casse', v(), [], rel({ releveReference: ' mtn-123 ' })], ['versement inconnu', null, [], rel()],
        ['versement en espèces', v({ modalite: 'especes', operateur: null }), [], rel()], ['montant absent', v(), [], rel({ releveMontant: '' })], ['montant nul', v(), [], rel({ releveMontant: 0 })], ['montant décimal', v(), [], rel({ releveMontant: 100.5 })],
        ['date illisible', v(), [], rel({ releveDate: '30/10/2026' })], ['date future', v(), [], rel({ releveDate: '2026-11-15' })], ['référence du relevé absente', v(), [], rel({ releveReference: '  ' })],
        ['référence du relevé différente', v(), [], rel({ releveReference: 'MTN-999' })], ['écart sans motif', v(), [], rel({ releveMontant: 14000 })], ['écart avec motif (frais d’opérateur)', v(), [], rel({ releveMontant: 14500, motif: 'Frais de retrait' })],
        ['écart positif avec motif', v(), [], rel({ releveMontant: 15500, motif: 'Versement complété' })], ['déjà rapproché', v(), [rap], rel()], ['régularisation d’un écart', v(), [eca], rel({ motif: 'Régularisé' })]];
      out.controle = cas.map((c) => { const r = RM.controler(propre(c[1]), propre(c[2]), propre(c[3]), '2026-10-30'); return { nom: c[0], versement: propre(c[1]), existants: propre(c[2]), saisie: propre(c[3]), jour: '2026-10-30', sortie: r ? { code: r.code, motif: r.motif, geste: r.geste, ecart: r.ecart == null ? null : r.ecart } : null }; });
      /* 2. la séquence sur de vrais versements */
      const p = S.collection('patients').active()[0]; const poseesPieces = [];
      const mk = (id, montant, op, ref) => { const f = S.collection('factures').insert({ id, numero: id, date: '2026-10-30', patientId: p.id, patient: 'Patient Vecteur', patientCode: p.code, type: 'Facture', montantTTC: montant, montantHT: montant, partAssurance: 0, partPatient: montant, montantPaye: 0, reliquat: montant,
        statutPaiement: 'impayee', statutMecef: 'en_attente', lignes: [{ id: 'L001', categorie: 'acte', designation: 'A', quantite: 1, prixUnitaire: montant, montant: montant, partAssureur: 0, partPatient: montant, statutPaiement: 'du' }] }).record; poseesPieces.push(f.id);
        PR.encaisser(f.id, { versements: [{ type: 'solde', modalite: 'mobile_money', operateur: op, referenceTransaction: ref, montant: montant }] }); return S.collection('versementsCaisse').active().filter((x) => x.factureId === id)[0]; };
      const vA = mk('FR-A', 15000, 'mtn', 'MTN-A1'), vB = mk('FR-B', 6000, 'moov', 'MOOV-B1'), vC = mk('FR-C', 4000, 'mtn', 'MTN-C1');
      PR.encaisser((() => { const f = S.collection('factures').insert({ id: 'FR-E', numero: 'FR-E', date: '2026-10-30', patientId: p.id, patient: 'Patient Vecteur', type: 'Facture', montantTTC: 3000, partPatient: 3000, montantPaye: 0, reliquat: 3000, statutPaiement: 'impayee', statutMecef: 'en_attente',
        lignes: [{ id: 'L001', categorie: 'acte', designation: 'A', quantite: 1, prixUnitaire: 3000, montant: 3000, partAssureur: 0, partPatient: 3000, statutPaiement: 'du' }] }).record; poseesPieces.push(f.id); return f.id; })(), { versements: [{ type: 'solde', modalite: 'especes', montant: 3000 }] });
      const vE = S.collection('versementsCaisse').active().filter((x) => x.factureId === 'FR-E')[0];
      out.versements = propre([vA, vB, vC, vE].map((x) => ({ id: x.id, statut: x.statut, date: x.date, horodatage: x.horodatage, factureNumero: x.factureNumero, factureId: x.factureId, modalite: x.modalite, operateur: x.operateur || null, operateurLibelle: x.operateurLibelle || null, referenceTransaction: x.referenceTransaction || null, montant: x.montant })));
      const net = (r) => r.ok ? { ok: true, etat: r.etat, ecart: r.ecart, version: r.version } : { ok: false, code: r.code };
      const etape = (nom, role, id, saisie) => { const r = sous(role, () => RM.pointer(Object.assign({ versementId: id }, saisie))); return { nom, role, droit: !!N.droitGeste(role, RM.GESTE), versementId: id, saisie: propre(saisie), sortie: net(r), etatApres: RM.etat(id).code, versionApres: RM.etat(id).version }; };
      out.sequence = [
        etape('sans le geste (caissier)', 'caissier', vA.id, { releveMontant: 15000, releveReference: 'MTN-A1', releveDate: '2026-10-30' }),
        etape('relevé égal : rapproché', 'comptable', vA.id, { releveMontant: 15000, releveReference: 'MTN-A1', releveDate: '2026-10-30' }),
        etape('déjà rapproché : refusé', 'comptable', vA.id, { releveMontant: 15000, releveReference: 'MTN-A1', releveDate: '2026-10-30' }),
        etape('Moov : écart sans motif', 'da', vB.id, { releveMontant: 5500, releveReference: 'MOOV-B1', releveDate: '2026-10-30' }),
        etape('Moov : écart motivé', 'da', vB.id, { releveMontant: 5500, releveReference: 'MOOV-B1', releveDate: '2026-10-30', motif: 'Frais de l’opérateur' }),
        etape('Moov : régularisation', 'admin', vB.id, { releveMontant: 6000, releveReference: 'moov-b1', releveDate: '2026-10-30', motif: 'Frais remboursés' }),
        etape('référence différente', 'comptable', vC.id, { releveMontant: 4000, releveReference: 'MTN-X', releveDate: '2026-10-30' }),
        etape('versement en espèces', 'comptable', vE.id, { releveMontant: 3000, releveReference: 'X', releveDate: '2026-10-30' }),
      ];
      out.versions = propre(S.collection('pointagesMobileMoney').all().filter((x) => x.statut !== 'archive').map((x) => { const c = Object.assign({}, x); Object.keys(c).filter((k) => k.charAt(0) === '_').forEach((k) => { delete c[k]; }); delete c.id; return c; }).reverse());
      out.pointages = propre(S.collection('pointagesMobileMoney').all().filter((x) => x.statut !== 'archive').map((x) => { const c = Object.assign({}, x); Object.keys(c).filter((k) => k.charAt(0) === '_').forEach((k) => { delete c[k]; }); return c; }));
      /* 3. la lecture filtrée */
      const lec = (f) => ({ filtre: f, lignes: RM.versements(f).map((x) => [x.versement.referenceTransaction, x.etat.code]) });
      out.lectures = [lec({}), lec({ operateur: 'mtn' }), lec({ operateur: 'moov' }), lec({ etat: 'a_rapprocher' }), lec({ etat: 'rapproche' }), lec({ etat: 'ecart' }), lec({ reference: 'b1' }), lec({ reference: ' mtn ' }), lec({ du: '2026-10-31' }), lec({ au: '2026-10-29' }), lec({ du: '2026-10-30', au: '2026-10-30', operateur: 'mtn', etat: 'a_rapprocher' })];
      out.totaux = propre(RM.totaux(RM.versements({})));
      /* restitution : tout ce que les cas ont posé est archivé (RG-14) */
      ['pointagesMobileMoney', 'versementsCaisse', 'ecritures', 'factures'].forEach((c) => S.collection(c).all().forEach((x) => { if (x.statut !== 'archive' && (c !== 'factures' || poseesPieces.indexOf(x.id) >= 0)) S.collection(c).archive(x.id, 'Vecteur : restauration'); }));
      return out;
    });
    console.log('  ' + sortie.controle.length + ' contrôles · ' + sortie.sequence.length + ' étapes · ' + sortie.lectures.length + ' lectures');
    ecrire('packages/domaine/test/vecteurs/rapprochement_mm.json', sortie);
  } finally { await m.fermer(); }
})().catch((e) => { console.error(e); process.exit(1); });
