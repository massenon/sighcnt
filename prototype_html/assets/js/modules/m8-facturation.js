/* =============================================================================
 * M8 — Facturation, Caisse & Facture normalisée
 * -----------------------------------------------------------------------------
 * CDCT §10.7 — facturation des consultations, actes, analyses et médicaments,
 * séparation actes / médicaments, modes de paiement multiples (espèces, TPE,
 * MTN Mobile Money, Moov Money), reliquats, remboursements et annulations,
 * interfaçage avec le stock pour la sortie automatique des produits facturés.
 *
 * RG-02 — médicaments facturés au prix d'achat, sans marge.
 * RG-09 — prise en charge assurance uniquement si la carte est valide.
 * ========================================================================== */
(function (global) {
  'use strict';
  var C = global.SIGH.core, U = global.SIGH.ui, S = global.SIGH.store, D = global.SIGH.data,
      P = global.SIGH.print, G = global.SIGH.charts, K = global.SIGH.kit, PR = global.SIGH.parcours;
  var el = C.el;
  var AUJ = C.aujourdhui();   /* l’horloge réelle — vague 68 */

  /* ==========================================================================
   * LA PART NON ASSURÉE N'EST PAS LA PART PATIENT
   * --------------------------------------------------------------------------
   * La part patient comprend deux choses de nature différente : le ticket
   * modérateur sur des lignes COUVERTES, et l'intégralité des lignes que
   * personne ne couvre. Les confondre empêche d'expliquer au guichet pourquoi
   * telle ligne reste à 100 % à la charge d'un assuré — or c'est exactement la
   * question qu'on y pose tous les jours.
   * ======================================================================== */
  function partNonAssuree(f, lignes) {
    return (lignes || []).reduce(function (n, l) {
      var couverte = (l.partAssureur || 0) > 0;
      if (couverte) return n;
      var montant = l.montant != null ? l.montant
        : l.quantite * (l.prixNet != null ? l.prixNet : l.prixUnitaire);
      return n + (montant || 0);
    }, 0);
  }

  function factures() { return S.collection('factures').active(); }

  var rangSerieFactures = function (prefixe) { return PR.rangSerieFactures(prefixe); };   /* le moteur de série vit au socle (parcours.js) */
  function patients() { return S.collection('patients').active(); }
  function produits() { return S.collection('produits').active(); }

  function modeLabel(id) {
    var m = D.MODES_PAIEMENT.filter(function (x) { return x.id === id; })[0];
    return m ? m.label : id;
  }
  /* UNE SEULE VÉRITÉ : la validité se lit au moteur, qui connaît
     l’historique des couvertures. Une copie locale divergerait le jour où
     un assuré changerait de compagnie en cours d’année. */
  function carteValide(p) {
    return PR.carteValide(p, AUJ);
  }
  function duJour(rows) {
    var j = C.iso(AUJ);
    return rows.filter(function (r) { return C.iso(r.date) === j; });
  }
  function duMois(rows) {
    return rows.filter(function (r) {
      var d = C.toDate(r.date);
      return d.getFullYear() === AUJ.getFullYear() && d.getMonth() === AUJ.getMonth();
    });
  }

  /* --- Colonnes réutilisables ---------------------------------------------- */
  var colNumero = {
    key: 'numero', label: 'N° facture', nowrap: true,
    render: function (f) {
      return el('div', null, [
        el('p.font-mono.text-xs.font-semibold.text-navy-800', { text: f.numero }),
        f.numeroMecef ? el('p.font-mono.text-\\[10px\\].text-slate-400', { text: f.numeroMecef }) : null,
      ]);
    },
  };
  var colPatientF = {
    key: 'patient', label: 'Patient',
    render: function (f) {
      return el('div.min-w-0', null, [
        el('p.truncate.text-sm.font-medium.text-slate-800', { text: f.patient }),
        el('p.font-mono.text-xs.text-slate-400', { text: f.patientCode }),
      ]);
    },
  };
  var colDateF = {
    key: 'date', label: 'Date', nowrap: true,
    text: function (f) { return C.dateFR(f.date); },
    render: function (f) { return C.dateFR(f.date); },
  };
  /* LOT TARIF-FIX-2 : une pièce en attente de prix a un total NON CALCULABLE (nul), jamais 0. */
  var colMontant = {
    key: 'montantTTC', label: 'Montant', align: 'right',
    text: function (f) { return f.enAttentePrix ? 'Non calculable' : C.money(f.montantTTC, false); },
    render: function (f) { return f.enAttentePrix ? el('span.text-xs.font-medium.text-warning-700', { text: 'Non calculable : prix à définir' }) : el('span.font-semibold', { text: C.money(f.montantTTC, false) }); },
  };
  var colReliquat = {
    key: 'reliquat', label: 'Reste dû', align: 'right',
    text: function (f) { return f.enAttentePrix ? 'Non calculable' : C.money(f.reliquat, false); },
    render: function (f) {
      if (f.enAttentePrix) return el('span.text-xs.font-medium.text-warning-700', { text: 'Non calculable' });
      return f.reliquat > 0
        ? el('span.font-semibold.text-danger-600', { text: C.money(f.reliquat, false) })
        : el('span.text-xs.text-slate-400', { text: '—' });
    },
  };
  var colStatutPaiement = {
    key: 'statutPaiement', label: 'Règlement',
    render: function (f) { return U.statut(f.statutPaiement); },
  };

  /* --- Détail d'une facture ------------------------------------------------ */
  function detailFacture(f) {
    var p = patients().filter(function (x) { return x.id === f.patientId; })[0];
    var wrap = el('div.space-y-4');

    wrap.appendChild(U.kpiGrid([
      { label: 'Montant total', value: C.money(f.montantTTC), icon: 'receipt', tone: 'navy' },
      { label: 'Reste à payer', value: C.money(f.reliquat), icon: 'wallet', tone: f.reliquat > 0 ? 'danger' : 'success' },
    ], 'grid-cols-2'));

    wrap.appendChild(U.descList([
      ['N° facture', el('span.font-mono', { text: f.numero })],
      ['N° MECeF', f.numeroMecef ? el('span.font-mono', { text: f.numeroMecef }) : U.badge('Non transmise', 'warning')],
      ['Date', C.dateFR(f.date)],
      ['Patient', f.patient], ['Dossier', el('span.font-mono', { text: f.patientCode })],
      ['Nature', f.type],
      ['Montant HT', C.money(f.montantHT)],
      ['Montant TTC', C.money(f.montantTTC)],
      ['Part assurance', f.assureur ? C.money(f.partAssurance) + ' (' + f.tauxPriseEnCharge + ' %)' : 'Sans objet'],
      ['Part patient', C.money(f.partPatient)],
      ['Montant réglé', C.money(f.montantPaye)],
      ['Mode de règlement', modeLabel(f.modePaiement)],
      ['Statut', U.statut(f.statutPaiement)],
    ]));

    if (f.assureur) {
      wrap.appendChild(carteValide(p)
        ? K.note('<strong>RG-09</strong> — carte ' + f.assureur + ' valide jusqu’au ' + C.dateFR(p.carteExpiration)
          + ' : prise en charge de ' + f.tauxPriseEnCharge + ' % appliquée.', { tone: 'success', icon: 'shield-check' })
        : K.note('<strong>RG-09</strong> — carte d’assurance expirée : la facturation aurait dû être intégrale au patient. À régulariser.', { tone: 'danger', icon: 'shield-alert' }));
    }

    if (f.lignes && f.lignes.length) {
      wrap.appendChild(U.card('Détail des prestations', K.miniTable([
        { label: 'Désignation', key: 'designation' },
        { label: 'Quantité', align: 'right', key: 'quantite' },
        { label: 'P.U.', align: 'right', render: function (l) { return C.money(l.prixUnitaire, false); } },
        { label: 'Montant', align: 'right', render: function (l) { return C.money(l.quantite * l.prixUnitaire, false); } },
      ], f.lignes)));
    }
    return wrap;
  }

  /* --- Plus de bloc « Facture normalisée » (Direction, 16/11/2026, lot FISC-2) ----------------------------------------------------
     La facture d'un PATIENT ne porte ni IFU de l'acheteur, ni nom de l'acheteur, ni taux d'AIB : le patient paie le montant total, seul affiché
     sur sa facture de caisse. La vente reste NORMALISÉE (sans acheteur : particulier, AIB nul). Le moteur refuse aussi un taux demandé
     (`AIB_FACTURE_PATIENT`). L'AIB concerne les règlements de la clinique à des tiers : il s'impute à « Barème de l'AIB », onglet « Imputations ». */
  /** Ce que la normalisation a rendu, dit au guichet : une pièce refusée ou à vérifier se DIT, avec son code, son motif et son geste. */
  /** LOT TARIF-FIX-2 : à la place d'une commande « Encaisser » ABSENTE, le motif du refus (code, motif, geste) que le moteur opposerait. */
  function motifSansPrix(refus) {
    var m = refus || { code: 'ENCAISSEMENT_PRIX_MANQUANT', motif: 'Ligne sans prix.', geste: '' };
    return el('span.inline-flex.max-w-xs.items-start.gap-1.text-xs.text-warning-800', { 'data-empechement': m.code, title: m.motif + ' ' + (m.geste || '') }, [
      C.icon('triangle-alert', 'h-3.5 w-3.5 shrink-0'),
      el('span', { text: 'En attente de prix : ' + (m.lignes || []).map(function (x) { return '« ' + x.code + ' » ' + (x.nature === 'prix_achat' ? 'prix à valoriser' : 'prix à définir'); }).join(', ') }),
    ]);
  }
  function annonceNormalisation(n) {
    if (!n || n.ignore) return;
    if (n.ok) { U.toast('Vente normalisée : ' + n.numero + '.', { type: 'success', detail: 'Numéro de démonstration, non fiscal (simulation de la maquette).' }); return; }
    U.toast('Normalisation non aboutie (' + n.code + ') : la vente est encaissée mais pas normalisée.', { type: 'warning', detail: n.motif + ' ' + n.geste, duration: 12000 });
  }

  /* --- Facture normalisée imprimable --------------------------------------- */
  /* --------------------------------------------------------------------------
   * Catégorie de garantie d'une ligne — c'est elle qui décide du taux appliqué.
   * Le barème distingue les frais pharmaceutiques (80 %) des vitamines (60 %),
   * et la consultation généraliste de la spécialiste : la nature saisie à la
   * caisse ne suffit pas, il faut regarder ce qui est vendu.
   * ----------------------------------------------------------------------- */
  function categorieDe(nature, designation, article) {
    if (nature === 'analyse') return 'analyse';
    if (nature === 'hospitalisation') return 'hospitalisation';
    if (nature === 'medicament') {
      return /vitamin|fortifiant/i.test(designation || '') ? 'vitamine' : 'medicament';
    }
    if (nature === 'acte' && article && article.secteur) {
      var s = article.secteur;
      if (/Imagerie/i.test(s)) return 'imagerie';
      if (/Maternité/i.test(s)) return 'maternite';
      if (/Chirurgie/i.test(s)) return /[Cc]onsultation/.test(designation) ? 'consultation' : 'chirurgie';
      if (/Hospitalisation/i.test(s)) return 'hospitalisation';
      if (/Médecine générale/i.test(s)) return /[Cc]ertificat/.test(designation) ? 'certificat' : 'consultation';
      if (/Soins/i.test(s)) return 'soin';
    }
    if (/consultation/i.test(designation || '')) return 'consultation';
    if (/ambulance/i.test(designation || '')) return 'ambulance';
    return 'autre';
  }

  function etatFacture(f, options) {
    var o = options || {};
    var p = patients().filter(function (x) { return x.id === f.patientId; })[0];
    var lignes = f.lignes && f.lignes.length ? f.lignes : [{
      designation: 'Prestation — ' + f.type, quantite: 1, prixUnitaire: f.montantTTC,
    }];

        var avecRemise = lignes.some(function (l) { return l.remiseUnitaire; });
    var avecAssurance = lignes.some(function (l) { return l.partAssureur; }) || !!f.assureur;

    var colonnes = [
      { label: 'Référence', value: function (l) { return l.produitId || l.nature || '—'; } },
      { label: 'Désignation', key: 'designation' },
      { label: 'Qté', key: 'quantite', align: 'right', somme: true,
        formatTotal: function (v) { return String(v); } },
      { label: 'P.U', align: 'right', value: function (l) { return C.money(l.prixUnitaire, false); } },
    ];
    if (avecRemise) {
      colonnes.push({ label: 'Remise', align: 'right', value: function (l) { return l.remiseUnitaire ? C.money(l.remiseUnitaire, false) : '—'; } });
      colonnes.push({ label: 'P.U net', align: 'right', value: function (l) { return C.money(l.prixNet != null ? l.prixNet : l.prixUnitaire, false); } });
    }
    if (avecAssurance) {
      colonnes.push({
        label: 'Part ass.', align: 'right', somme: function (l) { return l.partAssureur || 0; },
        value: function (l) { return C.money(l.partAssureur || 0, false); },
      });
      colonnes.push({
        label: 'Part pat.', align: 'right',
        somme: function (l) {
          return l.partPatient != null ? l.partPatient
            : (l.quantite * (l.prixNet != null ? l.prixNet : l.prixUnitaire));
        },
        value: function (l) { return C.money(l.partPatient != null ? l.partPatient : (l.quantite * (l.prixNet != null ? l.prixNet : l.prixUnitaire)), false); },
      });
    }
    colonnes.push({
      label: 'Montant', align: 'right',
      /* Le total est refait depuis les lignes imprimées : il ne peut plus
         diverger de ce que la facture montre. */
      somme: function (l) { return l.montant != null ? l.montant : l.quantite * l.prixUnitaire; },
      value: function (l) { return C.money(l.montant != null ? l.montant : l.quantite * l.prixUnitaire, false); },
    });

    var contenu = el('div.space-y-3');
    if (f.libelleVolet) {
      contenu.appendChild(el('p.mb-2.border-l-4.border-navy-700.bg-slate-50.px-3.py-1.5.text-[10px].font-semibold.text-navy-900', {
        text: f.libelleVolet + (o.jumelle ? ' — pièce jumelle : ' + o.jumelle.numero : ''),
      }));
    }
    contenu.appendChild(P.tableau(colonnes, lignes, { total: true }));

    /* Répartition patient / assureur */
    var rep = el('div.mt-4.ml-auto.w-2\\/3');
    rep.appendChild(P.tableau([
      { label: 'Rubrique', key: 'k' }, { label: 'Montant', key: 'v', align: 'right' },
    ], [
      { k: 'Montant brut', v: C.money(f.montantTTC + (f.montantRemises || 0), false) },
      f.montantRemises ? { k: 'Remises accordées', v: '- ' + C.money(f.montantRemises, false) } : null,
      { k: 'Montant total de la facture', v: C.money(f.montantTTC, false) },
      f.assureur ? { k: 'Part assureur ' + f.assureur + (f.souscripteur ? ' — ' + f.souscripteur : ''), v: C.money(f.partAssurance, false) } : null,
      { k: 'Part à la charge du patient', v: C.money(f.partPatient, false) },
      /* La part NON ASSURÉE est celle qu'aucune compagnie ne couvre — actes
         exclus, certificats hors SOS, planification familiale. Elle se
         distingue du ticket modérateur, qui porte sur des lignes couvertes :
         les confondre empêcherait d'expliquer au guichet pourquoi telle ligne
         est intégralement à la charge du patient. */
      { k: 'dont part NON ASSURÉE (aucune couverture)', v: C.money(partNonAssuree(f, lignes), false) },
      /* LOT PAIE-V (Direction, 20/11/2026) : la facture normalisée ne porte QUE le montant total (ci-dessous, en chiffres et en lettres). Ni mode, ni versement, ni réglé, ni reste : le reçu de paiement les détaille. */
    ].filter(Boolean)));
    contenu.appendChild(rep);

    /* Mention relevée à l'identique sur les factures réellement émises. */
    contenu.appendChild(el('p.mt-4.text-\\[10px\\].font-semibold.text-slate-800', {
      text: C.BRAND.formuleArrete + ' : ' + C.montantEnLettres(f.partPatient) + '.',
    }));

    contenu.appendChild(el('p.mt-4.text-\\[9px\\].leading-relaxed.text-slate-600', {
      text: o.proforma
        ? 'Facture pro-forma — document non fiscal, établi à titre d’estimation. Elle ne vaut pas facture normalisée et ne peut servir de justificatif comptable.'
        : 'Facture normalisée conforme au dispositif de facturation électronique en vigueur en République du Bénin.',
    }));

    if (!o.proforma && f.numeroMecef) {
      contenu.appendChild(el('div.mt-3.flex.items-center.gap-3.rounded.border.border-slate-300.p-2', null, [
        el('div.grid.h-16.w-16.shrink-0.place-items-center.border.border-slate-400.text-\\[8px\\].text-slate-400', { text: 'QR MECeF' }),
        el('div', null, [
          el('p.text-\\[9px\\].font-semibold', { text: 'Identifiant fiscal MECeF : ' + f.numeroMecef }),
          el('p.text-\\[9px\\]', { text: 'IFU : ' + C.identiteALaDate(f.date).ifu + ' — RCCM : ' + C.identiteALaDate(f.date).rccm }),
          el('p.text-\\[9px\\]', { text: 'Statut de transmission : ' + (f.statutMecef === 'valide' ? 'validée par l’administration fiscale' : ((PR.mecef.fiche(PR.mecef.etat(f)) || {}).libelle || f.statutMecef)) }),
        ]),
      ]));
    }

    contenu.appendChild(el('p.mt-4.text-center.text-\[11px\].font-bold.tracking-wide.text-navy-900', {
      text: C.BRAND.formulePolitesse,
    }));

    P.etat({
      titre: o.proforma ? 'Facture pro-forma' : 'Facture normalisée',
      sousTitre: f.numero + (f.numeroMecef && !o.proforma ? ' — ' + f.numeroMecef : ''),
      filigrane: o.proforma ? 'Pro-forma' : null,
      /* L'en-tête légal est celui de la DATE de la pièce : une facture émise sous l'ancien RCCM le garde. */
      date: f.date,
      cartouche: [
        ['Facture n°', f.numero],
        ['Date', C.dateFR(f.date)],
        ['Patient', f.patient],
        ['Dossier', f.operationDissociee ? 'opération détachée du dossier' : (f.patientCode || '—')],
        ['Nature', f.type],
        ['Assurance', f.assureur ? f.assureur + (f.souscripteur ? ' — ' + f.souscripteur : '') : 'Aucune'],
        ['N° de police', f.numeroPolice || '—'],
        /* Le RCCM du CORPS est celui de la DATE de la pièce, comme l'en-tête (lot IDENT). */
        ['RCCM', C.identiteALaDate(f.date).rccm],
      ],
      contenu: contenu,
      /* Pas de signature patient sur une pièce de caisse : c'est la caisse
         qui atteste l'encaissement. */
      signatures: [{ role: 'Le Caissier', mention: 'Signature et cachet' }],
    });
  }

  /* ==========================================================================
   * TABLEAU DE BORD FACTURATION
   * ======================================================================== */
  global.SIGH.screen('m8-dashboard', {
    title: 'Tableau de bord — Facturation & Caisse',
    description: 'Chiffre d’affaires, encaissements, reliquats, répartition des règlements et recettes par activité.',
    render: K.dash({
      kpis: function () {
        var f = factures(), fj = duJour(f), fm = duMois(f);
        return [
          { label: 'Chiffre d’affaires du jour', value: C.money(C.sum(fj, 'montantTTC')), icon: 'trending-up', tone: 'navy' },
          { label: 'Encaissé aujourd’hui', value: C.money(C.sum(fj, 'montantPaye')), icon: 'banknote', tone: 'success' },
          { label: 'Chiffre d’affaires du mois', value: C.money(C.sum(fm, 'montantTTC')), icon: 'calendar', tone: 'info', delta: 8.4 },
          { label: 'Encaissé sur le mois', value: C.money(C.sum(fm, 'montantPaye')), icon: 'wallet', tone: 'success' },
          { label: 'Nombre de factures', value: C.num(f.length), icon: 'receipt', tone: 'neutral' },
          { label: 'Reliquats en cours', value: C.money(C.sum(f, 'reliquat')), icon: 'hand-coins', tone: 'warning' },
          { label: 'Factures impayées', value: C.num(f.filter(function (x) { return x.statutPaiement === 'impayee'; }).length), icon: 'file-x', tone: 'danger' },
          { label: 'Part assurance à recouvrer', value: C.money(C.sum(f.filter(function (x) { return x.assureur; }), 'partAssurance')), icon: 'shield-check', tone: 'info' },
        ];
      },
      sections: [
        {
          render: function () {
            return K.charts([
              {
                title: 'Évolution du chiffre d’affaires (12 mois)',
                render: function () {
                  var fa = K.parMois(factures(), 'date', 'montantTTC');
                  var en = K.parMois(factures(), 'date', 'montantPaye');
                  return G.ligne(fa.labels, [
                    { label: 'Facturé', data: fa.data, color: G.TONES.navy },
                    { label: 'Encaissé', data: en.data, color: G.TONES.vert },
                  ]);
                },
              },
              {
                title: 'Recettes par activité',
                render: function () {
                  var g = C.groupBy(factures(), 'type');
                  var keys = Object.keys(g);
                  return G.anneau(keys, keys.map(function (k) { return C.sum(g[k], 'montantTTC'); }), { legend: 'bottom' });
                },
              },
            ]);
          },
        },
        {
          render: function () {
            return K.charts([
              {
                title: 'Répartition des modes de paiement',
                render: function () {
                  var g = C.groupBy(factures(), 'modePaiement');
                  var keys = Object.keys(g);
                  return G.barres(keys.map(modeLabel),
                    [{ label: 'Montant encaissé', data: keys.map(function (k) { return C.sum(g[k], 'montantPaye'); }) }],
                    { horizontal: true, height: 260 });
                },
              },
              {
                title: 'Factures par jour (mois en cours)',
                render: function () {
                  var jours = [], data = [];
                  for (var d = 1; d <= AUJ.getDate(); d++) {
                    var jour = new Date(AUJ.getFullYear(), AUJ.getMonth(), d);
                    jours.push(String(d));
                    data.push(factures().filter(function (f) { return C.iso(f.date) === C.iso(jour); }).length);
                  }
                  return G.barres(jours, [{ label: 'Factures', data: data, color: G.TONES.bleu }]);
                },
              },
            ]);
          },
        },
        {
          title: 'Dernières factures',
          actions: function () { return [K.lien('m8-factures', 'Toutes les factures', { size: 'sm', icon: 'arrow-right' })]; },
          render: function () {
            return K.miniTable([
              { label: 'N°', render: function (f) { return el('span.font-mono.text-xs', { text: f.numero }); } },
              { label: 'Date', render: function (f) { return C.dateFR(f.date); } },
              { label: 'Patient', key: 'patient' },
              { label: 'Nature', key: 'type' },
              { label: 'Montant', align: 'right', render: function (f) { return C.money(f.montantTTC, false); } },
              { label: 'Réglé', align: 'right', render: function (f) { return C.money(f.montantPaye, false); } },
              { label: 'Statut', render: function (f) { return U.statut(f.statutPaiement); } },
            ], factures().slice(0, 10));
          },
        },
        {
          title: 'Accès rapides',
          render: function () {
            return K.shortcuts([
              { id: 'm8-facturation', icon: 'file-plus', label: 'Nouvelle facture', detail: 'Actes, analyses, médicaments' },
              { id: 'm8-paiements', icon: 'banknote', label: 'Encaisser', detail: 'Espèces, TPE, Mobile Money' },
              { id: 'm8-reliquats', icon: 'hand-coins', label: 'Reliquats', detail: 'Règlements différés' },
              { id: 'm8-caisse', icon: 'printer', label: 'État de caisse', detail: 'Arrêté journalier' },
            ]);
          },
        },
      ],
    }),
  });

  /* ==========================================================================
   * NOUVELLE FACTURE
   * ======================================================================== */
  global.SIGH.screen('m8-facturation', {
    title: 'Nouvelle facture',
    description: 'Établissement d’une facture : sélection du patient, ajout des prestations et médicaments, calcul de la prise en charge et encaissement.',
    regle: '<strong>RG-02</strong> — les médicaments sont ajoutés au prix d’achat, sans marge. '
      + '<strong>RG-09</strong> — la prise en charge assurance n’est appliquée que si la carte est valide à la date de facturation.',
    render: function (root) {
      var pats = C.sortBy(patients(), 'code');
      var lignes = [];
      var patientCourant = pats[0];

      var host = el('div.grid.gap-4.lg\\:grid-cols-3');
      var principal = el('div.space-y-4.lg\\:col-span-2');
      var lateral = el('div.space-y-4');

      /* --- Patient --- */
      var selPatient = U.combo(pats.map(function (p) {
        return {
          value: p.id, label: p.nom + ' ' + p.prenom, icon: 'user',
          detail: p.code + (p.assureurNom ? ' — ' + p.assureurNom : ' — non assuré'),
        };
      }), {
        value: pats.length ? pats[0].id : '',
        searchPlaceholder: 'Nom, prénom ou code CNT…',
        placeholder: 'Choisir un patient',
      });
      var infoAssurance = el('div');
      selPatient.addEventListener('change', function () {
        patientCourant = pats.filter(function (p) { return p.id === selPatient.value; })[0];
        majAssurance(); majTotaux();
      });

      /* La nature de la facture vient du référentiel administrable : la liste
         écrite en dur ignorait la Maternité et la Mise en observation, deux
         activités facturées tous les jours. */
      var colNat = S.collection('naturesFacture', { module: 'CFG', entite: 'nature de facture' });
      function optionsNatures() {
        return C.sortBy(colNat.active(), 'ordre').map(function (n) {
          return { value: n.libelle, label: n.libelle, detail: n.secteur };
        });
      }
      var selType = U.combo(optionsNatures(), { placeholder: '— Nature de la facture —' });
      if (optionsNatures().length) selType.value = optionsNatures()[0].value;

      /* Libellé distinct du bouton « Ajouter » des lignes de facture : deux
         commandes homonymes sur le même écran, c'est une hésitation garantie. */
      var ajouterNature = K.commande('Nouvelle nature', {
        size: 'sm', icon: 'plus', title: 'Créer une nature de facture sans quitter l’écran',
        onclick: function () {
          var f = U.form([
            { name: 'libelle', label: 'Nature de la facture', required: true, col: 'full' },
            { name: 'secteur', label: 'Secteur émetteur', type: 'select', required: true, options: D.SECTEURS_ACTIVITE },
          ], {});
          var m = U.modal({
            title: 'Nouvelle nature de facture', size: 'md', body: f,
            footer: [
              K.btn('Annuler', { onclick: function () { m.close(); } }),
              K.btn('Créer', {
                variant: 'primary', icon: 'plus',
                onclick: function () {
                  var v = f.collect();
                  if (!v) return;
                  v.code = (v.libelle || 'NAT').slice(0, 4).toUpperCase();
                  v.ordre = colNat.all().length + 1;
                  v.source = 'Créée depuis l’émission de facture';
                  var res = colNat.insert(v);
                  m.close();
                  /* Un combo n'est pas un <select> : on renouvelle ses entrées
                     par setOptions, puis on choisit la nouvelle. */
                  selType.setOptions(optionsNatures(), true);
                  selType.value = res.record.libelle;
                  U.toast('Nature « ' + res.record.libelle + ' » créée et sélectionnée.', {
                    type: 'success', detail: 'Elle est désormais proposée à toute la caisse.',
                  });
                },
              }),
            ],
          });
        },
      });

      principal.appendChild(U.card('Patient et nature de la facture', el('div.space-y-3', null, [
        el('div.grid.gap-3.sm\\:grid-cols-2', null, [
          el('div', null, [el('label.label', { text: 'Patient' }), selPatient]),
          el('div', null, [
            el('label.label', { text: 'Nature de la facture' }),
            el('div.flex.items-center.gap-2', null, [el('div.min-w-0.flex-1', null, selType), ajouterNature]),
          ]),
        ]),
        infoAssurance,
      ])));

      function majAssurance() {
        C.clear(infoAssurance);
        if (!patientCourant) return;
        if (!patientCourant.assureur) {
          infoAssurance.appendChild(K.note('Patient <strong>non assuré</strong> : la facturation est intégrale à sa charge.', { tone: 'info' }));
        } else if (carteValide(patientCourant)) {
          infoAssurance.appendChild(K.note('Couverture <strong>' + patientCourant.assureurNom + '</strong> — prise en charge <strong>'
            + patientCourant.tauxPriseEnCharge + ' %</strong>. Carte valide jusqu’au ' + C.dateFR(patientCourant.carteExpiration) + '.',
            { tone: 'success', icon: 'shield-check' }));
        } else {
          infoAssurance.appendChild(K.note('<strong>RG-09 — carte expirée</strong> le ' + C.dateFR(patientCourant.carteExpiration)
            + '. La prise en charge ne peut pas être appliquée : la facturation est intégrale au patient.',
            { tone: 'danger', icon: 'shield-alert' }));
        }
        U.icons(infoAssurance);
      }

      /* --- Ajout de lignes --- */
      var ajout = el('div.space-y-3');
      var wrapArticle = null, wrapLibre = null;
      var selNature = el('select.select');
      [['acte', 'Acte / consultation'], ['analyse', 'Analyse de laboratoire'], ['medicament', 'Médicament'], ['hospitalisation', 'Journée d’hospitalisation'], ['libre', 'Ligne libre']]
        .forEach(function (n) { selNature.appendChild(el('option', { value: n[0] }, n[1])); });

      var selArticle = U.combo([], {
        searchPlaceholder: 'Prestation, analyse ou médicament…',
        placeholder: 'Choisir une prestation',
      });
      var champLibre = el('input.input', { type: 'text', placeholder: 'Désignation de la prestation' });
      var qte = el('input.input.w-24', { type: 'number', min: 1, value: 1 });
      var pu = el('input.input.w-32', { type: 'number', min: 0, value: 0 });
      /* Remises personnel et client : les pièces réelles les portent ligne par
         ligne, en colonnes REMISE et P.U NET (facture 19727). */
      var remise = el('input.input.w-24', { type: 'number', min: 0, value: 0 });
      var typeRemise = el('select.select.w-28');
      [['pct', '%'], ['montant', 'FCFA']].forEach(function (t) {
        typeRemise.appendChild(el('option', { value: t[0] }, t[1]));
      });
      var motifRemise = el('select.select.w-40');
      [['', 'Sans remise'], ['personnel', 'Remise personnel'], ['client', 'Remise client'], ['direction', 'Geste commercial']]
        .forEach(function (t) { motifRemise.appendChild(el('option', { value: t[0] }, t[1])); });

      function remplirArticles() {
        var nature = selNature.value;
        var liste = [];
        if (nature === 'acte') {
          /* Catalogue administrable (vague 1) : la liste écrite en dur portait
             des tarifs qu'aucun document de la clinique ne justifiait. */
          liste = S.collection('actes').active()
            .filter(function (a) { return a.prix != null; })
            .map(function (a) {
              return { label: a.libelle, prix: a.prix, code: a.code, secteur: a.secteur };
            });
          if (!liste.length) {
            liste = [{ label: 'Aucun acte tarifé — voir le référentiel tarifaire', prix: 0 }];
          }
        } else if (nature === 'analyse') {
          liste = D.ANALYSES.map(function (a) { return { label: a.designation, prix: PR.prixAnalyseALaDate(a.code, null, false) }; });
        } else if (nature === 'medicament') {
          /* Le prix de vente DÉRIVÉ (RG-02) de la version EN VIGUEUR (PRD-TARIFS, lot T5) ; un prix d'achat absent ne se vend jamais à zéro : `prix: null`, la ligne se refuse. */
          liste = produits().filter(function (p) { return p.stockDetail > 0; })
            .map(function (p) { var px = PR.prixProduitALaDate(p, new Date().toISOString()); return { label: p.designation + ' (' + p.stockDetail + ' ' + p.unite + ')', prix: px.absent ? null : px.vente, produitId: p.id, motifPrix: px.absent ? px.motif : null }; });
        } else if (nature === 'hospitalisation') {
          liste = D.TYPES_CHAMBRE.map(function (t) { return { label: 'Journée — chambre ' + t.label, prix: PR.prixChambreALaDate(t.id, null) }; });
        }
        selArticle.setOptions(liste.map(function (x, i) {
          return { value: String(i), label: x.label, detail: x.prix == null ? 'prix à valider' : C.money(x.prix, false) };
        }));
        if (liste.length) selArticle.value = '0';
        selArticle._liste = liste;
        var visible = nature !== 'libre';
        if (wrapArticle) wrapArticle.hidden = !visible;
        if (wrapLibre) wrapLibre.hidden = visible;
        if (visible && liste.length) pu.value = liste[0].prix == null ? '' : liste[0].prix;
      }
      selNature.addEventListener('change', remplirArticles);
      selArticle.addEventListener('change', function () {
        var x = (selArticle._liste || [])[Number(selArticle.value)];
        if (x) pu.value = x.prix == null ? '' : x.prix;
      });

      wrapArticle = el('div.min-w-\\[16rem\\].flex-1', null, [el('label.label', { text: 'Prestation' }), selArticle]);
      wrapLibre = el('div.min-w-\\[16rem\\].flex-1', { hidden: true }, [el('label.label', { text: 'Désignation' }), champLibre]);

      /* Une rangée unique, qui défile horizontalement plutôt que de se replier :
         Nature · Prestation · Qté · P.U. · Remise · Motif · Ajouter forment une
         SEULE saisie, et la replier sur trois lignes le fait oublier. Le
         défilement porte sur le bloc, pas sur la page. */
      ajout.appendChild(el('div.overflow-x-auto.pb-1', null,
        el('div.flex.w-max.min-w-full.items-end.gap-2', null, [
        el('div.min-w-\\[11rem\\]', null, [el('label.label', { text: 'Nature' }), selNature]),
        wrapArticle, wrapLibre,
        el('div.w-20', null, [el('label.label', { text: 'Qté' }), qte]),
        el('div', null, [el('label.label', { text: 'Prix unitaire' }), pu]),
        el('div', null, [el('label.label', { text: 'Remise' }), el('div.flex.gap-1', null, [remise, typeRemise])]),
        el('div', null, [el('label.label', { text: 'Motif de remise' }), motifRemise]),
        K.commande('Ajouter', {
          variant: 'primary', icon: 'plus',
          onclick: function () {
            var nature = selNature.value;
            var designation, produitId = null;
            if (nature === 'libre') {
              designation = champLibre.value.trim();
              if (!designation) { U.toast('Saisir une désignation.', { type: 'error' }); return; }
            } else {
              var x = (selArticle._liste || [])[Number(selArticle.value)];
              if (!x) { U.toast('Sélectionner une prestation.', { type: 'error' }); return; }
              designation = x.label; produitId = x.produitId || null;
              if (produitId && x.prix == null) { U.toast(x.motifPrix || 'Prix d’achat absent.', { type: 'error', detail: 'Renseigner le prix d’achat au Référentiel produits (« Changer le prix d’achat ») : un article ne se vend jamais à zéro.' }); return; }
            }
            var q = Number(qte.value) || 0, prix = Number(pu.value) || 0;
            if (q <= 0) { U.toast('La quantité doit être positive.', { type: 'error' }); return; }
            if (produitId) {
              var p = produits().filter(function (pp) { return pp.id === produitId; })[0];
              var deja = C.sum(lignes.filter(function (l) { return l.produitId === produitId; }), 'quantite');
              if (p && q + deja > p.stockDetail) {
                U.toast('Stock insuffisant en pharmacie (' + p.stockDetail + ' disponibles).', { type: 'error' });
                return;
              }
            }
            var rem = Number(remise.value) || 0;
            var remiseMontant = typeRemise.value === 'pct'
              ? Math.round(prix * Math.min(rem, 100) / 100)
              : Math.min(rem, prix);
            lignes.push({
              nature: nature, designation: designation, quantite: q,
              prixUnitaire: prix, produitId: produitId,
              /* Colonnes REMISE et P.U NET des pièces réelles. */
              remisePct: typeRemise.value === 'pct' ? Math.min(rem, 100) : null,
              remiseUnitaire: remiseMontant,
              motifRemise: motifRemise.value || null,
              prixNet: prix - remiseMontant,
              /* Catégorie de garantie : c'est elle qui décide du taux appliqué. */
              categorie: categorieDe(nature, designation, x),
            });
            qte.value = 1; champLibre.value = ''; remise.value = 0;
            majLignes(); majTotaux();
          },
        }),
      ])));

      var lignesHost = el('div');
      ajout.appendChild(lignesHost);
      principal.appendChild(U.card('Prestations facturées', ajout));

      function majLignes() {
        C.clear(lignesHost);
        if (!lignes.length) { lignesHost.appendChild(U.empty('Aucune prestation ajoutée.', { icon: 'receipt' })); U.icons(lignesHost); return; }
        var t = totaux();
        var tbl = el('table.tbl');
        tbl.appendChild(el('thead', null, el('tr', null, [
          el('th', { text: 'Désignation' }),
          el('th.text-right', { text: 'Qté' }), el('th.text-right', { text: 'P.U.' }),
          el('th.text-right', { text: 'Remise' }), el('th.text-right', { text: 'P.U net' }),
          el('th.text-right', { text: 'Montant' }),
          el('th.text-right', { text: 'Part ass.' }), el('th.text-right', { text: 'Part pat.' }),
          el('th'),
        ])));
        var tb = el('tbody');
        var labels = { acte: 'Acte', analyse: 'Analyse', medicament: 'Médicament', hospitalisation: 'Hospitalisation', libre: 'Divers' };
        lignes.forEach(function (l, i) {
          var d = t.detail[i] || {};
          var net = l.prixNet != null ? l.prixNet : l.prixUnitaire;
          tb.appendChild(el('tr', null, [
            el('td', null, el('div.min-w-0', null, [
              el('p.text-sm.text-slate-800', { text: l.designation }),
              el('p.text-xs.text-slate-400', {
                text: (labels[l.nature] || l.nature)
                  + (l.motifRemise ? ' · remise ' + l.motifRemise : '')
                  + (d.motif ? ' · ' + d.motif : ''),
              }),
            ])),
            el('td.text-right.num', { text: C.num(l.quantite) }),
            el('td.text-right.num', { text: C.money(l.prixUnitaire, false) }),
            el('td.text-right.num', {
              class: l.remiseUnitaire ? 'text-warning-700' : 'text-slate-300',
              text: l.remiseUnitaire ? '- ' + C.money(l.remiseUnitaire, false) + (l.remisePct ? ' (' + l.remisePct + ' %)' : '') : '—',
            }),
            el('td.text-right.num', { text: C.money(net, false) }),
            el('td.text-right.num.font-semibold', { text: C.money(l.quantite * net, false) }),
            el('td.text-right.num', {
              class: d.partAssureur ? 'text-info-600' : 'text-slate-300',
              text: d.partAssureur ? C.money(d.partAssureur, false) : '—',
            }),
            el('td.text-right.num.font-semibold', { text: C.money(d.partPatient != null ? d.partPatient : l.quantite * net, false) }),
            el('td.text-right', null, K.iconBtn('x', 'Retirer', function () { lignes.splice(i, 1); majLignes(); majTotaux(); }, 'ghost')),
          ]));
        });
        tbl.appendChild(tb);
        lignesHost.appendChild(el('div.overflow-x-auto.rounded-lg.border.border-slate-200', null, tbl));
        U.icons(lignesHost);
      }

      /* --- Totaux et règlement --- */
      var totauxHost = el('div');
      var selMode = el('select.select');
      D.MODES_PAIEMENT.slice(0, 4).forEach(function (m) { selMode.appendChild(el('option', { value: m.id }, m.label)); });
      var montantRegle = el('input.input', { type: 'number', min: 0, value: 0 });
      /* Le cahier de charge le demande expressément : « dissocier l'opération de
         caisse du numéro de dossier du patient » — vente au comptoir. */
      var dissocier = el('input.checkbox', { type: 'checkbox', id: 'f_dissocier' });

      lateral.appendChild(U.card('Récapitulatif', el('div.space-y-3', null, [
        totauxHost,
        el('div', null, [el('label.label', { text: 'Mode de règlement' }), selMode]),
        el('div', null, [el('label.label', { text: 'Montant réglé (FCFA)' }), montantRegle]),
        el('label.flex.cursor-pointer.items-start.gap-2', { for: 'f_dissocier' }, [
          dissocier,
          el('span.text-xs.text-slate-600', { text: 'Opération de caisse détachée du dossier patient (vente au comptoir)' }),
        ]),
      ].filter(Boolean))));

      /* La répartition n'est plus un taux unique appliqué au total : le moteur
         de prise en charge traite chaque ligne selon sa catégorie, son plafond,
         les exclusions de la convention et la validité de la carte. */
      function totaux() {
        var base = lignes.map(function (l) {
          return {
            libelle: l.designation, categorie: l.categorie || 'autre',
            montant: l.quantite * (l.prixNet != null ? l.prixNet : l.prixUnitaire),
          };
        });
        var r = PR.repartir(patientCourant, base, { date: C.iso(AUJ) });
        var brut = C.sum(lignes, function (l) { return l.quantite * l.prixUnitaire; });
        var remises = C.sum(lignes, function (l) { return l.quantite * (l.remiseUnitaire || 0); });
        return {
          brut: brut, remises: remises,
          total: r.total, partAssurance: r.partAssureur, partPatient: r.partPatient,
          detail: r.lignes, carteValide: r.carteValide, grilleSaisie: r.grilleSaisie,
          souscripteur: r.souscripteur,
          /* La part NON ASSURÉE : les lignes qu'aucune compagnie ne couvre.
             Elle se distingue du ticket modérateur, qui porte sur des lignes
             couvertes — c'est elle qui explique au guichet pourquoi un assuré
             règle intégralement certaines prestations. */
          partNonAssuree: (r.lignes || []).reduce(function (n, l) {
            return n + ((l.partAssureur || 0) > 0 ? 0 : (l.montant || 0));
          }, 0),
        };
      }

      function majTotaux() {
        var t = totaux();
        C.clear(totauxHost);
        var lignesT = [
          ['Total brut des prestations', C.money(t.brut)],
          t.remises ? ['Remises accordées', '− ' + C.money(t.remises)] : null,
          ['Total facturé', C.money(t.total)],
          t.partAssurance ? ['Part assureur', '− ' + C.money(t.partAssurance)] : null,
          ['Part à la charge du patient', C.money(t.partPatient)],
        ].filter(Boolean);
        lignesT.forEach(function (x, i) {
          totauxHost.appendChild(el('div.flex.items-baseline.justify-between.gap-3.py-1.5', {
            class: i === lignesT.length - 1 ? 'border-t border-slate-200 pt-2.5 mt-1' : '',
          }, [
            el('span', { class: i === lignesT.length - 1 ? 'text-sm font-semibold text-slate-800' : 'text-xs text-slate-500', text: x[0] }),
            el('span.num', { class: i === lignesT.length - 1 ? 'text-base font-bold text-navy-900' : 'text-sm text-slate-700', text: x[1] }),
          ]));
        });
        /* Point fiscal du dossier : la MECeF ne porte que la part réglée par le
           patient. Ni la part assureur ni les remises n'y entrent. */
        totauxHost.appendChild(K.note('<strong>Base MECeF : ' + C.money(t.partPatient) + '</strong> — '
          + 'seule la part réglée par le patient est normalisée. '
          + (t.partAssurance ? 'La part assureur (' + C.money(t.partAssurance) + ') ' : '')
          + (t.partAssurance && t.remises ? 'et les remises (' + C.money(t.remises) + ') en sont ' : (t.remises ? 'Les remises (' + C.money(t.remises) + ') en sont ' : ''))
          + (t.partAssurance || t.remises ? 'exclues.' : ''), { tone: 'info', icon: 'landmark' }));
        montantRegle.value = t.partPatient;
      }

      var actions = el('div.flex.flex-wrap.gap-2');
      /* Émettre une facture est une ÉCRITURE : le profil qui ne fait que lire
         la caisse — le magasinier, l'assistant de direction — voit l'écran
         sans se voir offrir de l'alimenter. L'aperçu et le ticket, eux,
         restent : ils n'écrivent rien. */
      C.append(actions, K.commande('Enregistrer et encaisser', {
        variant: 'primary', icon: 'check',
        onclick: function () { enregistrer(false); },
      }));
      C.append(actions, K.commande('Facture pro-forma', { icon: 'file-text', onclick: function () { enregistrer(true); } }));
      /* La caisse imprime sur rouleau : gabarit distinct du A4 (ticket 22118). */
      actions.appendChild(K.btn('Ticket de caisse', { icon: 'receipt', onclick: apercuTicket }));
      lateral.appendChild(U.card('Actions', actions));

      lateral.appendChild(U.card('Rappels', el('div.space-y-2', null, [
        K.note('<strong>RG-02</strong> — médicaments au prix d’achat, sans marge.', { tone: 'info' }),
        K.note('<strong>RG-09</strong> — prise en charge uniquement si la carte est valide.', { tone: 'warning', icon: 'shield-alert' }),
        K.note('La sortie de stock des médicaments facturés est automatique (module M6).', { tone: 'info', icon: 'package' }),
      ])));

      host.appendChild(principal);
      host.appendChild(lateral);
      root.appendChild(host);

      remplirArticles();
      majAssurance(); majLignes(); majTotaux();
      return null;

      /* ----------------------------------------------------------------------
       * Enregistrement — une facture pour un patient non assuré, DEUX pour un
       * assuré : la Direction veut voir séparément ce que l'assureur couvre et
       * ce qu'il ne couvre pas, chacun étant réglé par une partie différente.
       * -------------------------------------------------------------------- */
      /* Aperçu du ticket rouleau tel que la caisse l'imprime. */
      function apercuTicket() {
        if (!lignes.length) { U.toast('Ajouter au moins une prestation.', { type: 'error' }); return; }
        var t = totaux();
        P.ticket({
          titre: 'Ticket de caisse',
          numero: 'T-' + C.pad(factures().length + 1, 5),
          typeVente: t.partAssurance ? 'ASSURANCE' : 'COMPTANT',
          operateur: S.currentUser(),
          assureur: t.partAssurance ? patientCourant.assureurNom : null,
          assure: t.partAssurance ? patientCourant.nom + ' ' + patientCourant.prenom : null,
          dossier: dissocier.checked ? null : patientCourant.code,
          date: C.iso(AUJ),
          mecef: {
            nim: 'NIM' + C.BRAND.ifu.slice(-8),
            code: 'CODE-DGI-EN-ATTENTE',
            compteurs: (factures().length + 1) + '/' + factures().length + ' FN',
          },
          lignes: lignes.map(function (l) {
            var net = l.prixNet != null ? l.prixNet : l.prixUnitaire;
            return { designation: l.designation.toUpperCase(), quantite: l.quantite, prixUnitaire: net, montant: l.quantite * net };
          }),
          total: t.total, remise: t.remises,
          partAssureur: t.partAssurance, partPatient: t.partPatient,
          partNonAssuree: t.partNonAssuree,
          regle: Number(montantRegle.value) || 0,
          /* Exigence écrite du cahier de charge : la facture normalisée ne
             porte QUE la part réglée par le patient. Ni la part assureur, ni
             les remises n'entrent dans la base MECeF. */
          baseMecef: t.partPatient,
        });
      }

      function enregistrer(proforma) {
        if (!lignes.length) { U.toast('Ajouter au moins une prestation.', { type: 'error' }); return; }
        var t = totaux();
        var couvre = t.partAssurance > 0;

        /* Répartition des lignes entre les deux pièces. */
        var enrichies = lignes.map(function (l, i) {
          var d = t.detail[i] || {};
          var net = l.prixNet != null ? l.prixNet : l.prixUnitaire;
          return Object.assign({}, l, {
            prixNet: net, montant: l.quantite * net,
            partAssureur: d.partAssureur || 0,
            partPatient: d.partPatient != null ? d.partPatient : l.quantite * net,
            motifCouverture: d.motif || null,
            taux: d.taux || 0,
          });
        });
        var couvertes = enrichies.filter(function (l) { return l.partAssureur > 0; });
        var nonCouvertes = enrichies.filter(function (l) { return l.partAssureur === 0; });

        var pieces = [];
        if (!couvre || !couvertes.length || !nonCouvertes.length) {
          /* Une seule pièce : patient non assuré, ou toutes les lignes du même côté. */
          pieces.push({ lignes: enrichies, volet: null });
        } else {
          pieces.push({ lignes: couvertes, volet: 'couvert' });
          pieces.push({ lignes: nonCouvertes, volet: 'non_couvert' });
        }

        var creees = [], annulations = [];
        /* Le rang part du nombre de factures AVANT l'émission : le relire dans la boucle compterait deux fois la pièce -A
           déjà insérée et laisserait un trou entre -A et -B (écart E6b, corrigé le 30/10/2026). */
        var datePiece = C.iso(C.aujourdhui());
        var prefixePiece = (proforma ? 'PRO-' : 'FN-') + datePiece.slice(0, 4) + '-';
        /* E6 (corrigé le 31/10/2026) : le millésime est lu sur la DATE de la pièce et le rang est celui de la série de
           l'année (jamais le nombre total de factures : le 1ᵉʳ janvier la série repart à 00001). */
        var rangDebut = rangSerieFactures(prefixePiece) - 1;
        pieces.forEach(function (piece, rang) {
          var totalPiece = C.sum(piece.lignes, 'montant');
          var assPiece = C.sum(piece.lignes, 'partAssureur');
          var patPiece = C.sum(piece.lignes, 'partPatient');
          var remisePiece = C.sum(piece.lignes, function (l) { return l.quantite * (l.remiseUnitaire || 0); });
          /* Le règlement saisi couvre d'abord la pièce à la charge du patient. */
          var aRegler = proforma ? 0 : Math.min(Number(montantRegle.value) || 0, t.partPatient);
          var reglePiece = proforma ? 0 : Math.min(aRegler, patPiece);
          if (rang > 0) reglePiece = Math.max(0, Math.min(aRegler - C.sum(creees, 'montantPaye'), patPiece));

          /* LES LIGNES PORTENT L'ÉTAT DE RÈGLEMENT (écart corrigé le 06/11/2026) : id et statutPaiement, comme PR.prescrire.
             Le versement saisi couvre les lignes dans l'ordre de la pièce, une ligne n'étant réglée que si elle l'est ENTIÈREMENT
             (la règle du moteur d'encaissement). Sans cela le reçu, le registre et « Encaisser le reste » lisaient des lignes
             sans identifiant ni état. */
          var resteAAllouer = reglePiece;
          piece.lignes = piece.lignes.map(function (l, i) {
            var due = l.partPatient || 0;
            var payee = !proforma && due > 0 && due <= resteAAllouer;
            if (payee) resteAAllouer -= due;
            var r = Object.assign({}, l, { id: 'L' + C.pad(i + 1, 3), statutPaiement: payee ? 'paye' : 'du' });
            if (payee) { r.montantRegle = due; r.payeLe = new Date().toISOString(); r.payePar = S.currentUser(); }
            return r;
          });

          var suffixe = piece.volet === 'couvert' ? '-A' : (piece.volet === 'non_couvert' ? '-B' : '');
          var f = {
            numero: prefixePiece + C.pad(rangDebut + 1 + rang, 5) + suffixe,
            /* Point fiscal : la MECeF ne normalise que la part réglée par le
               patient. Une pièce entièrement à la charge de l'assureur n'y va
               pas, et les remises n'y entrent jamais. */
            /* Le numéro fiscal vient de la normalisation (faux boîtier), jamais d'un tirage à l'émission : une vente non soldée n'en porte pas. */
            numeroMecef: null,
            baseMecef: proforma ? 0 : reglePiece,
            patientId: patientCourant.id, patient: patientCourant.nom + ' ' + patientCourant.prenom,
            patientCode: dissocier.checked ? null : patientCourant.code,
            /* Le cahier de charge demande de pouvoir détacher l'opération de
               caisse du numéro de dossier (vente au comptoir). */
            operationDissociee: !!dissocier.checked,
            date: datePiece, type: selType.value,
            volet: piece.volet,
            libelleVolet: piece.volet === 'couvert' ? 'Prestations couvertes par l’assurance'
              : (piece.volet === 'non_couvert' ? 'Prestations non couvertes — à la charge du patient' : null),
            lignes: piece.lignes,
            montantHT: totalPiece, montantTTC: totalPiece,
            montantRemises: remisePiece,
            assureur: assPiece > 0 ? patientCourant.assureur : null,
            souscripteur: t.souscripteur ? t.souscripteur.nom : null,
            numeroPolice: t.souscripteur ? t.souscripteur.police : null,
            tauxPriseEnCharge: totalPiece ? Math.round(assPiece * 100 / totalPiece) : 0,
            partAssurance: assPiece, partPatient: patPiece,
            montantPaye: reglePiece, reliquat: patPiece - reglePiece,
            modePaiement: selMode.value,
            statutPaiement: proforma ? 'impayee' : (reglePiece >= patPiece ? 'soldee' : (reglePiece > 0 ? 'partielle' : 'impayee')),
            statutMecef: 'en_attente',
            proforma: !!proforma,
          };
          var res = S.collection('factures', { module: 'M8', entite: 'Facture' }).insert(f);
          creees.push(res.record);
          annulations.push(res.undo);
          /* LE COMPTABLE EST INFORMÉ DÈS L'ÉMISSION (E2260) : « Enregistrer et encaisser » n'écrivait RIEN au journal. L'écriture est celle du moteur
             d'encaissement (débit 571 de ce que le patient verse, débit 411 de la part assureur, crédit 706 du total), équilibrée et en
             brouillon. Une pro-forma n'est pas une pièce comptable. Annuler l'émission archive ses écritures. */
          if (!proforma) {
            var posees = PR.ecrireEncaissement(res.record, reglePiece);
            annulations.push(function () { posees.forEach(function (e) { S.collection('ecritures').archive(e.id); }); });
            /* LOT PAIE-V : le règlement saisi à l'émission laisse AUSSI sa fiche de versement (une seule fiche, sans exigence de référence : l'écran « Encaisser » porte la saisie complète). */
            var vh = reglePiece > 0 ? global.SIGH.versements.heritage(res.record, reglePiece, selMode.value) : null;
            if (vh) annulations.push(function () { S.collection('versementsCaisse').archive(vh.id, 'Création annulée'); });
            /* TOUTE VENTE SOLDÉE EST NORMALISÉE ; une pièce à la charge de l'assureur seul (part patient nulle) n'a rien à normaliser. */
            if (res.record.statutPaiement === 'soldee' && patPiece > 0) {
              var norm = PR.mecef.normaliser(res.record.id, {});
              annonceNormalisation(norm);
              creees[creees.length - 1] = S.collection('factures').get(res.record.id);
            }
          }
        });

        /* Sortie automatique du stock pour les médicaments facturés (CDCT §10.7) */
        if (!proforma) {
          lignes.filter(function (l) { return l.produitId; }).forEach(function (l) {
            var prod = produits().filter(function (pp) { return pp.id === l.produitId; })[0];
            if (!prod) return;
            var avant = { stockDetail: prod.stockDetail, stock: prod.stock };
            S.collection('produits').update(prod.id, {
              stockDetail: Math.max(0, prod.stockDetail - l.quantite),
              stock: Math.max(0, prod.stock - l.quantite),
            });
            var mv = S.collection('mouvements', { module: 'M6', entite: 'MouvementStock' }).insert({
              reference: C.nextRef('M', 6), date: C.iso(C.aujourdhui()),
              produitId: prod.id, produit: prod.designation,
              type: 'sortie', typeLabel: 'Sortie', quantite: l.quantite, stockType: 'detail',
              justificatif: 'Facture ' + creees[0].numero, utilisateur: S.currentUser(),
            });
            annulations.push(function () { S.collection('produits').update(prod.id, avant); mv.undo(); });
          });
        }

        var detailToast = creees.length > 1
          ? 'Deux pièces : ' + creees[0].numero + ' (couvert) et ' + creees[1].numero + ' (non couvert).'
          : (creees[0].reliquat > 0 ? 'Reliquat de ' + C.money(creees[0].reliquat) + ' à régler.' : null);

        U.toast(proforma ? 'Facture pro-forma établie.'
          : 'Facture enregistrée — ' + C.money(C.sum(creees, 'montantPaye')) + ' encaissé.', {
          type: 'success', detail: detailToast, duration: 7000,
          undo: function () { annulations.forEach(function (u) { u(); }); },
        });

        etatFacture(creees[0], { proforma: proforma, jumelle: creees[1] || null });

        lignes = [];
        majLignes(); majTotaux();
      }
    },
  });

  /* ==========================================================================
   * OPÉRATIONS DE CAISSE
   * --------------------------------------------------------------------------
   * Demande de la Direction : un module qui rassemble ce qui passe par la
   * caisse — tickets, factures, avoirs — et permet d'en tirer l'inventaire
   * journalier ou hebdomadaire, sans avoir à parcourir les factures une à une.
   * ======================================================================== */
  /* Les six périodicités vivent désormais au SOCLE : le gestionnaire de stock
     demande les mêmes sur ses points de vente, qui sont des écrans de M6 — et
     une page ne charge que le module de son écran. */
  var PERIODES = C.PERIODES;
  var bornes = C.bornes;

  function dansPeriode(f, b) { return C.dansBornes(f.date, b); }

  global.SIGH.screen('m8-operations', {
    title: 'Opérations de caisse',
    description: 'Tickets, factures et avoirs passés en caisse, avec inventaire journalier ou hebdomadaire.',
    regle: 'Toute opération de caisse est ici, quelle que soit la pièce émise. '
      + 'L’<strong>inventaire</strong> arrête la caisse sur une période et se compare à l’espèce comptée ; '
      + 'un écart doit être expliqué avant clôture, jamais absorbé en silence.',
    actions: function () {
      return [
        K.btn('Recettes par période', { icon: 'trending-up', onclick: function () { global.SIGH.app.go('m8-recettes'); } }),
        K.btn('Émettre une facture', { variant: 'primary', icon: 'receipt', onclick: function () { global.SIGH.app.go('m8-facturation'); } }),
      ];
    },
    render: function (root) {
      var selPeriode = el('select.select');
      PERIODES.slice(0, 3).forEach(function (p) { selPeriode.appendChild(el('option', { value: p.id }, p.label)); });
      var selDate = el('input.input', { type: 'date', value: C.iso(AUJ) });
      var vue = el('div.space-y-4');

      var barre = el('div.card');
      barre.appendChild(el('div.card-body.flex.flex-wrap.items-end.gap-3', null, [
        el('div', null, [el('label.label', { text: 'Périodicité' }), selPeriode]),
        el('div', null, [el('label.label', { text: 'Arrêtée au' }), selDate]),
        K.btn('Inventaire de caisse', { variant: 'primary', icon: 'clipboard-check', onclick: inventaire }),
      ]));

      selPeriode.addEventListener('change', afficher);
      selDate.addEventListener('change', afficher);
      root.appendChild(el('div.space-y-4', null, [barre, vue]));
      afficher();
      return null;

      function operations() {
        var b = bornes(selPeriode.value, selDate.value);
        return factures().filter(function (f) { return dansPeriode(f, b); });
      }

      function afficher() {
        var b = bornes(selPeriode.value, selDate.value);
        var ops = operations();
        var avoirs = ops.filter(function (f) { return f.montantTTC < 0; });
        var encaisse = C.sum(ops, 'montantPaye');

        C.clear(vue);
        vue.appendChild(U.kpiGrid([
          { label: 'Opérations', value: C.num(ops.length), icon: 'scroll-text', tone: 'navy', hint: C.dateFR(b.debut) + ' → ' + C.dateFR(b.fin) },
          { label: 'Encaissé', value: C.money(encaisse), icon: 'banknote', tone: 'success' },
          { label: 'Reste à encaisser', value: C.money(C.sum(ops, 'reliquat')), icon: 'hourglass', tone: 'warning' },
          { label: 'Avoirs', value: C.num(avoirs.length), icon: 'file-minus', tone: avoirs.length ? 'danger' : 'neutral', hint: C.money(Math.abs(C.sum(avoirs, 'montantTTC'))) },
        ]));

        /* Ventilation par mode de règlement — le point de caisse attendu. */
        var parMode = {};
        ops.forEach(function (f) {
          var k = f.modePaiement || 'non_precise';
          parMode[k] = (parMode[k] || 0) + (f.montantPaye || 0);
        });
        vue.appendChild(U.card('Ventilation des encaissements', K.miniTable([
          { label: 'Mode de règlement', key: 'mode' },
          { label: 'Montant', align: 'right', render: function (r) { return C.money(r.montant, false); } },
          {
            label: 'Part', align: 'right',
            render: function (r) { return encaisse ? Math.round(r.montant * 100 / encaisse) + ' %' : '—'; },
          },
        ], Object.keys(parMode).map(function (k) {
          return { mode: modeLabel(k), montant: parMode[k] };
        }).sort(function (a, b2) { return b2.montant - a.montant; }))));

        vue.appendChild(U.dataTable({
          title: 'Pièces passées en caisse', rows: ops, exportName: 'operations-caisse',
          pageSize: 15, searchable: true, defaultSort: 'date', defaultDir: 'desc',
          emptyMessage: 'Aucune opération sur la période.',
          filters: [
            {
              name: 'piece', label: 'Type de pièce',
              options: [{ value: 'facture', label: 'Factures' }, { value: 'avoir', label: 'Avoirs' },
                { value: 'proforma', label: 'Pro-forma' }],
              match: function (f, v) {
                if (v === 'avoir') return f.montantTTC < 0;
                if (v === 'proforma') return !!f.proforma;
                return f.montantTTC >= 0 && !f.proforma;
              },
            },
            { name: 'statutPaiement', label: 'Règlement', options: [{ value: 'soldee', label: 'Soldée' }, { value: 'partielle', label: 'Partielle' }, { value: 'impayee', label: 'Impayée' }] },
          ],
          columns: [
            {
              key: 'numero', label: 'Pièce', nowrap: true,
              render: function (f) {
                return el('div', null, [
                  el('span.font-mono.text-xs', { text: f.numero }),
                  f.montantTTC < 0 ? el('span.ml-1', null, U.badge('Avoir', 'danger')) : null,
                  f.operationDissociee ? el('span.ml-1', null, U.badge('Comptoir', 'neutral')) : null,
                ]);
              },
            },
            { key: 'date', label: 'Date', nowrap: true, text: function (f) { return C.dateFR(f.date); }, render: function (f) { return C.dateFR(f.date); } },
            {
              key: 'patient', label: 'Patient',
              render: function (f) {
                return el('div.min-w-0', null, [
                  el('p.truncate.text-sm.text-slate-700', { text: f.patient }),
                  el('p.font-mono.text-xs.text-slate-400', { text: f.operationDissociee ? 'hors dossier' : (f.patientCode || '—') }),
                ]);
              },
            },
            { key: 'type', label: 'Nature' },
            { key: 'montantTTC', label: 'Montant', align: 'right', text: function (f) { return String(f.montantTTC); }, render: function (f) { return C.money(f.montantTTC, false); } },
            { key: 'montantPaye', label: 'Encaissé', align: 'right', text: function (f) { return String(f.montantPaye); }, render: function (f) { return el('span.font-semibold', { text: C.money(f.montantPaye, false) }); } },
            { key: 'modePaiement', label: 'Règlement', text: function (f) { return modeLabel(f.modePaiement); }, render: function (f) { return modeLabel(f.modePaiement); } },
          ],
        }));
        U.icons(vue);
      }

      /* L'inventaire arrête la caisse et confronte le théorique au compté. */
      function inventaire() {
        var b = bornes(selPeriode.value, selDate.value);
        var ops = operations();
        var theorique = C.sum(ops.filter(function (f) { return (f.modePaiement || 'especes') === 'especes'; }), 'montantPaye');

        var f = U.form([
          { name: 'compte', label: 'Espèces comptées en caisse (FCFA)', type: 'money', required: true, min: 0, value: theorique },
          { name: 'agent', label: 'Agent de caisse', required: true, value: S.currentUser() },
          { name: 'observation', label: 'Observation', type: 'textarea', rows: 2, col: 'full' },
        ], {});
        var ecartHost = el('div');

        function majEcart() {
          C.clear(ecartHost);
          var compte = Number(f.controls.compte.value) || 0;
          var e = compte - theorique;
          ecartHost.appendChild(K.note(e === 0
            ? '<strong>Caisse juste.</strong> L’espèce comptée correspond au théorique.'
            : '<strong>Écart de ' + C.money(Math.abs(e)) + '</strong> — ' + (e > 0 ? 'excédent' : 'manquant')
              + '. Un écart doit être expliqué avant clôture : il figurera sur l’état d’inventaire.',
          { tone: e === 0 ? 'success' : 'warning', icon: e === 0 ? 'check-circle-2' : 'alert-triangle' }));
        }
        f.addEventListener('input', majEcart);
        majEcart();

        var corps = el('div.space-y-3', null, [
          U.descList([
            ['Périodicité', b.label],
            ['Période', C.dateFR(b.debut) + ' → ' + C.dateFR(b.fin)],
            ['Opérations', C.num(ops.length)],
            ['Encaissé toutes formes', C.money(C.sum(ops, 'montantPaye'))],
            ['Dont espèces (théorique)', C.money(theorique)],
          ]),
          f, ecartHost,
        ]);

        var m = U.modal({
          title: 'Inventaire de caisse — ' + b.label.toLowerCase(), size: 'lg', body: corps,
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Éditer l’inventaire', {
              variant: 'primary', icon: 'printer',
              onclick: function () {
                var v = f.collect();
                if (!v) return;
                var ecart = v.compte - theorique;
                m.close();
                /* L'ARRÊTÉ EST CONSERVÉ avant d'être imprimé (RG-12) : sans fiche on ne pouvait ni relire un inventaire passé
                   ni retrouver un écart expliqué. L'insertion journalise ; la fiche ne se supprime pas. */
                S.collection('inventairesCaisse', { module: 'M8', entite: 'InventaireCaisse' }).insert({
                  periodicite: selPeriode.value, debut: C.iso(b.debut), fin: C.iso(b.fin),
                  operations: ops.length, theorique: theorique, compte: v.compte, ecart: ecart,
                  agent: v.agent, observation: v.observation || null,
                  arreteLe: new Date().toISOString(), arretePar: S.currentUser(),
                });
                P.etat({
                  titre: 'Inventaire de caisse — ' + b.label.toLowerCase(),
                  sousTitre: C.dateFR(b.debut) + ' au ' + C.dateFR(b.fin),
                  cartouche: [['Périodicité', b.label], ['Arrêté au', C.dateFR(b.fin)],
                    ['Opérations', C.num(ops.length)], ['Agent de caisse', v.agent],
                    ['Théorique espèces', C.money(theorique)], ['Compté', C.money(v.compte)]],
                  contenu: el('div.space-y-3', null, [
                    P.tableau([{ label: 'Rubrique', key: 'k' }, { label: 'Montant', key: 'v', align: 'right' }], [
                      { k: 'Encaissements de la période', v: C.money(C.sum(ops, 'montantPaye'), false) },
                      { k: 'Dont espèces', v: C.money(theorique, false) },
                      { k: 'Espèces comptées', v: C.money(v.compte, false) },
                      { k: ecart === 0 ? 'Écart' : (ecart > 0 ? 'Excédent constaté' : 'Manquant constaté'), v: C.money(Math.abs(ecart), false) },
                    ]),
                    v.observation ? el('p.mt-3.text-\\[10px\\].text-slate-700', { text: 'Observation : ' + v.observation }) : null,
                  ]),
                  signatures: [{ role: 'L’agent de caisse', nom: v.agent },
                    { role: 'La Directrice Administrative', nom: 'TAKI Alimatou' }],
                });
              },
            }),
          ],
        });
      }
    },
  });

  /* ==========================================================================
   * RECETTES PAR PÉRIODE
   * --------------------------------------------------------------------------
   * Demande de la Direction : suivre les recettes journalières, mais aussi
   * hebdomadaires, mensuelles et annuelles, et pouvoir choisir librement une
   * plage de dates.
   * ======================================================================== */
  global.SIGH.screen('m8-recettes', {
    title: 'Recettes par période',
    description: 'Recettes encaissées par journée, semaine, mois, trimestre, semestre ou année, avec plage libre.',
    regle: 'Les recettes sont <strong>calculées depuis les encaissements</strong> : elles ne se saisissent pas. '
      + 'Une recette ne compte que ce qui est réellement entré en caisse — le facturé non réglé figure à part.',
    actions: function () {
      return [
        K.btn('Opérations de caisse', { icon: 'scroll-text', onclick: function () { global.SIGH.app.go('m8-operations'); } }),
        K.btn('État de caisse journalier', { icon: 'calculator', onclick: function () { global.SIGH.app.go('m8-caisse'); } }),
      ];
    },
    render: function (root) {
      var selPeriode = el('select.select');
      PERIODES.forEach(function (p) { selPeriode.appendChild(el('option', { value: p.id }, p.label)); });
      var debut = el('input.input', { type: 'date', value: C.iso(C.addDays(AUJ, -29)) });
      var fin = el('input.input', { type: 'date', value: C.iso(AUJ) });
      var libre = el('input.checkbox', { type: 'checkbox', id: 'f_plage' });
      var vue = el('div.space-y-4');

      var barre = el('div.card');
      barre.appendChild(el('div.card-body.flex.flex-wrap.items-end.gap-3', null, [
        el('div', null, [el('label.label', { text: 'Périodicité' }), selPeriode]),
        el('div', null, [el('label.label', { text: 'Du' }), debut]),
        el('div', null, [el('label.label', { text: 'Au' }), fin]),
        el('label.flex.cursor-pointer.items-center.gap-2.pb-2', { for: 'f_plage' }, [
          libre, el('span.text-xs.text-slate-600', { text: 'Plage de dates libre' }),
        ]),
        K.btn('Éditer l’état', { variant: 'primary', icon: 'printer', onclick: imprimer }),
      ]));

      [selPeriode, debut, fin, libre].forEach(function (c) { c.addEventListener('change', afficher); });
      root.appendChild(el('div.space-y-4', null, [barre, vue]));
      afficher();
      return null;

      function plage() {
        if (libre.checked) return { debut: C.toDate(debut.value), fin: C.toDate(fin.value), label: 'Plage libre' };
        var b = bornes(selPeriode.value, fin.value);
        debut.value = C.iso(b.debut);
        return b;
      }

      /* Découpage de la plage en tranches selon la périodicité choisie. */
      function tranches(p) {
        var pas = { jour: 1, semaine: 7, mois: 30, trimestre: 91, semestre: 182, annee: 365 }[selPeriode.value] || 1;
        if (libre.checked) {
          var jours = Math.max(1, Math.round((C.toDate(p.fin) - C.toDate(p.debut)) / 86400000) + 1);
          pas = jours > 180 ? 30 : (jours > 45 ? 7 : 1);
        }
        var out = [], curseur = C.toDate(p.debut);
        while (curseur.getTime() <= C.toDate(p.fin).getTime()) {
          var f = C.addDays(curseur, pas - 1);
          if (f.getTime() > C.toDate(p.fin).getTime()) f = C.toDate(p.fin);
          out.push({ debut: curseur, fin: f });
          curseur = C.addDays(f, 1);
          if (out.length > 400) break;
        }
        return out;
      }

      function afficher() {
        var p = plage();
        var toutes = factures().filter(function (f) { return dansPeriode(f, p); });
        var encaisse = C.sum(toutes, 'montantPaye');
        var facture = C.sum(toutes, 'montantTTC');

        C.clear(vue);
        vue.appendChild(U.kpiGrid([
          { label: 'Recette encaissée', value: C.money(encaisse), icon: 'banknote', tone: 'success', hint: C.dateFR(p.debut) + ' → ' + C.dateFR(p.fin) },
          { label: 'Montant facturé', value: C.money(facture), icon: 'receipt', tone: 'navy' },
          { label: 'Reste à encaisser', value: C.money(C.sum(toutes, 'reliquat')), icon: 'hourglass', tone: 'warning' },
          {
            label: 'Taux de recouvrement',
            value: facture ? Math.round(encaisse * 100 / facture) + ' %' : '—',
            icon: 'percent', tone: 'info',
          },
        ]));

        var lignes = tranches(p).map(function (t) {
          var f = factures().filter(function (x) { return dansPeriode(x, t); });
          return {
            periode: C.dateFR(t.debut) + (C.iso(t.debut) === C.iso(t.fin) ? '' : ' → ' + C.dateFR(t.fin)),
            debut: C.iso(t.debut),
            pieces: f.length,
            facture: C.sum(f, 'montantTTC'),
            encaisse: C.sum(f, 'montantPaye'),
            reliquat: C.sum(f, 'reliquat'),
            assureur: C.sum(f, 'partAssurance'),
          };
        });

        if (lignes.length > 1) {
          vue.appendChild(U.card('Évolution des encaissements', G.ligne(
            lignes.map(function (l) { return l.periode; }),
            [{ label: 'Encaissé', data: lignes.map(function (l) { return l.encaisse; }) },
              { label: 'Facturé', data: lignes.map(function (l) { return l.facture; }), fill: false }]
          )));
        }

        vue.appendChild(U.dataTable({
          title: 'Recettes — ' + (libre.checked ? 'plage libre' : p.label.toLowerCase()),
          rows: lignes, exportName: 'recettes', pageSize: 20, defaultSort: 'debut', defaultDir: 'desc',
          emptyMessage: 'Aucune recette sur la période.',
          columns: [
            { key: 'periode', label: 'Période', nowrap: true },
            { key: 'pieces', label: 'Pièces', align: 'right' },
            { key: 'facture', label: 'Facturé', align: 'right', text: function (l) { return String(l.facture); }, render: function (l) { return C.money(l.facture, false); } },
            { key: 'assureur', label: 'Dont part assureur', align: 'right', text: function (l) { return String(l.assureur); }, render: function (l) { return C.money(l.assureur, false); } },
            {
              key: 'encaisse', label: 'Encaissé', align: 'right',
              text: function (l) { return String(l.encaisse); },
              render: function (l) { return el('span.font-semibold.text-success-700', { text: C.money(l.encaisse, false) }); },
            },
            { key: 'reliquat', label: 'Reste à encaisser', align: 'right', text: function (l) { return String(l.reliquat); }, render: function (l) { return C.money(l.reliquat, false); } },
          ],
        }));
        U.icons(vue);
      }

      function imprimer() {
        var p = plage();
        var lignes = tranches(p).map(function (t) {
          var f = factures().filter(function (x) { return dansPeriode(x, t); });
          return {
            periode: C.dateFR(t.debut) + (C.iso(t.debut) === C.iso(t.fin) ? '' : ' → ' + C.dateFR(t.fin)),
            pieces: f.length, facture: C.sum(f, 'montantTTC'),
            encaisse: C.sum(f, 'montantPaye'), reliquat: C.sum(f, 'reliquat'),
          };
        });
        var toutes = factures().filter(function (f) { return dansPeriode(f, p); });
        P.etat({
          titre: 'État des recettes',
          sousTitre: (libre.checked ? 'Plage libre' : p.label) + ' — ' + C.dateFR(p.debut) + ' au ' + C.dateFR(p.fin),
          cartouche: [['Périodicité', libre.checked ? 'Plage libre' : p.label],
            ['Du', C.dateFR(p.debut)], ['Au', C.dateFR(p.fin)],
            ['Pièces', C.num(toutes.length)],
            ['Recette encaissée', C.money(C.sum(toutes, 'montantPaye'))],
            ['Reste à encaisser', C.money(C.sum(toutes, 'reliquat'))]],
          contenu: P.tableau([
            { label: 'Période', key: 'periode' },
            { label: 'Pièces', key: 'pieces', align: 'right', somme: true, formatTotal: function (v) { return C.num(v); } },
            { label: 'Facturé', align: 'right', value: function (l) { return C.money(l.facture, false); }, somme: function (l) { return l.facture; } },
            { label: 'Encaissé', align: 'right', value: function (l) { return C.money(l.encaisse, false); }, somme: function (l) { return l.encaisse; } },
            { label: 'Reste à encaisser', align: 'right', value: function (l) { return C.money(l.reliquat, false); }, somme: function (l) { return l.reliquat; } },
          ], lignes, { total: true, totalLabel: 'TOTAL' }),
          signatures: [{ role: 'L’agent de caisse' }, { role: 'La Directrice Administrative', nom: 'TAKI Alimatou' }],
        });
      }
    },
  });

  /* ==========================================================================
   * FACTURES
   * ======================================================================== */
  global.SIGH.screen('m8-factures', {
    title: 'Factures',
    description: 'Ensemble des factures émises, avec suivi du règlement, de la prise en charge assurance et de la transmission MECeF.',
    regle: 'Cet écran <strong>consulte</strong> les factures émises. Une facture s’établit depuis l’écran d’émission, '
      + 'seul endroit où se choisissent les prestations, les remises et la répartition assureur / patient : '
      + 'le bouton « Nouveau » y conduit plutôt que d’ouvrir une saisie incomplète.',
    actions: function () {
      return [
        K.btn('Avoirs', { icon: 'file-minus', onclick: function () { global.SIGH.app.go('m8-remboursements'); } }),
        K.btn('Nouvelle facture', { variant: 'primary', icon: 'plus', onclick: function () { global.SIGH.app.go('m8-facturation'); } }),
      ];
    },
    render: K.crud({
      collection: 'factures', entite: 'facture', entiteP: 'factures', module: 'M8', exerciceChamp: 'date',
      /* Le formulaire générique du kit n'exposerait ni les lignes, ni les
         remises, ni la répartition : la création passe par l'écran d'émission. */
      creerVers: 'm8-facturation',
      defaultSort: 'date', defaultDir: 'desc', pageSize: 15, drawerWidth: 'max-w-2xl',
      columns: [
        colNumero, colDateF, colPatientF,
        { key: 'type', label: 'Nature', render: function (f) { return U.badge(f.type, 'navy'); } },
        colMontant,
        {
          key: 'partAssurance', label: 'Part assurance', align: 'right',
          text: function (f) { return f.assureur ? C.money(f.partAssurance, false) : ''; },
          render: function (f) {
            return f.assureur
              ? el('div.text-right', null, [
                el('p.num.text-sm', { text: C.money(f.partAssurance, false) }),
                el('p.text-xs.text-slate-400', { text: f.assureur + ' ' + f.tauxPriseEnCharge + ' %' }),
              ])
              : el('span.text-xs.text-slate-400', { text: '—' });
          },
        },
        {
          key: 'montantPaye', label: 'Réglé', align: 'right',
          text: function (f) { return C.money(f.montantPaye, false); },
          render: function (f) { return C.money(f.montantPaye, false); },
        },
        colReliquat, colStatutPaiement,
        {
          key: 'statutMecef', label: 'MECeF',
          render: function (f) {
            var m = {}; PR.mecef.ETATS.forEach(function (e) { m[e.stocke] = [e.libelle, e.ton]; });
            var x = m[f.statutMecef] || ['—', 'neutral'];
            return U.badge(x[0], x[1]);
          },
        },
      ],
      fields: function () {
        return [
          {
            name: 'patientCode', label: 'Patient', type: 'select', required: true, col: 'full',
            options: C.sortBy(patients(), 'code').map(function (p) { return { value: p.code, label: p.code + ' — ' + p.nom + ' ' + p.prenom }; }),
          },
          { name: 'date', label: 'Date', type: 'date', required: true },
          { name: 'type', label: 'Nature', type: 'select', required: true, options: ['Consultation', 'Hospitalisation', 'Laboratoire', 'Pharmacie', 'Soins à domicile'] },
          { name: 'montantTTC', label: 'Montant total (FCFA)', type: 'money', required: true, min: 0 },
          { name: 'montantPaye', label: 'Montant réglé (FCFA)', type: 'money', min: 0 },
          { name: 'modePaiement', label: 'Mode de règlement', type: 'select', required: true, options: D.MODES_PAIEMENT.slice(0, 4).map(function (m) { return { value: m.id, label: m.label }; }) },
        ];
      },
      onCreate: function () { return { date: C.iso(AUJ), type: 'Consultation', montantPaye: 0, modePaiement: 'especes' }; },
      transform: function (v) {
        var p = patients().filter(function (x) { return x.code === v.patientCode; })[0];
        if (p) {
          v.patientId = p.id; v.patient = p.nom + ' ' + p.prenom;
          var taux = carteValide(p) ? p.tauxPriseEnCharge : 0;
          v.assureur = taux ? p.assureur : null;
          v.tauxPriseEnCharge = taux;
          v.partAssurance = Math.round(v.montantTTC * taux / 100);
          v.partPatient = v.montantTTC - v.partAssurance;
        } else {
          v.partAssurance = 0; v.partPatient = v.montantTTC; v.tauxPriseEnCharge = 0;
        }
        v.montantHT = v.montantTTC;
        v.montantPaye = Math.min(Number(v.montantPaye) || 0, v.partPatient);
        v.reliquat = v.partPatient - v.montantPaye;
        v.statutPaiement = v.reliquat <= 0 ? 'soldee' : (v.montantPaye > 0 ? 'partielle' : 'impayee');
        if (!v.numero) {
          var prefixeCree = 'FN-' + String(v.date || C.iso(C.aujourdhui())).slice(0, 4) + '-';
          v.numero = prefixeCree + C.pad(rangSerieFactures(prefixeCree), 5);
        }
        if (!v.statutMecef) v.statutMecef = 'en_attente';
        return v;
      },
      filters: [
        { name: 'statutPaiement', label: 'Règlement', options: [{ value: 'soldee', label: 'Soldée' }, { value: 'partielle', label: 'Partielle' }, { value: 'impayee', label: 'Impayée' }] },
        { name: 'type', label: 'Nature', options: ['Consultation', 'Hospitalisation', 'Laboratoire', 'Pharmacie', 'Soins à domicile'] },
        { name: 'statutMecef', label: 'MECeF', options: PR.mecef.ETATS.map(function (e) { return { value: e.stocke, label: e.libelle }; }) },
        {
          name: 'assurance', label: 'Couverture',
          options: [{ value: 'oui', label: 'Avec assurance' }, { value: 'non', label: 'Sans assurance' }],
          match: function (f, v) { return v === 'oui' ? !!f.assureur : !f.assureur; },
        },
      ],
      kpis: function (rows) {
        return [
          { label: 'Factures', value: C.num(rows.length), icon: 'receipt', tone: 'navy' },
          { label: 'Chiffre d’affaires', value: C.money(C.sum(rows, 'montantTTC')), icon: 'trending-up', tone: 'info' },
          { label: 'Encaissé', value: C.money(C.sum(rows, 'montantPaye')), icon: 'banknote', tone: 'success' },
          { label: 'Reste à recouvrer', value: C.money(C.sum(rows, 'reliquat')), icon: 'hand-coins', tone: 'warning' },
        ];
      },
      detail: detailFacture,
      etat: function (f) { etatFacture(f, { proforma: !!f.proforma }); },
    }),
  });

  /* ==========================================================================
   * FACTURES PRO-FORMA
   * ======================================================================== */
  global.SIGH.screen('m8-proforma', {
    title: 'Factures pro-forma',
    description: 'Estimations remises au patient ou à l’assureur avant réalisation des prestations.',
    regle: 'La facture pro-forma n’a <strong>aucune valeur fiscale</strong> : elle ne peut ni servir de justificatif comptable ni être transmise au dispositif MECeF.',
    render: function render(root) {
      var rows = factures().filter(function (f) { return f.proforma || String(f.numero).indexOf('PRO-') === 0; });
      var host = el('div.space-y-4');
      var PRC = global.SIGH.parcours;
      host.appendChild(K.note('<strong>Convertie en vente, une pro-forma se facture au prix du jour</strong>, l’écart avec son prix étant affiché (bouton « Prix à la conversion »), '
        + 'sauf pendant <strong>' + PRC.validiteProformaJours() + ' jours</strong> : dans ce délai le prix de la pro-forma est tenu. Cette durée est un réglage en base, <strong>à valider</strong> par la Direction (proposition : '
        + PRC.VALIDITE_PROFORMA_DEFAUT + ' jours).', { tone: 'info', icon: 'scale' }));

      host.appendChild(U.kpiGrid([
        { label: 'Pro-forma établies', value: C.num(rows.length), icon: 'file-text', tone: 'navy' },
        { label: 'Montant estimé', value: C.money(C.sum(rows, 'montantTTC')), icon: 'calculator', tone: 'info' },
        { label: 'Converties en facture', value: C.num(0), icon: 'file-check-2', tone: 'success' },
        { label: 'Factures normalisées', value: C.num(factures().length - rows.length), icon: 'file-badge', tone: 'neutral' },
      ]));

      host.appendChild(U.dataTable({
        title: 'Factures pro-forma', rows: rows, exportName: 'proforma', pageSize: 12,
        defaultSort: 'date', defaultDir: 'desc',
        emptyMessage: 'Aucune facture pro-forma établie.',
        emptyHint: 'Les pro-forma se créent depuis l’écran « Nouvelle facture ».',
        columns: [colNumero, colDateF, colPatientF,
          { key: 'type', label: 'Nature', render: function (f) { return U.badge(f.type, 'navy'); } },
          colMontant,
        ],
        onRowClick: function (f) { U.drawer({ title: f.numero, subtitle: f.patient, body: detailFacture(f), footer: [K.btn('Imprimer', { variant: 'primary', icon: 'printer', onclick: function () { etatFacture(f, { proforma: true }); } })] }); },
        rowActions: function (f) {
          return [K.iconBtn('printer', 'Imprimer', function () { etatFacture(f, { proforma: true }); }),
            K.iconBtn('scale', 'Prix à la conversion', function () { ecartConversion(f); })];
        },
        actions: [K.droits().editer ? K.lien('m8-facturation', 'Nouvelle pro-forma', { size: 'sm', variant: 'primary', icon: 'plus' }) : null,
          global.SIGH.parcours.peutDeciderTarif() ? K.btn('Durée de validité', { size: 'sm', icon: 'timer', onclick: function () { reglerValidite(rafraichir); } }) : null],
      }));
      function rafraichir() { C.clear(root); render(root); U.icons(root); }
      root.appendChild(host);
      return null;

      /* L'écart de prix d'une pro-forma à sa conversion, ligne par ligne, et la règle qui s'applique (durée de validité). */
      function ecartConversion(f) {
        var r = PRC.ecartProforma(f.id);
        if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
        var table = K.miniTable(['Ligne', 'Prix de la pro-forma', 'Prix du jour', 'Écart', 'Prix retenu'], r.lignes.map(function (l) {
          return [l.designation + (l.sansTarif ? ' (' + l.sansTarif + ')' : ''), C.money(l.ancien, false), l.nouveau == null ? '—' : C.money(l.nouveau, false), l.nouveau == null ? '—' : (l.ecart > 0 ? '+' : '') + C.money(l.ecart, false), C.money(l.retenu, false)];
        }));
        var mo = U.modal({
          title: 'Prix à la conversion : ' + r.numero, size: 'lg',
          body: el('div.space-y-3', { 'data-ecart-proforma': r.regle }, [
            K.note('Pro-forma du ' + C.dateFR(r.jourProforma) + ', conversion le ' + C.dateFR(r.jourConversion) + ' (' + r.ageJours + ' jour(s)). '
              + (r.regle === 'prix_de_la_proforma' ? 'Dans la durée de validité (' + r.validiteJours + ' jours) : le <strong>prix de la pro-forma est tenu</strong>, l’écart est affiché pour information.'
                : 'Au-delà de la durée de validité (' + r.validiteJours + ' jours) : la vente se facture au <strong>prix du jour</strong>, l’écart est affiché.'), { tone: r.regle === 'prix_de_la_proforma' ? 'info' : 'warning', icon: 'scale' }),
            table,
            el('p.text-sm.font-semibold.text-slate-800', { text: 'Écart total : ' + (r.ecartTotal > 0 ? '+' : '') + C.money(r.ecartTotal, false) }),
          ]),
          footer: [K.btn('Fermer', { onclick: function () { mo.close(); } })],
        });
        U.icons(document.body);
      }
      function reglerValidite(apres) {
        var fm = U.form([
          { name: 'jours', label: 'Durée de validité d’une pro-forma (jours)', type: 'number', required: true, min: 0, max: 365, col: 'full', help: 'Entier de 0 à 365. Valeur d’attente de ' + PRC.VALIDITE_PROFORMA_DEFAUT + ' jours : aucun document ne la fixe, à valider par la Direction.' },
          { name: 'motif', label: 'Motif (facultatif)', col: 'full' },
        ], { jours: PRC.validiteProformaJours() });
        var mo = U.modal({ title: 'Durée de validité d’une pro-forma', size: 'md', body: fm, footer: [
          K.btn('Annuler', { onclick: function () { mo.close(); } }),
          K.btn('Enregistrer', { variant: 'primary', icon: 'save', onclick: function () {
            var v = fm.collect(); if (!v) return;
            var r = PRC.definirValiditeProforma({ jours: v.jours, motif: v.motif });
            if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
            mo.close(); U.toast('Durée de validité réglée à ' + r.jours + ' jour(s).', { type: 'success' }); apres();
          } }),
        ] });
      }
    },
  });

  /* ==========================================================================
   * MODALITÉS DE VERSEMENT (lot PAIE-V2, Direction, 23/11/2026) : un ÉCRAN PROPRE, ouvert par le geste réservé `regler_modalites_versement` (`parGeste`)
   * --------------------------------------------------------------------------
   * Les types de versement, les modalités et les opérateurs de mobile money sont des PARAMÈTRES DE CLINIQUE (en base, datés, défaut semé « à valider »). Ils vivaient dans une carte de
   * l'écran « Paiements » que le caissier ouvre tous les jours : il y voyait un réglage qu'il ne peut pas faire. Un écran propre, ouvert par le seul geste, évite la carte morte et suit la
   * fiche RBAC (jamais une liste de rôles) ; les commandes (ajouter, modifier, archiver, réactiver) restent ABSENTES sans le droit, le moteur refuse aussi, un archivé ne se supprime pas.
   * ======================================================================== */
  global.SIGH.screen('m8-modalites-versement', {
    title: 'Modalités de versement',
    description: 'Types de versement, modalités (espèces, mobile money, TPE) et opérateurs de mobile money de la caisse : paramètres de clinique datés.',
    regle: 'Un réglage de <strong>clinique</strong> : chaque changement est une <strong>version datée</strong> (jamais une réécriture), avec son motif ; un code archivé n’est plus proposé à la saisie mais reste lisible sur les pièces passées '
      + '(rien ne se supprime). La dernière modalité proposée ne s’archive pas. Réservé au droit « Régler les modalités de versement de la caisse » ; un poste fileul ne règle pas (réglage posé à la mère).',
    render: function (root) {
      var host = el('div.space-y-4');
      function carteModalitesVersement() {
        var VS = global.SIGH.versements, jour = C.iso(C.aujourdhui()), peut = VS.peutRegler();
        var NOMS = { type: 'Types de versement', modalite: 'Modalités', operateur: 'Opérateurs de mobile money' };
        var corps = el('div.space-y-3', { 'data-modalites-versement': '' });
        D.FAMILLES_VERSEMENT.forEach(function (fam) {
          var vus = {}, lignes = [];
          D.versionsModalitesVersement(fam).forEach(function (r) { if (!vus[r.code]) { vus[r.code] = true; var v = D.modaliteVersementALaDate(fam, r.code, jour); if (v) lignes.push(v); } });
          var bloc = el('div', { 'data-famille-versement': fam }, [el('p.text-xs.font-bold.uppercase.text-navy-900', { text: NOMS[fam] })]);
          lignes.forEach(function (v) {
            var exig = fam === 'modalite' ? ' · compte ' + v.compte + (v.exigeOperateur ? ' · opérateur exigé' : '') + (v.exigeReference ? ' · référence exigée' : '') : '';
            bloc.appendChild(el('div.flex.items-center.justify-between.gap-2.border-b.border-slate-100.py-1', { 'data-modalite-code': v.code }, [
              el('span.text-sm', null, [el('span.font-semibold', { text: v.libelle }), ' (' + v.code + ')' + exig,
                v.actif === false ? U.badge('Archivée depuis le ' + C.dateFR(v.dateEffet || jour), 'neutral') : null,
                v.source && /valider/i.test(v.source) && !v.dateEffet ? U.badge('À valider', 'warning') : null]),
              peut ? el('span.flex.gap-1', null, [
                K.btn('Modifier', { size: 'sm', attrs: { 'data-modifier-modalite': v.code }, onclick: function () { ouvrir(fam, v); } }),
                v.actif === false ? K.btn('Réactiver', { size: 'sm', attrs: { 'data-reactiver-modalite': v.code }, onclick: function () { ouvrir(fam, Object.assign({}, v, { actif: true })); } })
                  : K.btn('Archiver', { size: 'sm', attrs: { 'data-archiver-modalite': v.code }, onclick: function () { archiver(fam, v); } }),
              ]) : null,
            ]));
          });
          if (peut) bloc.appendChild(el('div.mt-1', null, [K.btn('Ajouter', { size: 'sm', icon: 'plus', attrs: { 'data-ajouter-modalite': fam }, onclick: function () { ouvrir(fam, null); } })]));
          corps.appendChild(bloc);
        });
        if (!peut) corps.appendChild(K.note('Les modalités se règlent par un rôle qui détient le droit « Régler les modalités de versement de la caisse » : ' + global.SIGH.nav.rolesAvecGeste(VS.GESTE).map(function (r) { return global.SIGH.nav.ROLES[r] ? global.SIGH.nav.ROLES[r].label : r; }).join(', ') + '.', { tone: 'info', icon: 'lock' }));
        function archiver(fam, v) {
          var fm = U.form([
            { name: 'dateEffet', label: 'Archivée à partir du', type: 'date', required: true, value: jour },
            { name: 'motif', label: 'Motif', required: true, col: 'full' },
          ], { dateEffet: jour });
          var mo = U.modal({ title: 'Archiver « ' + v.libelle + ' »', subtitle: 'Elle reste lisible sur les pièces passées ; elle n’est plus proposée à la saisie.', size: 'md', body: fm, footer: [
            K.btn('Annuler', { onclick: function () { mo.close(); } }),
            K.btn('Archiver', { variant: 'primary', icon: 'archive', attrs: { 'data-confirmer-archivage': '' }, onclick: function () {
              var x = fm.collect(); if (!x) return;
              var r = VS.archiver({ famille: fam, code: v.code, dateEffet: x.dateEffet, motif: x.motif });
              if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste, duration: 9000 }); return; }
              mo.close(); U.toast('« ' + v.libelle + ' » archivée à partir du ' + C.dateFR(r.dateEffet) + '.', { type: 'success' }); global.SIGH.app.go('m8-modalites-versement');
            } }),
          ] });
        }
        function ouvrir(fam, v) {
          var champs = [
            { name: 'code', label: 'Code', required: true, readonly: !!v, help: 'Minuscules, chiffres et tiret bas (par exemple celtiis).' },
            { name: 'libelle', label: 'Libellé affiché au guichet', required: true },
          ];
          if (fam === 'modalite') {
            champs.push({ name: 'compte', label: 'Compte comptable de l’encaissement', required: true, help: 'Six chiffres : 571000 pour la caisse, 521000 pour la banque et le mobile money.' });
            champs.push({ name: 'exigeOperateur', label: 'Exige l’opérateur', type: 'checkbox' });
            champs.push({ name: 'exigeReference', label: 'Exige la référence de la transaction', type: 'checkbox' });
          }
          champs.push({ name: 'dateEffet', label: 'Date d’effet', type: 'date', required: true, value: jour });
          champs.push({ name: 'motif', label: 'Motif', required: true, col: 'full' });
          var fm = U.form(champs, Object.assign({ dateEffet: jour }, v || {}));
          var mo = U.modal({ title: (v ? 'Modifier « ' + v.libelle + ' »' : 'Ajouter : ' + NOMS[fam]), size: 'md', body: fm, footer: [
            K.btn('Annuler', { onclick: function () { mo.close(); } }),
            K.btn('Enregistrer', { variant: 'primary', icon: 'save', attrs: { 'data-enregistrer-modalite': '' }, onclick: function () {
              var x = fm.collect(); if (!x) return;
              var r = VS.definir(Object.assign({ famille: fam, actif: true }, x));
              if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste, duration: 9000 }); return; }
              mo.close(); U.toast('Nouvelle version enregistrée, à effet du ' + C.dateFR(r.dateEffet) + '.', { type: 'success' }); global.SIGH.app.go('m8-modalites-versement');
            } }),
          ] });
        }
        return U.card('Modalités de versement', corps);
      }
      host.appendChild(carteModalitesVersement());
      root.appendChild(host);
      return null;
    },
  });

  /* ==========================================================================
   * RAPPROCHEMENT MOBILE MONEY PAR LA RÉFÉRENCE (lot PAIE-V2, Direction, 23/11/2026, point 12) : ouvert par le geste réservé `rapprocher_mobile_money` (`parGeste`)
   * --------------------------------------------------------------------------
   * Les versements de mobile money par opérateur et par période, filtrés par référence ; le comptable POINTE chacun contre le relevé de l'opérateur qu'il SAISIT À LA MAIN (montant, référence,
   * date) : aucun appel à un opérateur. Le pointage est versionné et signé (`pointagesMobileMoney`), un écart est NOMMÉ en francs et motivé, rien ne se supprime.
   * ======================================================================== */
  global.SIGH.screen('m8-rapprochement-mobile-money', {
    title: 'Rapprochement mobile money',
    description: 'Versements de mobile money par opérateur et par période, rapprochés par leur référence du relevé de l’opérateur saisi à la main.',
    regle: 'Le rapprochement se fait <strong>à la main</strong> : le comptable recopie la ligne du <strong>relevé de l’opérateur</strong> (référence, montant, date) ; la clinique n’appelle aucun opérateur. Chaque pointage est une '
      + '<strong>version signée</strong> (qui, quand, sous quel rôle), jamais réécrite : « rapproché » quand le relevé égale le versement, « écart » nommé en francs (motif obligatoire) sinon ; un écart se régularise par un pointage suivant. '
      + 'Rien ne se supprime. Réservé au droit « Rapprocher le mobile money ».',
    render: function (root) {
      var RM = global.SIGH.rapprochementMM, VS = global.SIGH.versements, jour = C.iso(C.aujourdhui());
      var host = el('div.space-y-4'), zone = el('div.space-y-4');
      var selOp = el('select.select', { 'data-filtre-operateur': '' }, [el('option', { value: '' }, 'Tous les opérateurs')].concat(D.versionsModalitesVersement('operateur').reduce(function (a, r) { if (a.codes.indexOf(r.code) < 0) { a.codes.push(r.code); a.o.push(el('option', { value: r.code }, D.libelleModaliteVersement('operateur', r.code, jour))); } return a; }, { codes: [], o: [] }).o));
      var du = el('input.input', { type: 'date', 'data-filtre-du': '', value: C.iso(C.addDays(C.aujourdhui(), -30)) }), au = el('input.input', { type: 'date', 'data-filtre-au': '', value: jour });
      var ref = el('input.input', { type: 'search', placeholder: 'Référence de la transaction', 'data-filtre-reference': '' });
      var selEtat = el('select.select', { 'data-filtre-etat': '' }, [['', 'Tous les états'], ['a_rapprocher', 'À rapprocher'], ['rapproche', 'Rapprochés'], ['ecart', 'Écarts']].map(function (x) { return el('option', { value: x[0] }, x[1]); }));
      host.appendChild(el('div.card', null, el('div.card-body.grid.gap-3.sm\\:grid-cols-5', null, [
        el('div', null, [el('label.label', { text: 'Opérateur' }), selOp]), el('div', null, [el('label.label', { text: 'Du' }), du]), el('div', null, [el('label.label', { text: 'Au' }), au]),
        el('div', null, [el('label.label', { text: 'Référence' }), ref]), el('div', null, [el('label.label', { text: 'État' }), selEtat]),
      ])));
      host.appendChild(zone);
      [selOp, du, au, ref, selEtat].forEach(function (c) { c.addEventListener('input', afficher); c.addEventListener('change', afficher); });
      root.appendChild(host);
      afficher();
      return null;

      function afficher() {
        var rows = RM.versements({ operateur: selOp.value, du: du.value, au: au.value, reference: ref.value, etat: selEtat.value });
        var tot = RM.totaux(rows);
        C.clear(zone);
        zone.appendChild(U.kpiGrid([
          { label: 'Versements mobile money', value: C.num(rows.length), icon: 'smartphone', tone: 'navy' },
          { label: 'Montant', value: C.money(C.sum(rows.map(function (x) { return x.versement; }), 'montant')), icon: 'banknote', tone: 'info' },
          { label: 'À rapprocher', value: C.num(rows.filter(function (x) { return x.etat.code === 'a_rapprocher'; }).length), icon: 'clock', tone: 'warning' },
          { label: 'Écarts', value: C.num(rows.filter(function (x) { return x.etat.code === 'ecart'; }).length), icon: 'triangle-alert', tone: 'danger' },
        ]));
        zone.appendChild(el('div', { 'data-totaux-operateurs': '' }, U.card('Par opérateur', K.miniTable([
          { label: 'Opérateur', key: 'libelle' }, { label: 'Versements', align: 'right', key: 'nb' },
          { label: 'Montant', align: 'right', render: function (x) { return C.money(x.montant, false); } },
          { label: 'Rapprochés', align: 'right', key: 'rapproches' }, { label: 'Écarts', align: 'right', key: 'ecarts' }, { label: 'À rapprocher', align: 'right', key: 'aRapprocher' },
        ], tot, { empty: 'Aucun versement de mobile money sur cette sélection.' }))));
        zone.appendChild(U.dataTable({
          title: 'Versements de mobile money', rows: rows.map(function (x) { return Object.assign({ id: x.versement.id }, x.versement, { _etat: x.etat }); }), exportName: 'rapprochement-mobile-money', pageSize: 15,
          emptyMessage: 'Aucun versement de mobile money sur cette sélection.',
          columns: [
            { key: 'date', label: 'Jour', text: function (v) { return C.dateFR(v.date); }, render: function (v) { return C.dateFR(v.date); } },
            { key: 'operateurLibelle', label: 'Opérateur' },
            { key: 'referenceTransaction', label: 'Référence', render: function (v) { return el('span.font-mono', { text: v.referenceTransaction || '' }); } },
            { key: 'factureNumero', label: 'Pièce' },
            { key: 'montant', label: 'Montant versé', align: 'right', text: function (v) { return C.money(v.montant, false); }, render: function (v) { return C.money(v.montant, false); } },
            { key: '_etat', label: 'Rapprochement', text: function (v) { return v._etat.libelle; },
              render: function (v) { return el('span', { 'data-etat-rapprochement': v._etat.code }, U.badge(v._etat.libelle, v._etat.code === 'rapproche' ? 'success' : (v._etat.code === 'ecart' ? 'danger' : 'warning'))); } },
          ],
          rowActions: function (v) {
            /* Rapprocher est une ÉCRITURE réservée : la commande est ABSENTE sans le geste (jamais grisée), le moteur refuse aussi. Un versement rapproché ne se repointe pas. */
            if (!RM.peut() || v._etat.code === 'rapproche') return [];
            return [K.btn(v._etat.code === 'ecart' ? 'Régulariser' : 'Rapprocher', { size: 'sm', variant: 'primary', icon: 'check-check', attrs: { 'data-rapprocher': v.referenceTransaction || '' }, onclick: function () { pointer(v); } })];
          },
        }));
        U.icons(zone);
      }

      function pointer(v) {
        var fm = U.form([
          { name: 'releveReference', label: 'Référence au relevé de l’opérateur', required: true, help: 'À recopier du relevé : c’est elle qui rapproche. Versement : ' + (v.referenceTransaction || '') },
          { name: 'releveMontant', label: 'Montant au relevé (FCFA)', type: 'money', required: true, min: 1, help: 'Montant versé : ' + C.money(v.montant) },
          { name: 'releveDate', label: 'Date au relevé', type: 'date', required: true, value: C.iso(C.aujourdhui()) },
          { name: 'motif', label: 'Motif de l’écart (obligatoire s’il y en a un)', type: 'textarea', rows: 2, col: 'full' },
        ], { releveDate: C.iso(C.aujourdhui()) });
        var mo = U.modal({ title: 'Rapprocher ' + (v.operateurLibelle || '') + ' ' + (v.referenceTransaction || ''), subtitle: v.factureNumero + ' · ' + C.money(v.montant), size: 'md', body: fm, footer: [
          K.btn('Annuler', { onclick: function () { mo.close(); } }),
          K.btn('Signer le pointage', { variant: 'primary', icon: 'signature', attrs: { 'data-signer-pointage': '' }, onclick: function () {
            var x = fm.collect(); if (!x) return;
            var r = RM.pointer(Object.assign({ versementId: v.id }, x));
            if (!r.ok) { U.toast(r.code + ' : ' + r.motif, { type: 'error', detail: r.geste, duration: 9000 }); return; }
            mo.close();
            U.toast(r.etat === 'rapproche' ? 'Versement rapproché (version ' + r.version + ').' : 'Écart de ' + (r.ecart > 0 ? '+' : '') + C.money(r.ecart) + ' consigné (version ' + r.version + ').', { type: r.etat === 'rapproche' ? 'success' : 'warning' });
            afficher();
          } }),
        ] });
      }
    },
  });

  /* LOT PAIE-V / PAIE-V2 : la SAISIE de plusieurs versements, partagée par « Paiements » (reste dû de la pièce) et « Caisse » (total EXACT des prestations cochées, `o.cible`). Elle ne décide de
     rien : le moteur refuse (`PR.encaisser`). Rend { liste, recap, lire, ajouter, majRecap, nombre, premierMontant }. */
  function fabriqueSaisieVersements(o) {
    var VS = global.SIGH.versements, jour = C.iso(C.aujourdhui());
    var resteCalc = o.reste;
    var types = VS.actives('type', jour), modalites = VS.actives('modalite', jour), operateurs = VS.actives('operateur', jour);
        var liste = el('div.space-y-2', { 'data-versements': '' });
        var recap = el('div.rounded.border.border-slate-200.bg-slate-50.p-2.text-sm', { 'data-recap-versements': '' });
        var rangs = [];

        function optionsDe(rows, vide) {
          var o = vide ? [el('option', { value: '' }, vide)] : [];
          rows.forEach(function (r) { o.push(el('option', { value: r.code }, r.libelle)); });
          return o;
        }
        function lire() {
          return rangs.filter(function (r) { return !r.retire; }).map(function (r) {
            var v = { type: r.type.value, modalite: r.modalite.value, montant: r.montant.value === '' ? '' : Number(r.montant.value) };
            var m = VS.aLaDate('modalite', v.modalite, jour);
            if (m && m.exigeOperateur) v.operateur = r.operateur.value;
            if (r.reference.value.trim()) v.referenceTransaction = r.reference.value.trim();
            return v;
          });
        }
        function majRecap() {
          var saisis = lire(), total = saisis.reduce(function (n, v) { return n + (Number(v.montant) || 0); }, 0);
          var cible = o.cible ? o.cible() : null;
          var apres = (cible != null ? cible : resteCalc) - total;
          recap.innerHTML = '';
          recap.appendChild(el('p', { 'data-total-saisi': total }, 'Total saisi : ' + C.money(total)));
          if (cible != null) {
            recap.appendChild(el('p.font-semibold' + (apres !== 0 ? '.text-danger-600' : ''), { 'data-reste-apres': apres, 'data-ecart-lignes': apres },
              apres !== 0 ? 'Écart de ' + C.money(Math.abs(apres)) + ' avec les prestations cochées (' + C.money(cible) + ') : les versements doivent être égaux à leur total'
                : 'Les versements égalent le total des prestations cochées (' + C.money(cible) + ')'));
            return;
          }
          recap.appendChild(el('p.font-semibold' + (apres < 0 ? '.text-danger-600' : ''), { 'data-reste-apres': apres },
            apres < 0 ? 'Dépasse le dû de ' + C.money(-apres) : 'Reste dû après ces versements : ' + C.money(apres)));
          if (apres > 0 && total > 0) recap.appendChild(el('p.text-xs.text-slate-500', { text: 'Le reste se règle le jour même. Une prestation n’est exécutée que lorsque sa ligne est entièrement payée.' }));
        }
        function ajouter(init) {
          init = init || {};
          var r = { retire: false };
          r.type = el('select.select', { 'data-v-type': '' }, optionsDe(types));
          r.modalite = el('select.select', { 'data-v-modalite': '' }, optionsDe(modalites));
          r.operateur = el('select.select', { 'data-v-operateur': '' }, optionsDe(operateurs));
          r.reference = el('input.input', { type: 'text', 'data-v-reference': '', placeholder: 'Référence de la transaction' });
          r.montant = el('input.input', { type: 'number', min: 1, step: 1, 'data-v-montant': '', placeholder: 'Montant (FCFA)' });
          if (init.type) r.type.value = init.type;
          if (init.modalite) r.modalite.value = init.modalite;
          if (init.montant != null) r.montant.value = init.montant;
          var champOp = el('div', null, [el('label.label', { text: 'Opérateur' }), r.operateur]);
          var champRef = el('div', null, [el('label.label', { 'data-v-ref-label': '', text: 'Référence de la transaction' }), r.reference]);
          function majChamps() {
            var m = VS.aLaDate('modalite', r.modalite.value, jour) || {};
            champOp.style.display = m.exigeOperateur ? '' : 'none';
            champRef.querySelector('label').textContent = 'Référence de la transaction' + (m.exigeReference ? ' (obligatoire)' : ' (si elle existe)');
            majRecap();
          }
          r.modalite.addEventListener('change', majChamps);
          [r.type, r.operateur, r.reference, r.montant].forEach(function (c) { c.addEventListener('input', majRecap); c.addEventListener('change', majRecap); });
          var retirer = el('button.btn.btn-ghost.btn-sm', { type: 'button', 'data-v-retirer': '', title: 'Retirer ce versement' }, 'Retirer');
          r.ligne = el('div.grid.grid-cols-2.gap-2.rounded.border.border-slate-200.p-2', { 'data-versement-ligne': '' }, [
            el('div', null, [el('label.label', { text: 'Type' }), r.type]),
            el('div', null, [el('label.label', { text: 'Modalité' }), r.modalite]),
            champOp, champRef,
            el('div', null, [el('label.label', { text: 'Montant (FCFA)' }), r.montant]),
            el('div.flex.items-end', null, [retirer]),
          ]);
          retirer.addEventListener('click', function () {
            if (rangs.filter(function (x) { return !x.retire; }).length <= 1) return;
            r.retire = true; r.ligne.remove(); majRecap();
          });
          rangs.push(r); liste.appendChild(r.ligne); majChamps();
        }
        ajouter({ type: types.some(function (t) { return t.code === 'solde'; }) ? 'solde' : (types[0] && types[0].code), montant: (o.cible ? o.cible() : resteCalc) > 0 ? (o.cible ? o.cible() : resteCalc) : null });
    function premierMontant(v) { var u = rangs.filter(function (x) { return !x.retire; }); if (u.length === 1) { u[0].montant.value = v > 0 ? v : ''; majRecap(); } }
    return { liste: liste, recap: recap, lire: lire, ajouter: ajouter, majRecap: majRecap, nombre: function () { return rangs.filter(function (x) { return !x.retire; }).length; }, premierMontant: premierMontant };
  }



  /* ==========================================================================
   * PAIEMENTS
   * ======================================================================== */
  global.SIGH.screen('m8-paiements', {
    title: 'Paiements',
    description: 'Encaissements par espèces, terminal de paiement électronique, MTN Mobile Money et Moov Money.',
    regle: 'Écran de travail de la caisse : il ne crée pas de facture mais <strong>encaisse</strong> celles '
      + 'qui sont dues. Une facture se corrige depuis l’émission ou par un avoir — jamais par retouche '
      + 'd’un règlement déjà passé.',
    render: function (root) {
      var col = S.collection('factures', { module: 'M8', entite: 'Paiement' });
      var host = el('div.space-y-4');
      var table;

      /* LOT TARIF-FIX-2 : une pièce en attente de prix reste VISIBLE parmi celles à encaisser (son reste dû est non calculable, jamais absent). Les pièces dont le
         prix est désormais en vigueur à leur date se valorisent à l'ouverture de l'écran. */
      PR.valoriserEnAttente();
      function aRegler() { return factures().filter(function (f) { return f.reliquat > 0 || (f.enAttentePrix && f.statutPaiement !== 'soldee'); }); }

      /* Le RÉGLAGE de la clinique (en base, versionné par date, défaut semé « non ») : une pièce en attente de prix s'encaisse-t-elle en partie ? */
      var regP = PR.encaissementPartielALaDate(null);
      var nbAttente = factures().filter(function (f) { return f.enAttentePrix && f.statutPaiement !== 'soldee'; }).length;
      host.appendChild(el('div', { 'data-reglage-encaissement-partiel': regP.valeur }, [K.note('<strong>Pièces en attente de prix : ' + C.num(nbAttente) + '.</strong> '
        + (regP.partiel ? 'Réglage de la clinique : le reste de la pièce s’encaisse ; une ligne sans prix ne s’encaisse jamais.'
          : 'Réglage de la clinique : la pièce entière attend le prix (rien ne s’encaisse tant qu’une ligne est sans prix).')
        + ' En vigueur depuis le ' + C.dateFR(regP.dateEffet) + (regP.source ? ' (' + C.escapeHtml(regP.source) + ')' : '') + '.', { tone: nbAttente ? 'warning' : 'info', icon: 'scale' }),
        PR.peutDeciderTarif() ? K.btn('Régler l’encaissement partiel', { size: 'sm', icon: 'settings-2', onclick: reglerPartiel }) : null]));
      function reglerPartiel() {
        var fm = U.form([
          { name: 'valeur', label: 'Une pièce en attente de prix', type: 'select', required: true, col: 'full', options: [
            { value: 'non', label: 'Attend le prix en entier (rien ne s’encaisse)' }, { value: 'oui', label: 'S’encaisse pour le reste (la ligne sans prix attend)' }] },
          { name: 'dateEffet', label: 'Date d’effet', type: 'date', required: true, value: C.iso(C.aujourdhui()) },
          { name: 'motif', label: 'Motif', required: true, col: 'full' },
        ], { valeur: regP.valeur, dateEffet: C.iso(C.aujourdhui()) });
        var mo = U.modal({ title: 'Encaissement d’une pièce en attente de prix', size: 'md', body: fm, footer: [
          K.btn('Annuler', { onclick: function () { mo.close(); } }),
          K.btn('Enregistrer', { variant: 'primary', icon: 'save', onclick: function () {
            var v = fm.collect(); if (!v) return;
            var r = PR.definirEncaissementPartiel(v);
            if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
            mo.close(); U.toast('Réglage enregistré : nouvelle version à effet du ' + C.dateFR(r.dateEffet) + '.', { type: 'success' }); global.SIGH.app.go('m8-paiements');
          } }),
        ] });
      }


      host.appendChild(U.kpiGrid(D.MODES_PAIEMENT.slice(0, 4).map(function (m) {
        var f = factures().filter(function (x) { return x.modePaiement === m.id; });
        return { label: m.label, value: C.money(C.sum(f, 'montantPaye')), icon: m.icon, tone: 'navy', hint: C.num(f.length) + ' opération(s)' };
      })));

      host.appendChild(U.tabs([
        {
          id: 'aregler', label: 'À encaisser', badge: aRegler().length,
          render: function () {
            table = U.dataTable({
              rows: aRegler, exportName: 'factures-a-encaisser', pageSize: 12,
              defaultSort: 'date', defaultDir: 'desc',
              emptyMessage: 'Aucune facture en attente de règlement.',
              columns: [colNumero, colDateF, colPatientF, colMontant,
                { key: 'montantPaye', label: 'Déjà réglé', align: 'right', text: function (f) { return C.money(f.montantPaye, false); }, render: function (f) { return C.money(f.montantPaye, false); } },
                colReliquat, colStatutPaiement,
              ],
              rowActions: function (f) {
                /* Une pièce que le moteur refuserait d'encaisser (ligne sans prix) n'a PAS de commande « Encaisser » : le motif est dit à sa place. */
                var ep = PR.etatCaissePrix(f);
                if (!ep.encaissable) return [motifSansPrix(ep.refus)];
                return [K.commande('Encaisser', { size: 'sm', variant: 'primary', icon: 'banknote', onclick: function () { encaisser(f); } })];
              },
            });
            return table;
          },
        },
        {
          id: 'historique', label: 'Historique des règlements',
          render: function () {
            var payees = factures().filter(function (f) { return f.montantPaye > 0; });
            return U.dataTable({
              rows: payees, exportName: 'paiements', pageSize: 15,
              defaultSort: 'date', defaultDir: 'desc',
              filters: [{ name: 'modePaiement', label: 'Mode', options: D.MODES_PAIEMENT.map(function (m) { return { value: m.id, label: m.label }; }) }],
              columns: [colNumero, colDateF, colPatientF,
                {
                  key: 'modePaiement', label: 'Mode de règlement',
                  text: function (f) { return modeLabel(f.modePaiement); },
                  render: function (f) { return U.badge(modeLabel(f.modePaiement), 'navy'); },
                },
                { key: 'montantPaye', label: 'Montant réglé', align: 'right', text: function (f) { return C.money(f.montantPaye, false); }, render: function (f) { return el('span.font-semibold.text-success-700', { text: C.money(f.montantPaye, false) }); } },
                colReliquat, colStatutPaiement,
              ],
              rowActions: function (f) { return [K.iconBtn('printer', 'Reçu de paiement', function () { recu(f); })]; },
            });
          },
        },
      ]));
      root.appendChild(host);
      return null;

      function encaisser(f) {
        /* LOT PAIE-V (Direction, 20/11/2026) : autant de versements que nécessaire, de modes différents, saisis dans UNE fenêtre. Le reste dû se calcule en direct (jamais saisi) ;
           le moteur refuse un versement qui dépasse le dû, une modalité mobile money sans référence, une modalité archivée ; il ne règle que la part du PATIENT. */
        var VS = global.SIGH.versements, jour = C.iso(C.aujourdhui());
        var epf = PR.etatCaissePrix(f);
        var resteCalc = VS.reste(f);
        var S1 = fabriqueSaisieVersements({ reste: resteCalc });
        var liste = S1.liste, recap = S1.recap, lire = S1.lire, ajouter = S1.ajouter;

        var body = el('div.space-y-3', null, [
          U.descList([['Facture', f.numero], ['Patient', f.patient],
            ['Montant total', C.money(f.montantTTC)], ['Part patient', C.money(f.partPatient)],
            ['Déjà réglé', C.money(f.montantPaye)], ['Reste à payer', C.money(resteCalc)]], 'grid-cols-2'),
          f.assureur ? K.note('Seule la part du patient se règle en caisse : la part de l’assureur (' + C.money(f.partAssurance) + ') suit le circuit des règlements d’assureurs.', { tone: 'info', icon: 'shield-check' }) : null,
          liste,
          el('div', null, [K.btn('Ajouter un versement', { size: 'sm', icon: 'plus', attrs: { 'data-ajouter-versement': '' }, onclick: function () { ajouter({ type: 'solde' }); } })]),
          recap,
          el('div', null, [el('label.label', { text: 'Observation' }), el('textarea.textarea', { rows: 2, 'data-v-observation': '' })]),
        ].filter(Boolean));
        var observation = body.querySelector('[data-v-observation]');

        var m = U.modal({
          title: 'Encaissement', subtitle: f.numero + ' — ' + f.patient, size: 'lg', body: body,
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.commande('Valider les versements', {
              variant: 'primary', icon: 'check', attrs: { 'data-valider-versements': '' },
              onclick: function () {
                var saisis = lire();
                /* L'encaissement passe par le MOTEUR : lignes réglées, analyses et imagerie libérées, tâches d'aval ouvertes, base MECeF et ÉCRITURE comptable par versement. Un
                   refus nommé (au-delà du dû, référence absente, modalité archivée, part d'un assureur) n'écrit rien. Un encaissement ne s'annule pas : la correction passe par un avoir. */
                var r = PR.encaisser(f.id, { versements: saisis });
                if (r.refus) { U.toast(r.refus, { type: 'error', duration: 9000, detail: r.refusNomme && r.refusNomme.code }); return; }
                if (observation.value.trim()) S.collection('factures').update(f.id, { observationReglement: observation.value.trim() });
                m.close();
                if (table) table.refresh();
                annonceNormalisation(r.normalisation);
                U.toast('Encaissement de ' + C.money(r.montantRegle) + ' enregistré (' + r.versements.length + ' versement' + (r.versements.length > 1 ? 's' : '') + ').', {
                  type: 'success',
                  detail: (r.restantDu > 0 ? 'Reliquat de ' + C.money(r.restantDu) + '.' : 'Facture soldée.')
                    + (r.ecritures.length ? ' Une écriture comptable par versement, en brouillon.' : ''),
                });
                recu(r.facture, { versements: r.versements });
              },
            }),
          ],
        });
      }

      /**
       * Le reçu détaille les PRESTATIONS réglées, et celles qui restent dues.
       * C'est ce détail que la caisse et le patient réclamaient : savoir quel
       * examen précis a été payé, et lequel attend encore son règlement.
       */
      function recu(f, v) {
        /* LOT PAIE-V : le reçu DÉTAILLE les versements de la pièce (type, modalité, opérateur, référence, montant) ; « encaissé ce jour » est la somme du lot qui vient d'être saisi. */
        var versementsPiece = global.SIGH.versements.deLaPiece(f.id);
        var lotVerse = v && v.versements ? v.versements : null;
        var encaisseJour = lotVerse ? C.sum(lotVerse, 'montant') : (v && v.montant != null ? v.montant : (f.dernierReglement ? f.dernierReglement.montant : f.montantPaye));
        var referencesPiece = versementsPiece.filter(function (x) { return x.referenceTransaction; }).map(function (x) { return x.referenceTransaction; });
        var lignes = f.lignes || [];
        var payees = lignes.filter(function (l) { return l.statutPaiement === 'paye'; });
        var dues = lignes.filter(function (l) { return l.statutPaiement !== 'paye'; });
        var CATEGORIES = {
          analyse: 'Analyse', medicament: 'Médicament', acte: 'Acte',
          consultation: 'Consultation', hospitalisation: 'Hospitalisation',
        };
        function tableauLignes(rows) {
          return P.tableau([
            { label: 'Nature', value: function (l) { return CATEGORIES[l.categorie] || l.categorie || '—'; } },
            { label: 'Prestation', key: 'designation' },
            { label: 'Qté', align: 'right', somme: function (l) { return l.quantite || 1; },
              formatTotal: function (v) { return C.num(v); },
              value: function (l) { return C.num(l.quantite || 1); } },
            { label: 'P.U.', align: 'right', value: function (l) { return C.money(l.prixUnitaire, false); } },
            { label: 'Part assureur', align: 'right',
              somme: function (l) { return l.partAssureur || 0; },
              value: function (l) { return l.partAssureur ? C.money(l.partAssureur, false) : '—'; } },
            { label: 'À la charge du patient', align: 'right',
              somme: function (l) { return l.partPatient || 0; },
              value: function (l) { return C.money(l.partPatient, false); } },
          ], rows, { total: true, totalLabel: 'TOTAL' });
        }

        P.etat({
          titre: 'Reçu de paiement',
          sousTitre: f.numero,
          /* L'identité imprimée est celle de la date du versement. */
          date: (f.dernierReglement && f.dernierReglement.date) || C.iso(AUJ),
          cartouche: [['Facture', f.numero], ['Patient', f.patient], ['Dossier', f.patientCode],
            ['Date', C.dateFR(AUJ)], ['Mode de règlement', modeLabel(v && v.modePaiement ? v.modePaiement : f.modePaiement)],
            ['Encaissé par', (f.dernierReglement && f.dernierReglement.encaissePar) || S.currentUser()],
            ['Référence transaction', (v && v.reference) || referencesPiece.join(', ') || f.referenceTransaction || '—'],
            ['RCCM', C.identiteALaDate((f.dernierReglement && f.dernierReglement.date) || C.iso(AUJ)).rccm]],
          contenu: el('div.space-y-3', null, [
            versementsPiece.length ? el('div', { 'data-recu-versements': '' }, [
              el('p.text-\\[11px\\].font-bold.uppercase.text-navy-900', { text: 'Versements' }),
              P.tableau([
                { label: 'N°', value: function (x) { return String(x.rang); } },
                { label: 'Heure', value: function (x) { return String(x.horodatage || '').slice(11, 16); } },
                { label: 'Type', key: 'typeLibelle' },
                { label: 'Modalité', value: function (x) { return x.modaliteLibelle + (x.operateurLibelle ? ' (' + x.operateurLibelle + ')' : ''); } },
                { label: 'Référence', value: function (x) { return x.referenceTransaction || 'Sans référence'; } },
                { label: 'Montant', align: 'right', somme: function (x) { return x.montant || 0; }, value: function (x) { return C.money(x.montant, false); } },
              ], versementsPiece, { total: true, totalLabel: 'TOTAL VERSÉ' }),
            ]) : null,
            payees.length ? el('div', null, [
              el('p.text-\\[11px\\].font-bold.uppercase.text-navy-900', { text: 'Prestations réglées' }),
              tableauLignes(payees),
            ]) : null,
            !lignes.length ? P.tableau(
              [{ label: 'Rubrique', key: 'k' }, { label: 'Montant', key: 'v', align: 'right' }], [
                { k: 'Montant total de la facture', v: C.money(f.montantTTC, false) },
                { k: 'Part à la charge du patient', v: C.money(f.partPatient, false) },
                { k: 'Montant encaissé ce jour', v: C.money(encaisseJour, false) },
              ]) : null,
            dues.length ? el('div', null, [
              el('p.mt-3.text-\\[11px\\].font-bold.uppercase.text-danger-700', { text: 'Reste à régler' }),
              tableauLignes(dues),
              el('p.mt-1.text-\\[10px\\].italic', {
                text: 'Ces prestations ne sont pas exécutées tant qu’elles ne sont pas réglées. '
                  + 'Le patient peut revenir les acquitter : ce reçu en fait foi.',
              }),
            ]) : null,
            P.tableau([{ label: 'Rubrique', key: 'k' }, { label: 'Montant', key: 'v', align: 'right' }], [
              { k: 'Montant total de la facture', v: C.money(f.montantTTC, false) },
              f.partAssurance ? { k: 'Part assureur — ' + (f.assureur || ''), v: C.money(f.partAssurance, false) } : null,
              { k: 'Part à la charge du patient', v: C.money(f.partPatient, false) },
              { k: 'ENCAISSÉ CE JOUR', v: C.money(encaisseJour, false) },
              { k: 'Total réglé à ce jour', v: C.money(f.montantPaye, false) },
              { k: 'RESTE À PAYER', v: C.money(f.reliquat, false) },
            ].filter(Boolean)),
            el('p.mt-2.text-\\[10px\\]', {
              text: C.BRAND.formuleArrete + ' : ' + C.montantEnLettres(f.montantPaye || 0) + '.',
            }),
            el('p.mt-3.text-\\[10px\\].italic', {
              text: 'Reçu délivré par la caisse de la CLINIQUE NASSIERA TOO SARL. À conserver et à présenter '
                + 'au laboratoire et à la pharmacie.',
            }),
          ].filter(Boolean)),
          /* La signature du patient n'a pas lieu d'être : un encaissement est
             attesté par celui qui encaisse, pas par celui qui paie. */
          signatures: [{ role: 'Le Caissier', nom: (f.dernierReglement && f.dernierReglement.encaissePar) || '', mention: 'Signature et cachet' }],
        });
      }
    },
  });

  /* ==========================================================================
   * RELIQUATS
   * ======================================================================== */
  global.SIGH.screen('m8-reliquats', {
    title: 'Reliquats',
    description: 'Suivi des règlements différés et des écarts à régulariser, y compris par Mobile Money.',
    regle: 'Le reliquat est enregistré à l’ouverture puis régularisé au règlement différé. '
      + 'Le patient qui ne peut pas payer prend un <strong>engagement écrit</strong> chez le comptable, '
      + 'avec une date ou un échéancier. Faute de règlement, il bascule en <strong>client insolvable</strong> : '
      + 'la créance reste due et tracée, elle n’est jamais effacée.',
    render: function (root) {
      var rows = factures().filter(function (f) { return f.reliquat > 0; });
      var host = el('div.space-y-4');

      host.appendChild(U.kpiGrid([
        { label: 'Factures avec reliquat', value: C.num(rows.length), icon: 'hand-coins', tone: 'warning' },
        { label: 'Montant total des reliquats', value: C.money(C.sum(rows, 'reliquat')), icon: 'wallet', tone: 'danger' },
        { label: 'Reliquat moyen', value: C.money(rows.length ? C.sum(rows, 'reliquat') / rows.length : 0), icon: 'calculator', tone: 'neutral' },
        { label: 'Patients concernés', value: C.num(Object.keys(C.groupBy(rows, 'patientId')).length), icon: 'users', tone: 'info' },
      ]));

      host.appendChild(U.dataTable({
        title: 'Reliquats en cours', rows: rows, exportName: 'reliquats', pageSize: 15,
        defaultSort: 'reliquat', defaultDir: 'desc',
        emptyMessage: 'Aucun reliquat en cours : toutes les factures sont soldées.',
        filters: [{ name: 'type', label: 'Nature', options: ['Consultation', 'Hospitalisation', 'Laboratoire', 'Pharmacie', 'Soins à domicile'] }],
        columns: [colNumero, colDateF, colPatientF,
          { key: 'type', label: 'Nature' },
          colMontant,
          { key: 'montantPaye', label: 'Réglé', align: 'right', text: function (f) { return C.money(f.montantPaye, false); }, render: function (f) { return C.money(f.montantPaye, false); } },
          colReliquat,
          {
            key: 'anciennete', label: 'Ancienneté', align: 'right',
            value: function (f) { return C.daysBetween(f.date, AUJ); },
            render: function (f) {
              var j = C.daysBetween(f.date, AUJ);
              return el('span.num', { class: j > 60 ? 'font-semibold text-danger-600' : (j > 30 ? 'text-warning-600' : 'text-slate-600'), text: j + ' j' });
            },
          },
        ],
        actions: [K.droits().editer ? K.lien('m8-paiements', 'Encaisser un reliquat', { size: 'sm', variant: 'primary', icon: 'banknote' }) : null],
        onRowClick: function (f) { U.drawer({ title: f.numero, subtitle: f.patient, body: detailFacture(f) }); },
        rowActions: function (f) {
          return [
            /* Un engagement de paiement ENGAGE le patient : c'est une écriture,
               même si son libellé ne commence par aucun verbe. */
            K.commandeIcone('handshake', 'Engagement de paiement', function () { engagement(f); }),
            K.commandeIcone('user-round-x', 'Déclarer insolvable', function () { insolvable(f); }),
            K.iconBtn('printer', 'Imprimer la facture', function () { etatFacture(f, {}); }),
          ];
        },
      }));

      host.appendChild(K.charts([
        {
          title: 'Reliquats par ancienneté',
          render: function () {
            var tranches = [
              { label: 'Moins de 30 jours', min: 0, max: 30 },
              { label: '30 à 60 jours', min: 30, max: 60 },
              { label: '60 à 90 jours', min: 60, max: 90 },
              { label: 'Plus de 90 jours', min: 90, max: 99999 },
            ];
            return G.barres(tranches.map(function (t) { return t.label; }), [{
              label: 'Montant', color: G.TONES.orange,
              data: tranches.map(function (t) {
                return C.sum(rows.filter(function (f) {
                  var j = C.daysBetween(f.date, AUJ);
                  return j >= t.min && j < t.max;
                }), 'reliquat');
              }),
            }], { horizontal: true, height: 240 });
          },
        },
        {
          title: 'Reliquats par nature de prestation',
          render: function () {
            var g = C.groupBy(rows, 'type');
            var keys = Object.keys(g);
            return G.anneau(keys, keys.map(function (k) { return C.sum(g[k], 'reliquat'); }), { legend: 'bottom' });
          },
        },
      ]));
      root.appendChild(host);
      return null;

      /* --------------------------------------------------------------------
       * Engagement de paiement — le processus décrit par la Direction : le
       * patient qui ne peut pas régler prend un engagement écrit chez le
       * comptable, en une ou plusieurs tranches, avec une date.
       * ------------------------------------------------------------------ */
      function engagement(f) {
        var form = U.form([
          {
            name: 'modalite', label: 'Modalité', type: 'select', required: true,
            options: [{ value: 'unique', label: 'Règlement en une seule tranche' },
              { value: 'echeancier', label: 'Échéancier en plusieurs tranches' }],
          },
          { name: 'dateEngagement', label: 'Date de règlement promise', type: 'date', required: true, value: C.iso(C.addDays(AUJ, 30)) },
          { name: 'tranches', label: 'Nombre de tranches', type: 'number', min: 1, max: 12, value: 1 },
          { name: 'recuPar', label: 'Engagement reçu par', required: true, value: S.currentUser() },
          { name: 'observation', label: 'Observation', type: 'textarea', rows: 2, col: 'full' },
        ], {});

        var m = U.modal({
          title: 'Engagement de paiement', subtitle: f.patient + ' — ' + C.money(f.reliquat) + ' dus',
          size: 'lg',
          body: el('div.space-y-3', null, [
            U.descList([['Facture', f.numero], ['Patient', f.patient],
              ['Montant dû', C.money(f.reliquat)], ['Ancienneté', C.daysBetween(f.date, AUJ) + ' jours']]),
            form,
            K.note('L’engagement est <strong>écrit et signé</strong> : il vaut reconnaissance de dette. '
              + 'La créance reste inscrite jusqu’à son règlement effectif.', { tone: 'info' }),
          ]),
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Enregistrer et éditer', {
              variant: 'primary', icon: 'handshake',
              onclick: function () {
                var v = form.collect();
                if (!v) return;
                var res = S.collection('factures').update(f.id, {
                  engagement: {
                    date: v.dateEngagement, modalite: v.modalite,
                    tranches: v.modalite === 'echeancier' ? Number(v.tranches) || 1 : 1,
                    recuPar: v.recuPar, observation: v.observation,
                    prisLe: C.iso(AUJ), montant: f.reliquat,
                  },
                  insolvable: false,
                });
                m.close();
                U.toast('Engagement enregistré pour le ' + C.dateFR(v.dateEngagement) + '.', {
                  type: 'success', undo: function () { res.undo(); },
                });
                etatEngagement(S.collection('factures').get(f.id));
              },
            }),
          ],
        });
      }

      function etatEngagement(f) {
        var e = f.engagement || {};
        var lignes = [];
        var n = e.tranches || 1;
        var part = Math.round((e.montant || f.reliquat) / n);
        for (var i = 0; i < n; i++) {
          lignes.push({
            tranche: 'Tranche ' + (i + 1) + ' sur ' + n,
            echeance: C.dateFR(C.addDays(C.toDate(e.date), i * 30)),
            montant: C.money(i === n - 1 ? (e.montant || f.reliquat) - part * (n - 1) : part, false),
          });
        }
        P.etat({
          titre: 'Engagement de paiement',
          sousTitre: f.numero + ' — ' + f.patient,
          cartouche: [['Facture', f.numero], ['Patient', f.patient],
            ['Dossier', f.patientCode || '—'], ['Montant dû', C.money(e.montant || f.reliquat)],
            ['Modalité', e.modalite === 'echeancier' ? 'Échéancier' : 'Tranche unique'],
            ['Reçu par', e.recuPar || '—']],
          contenu: el('div.space-y-3', null, [
            el('p.text-\[10px\].leading-relaxed.text-slate-700', {
              text: 'Je soussigné(e) ' + f.patient + ', reconnais devoir à la Clinique NASSIERA TOO la somme de '
                + C.montantEnLettres(e.montant || f.reliquat) + ', au titre de la facture ' + f.numero
                + ', et m’engage à en effectuer le règlement selon l’échéancier ci-dessous.',
            }),
            P.tableau([
              { label: 'Échéance', key: 'tranche' },
              { label: 'Date promise', key: 'echeance' },
              { label: 'Montant', key: 'montant', align: 'right', somme: true },
            ], lignes, { total: true }),
            e.observation ? el('p.mt-2.text-\[10px\].text-slate-600', { text: 'Observation : ' + e.observation }) : null,
          ]),
          signatures: [{ role: 'Le patient', nom: f.patient, mention: 'Lu et approuvé' },
            { role: 'Le comptable', nom: e.recuPar || '' }],
        });
      }

      /* Faute de règlement, la créance bascule en client insolvable : elle
         reste due et tracée, rien n'est effacé. */
      function insolvable(f) {
        U.confirm({
          title: 'Déclarer ' + f.patient + ' insolvable ?',
          message: 'La créance de ' + C.money(f.reliquat) + ' reste inscrite et due : la déclaration ne l’efface pas. '
            + 'Elle signale que le recouvrement amiable a échoué et que le dossier passe au traitement contentieux. '
            + 'L’opération est journalisée.',
          confirmLabel: 'Déclarer insolvable', danger: true, requireMotif: true,
        }).then(function (r) {
          if (!r) return;
          var res = S.collection('factures').update(f.id, {
            insolvable: true, motifInsolvabilite: r.motif, declareLe: C.iso(AUJ), declarePar: S.currentUser(),
          });
          U.toast(f.patient + ' déclaré(e) client insolvable.', {
            type: 'warning', detail: 'La créance de ' + C.money(f.reliquat) + ' reste due.',
            undo: function () { res.undo(); },
          });
        });
      }
    },
  });

  /* ==========================================================================
   * REMBOURSEMENTS & ANNULATIONS
   * ======================================================================== */
  global.SIGH.screen('m8-remboursements', {
    title: 'Remboursements & annulations',
    description: 'Traitement des remboursements de trop-perçus et des annulations de factures, avec motif obligatoire.',
    regle: 'Toute annulation ou tout remboursement est <strong>motivé et journalisé</strong>. L’annulation d’une facture normalisée déclenche l’émission d’un avoir MECeF.',
    render: function (root) {
      var col = S.collection('remboursements', { module: 'M8', entite: 'Remboursement' });
      var host = el('div.space-y-4');
      var table;

      host.appendChild(U.kpiGrid([
        { label: 'Opérations enregistrées', value: C.num(col.active().length), icon: 'undo-2', tone: 'navy' },
        { label: 'Remboursements', value: C.num(col.active().filter(function (r) { return r.nature === 'Remboursement'; }).length), icon: 'banknote', tone: 'warning' },
        { label: 'Annulations', value: C.num(col.active().filter(function (r) { return r.nature === 'Annulation'; }).length), icon: 'file-x', tone: 'danger' },
        { label: 'Montant total', value: C.money(C.sum(col.active(), 'montant')), icon: 'wallet', tone: 'info' },
      ]));

      table = U.dataTable({
        title: 'Remboursements et annulations',
        rows: function () { return col.active(); },
        exportName: 'remboursements-annulations', pageSize: 12,
        defaultSort: 'date', defaultDir: 'desc',
        emptyMessage: 'Aucun remboursement ni annulation enregistré.',
        actions: [K.commande('Nouvelle opération', { variant: 'primary', size: 'sm', icon: 'plus', onclick: function () { ouvrir(); } })],
        filters: [{ name: 'nature', label: 'Nature', options: ['Remboursement', 'Annulation'] }],
        columns: [
          { key: 'reference', label: 'N°', nowrap: true, render: function (r) { return el('span.font-mono.text-xs', { text: r.reference }); } },
          { key: 'date', label: 'Date', nowrap: true, text: function (r) { return C.dateFR(r.date); }, render: function (r) { return C.dateFR(r.date); } },
          { key: 'factureNumero', label: 'Facture', nowrap: true, render: function (r) { return el('span.font-mono.text-xs.text-slate-500', { text: r.factureNumero }); } },
          { key: 'patient', label: 'Patient' },
          { key: 'nature', label: 'Nature', render: function (r) { return U.badge(r.nature, r.nature === 'Annulation' ? 'danger' : 'warning'); } },
          { key: 'montant', label: 'Montant', align: 'right', text: function (r) { return C.money(r.montant, false); }, render: function (r) { return el('span.font-semibold', { text: C.money(r.montant, false) }); } },
          { key: 'motif', label: 'Motif' },
          { key: 'autorisePar', label: 'Autorisé par' },
        ],
        rowActions: function (r) { return [K.iconBtn('printer', 'Imprimer', function () { etat(r); })]; },
      });
      host.appendChild(table);
      root.appendChild(host);
      return null;

      function ouvrir() {
        var fs = factures().filter(function (f) { return f.montantPaye > 0 || f.statutPaiement !== 'impayee'; });
        var f = U.form([
          {
            name: 'factureId', label: 'Facture concernée', type: 'select', required: true, col: 'full',
            options: C.sortBy(fs, 'date', 'desc').slice(0, 200).map(function (x) {
              return { value: x.id, label: x.numero + ' — ' + x.patient + ' — ' + C.money(x.montantTTC) };
            }),
          },
          {
            name: 'nature', label: 'Nature de l’opération', type: 'select', required: true,
            options: ['Facture avoir', 'Remboursement', 'Annulation'],
            help: 'L’avoir corrige une facture déjà émise ; le remboursement rend un trop-perçu ; l’annulation retire la pièce.',
          },
          {
            name: 'motifAvoir', label: 'Cas de figure', type: 'select',
            options: [
              { value: 'erreur', label: 'Erreur de facturation' },
              { value: 'non_rendu', label: 'Service facturé mais non rendu' },
              { value: 'remboursement', label: 'Remboursement au patient' },
              { value: 'annulation', label: 'Annulation de la prestation' },
            ],
            help: 'Les quatre situations relevées par la Direction.',
          },
          {
            name: 'refacturation', label: 'Suite donnée', type: 'select',
            options: [
              { value: 'aucune', label: 'Aucune refacturation — le service n’est pas exécuté' },
              { value: 'refaire', label: 'Le service est refait et refacturé' },
            ],
            help: 'Un service non rendu peut être refait puis refacturé, ou ne donner lieu à rien.',
          },
          { name: 'date', label: 'Date', type: 'date', required: true, value: C.iso(AUJ) },
          { name: 'montant', label: 'Montant (FCFA)', type: 'money', required: true, min: 1 },
          { name: 'motif', label: 'Motif', type: 'textarea', rows: 2, required: true, col: 'full', help: 'Obligatoire — consigné au journal d’audit.' },
          { name: 'autorisePar', label: 'Autorisé par', required: true, value: S.currentUser() },
        ], {});

        var m = U.modal({
          title: 'Remboursement ou annulation', size: 'lg', body: f,
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Enregistrer', {
              variant: 'danger', icon: 'undo-2',
              onclick: function () {
                var v = f.collect();
                if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
                /* E10 (corrigé le 31/10/2026) : un remboursement, un avoir ou une annulation de 0 FCFA ne corrige rien, et le `min: 1` du
                   champ n'est pas un contrôle (la valeur 0 passait). Le refus est NOMMÉ. */
                if (!(Number(v.montant) > 0)) {
                  U.toast('Opération refusée.', { type: 'error', detail: 'Le montant doit être strictement supérieur à 0 FCFA.' });
                  return;
                }
                var fac = factures().filter(function (x) { return x.id === v.factureId; })[0];
                if (fac) { v.factureNumero = fac.numero; v.patient = fac.patient; v.patientCode = fac.patientCode; }
                v.reference = referenceSuivante('RB-', 5, col.all()); /* série lue sur les opérations existantes (E8) */
                var avoirEmis = null;
                if (v.nature === 'Facture avoir') {
                  /* B10 (31/10/2026) : UN SEUL canal d'avoir. La nature « Facture avoir » n'écrit plus une pièce négative dans
                     `factures` : elle APPELLE le moteur `PR.emettreAvoir` (collection `avoirs`, plafond cumulé, ligne nommée,
                     contre-passation en brouillon, registre MECeF). Une facture ne se réécrit pas ; l'opération garde le lien. */
                  if (!fac) { U.toast('Choisir la facture concernée.', { type: 'error' }); return; }
                  var MOTIFS_ENGINE = { erreur: 'Erreur de facturation', non_rendu: 'Prestation non réalisée',
                    remboursement: 'Autre (préciser en observations)', annulation: 'Prestation non réalisée' };
                  var motifMoteur = MOTIFS_ENGINE[v.motifAvoir] || 'Autre (préciser en observations)';
                  var emis = PR.emettreAvoir(fac.id, {
                    date: v.date,
                    lignes: [{ designation: 'Avoir sur facture ' + fac.numero + ' : ' + (v.motif || motifMoteur), montant: Number(v.montant) }],
                    motif: motifMoteur,
                    observations: v.motif,
                    remboursement: v.motifAvoir === 'remboursement' ? 'especes' : 'creance',
                    origine: 'caisse',
                  });
                  if (emis.erreur) { U.toast('Avoir refusé.', { type: 'error', detail: emis.erreur, duration: 9000 }); return; }
                  avoirEmis = emis.record;
                  v.avoirId = avoirEmis.id;
                  v.avoirNumero = avoirEmis.reference;
                }
                var res = col.insert(v);
                var majF = null;
                if (v.nature === 'Annulation' && fac) {
                  majF = S.collection('factures').update(fac.id, { statutPaiement: 'impayee', statutMecef: 'rejete', annulee: true });
                }
                m.close(); table.refresh();
                U.toast(v.nature + ' de ' + C.money(v.montant) + ' enregistré(e).', {
                  type: 'success',
                  undo: function () { res.undo(); if (majF) majF.undo(); if (avoirEmis) PR.retirerAvoir(avoirEmis.id); table.refresh(); },
                });
              },
            }),
          ],
        });
      }

      function etat(r) {
        P.etat({
          titre: r.nature === 'Annulation' ? 'Avis d’annulation de facture' : 'Attestation de remboursement',
          sousTitre: r.reference,
          cartouche: [['Référence', r.reference], ['Date', C.dateFR(r.date)],
            ['Facture concernée', r.factureNumero], ['Patient', r.patient],
            ['Montant', C.money(r.montant)], ['Autorisé par', r.autorisePar]],
          contenu: el('div.space-y-3', null, [
            P.tableau([{ label: 'Rubrique', key: 'k' }, { label: 'Information', key: 'v' }], [
              { k: 'Nature de l’opération', v: r.nature },
              { k: 'Facture concernée', v: r.factureNumero },
              { k: 'Montant', v: C.money(r.montant) },
              { k: 'Motif', v: r.motif },
            ]),
            r.nature === 'Annulation'
              ? el('p.mt-3.text-\\[10px\\].italic', { text: 'Cette annulation donne lieu à l’émission d’un avoir transmis au dispositif MECeF.' })
              : null,
          ]),
          signatures: [{ role: 'Le Caissier' }, { role: 'La Directrice Administrative', nom: r.autorisePar }],
        });
      }
    },
  });

  /* ==========================================================================
   * ÉTAT DE CAISSE JOURNALIER
   * ======================================================================== */
  global.SIGH.screen('m8-caisse', {
    title: 'État de caisse journalier',
    description: 'Arrêté de caisse : encaissements du jour ventilés par mode de règlement et par nature de prestation.',
    regle: 'L’arrêté journalier est un <strong>état calculé</strong> : il découle des paiements et ne se saisit pas. '
      + 'La <strong>file d’attente</strong>, en revanche, se traite ici : chaque prescription encaissée débloque '
      + 'aussitôt la délivrance des médicaments et le prélèvement au laboratoire.',
    actions: function () {
      return [
        K.btn('Ordonnances', { icon: 'file-text', onclick: function () { global.SIGH.app.go('m2-ordonnances'); } }),
        K.btn('Nouvelle facture', { variant: 'primary', icon: 'plus', onclick: function () { global.SIGH.app.go('m8-facturation'); } }),
      ];
    },
    render: function (root) {
      var host = el('div.space-y-4');
      var dateSel = el('input.input.max-w-xs', { type: 'date', value: C.iso(AUJ) });
      var vue = el('div.space-y-4');

      /* --- Ce que les prescriptions du jour ont adressé à la caisse -------- */
      /* LOT TARIF-FIX-2 : les pièces dont le prix est désormais en vigueur à leur date se valorisent à l'ouverture de la caisse ; une pièce qui attend encore un
         prix n'a PAS de commande « Encaisser » (le moteur la refuserait) : le motif est dit à sa place. */
      PR.valoriserEnAttente();
      var file = K.fileAttente('encaissement', {
        titre: 'Prescriptions à encaisser',
        vide: 'Aucune prescription en attente de règlement.',
        icon: 'coins', action: 'Encaisser',
        onAction: function (tache, refresh) { encaisser(tache, refresh); },
        empechement: function (tache) {
          var fac = tache.factureId ? S.collection('factures').get(tache.factureId) : null;
          if (!fac) return null;
          var ep = PR.etatCaissePrix(fac);
          if (ep.encaissable) return null;
          return Object.assign({}, ep.refus, { titre: 'En attente de prix : ' + ep.manques.map(function (x) { return '« ' + x.code + ' » ' + (x.nature === 'prix_achat' ? 'prix à valoriser' : 'prix à définir'); }).join(', ') });
        },
      });
      host.appendChild(file);

      var CATEGORIES_LIGNE = {
        analyse: ['Analyse', 'flask-conical', 'navy'],
        medicament: ['Médicament', 'pill', 'success'],
        acte: ['Acte', 'stethoscope', 'info'],
        consultation: ['Consultation', 'user-round', 'info'],
        hospitalisation: ['Hospitalisation', 'bed', 'warning'],
      };

      function encaisser(tache, refresh) {
        var fac = S.collection('factures').get(tache.factureId);
        if (!fac) { U.toast('Facture introuvable.', { type: 'error' }); return; }
        /* LOT TARIF-FIX-2 : une ligne sans prix (encaissement du reste réglé par la clinique) est montrée, sans case : elle ne s'encaisse pas. */
        var sansPrix = (fac.lignes || []).filter(function (l) { return PR.ligneSansPrix(l) && l.statutPaiement !== 'paye'; });
        var lignes = (fac.lignes || []).filter(function (l) { return l.statutPaiement !== 'paye' && !PR.ligneSansPrix(l); });
        var deja = (fac.lignes || []).filter(function (l) { return l.statutPaiement === 'paye'; });

        /* Le caissier COCHE les prestations que le patient règle. Le total
           suit la sélection, et non l'inverse : c'est ce renversement qui fait
           qu'un paiement partiel libère exactement les examens payés. */
        var choisies = {};
        lignes.forEach(function (l) { choisies[l.id] = true; });

        var totalLigne = el('span.text-lg.font-bold.text-navy-900');
        var resteLigne = el('span.text-sm.text-slate-500');

        /* LOT PAIE-V2 (Direction, 23/11/2026, point 10) : PLUSIEURS versements, dont le total doit être EXACTEMENT celui des prestations cochées (jamais d'acompte non affecté ici). */
        var cibleCaisse = function () { return lignes.length ? C.sum(lignes.filter(function (l) { return choisies[l.id]; }), 'partPatient') : (fac.reliquat || 0); };
        var S2 = fabriqueSaisieVersements({ reste: cibleCaisse(), cible: cibleCaisse });

        var tableau = el('div.max-h-\[18rem\].overflow-auto.rounded-lg.border.border-slate-200');
        var t = el('table.tbl');
        t.appendChild(el('thead', null, el('tr', null, [
          el('th.w-10', { text: '' }),
          el('th', { text: 'Prestation' }),
          el('th.text-right', { text: 'Part assureur' }),
          el('th.text-right', { text: 'À payer' }),
        ])));
        var tb = el('tbody');

        lignes.forEach(function (l) {
          var tr = el('tr');
          var cb = el('input.checkbox', { type: 'checkbox' });
          cb.checked = true;
          cb.addEventListener('change', function () { choisies[l.id] = cb.checked; recalculer(); });
          tr.appendChild(el('td', null, cb));
          var cat = CATEGORIES_LIGNE[l.categorie] || [l.categorie, 'circle', 'neutral'];
          tr.appendChild(el('td', null, el('div.min-w-0', null, [
            el('p.truncate.text-sm.font-medium.text-slate-800', { text: l.designation }),
            el('p.text-xs.text-slate-400', {
              text: cat[0] + (l.quantite > 1 ? ' · ' + C.num(l.quantite) + ' × ' + C.money(l.prixUnitaire, false) : ''),
            }),
          ])));
          tr.appendChild(el('td.text-right.text-xs.text-slate-500', {
            text: l.partAssureur ? C.money(l.partAssureur, false) : '—',
          }));
          tr.appendChild(el('td.text-right.text-sm.font-semibold', { text: C.money(l.partPatient, false) }));
          tb.appendChild(tr);
        });
        sansPrix.forEach(function (l) {
          tb.appendChild(el('tr', { 'data-ligne-sans-prix': l.prixManquant.code }, [
            el('td', null, C.icon('triangle-alert', 'h-4 w-4 text-warning-600')),
            el('td', null, el('div.min-w-0', null, [
              el('p.truncate.text-sm.font-medium.text-slate-800', { text: l.designation }),
              el('p.text-xs.text-warning-700', { text: l.prixManquant.motif }),
            ])),
            el('td.text-right.text-xs.text-slate-500', { text: '—' }),
            el('td.text-right.text-xs.font-medium.text-warning-700', { text: l.prixManquant.nature === 'prix_achat' ? 'Prix à valoriser' : 'Prix à définir' }),
          ]));
        });
        t.appendChild(tb);
        tableau.appendChild(t);

        function selection() {
          return lignes.filter(function (l) { return choisies[l.id]; });
        }
        function recalculer() {
          var sel = selection();
          var total = C.sum(sel, 'partPatient');
          var reste = C.sum(lignes, 'partPatient') - total;
          totalLigne.textContent = C.money(total);
          if (S2) S2.premierMontant(total);
          resteLigne.textContent = reste > 0
            ? 'Reste dû après ce règlement : ' + C.money(reste) + ' — '
              + C.num(lignes.length - sel.length) + ' prestation(s) non réglée(s), non exécutable(s).'
            : 'La facture sera intégralement soldée.';
          if (sansPrix.length) resteLigne.textContent = (reste > 0 ? resteLigne.textContent + ' ' : '') + C.num(sansPrix.length) + ' prestation(s) sans prix restent dues (reste non calculable).';
        }

        var corps = el('div.space-y-3', null, [
          U.descList([
            ['Patient', fac.patient], ['Dossier', fac.patientCode],
            ['Prescription', tache.reference || '—'],
            ['Montant total', C.money(fac.montantTTC)],
            ['Part assureur', fac.assureur ? C.money(fac.partAssurance) + ' — ' + fac.assureur : 'Sans assurance'],
            ['Déjà réglé', deja.length ? C.money(C.sum(deja, 'partPatient')) + ' — ' + C.num(deja.length) + ' prestation(s)' : 'Rien'],
          ], 'grid-cols-2'),
          lignes.length ? K.note('<strong>Cocher les prestations que le patient règle.</strong> '
            + 'Seules les prestations réglées passent au laboratoire et à la pharmacie — un examen non payé '
            + 'reste en attente, nommément, et le patient pourra revenir l’acquitter.',
          { tone: 'info', icon: 'list-checks' }) : null,
          lignes.length ? tableau : K.note('Cette facture ne porte pas de lignes détaillées — pièce antérieure '
            + 'au règlement par prestation. L’encaissement portera sur le solde global.', { tone: 'warning' }),
          el('div.flex.flex-wrap.items-center.justify-between.gap-3.rounded-lg.bg-slate-50.p-3', null, [
            el('div', null, [
              el('p.text-xs.uppercase.tracking-wide.text-slate-500', { text: 'Montant à encaisser' }),
              totalLigne,
            ]),
            resteLigne,
          ]),
          S2.liste,
          el('div', null, [K.btn('Ajouter un versement', { size: 'sm', icon: 'plus', attrs: { 'data-ajouter-versement': '' }, onclick: function () { S2.ajouter({ type: 'solde' }); } })]),
          S2.recap,
        ].filter(Boolean));

        recalculer();

        var m = U.modal({
          title: 'Encaisser ' + (tache.reference || 'la prescription'), subtitle: fac.numero, size: 'xl', body: corps,
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            lignes.length ? K.btn('Tout cocher', {
              icon: 'check-check',
              onclick: function () {
                lignes.forEach(function (l) { choisies[l.id] = true; });
                [].forEach.call(tableau.querySelectorAll('input[type=checkbox]'), function (c) { c.checked = true; });
                recalculer();
              },
            }) : null,
            K.btn('Valider l’encaissement', {
              variant: 'primary', icon: 'check', attrs: { 'data-valider-encaissement-caisse': '' },
              onclick: function () {
                var sel = selection();
                if (lignes.length && !sel.length) {
                  U.toast('Aucune prestation cochée.', {
                    type: 'error', detail: 'Cocher au moins une prestation à régler.',
                  });
                  return;
                }
                var res;
                try {
                  res = PR.encaisser(fac.id, Object.assign({
                    versements: S2.lire(), utilisateur: S.currentUser(),
                  }, lignes.length ? { lignes: sel.map(function (l) { return l.id; }) } : { totalAttendu: fac.reliquat }));
                } catch (e) { U.toast('Encaissement impossible : ' + e.message, { type: 'error' }); return; }
                if (res.refus) { U.toast('Encaissement refusé.', { type: 'error', detail: res.refus, duration: 9000 }); return; }
                m.close();
                refresh();
                afficher();
                annonceNormalisation(res.normalisation);

                var suite = (res.demandesLiberees || []).length
                  ? C.num(res.demandesLiberees.length) + ' examen(s) transmis au laboratoire'
                  : null;
                var detail = [];
                if (suite) detail.push(suite);
                if (res.debloquees.indexOf('dispensation') !== -1) detail.push('pharmacie débloquée');
                if (res.restantDu > 0) detail.push('reste ' + C.money(res.restantDu) + ' à régler');

                U.toast('Encaissement validé — ' + C.money(res.montantRegle) + '.', {
                  type: 'success', duration: 9000,
                  detail: detail.join(' · ') || 'Aucune suite à débloquer.',
                });

                /* Le reçu est la pièce que le patient emporte : on la propose
                   immédiatement, elle nomme ce qui est payé et ce qui reste. */
                var mr = U.modal({
                  title: 'Reçu de paiement', subtitle: fac.numero, size: 'md',
                  body: el('div.space-y-3', null, [
                    U.descList([
                      ['Encaissé', C.money(res.montantRegle)],
                      ['Prestations réglées', C.num((res.lignesReglees || []).length)],
                      ['Reste à payer', C.money(res.restantDu)],
                      ['Examens transmis au laboratoire', C.num((res.demandesLiberees || []).length)],
                    ], 'grid-cols-2'),
                    res.restantDu > 0
                      ? K.note('Le patient conserve ce reçu : il nomme les prestations restant dues, '
                        + 'et lui permet de revenir les acquitter sans reprendre toute la facture.',
                      { tone: 'warning' })
                      : null,
                  ].filter(Boolean)),
                  footer: [
                    K.btn('Fermer', { onclick: function () { mr.close(); } }),
                    K.btn('Imprimer le reçu', {
                      variant: 'primary', icon: 'printer',
                      onclick: function () { recuCaisse(S.collection('factures').get(fac.id), res); },
                    }),
                  ],
                });
              },
            }),
          ].filter(Boolean),
        });
        U.icons(corps);
      }

      /** Le reçu de caisse, détaillé — même pièce que celle de la facturation. */
      function recuCaisse(f, res) {
        var lignes = f.lignes || [];
        var payees = lignes.filter(function (l) { return l.statutPaiement === 'paye'; });
        var dues = lignes.filter(function (l) { return l.statutPaiement !== 'paye'; });
        var CAT = { analyse: 'Analyse', medicament: 'Médicament', acte: 'Acte', consultation: 'Consultation' };
        function tab(rows) {
          return P.tableau([
            { label: 'Nature', value: function (l) { return CAT[l.categorie] || l.categorie || '—'; } },
            { label: 'Prestation', key: 'designation' },
            /* La quantité se totalise ; le PRIX UNITAIRE non — additionner des
               prix unitaires ne produit aucune grandeur. */
            { label: 'Qté', align: 'right', somme: function (l) { return l.quantite || 1; },
              formatTotal: function (v) { return C.num(v); },
              value: function (l) { return C.num(l.quantite || 1); } },
            { label: 'P.U.', align: 'right', value: function (l) { return C.money(l.prixUnitaire, false); } },
            { label: 'Part patient', align: 'right',
              somme: function (l) { return l.partPatient || 0; },
              value: function (l) { return C.money(l.partPatient, false); } },
          ], rows, { total: true, totalLabel: 'TOTAL' });
        }
        P.etat({
          titre: 'Reçu de paiement', sousTitre: f.numero,
          date: (f.dernierReglement && f.dernierReglement.date) || C.iso(AUJ),
          cartouche: [['Facture', f.numero], ['Patient', f.patient], ['Dossier', f.patientCode],
            ['Date', C.dateFR(AUJ)], ['Mode de règlement', (f.modePaiement || '—')],
            ['Encaissé par', (f.dernierReglement && f.dernierReglement.encaissePar) || S.currentUser()],
            ['RCCM', C.identiteALaDate((f.dernierReglement && f.dernierReglement.date) || C.iso(AUJ)).rccm]],
          contenu: el('div.space-y-3', null, [
            payees.length ? el('div', null, [
              el('p.text-\\[11px\\].font-bold.uppercase.text-navy-900', { text: 'Prestations réglées' }),
              tab(payees),
            ]) : null,
            dues.length ? el('div', null, [
              el('p.mt-3.text-\\[11px\\].font-bold.uppercase.text-danger-700', { text: 'Reste à régler' }),
              tab(dues),
              el('p.mt-1.text-\\[10px\\].italic', {
                text: 'Ces prestations ne sont pas exécutées tant qu’elles ne sont pas réglées.',
              }),
            ]) : null,
            el('p.mt-2.text-\\[10px\\]', {
              text: C.BRAND.formuleArrete + ' : ' + C.montantEnLettres(f.montantPaye || 0) + '.',
            }),
          ].filter(Boolean)),
          signatures: [{ role: 'Le Caissier', mention: 'Signature et cachet' }],
        });
      }

      /* Le détail d'une pièce, prestation par prestation : c'est ce que la
         Direction demande de pouvoir lire au guichet — « quel examen a été
         payé, on doit savoir ». */
      function detailPiece(f2) {
        if (!f2) return;
        var lignes = f2.lignes || [];
        var payees = lignes.filter(function (l) { return l.statutPaiement === 'paye'; });
        var dues = lignes.filter(function (l) { return l.statutPaiement !== 'paye'; });
        function tableau(rows, vide) {
          if (!rows.length) return el('p.text-sm.italic.text-slate-400', { text: vide });
          return K.miniTable(['Nature', 'Prestation', 'Qté', 'Part assureur', 'À la charge du patient'],
            rows.map(function (l) {
              var cat = CATEGORIES_LIGNE[l.categorie];
              return [cat ? cat[0] : (l.categorie || '—'), l.designation, C.num(l.quantite || 1),
                l.partAssureur ? C.money(l.partAssureur) : '—', C.money(l.partPatient)];
            }));
        }
        U.drawer({
          title: f2.numero + ' — ' + f2.patient,
          subtitle: C.dateFR(f2.date) + ' · ' + f2.type,
          body: el('div.space-y-4', null, [
            K.grid([
              ['Pièce', f2.numero], ['Patient', f2.patient + ' — ' + f2.patientCode],
              ['Total de la pièce', C.money(f2.montantTTC)],
              ['Part assureur', f2.partAssurance ? C.money(f2.partAssurance) : '—'],
              ['Part patient', C.money(f2.partPatient)],
              ['Encaissé', C.money(f2.montantPaye)],
              ['Reste dû', C.money(f2.reliquat)],
              ['Base MECeF', f2.baseMecef != null ? C.money(f2.baseMecef) : C.money(f2.montantPaye)],
            ]),
            K.section('Prestations réglées', tableau(payees, 'Aucune prestation réglée à ce jour.')),
            K.section('Reste à régler', tableau(dues, 'Tout est réglé.')),
            dues.length ? K.note('Ces prestations <strong>ne sont pas exécutées</strong> tant qu’elles ne '
              + 'sont pas réglées : le laboratoire et la pharmacie ne les voient pas. Le patient peut revenir '
              + 'les acquitter — le reçu en fait foi.', { tone: 'warning', icon: 'lock' }) : null,
          ].filter(Boolean)),
          footer: [K.btn('Réimprimer le reçu', { variant: 'primary', icon: 'printer',
            onclick: function () { recuCaisse(f2, null); } })],
        });
      }

      var barre = el('div.card');
      var bbody = el('div.card-body.flex.flex-wrap.items-end.gap-3');
      bbody.appendChild(el('div', null, [el('label.label', { text: 'Journée de caisse' }), dateSel]));
      bbody.appendChild(K.btn('Éditer l’arrêté de caisse', { variant: 'primary', icon: 'printer', onclick: function () { imprimer(); } }));
      barre.appendChild(bbody);
      host.appendChild(barre);
      host.appendChild(vue);

      dateSel.addEventListener('change', afficher);
      root.appendChild(host);
      afficher();
      return null;

      function duJourSel() {
        return factures().filter(function (f) { return C.iso(f.date) === dateSel.value; });
      }

      function afficher() {
        var f = duJourSel();
        C.clear(vue);

        vue.appendChild(U.kpiGrid([
          { label: 'Factures émises', value: C.num(f.length), icon: 'receipt', tone: 'navy' },
          { label: 'Chiffre d’affaires', value: C.money(C.sum(f, 'montantTTC')), icon: 'trending-up', tone: 'info' },
          { label: 'Total encaissé', value: C.money(C.sum(f, 'montantPaye')), icon: 'banknote', tone: 'success' },
          { label: 'Reliquats du jour', value: C.money(C.sum(f, 'reliquat')), icon: 'hand-coins', tone: 'warning' },
        ]));

        /* ====================================================================
         * REGISTRE DES PIÈCES DU JOUR
         * --------------------------------------------------------------------
         * Le patient revient avec son reçu : la caisse doit retrouver sa pièce,
         * voir ce qui a été réglé et ce qui reste, et REPRENDRE l'encaissement
         * là où il s'était arrêté. L'arrêté journalier ne le permet pas — c'est
         * un état agrégé.
         * ================================================================== */
        vue.appendChild(U.card('Pièces de la journée — reçus et reliquats',
          U.dataTable({
            rows: C.sortBy(f, 'date').reverse(),
            empty: 'Aucune pièce émise sur cette journée.',
            columns: [
              { key: 'numero', label: 'Pièce' },
              { key: 'patient', label: 'Patient',
                render: function (r) { return r.patient + ' — ' + r.patientCode; } },
              { key: 'type', label: 'Nature' },
              { key: 'detail', label: 'Prestations',
                render: function (r) {
                  var l = r.lignes || [];
                  if (!l.length) return el('span.text-xs.italic.text-slate-400', { text: 'sans détail' });
                  var payees = l.filter(function (x) { return x.statutPaiement === 'paye'; }).length;
                  return el('span.text-xs', {
                    text: payees + ' réglée(s) sur ' + l.length,
                    class: payees === l.length ? 'text-emerald-700' : 'text-amber-700',
                  });
                } },
              { key: 'montantTTC', label: 'Total', align: 'right',
                render: function (r) { return C.money(r.montantTTC); } },
              { key: 'montantPaye', label: 'Encaissé', align: 'right',
                render: function (r) { return C.money(r.montantPaye); } },
              { key: 'reliquat', label: 'Reste dû', align: 'right',
                render: function (r) {
                  /* LOT TARIF-FIX-2 : une pièce en attente de prix n'est pas « soldée » : son reste dû est non calculable. */
                  if (r.enAttentePrix && r.statutPaiement !== 'soldee') return el('span.text-xs.font-medium.text-warning-700', { text: 'Non calculable' });
                  return r.reliquat > 0
                    ? el('span.font-semibold.text-amber-700', { text: C.money(r.reliquat) })
                    : U.badge('soldée', 'success');
                } },
            ],
            rowActions: function (r) {
              var actes = [K.iconBtn('printer', 'Réimprimer le reçu détaillé', function () {
                recuCaisse(S.collection('factures').get(r.id), null);
              })];
              /* Reprendre l'encaissement : c'est la demande exacte de la
                 Direction pour le patient qui revient. */
              /* LOT TARIF-FIX-2 : une pièce en attente de prix ne propose « Encaisser le reste » que si le moteur l'accepterait (réglage de la clinique). */
              if ((r.reliquat > 0 || (r.enAttentePrix && r.statutPaiement !== 'soldee' && PR.etatCaissePrix(r).encaissable)) && K.droits('M8').editer) {
                actes.push(K.btn('Encaisser le reste', {
                  variant: 'primary', size: 'sm', icon: 'coins',
                  onclick: function () {
                    encaisser({ factureId: r.id }, afficher);
                  },
                }));
              }
              actes.push(K.iconBtn('eye', 'Voir le détail des prestations', function () {
                detailPiece(S.collection('factures').get(r.id));
              }));
              return actes;
            },
          })));

        /* LOT PAIE-V2 (Direction, 23/11/2026, point 11) : l'encaissé du jour par MODALITÉ et par OPÉRATEUR de mobile money, lu sur les VERSEMENTS (une pièce mixte est ventilée par ses versements).
           Une pièce réglée avant le lot, sans fiche de versement, est DITE « non ventilée » (modalité non calculable, jamais zéro). Export par le moteur commun des tableaux (`exporter_donnees`). */
        var vent = global.SIGH.versements.ventilation(dateSel.value);
        var lignesVent = vent.modalites.map(function (x) { return { rubrique: x.libelle, famille: 'Modalité', nb: x.nb, montant: x.montant }; })
          .concat(vent.operateurs.map(function (x) { return { rubrique: x.libelle, famille: 'Opérateur de mobile money', nb: x.nb, montant: x.montant }; }));
        vue.appendChild(el('div', { 'data-ventilation-modalites': '', 'data-total-versements': vent.total, 'data-non-ventile': vent.nonVentile.nb }, [
          U.dataTable({
            title: 'Encaissé du ' + C.dateFR(dateSel.value) + ' par modalité et par opérateur (versements)', rows: lignesVent, exportName: 'caisse-modalites-' + dateSel.value, pageSize: 15,
            emptyMessage: 'Aucun versement enregistré ce jour.',
            columns: [
              { key: 'famille', label: 'Ventilation' },
              { key: 'rubrique', label: 'Modalité ou opérateur' },
              { key: 'nb', label: 'Versements', align: 'right', text: function (x) { return String(x.nb); } },
              { key: 'montant', label: 'Montant reçu', align: 'right', text: function (x) { return C.money(x.montant, false); }, render: function (x) { return C.money(x.montant, false); } },
            ],
          }),
          K.note('<strong>Total des versements du jour : ' + C.money(vent.total) + '</strong> (' + C.num(vent.nb) + ' versement(s)).'
            + (vent.nonVentile.nb ? ' <strong>Non ventilé : ' + C.num(vent.nonVentile.nb) + ' pièce(s) réglées sans fiche de versement (pièces d’avant le lot) pour ' + C.money(vent.nonVentile.montant) + ' : leur modalité n’est pas calculable.</strong>' : ''), { tone: vent.nonVentile.nb ? 'warning' : 'info', icon: 'layers' }),
        ]));

        /* Ventilation par mode de règlement */
        var parMode = D.MODES_PAIEMENT.slice(0, 4).map(function (m) {
          var sel = f.filter(function (x) { return x.modePaiement === m.id; });
          return { mode: m.label, nb: sel.length, montant: C.sum(sel, 'montantPaye') };
        });
        vue.appendChild(U.card('Ventilation par mode de règlement', K.miniTable([
          { label: 'Mode de règlement', key: 'mode' },
          { label: 'Opérations', align: 'right', key: 'nb' },
          { label: 'Montant encaissé', align: 'right', render: function (x) { return C.money(x.montant, false); } },
        ], parMode)));

        /* Ventilation par nature */
        var g = C.groupBy(f, 'type');
        var parNature = Object.keys(g).map(function (k) {
          return { nature: k, nb: g[k].length, facture: C.sum(g[k], 'montantTTC'), encaisse: C.sum(g[k], 'montantPaye') };
        });
        vue.appendChild(U.card('Ventilation par nature de prestation', K.miniTable([
          { label: 'Nature', key: 'nature' },
          { label: 'Factures', align: 'right', key: 'nb' },
          { label: 'Facturé', align: 'right', render: function (x) { return C.money(x.facture, false); } },
          { label: 'Encaissé', align: 'right', render: function (x) { return C.money(x.encaisse, false); } },
        ], parNature, { empty: 'Aucune facture pour cette journée.' })));

        vue.appendChild(U.dataTable({
          title: 'Détail des factures du ' + C.dateFR(dateSel.value),
          rows: f, exportName: 'caisse-' + dateSel.value, pageSize: 15,
          emptyMessage: 'Aucune facture émise ce jour.',
          columns: [colNumero, colPatientF,
            { key: 'type', label: 'Nature' },
            colMontant,
            { key: 'montantPaye', label: 'Encaissé', align: 'right', text: function (x) { return C.money(x.montantPaye, false); }, render: function (x) { return C.money(x.montantPaye, false); } },
            { key: 'modePaiement', label: 'Mode', text: function (x) { return modeLabel(x.modePaiement); }, render: function (x) { return U.badge(modeLabel(x.modePaiement), 'navy'); } },
            colStatutPaiement,
          ],
        }));
        U.icons(vue);
      }

      function imprimer() {
        var f = duJourSel();
        var parMode = D.MODES_PAIEMENT.slice(0, 4).map(function (m) {
          var sel = f.filter(function (x) { return x.modePaiement === m.id; });
          return { mode: m.label, nb: sel.length, montant: C.money(C.sum(sel, 'montantPaye'), false) };
        });
        P.etat({
          titre: 'État de caisse journalier',
          sousTitre: 'Journée du ' + C.dateFR(dateSel.value),
          cartouche: [['Date', C.dateFR(dateSel.value)], ['Factures émises', C.num(f.length)],
            ['Chiffre d’affaires', C.money(C.sum(f, 'montantTTC'))],
            ['Total encaissé', C.money(C.sum(f, 'montantPaye'))],
            ['Reliquats', C.money(C.sum(f, 'reliquat'))],
            ['Caissier', S.currentUser()]],
          contenu: el('div.space-y-4', null, [
            el('div', null, [
              el('p.mb-1.text-\\[11px\\].font-bold.uppercase.text-navy-900', { text: 'Ventilation par mode de règlement' }),
              P.tableau([
                { label: 'Mode de règlement', key: 'mode' },
                { label: 'Opérations', key: 'nb', align: 'right' },
                { label: 'Montant', key: 'montant', align: 'right', somme: true },
              ], parMode, { total: true }),
            ]),
            el('div', null, [
              el('p.mb-1.mt-3.text-\\[11px\\].font-bold.uppercase.text-navy-900', { text: 'Encaissé par modalité et par opérateur (versements du jour)' }),
              P.tableau([
                { label: 'Ventilation', key: 'famille' }, { label: 'Modalité ou opérateur', key: 'rubrique' },
                { label: 'Versements', key: 'nb', align: 'right' }, { label: 'Montant', key: 'montant', align: 'right' },
              ], (function () { var v = global.SIGH.versements.ventilation(dateSel.value);
                var l = v.modalites.map(function (x) { return { famille: 'Modalité', rubrique: x.libelle, nb: x.nb, montant: C.money(x.montant, false) }; })
                  .concat(v.operateurs.map(function (x) { return { famille: 'Opérateur', rubrique: x.libelle, nb: x.nb, montant: C.money(x.montant, false) }; }));
                if (v.nonVentile.nb) l.push({ famille: 'Non ventilé', rubrique: v.nonVentile.nb + ' pièce(s) sans fiche de versement : modalité non calculable', nb: '', montant: C.money(v.nonVentile.montant, false) });
                return l; })()),
            ]),
            el('div', null, [
              el('p.mb-1.mt-3.text-\\[11px\\].font-bold.uppercase.text-navy-900', { text: 'Détail des factures' }),
              P.tableau([
                { label: 'N° facture', key: 'numero' },
                { label: 'Patient', key: 'patient' },
                { label: 'Nature', key: 'type' },
                { label: 'Montant', align: 'right', value: function (x) { return C.money(x.montantTTC, false); },
                  somme: function (x) { return x.montantTTC || 0; } },
                { label: 'Encaissé', align: 'right', value: function (x) { return C.money(x.montantPaye, false); },
                  somme: function (x) { return x.montantPaye || 0; } },
                { label: 'Reste', align: 'right', value: function (x) { return C.money(x.reliquat, false); },
                  somme: function (x) { return x.reliquat || 0; } },
              ], f, { total: true }),
            ]),
          ]),
          signatures: [{ role: 'Le Caissier', nom: S.currentUser() },
            { role: 'Le Comptable', nom: 'KASSA Augustin' },
            { role: 'La Directrice Administrative', nom: 'TAKI Alimatou' }],
        });
      }
    },
  });
  /* ==========================================================================
   * FACTURE D'AVOIR — le canal de correction d'une pièce émise (phase 5)
   * --------------------------------------------------------------------------
   * La cible des Instructions : « en cas d'erreur, ou d'opération démarrée
   * puis évacuation dans un autre centre alors que le patient a déjà payé une
   * partie ou tout ». Une pièce émise NE SE MODIFIE PAS et, depuis la phase 5,
   * ne s'annule plus à la caisse : l'avoir la CONTRE-PASSE — pièce numérotée,
   * lignes nommées, écriture inverse en brouillon, registre MECeF alimenté.
   *
   * UNE SEULE COLLECTION (`avoirs`, au socle) pour deux vues : la gestion ici,
   * le registre fiscal dans MECeF. Deux registres auraient divergé au premier
   * avoir.
   * ======================================================================== */
  function colAvoirs() {
    return S.collection('avoirs', { module: 'M8', entite: 'facture d\u2019avoir', prefix: 'AVR' });
  }

  var MOTIFS_AVOIR = ['Erreur de facturation', 'Interruption de soins',
    'Évacuation vers un autre centre', 'Prestation non réalisée', 'Autre (préciser en observations)'];

  var referenceSuivante = C.referenceSuivante;   /* le moteur de série vit au socle (core.js) : mecef.js s'en sert aussi */

  /** LE MOTEUR D'ÉMISSION VIT AU SOCLE (`PR.emettreAvoir`, parcours.js) depuis le 31/10/2026 : l'écran de facturation (nature
      « Facture avoir »), l'avoir MECeF et cet écran l'appellent, sur une seule collection `avoirs` (décision B10). */
  function emettreAvoir(factureId, params) { return PR.emettreAvoir(factureId, params); }
  function referenceAvoir(date) { return PR.referenceAvoir(date); }
  /* Exposé pour la sonde fonctionnelle : le scénario appelle le moteur, pas une copie de sa logique. */
  global.SIGH.emettreAvoir = emettreAvoir;

  global.SIGH.screen('m8-facture-avoir', {
    title: 'Factures d\u2019avoir',
    description: 'Contre-passation d\u2019une pièce émise : erreur, interruption de soins, évacuation après paiement.',
    regle: 'Une pièce émise <strong>ne se modifie ni ne se supprime</strong> — depuis la phase 5, la '
      + 'caisse n\u2019annule plus (matrice cible) : la correction passe par l\u2019<strong>avoir</strong>, '
      + 'pièce numérotée qui nomme ses lignes, contre-passe la recette <strong>en brouillon</strong> '
      + ' et alimente le registre MECeF. Une facture <strong>consolidée dans une mère émise</strong> '
      + 'est figée : l\u2019avoir est refusé en nommant la mère.',
    render: function (root) {
      var vue = el('div.space-y-4');
      root.appendChild(vue);
      afficher();
      return null;

      function afficher() {
        C.clear(vue);
        var rows = colAvoirs().active().filter(function (a) { return global.SIGH.exercice.dansExercice(a.date); });   /* suit l'exercice de la barre supérieure */
        var caisse = rows.filter(function (a) { return a.origine === 'caisse'; });

        vue.appendChild(U.kpiGrid([
          { label: 'Avoirs émis', value: C.num(rows.length), icon: 'undo-2', tone: 'navy' },
          { label: 'Montant contre-passé', value: C.money(C.sum(rows, 'montant')), icon: 'wallet', tone: 'warning' },
          { label: 'Depuis la caisse', value: C.num(caisse.length), icon: 'receipt', tone: 'info',
            hint: 'le registre fiscal MECeF lit la même collection' },
          { label: 'Factures rectifiées', value: C.num(Object.keys(C.groupBy(rows, 'factureNumero')).length),
            icon: 'file-x', tone: 'neutral' },
        ]));

        vue.appendChild(U.dataTable({
          title: 'Registre des avoirs',
          rows: rows, exportName: 'factures-avoir', pageSize: 12, searchable: true,
          defaultSort: 'date', defaultDir: 'desc',
          emptyMessage: 'Aucun avoir émis.',
          emptyHint: 'Un avoir contre-passe une facture émise — erreur, interruption, évacuation.',
          actions: [K.commande('Émettre un avoir', {
            variant: 'primary', size: 'sm', icon: 'undo-2', onclick: ouvrirEmission,
          })].filter(Boolean),
          columns: [
            { key: 'reference', label: 'N° avoir', nowrap: true, render: function (a) { return el('span.font-mono.text-xs.font-semibold', { text: a.reference }); } },
            { key: 'date', label: 'Date', nowrap: true, text: function (a) { return C.dateFR(a.date); }, render: function (a) { return C.dateFR(a.date); } },
            { key: 'factureNumero', label: 'Facture rectifiée', nowrap: true, render: function (a) { return el('span.font-mono.text-xs', { text: a.factureNumero }); } },
            { key: 'patient', label: 'Client' },
            {
              key: 'montant', label: 'Montant', align: 'right',
              text: function (a) { return C.money(a.montant, false); },
              render: function (a) { return el('span.font-semibold.text-danger-600', { text: '\u2212 ' + C.money(a.montant, false) }); },
            },
            { key: 'motif', label: 'Motif' },
            {
              key: 'remboursement', label: 'Remboursement',
              text: function (a) { return a.remboursement === 'especes' ? 'Espèces' : 'Créance réduite'; },
              render: function (a) {
                return a.remboursement === 'especes'
                  ? U.badge('Espèces rendues', 'warning') : U.badge('Créance réduite', 'info');
              },
            },
            {
              key: 'origine', label: 'Origine',
              render: function (a) { return U.badge(a.origine === 'caisse' ? 'Caisse' : 'MECeF', a.origine === 'caisse' ? 'navy' : 'neutral'); },
            },
          ],
          onRowClick: consulter,
          rowActions: function (a) {
            return [
              K.iconBtn('eye', 'Consulter', function () { consulter(a); }),
              K.iconBtn('printer', 'Imprimer l\u2019avoir', function () { imprimer(a); }),
            ];
          },
        }));
        U.icons(vue);
      }

      function ouvrirEmission() {
        var candidates = C.sortBy(factures().filter(function (f) { return (f.montantTTC || 0) > 0; }),
          'date', 'desc').slice(0, 300);
        if (!candidates.length) { U.toast('Aucune facture à rectifier.', { type: 'warning' }); return; }

        var selFac = U.combo(candidates.map(function (f) {
          return { value: f.id, label: f.numero + ' — ' + (f.patient || 'Sans dossier'),
            detail: C.dateFR(f.date) + ' · ' + C.money(f.montantTTC, false) };
        }), { placeholder: 'Choisir la facture à rectifier', searchPlaceholder: 'Numéro, patient…' });

        var zoneLignes = el('div.mt-3');
        var cases = [];
        function dessinerLignes() {
          C.clear(zoneLignes);
          cases = [];
          var fac = candidates.filter(function (f) { return f.id === selFac.value; })[0];
          if (!fac) { zoneLignes.appendChild(el('p.text-xs.text-slate-400', { text: 'Choisir une facture pour voir ses lignes.' })); return; }
          if (!(fac.lignes || []).length) {
            zoneLignes.appendChild(K.note('Cette pièce ne porte pas de détail par ligne (génération '
              + 'antérieure) : l\u2019avoir portera son MONTANT TOTAL.', { tone: 'warning', icon: 'file-question' }));
            return;
          }
          zoneLignes.appendChild(el('p.label', { text: 'Lignes à contre-passer *' }));
          (fac.lignes || []).forEach(function (l) {
            var cb = el('input.checkbox', { type: 'checkbox' });
            cases.push({ cb: cb, ligne: l });
            zoneLignes.appendChild(el('label.flex.cursor-pointer.items-center.justify-between.gap-3.rounded-lg.border.border-slate-200.px-3.py-2.text-sm', null, [
              el('span.flex.items-center.gap-2', null, [cb, el('span', { text: l.designation })]),
              el('span.num.text-slate-600', { text: C.money(l.montant || l.prixUnitaire || 0, false) }),
            ]));
          });
          U.icons(zoneLignes);
        }
        selFac.addEventListener('change', dessinerLignes);
        dessinerLignes();

        var f2 = U.form([
          { name: 'motif', label: 'Motif de l\u2019avoir', type: 'select', required: true, options: MOTIFS_AVOIR },
          { name: 'remboursement', label: 'Suite donnée', type: 'select', required: true,
            options: [
              { value: 'especes', label: 'Rembourser en espèces (crédit caisse)' },
              { value: 'creance', label: 'Réduire la créance (crédit clients)' },
            ] },
          { name: 'observations', label: 'Observations', type: 'textarea', rows: 2, col: 'full' },
        ], { remboursement: 'creance' });

        var m = U.modal({
          title: 'Émettre une facture d\u2019avoir',
          subtitle: 'La pièce d\u2019origine reste intacte ; l\u2019avoir la contre-passe.',
          size: 'lg',
          body: el('div.space-y-3', null, [
            el('div', null, [el('label.label', { text: 'Facture à rectifier *' }), selFac]),
            zoneLignes, f2,
          ]),
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Émettre l\u2019avoir', {
              variant: 'primary', icon: 'undo-2',
              onclick: function () {
                var v = f2.collect(); if (!v) return;
                var fac = candidates.filter(function (f) { return f.id === selFac.value; })[0];
                if (!fac) { U.toast('Choisir la facture à rectifier.', { type: 'error' }); return; }
                var lignes;
                if (cases.length) {
                  lignes = cases.filter(function (x) { return x.cb.checked; }).map(function (x) {
                    return { designation: x.ligne.designation,
                      montant: Number(x.ligne.montant || x.ligne.prixUnitaire || 0) };
                  });
                } else {
                  lignes = [{ designation: 'Avoir total — ' + fac.numero, montant: Number(fac.montantTTC) || 0 }];
                }
                var res = emettreAvoir(fac.id, {
                  lignes: lignes, motif: v.motif,
                  remboursement: v.remboursement, observations: v.observations,
                });
                if (res.erreur) { U.toast('Avoir refusé.', { type: 'error', detail: res.erreur, duration: 9000 }); return; }
                m.close(); afficher();
                U.toast('Avoir ' + res.record.reference + ' émis.', {
                  type: 'success',
                  detail: '\u2212 ' + C.money(res.record.montant) + ' — contre-passation en brouillon.',
                });
                imprimer(res.record);
              },
            }),
          ],
        });
      }

      function consulter(a) {
        U.drawer({
          title: 'Avoir ' + a.reference,
          subtitle: a.factureNumero + ' — ' + (a.patient || ''),
          body: el('div.space-y-4', null, [
            U.descList([
              ['Référence', a.reference], ['Date', C.dateFR(a.date)],
              ['Facture rectifiée', a.factureNumero],
              ['Client', (a.patient || '—') + (a.patientCode ? ' — ' + a.patientCode : '')],
              ['Montant contre-passé', '\u2212 ' + C.money(a.montant)],
              ['Motif', a.motif || '—'],
              ['Suite donnée', a.remboursement === 'especes' ? 'Remboursé en espèces' : 'Créance réduite'],
              ['Registre MECeF', a.statutMecef === 'sans_objet' ? 'Sans objet (pièce non transmise)' : (a.statutMecef || '—')],
              ['Émis par', a.emisPar || '—'],
            ]),
            (a.lignesAnnulees || []).length
              ? K.section('Lignes contre-passées',
                K.miniTable(['Prestation', 'Montant'], a.lignesAnnulees.map(function (l) {
                  return [l.designation, '\u2212 ' + C.money(l.montant, false)];
                })))
              : null,
            K.note('Contre-passation en <strong>brouillon</strong> : débit 706 Prestations, crédit '
              + (a.remboursement === 'especes' ? '571 Caisse' : '411 Clients')
              + '. La validation comptable reste un geste humain.', { tone: 'info', icon: 'scale' }),
          ]),
          footer: [K.btn('Imprimer l\u2019avoir', { icon: 'printer', onclick: function () { imprimer(a); } })],
        });
      }

      function imprimer(a) {
        P.etat({
          titre: 'FACTURE D\u2019AVOIR',
          sousTitre: a.reference + ' — rectifie ' + a.factureNumero,
          filigrane: 'AVOIR',
          date: a.date,
          cartouche: [['N° avoir', a.reference], ['Date', C.dateFR(a.date)],
            ['Facture rectifiée', a.factureNumero],
            ['Client', a.patient || '—'], ['Motif', a.motif || '—'],
            ['Suite donnée', a.remboursement === 'especes' ? 'Remboursement en espèces' : 'Créance réduite']],
          contenu: el('div.space-y-3', null, [
            P.tableau([
              { label: 'Prestation contre-passée', value: function (l) { return l.designation; } },
              { label: 'Montant', align: 'right',
                value: function (l) { return '\u2212 ' + C.money(l.montant, false); },
                somme: function (l) { return -l.montant; } },
            ], a.lignesAnnulees || []),
            a.observations ? el('p.text-\[10px\].italic', { text: a.observations }) : null,
            el('p.mt-3.text-\[10px\]', { text: 'La présente pièce contre-passe la facture désignée '
              + 'ci-dessus, qui reste au registre. Écriture comptable en brouillon jusqu\u2019à validation.' }),
          ].filter(Boolean)),
          signatures: [{ role: 'Le Comptable' },
            { role: 'La Directrice de l\u2019Administration et des Finances', nom: 'TAKI Alimatou' }],
        });
      }
    },
  });

  /* ==========================================================================
   * FACTURES AUX TIERS PAYEURS (lot TIERS, Direction, 16/11/2026, section AQ point 36)
   * --------------------------------------------------------------------------
   * La vente normalisée DISTINCTE de la facture du patient : l'entreprise, l'assureur ou la convention qui prend un patient en charge reçoit SA facture (IFU de 13 chiffres et nom de
   * l'acheteur, AIB selon le barème daté ET la décision du comptable). Tout vit au moteur `SIGH.tiers` (socle) : l'écran n'a aucune règle. Les commandes d'écriture sont ABSENTES sans le
   * geste réservé de la fiche RBAC (`emettre_facture_tiers`, `corriger_facture_tiers`, `imputer_aib`), et le moteur refuse aussi.
   * ======================================================================== */
  global.SIGH.screen('m8-factures-tiers', {
    title: 'Factures aux tiers payeurs',
    description: 'Facture à l’entreprise, à l’assureur ou à la convention qui prend un patient en charge : pièce propre, IFU et nom de l’acheteur, AIB décidé par le comptable, règlements reçus et lettrage.',
    regle: 'Cette facture est <strong>distincte de la facture du patient</strong> : elle se rattache à des lignes de prestations prises en charge, la <strong>part restante du patient</strong> se facture séparément à la caisse. '
      + 'L’IFU (13 chiffres) et le nom de l’acheteur sont obligatoires et contrôlés avant toute écriture. <strong>Le logiciel propose le taux de l’AIB, le comptable décide</strong>. Une pièce émise ne se réécrit jamais : elle se corrige par un avoir.',
    render: function (root) {
      var T = global.SIGH.tiers, B = global.SIGH.baremeAib;
      var host = el('div.space-y-4');
      root.appendChild(host);
      var ongletCourant = 'factures';
      dessiner();
      return null;

      function refuser(r) { U.toast(r.code + ' : ' + r.motif, { type: 'error', detail: r.geste, duration: 12000 }); }
      function nom(code) { var v = T.aLaDate(code, C.iso(AUJ)) || T.versions(code).slice(-1)[0]; return v ? v.nom : code; }
      function badgeMecef(f) {
        if (f.statut === 'brouillon') return U.badge('Brouillon', 'warning');
        if (T.avoirDe(f.id)) return U.badge('Annulée par avoir', 'neutral');
        if (f.statutMecef === 'sans_objet') return U.badge('Sans normalisation (mode désactivé)', 'neutral');
        var e = PR.mecef.fiche(PR.mecef.etat(f));
        return e ? U.badge(e.libelle, e.ton) : U.badge('Non transmise', 'warning');
      }
      function libAib(f) {
        if (f.statut === 'brouillon') return f.aibDecision ? (f.aibDecision.appliquer ? 'À émettre : ' + f.aibDecision.taux + ' %' : 'À émettre : non appliqué') : 'À décider';
        return f.aibTaux ? f.aibTaux + ' %' : 'Non appliqué';
      }

      function dessiner() {
        C.clear(host);
        var du = T.creances(C.iso(AUJ));
        var fs = T.factures();
        var droit = K.droits('M8');
        if (droit.lectureSeule) host.appendChild(K.bandeauLectureSeule(droit));
        host.appendChild(U.kpiGrid([
          { label: 'Tiers payeurs', value: C.num(T.codes().length), icon: 'building-2', tone: 'navy' },
          { label: 'Factures émises', value: C.num(fs.filter(function (f) { return f.statut === 'emise'; }).length), icon: 'receipt', tone: 'success' },
          { label: 'Brouillons à décider ou émettre', value: C.num(fs.filter(function (f) { return f.statut === 'brouillon'; }).length), icon: 'file-pen', tone: fs.some(function (f) { return f.statut === 'brouillon'; }) ? 'warning' : 'neutral' },
          { label: 'Créance sur les tiers', value: C.money(du.total, false), icon: 'hourglass', tone: du.total > 0 ? 'warning' : 'neutral', hint: du.nonLettre > 0 ? C.money(du.nonLettre, false) + ' de règlements non lettrés' : 'Montant dû moins les lettrages' },
        ]));
        var onglets = U.tabs([
          { id: 'factures', label: 'Factures', badge: fs.length || undefined, render: ongletFactures },
          { id: 'tiers', label: 'Tiers payeurs', badge: T.codes().length || undefined, render: ongletTiers },
          { id: 'reglements', label: 'Règlements et lettrage', badge: T.reglements().length || undefined, render: ongletReglements },
          { id: 'creances', label: 'Créances', render: ongletCreances },
        ], { onChange: function (id) { ongletCourant = id; } });
        host.appendChild(onglets);
        if (ongletCourant !== 'factures') setTimeout(function () { onglets.selectTab(ongletCourant); }, 20);
        U.icons(host);
      }

      /* ---------------- Factures ---------------- */
      function ongletFactures() {
        var lignes = T.factures().slice().sort(function (a, b) { return String(b.date).localeCompare(String(a.date)) || String(b.numero || '').localeCompare(String(a.numero || '')); });
        return U.dataTable({
          title: 'Factures aux tiers payeurs', rows: lignes, pageSize: 15, searchable: true, exportName: 'factures-tiers-payeurs',
          emptyMessage: 'Aucune facture à un tiers payeur.', onRowClick: consulter,
          filters: [{ name: 'statut', label: 'État', options: [{ value: 'brouillon', label: 'Brouillon' }, { value: 'emise', label: 'Émise' }], match: function (f, v) { return f.statut === v; } }],
          columns: [
            { key: 'numero', label: 'N° facture', nowrap: true, render: function (f) { return el('span.font-mono.text-xs.font-semibold.text-navy-800', { text: f.numero || 'Brouillon' }); }, text: function (f) { return f.numero || 'Brouillon'; } },
            { key: 'date', label: 'Date', render: function (f) { return C.dateFR(f.date); }, text: function (f) { return C.dateFR(f.date); } },
            { key: 'tiersNom', label: 'Tiers payeur', render: function (f) { return el('div', null, [el('p.text-sm.font-medium', { text: f.tiersNom }), el('p.font-mono.text-\\[10px\\].text-slate-400', { text: 'IFU ' + f.ifuAcheteur })]); }, text: function (f) { return f.tiersNom + ' ' + f.ifuAcheteur; } },
            { key: 'patientNom', label: 'Patient', render: function (f) { return f.patientNom || 'Non renseigné'; }, text: function (f) { return f.patientNom || ''; } },
            { key: 'base', label: 'Base', align: 'right', render: function (f) { return C.money(f.base, false); }, text: function (f) { return C.money(f.base, false); } },
            { key: 'aib', label: 'AIB', render: libAib, text: libAib },
            { key: 'net', label: 'Net à payer', align: 'right', render: function (f) { return f.statut === 'emise' ? C.money(f.net, false) : 'Non calculable'; }, text: function (f) { return f.statut === 'emise' ? C.money(f.net, false) : ''; } },
            { key: 'creance', label: 'Reste dû', align: 'right', render: function (f) { return f.statut === 'emise' ? C.money(T.creance(f), false) : 'Non calculable'; }, text: function (f) { return f.statut === 'emise' ? C.money(T.creance(f), false) : ''; } },
            { key: 'mecef', label: 'MECeF', render: badgeMecef, text: function (f) { return f.statut; } },
          ],
          rowActions: function (f) {
            var a = [K.iconBtn('eye', 'Consulter', function () { consulter(f); })];
            if (f.statut === 'emise') a.push(K.iconBtn('printer', 'Imprimer la facture (A4)', function () { imprimer(f); }));
            if (f.statut === 'brouillon' && B && global.SIGH.imputationAib.peut()) a.push(K.commandeIcone('scale', 'Décider de l’AIB', function () { decider(f); }, { moduleCode: 'M8' }));
            if (f.statut === 'brouillon' && T.peutEmettre()) a.push(K.commandeIcone('send', 'Émettre la facture', function () { emettre(f); }, { moduleCode: 'M8' }));
            if (f.statut === 'brouillon' && T.peutEmettre()) a.push(K.commandeIcone('archive', 'Abandonner le brouillon', function () { abandonner(f); }, { moduleCode: 'M8', variant: 'ghost' }));
            if (f.statut === 'emise' && !T.avoirDe(f.id) && ['en_attente', 'rejete', 'expiree'].indexOf(f.statutMecef) >= 0 && T.peutEmettre()) a.push(K.commandeIcone('refresh-cw', 'Retransmettre au MECeF', function () { retransmettre(f); }, { moduleCode: 'M8' }));
            if (f.statut === 'emise' && !T.avoirDe(f.id) && T.peutCorriger()) a.push(K.commandeIcone('file-minus-2', 'Émettre un avoir', function () { avoir(f); }, { moduleCode: 'M8', variant: 'ghost' }));
            return a.filter(Boolean);
          },
          actions: [T.peutEmettre() ? K.commande('Nouvelle facture à un tiers payeur', { variant: 'primary', size: 'sm', icon: 'plus', moduleCode: 'M8', onclick: formulaireFacture }) : null].filter(Boolean),
        });
      }
      function consulter(f) {
        var l = f.lignes || [];
        var dec = f.aibDecision;
        var corps = el('div.space-y-3', null, [
          K.miniTable(['Prestation du patient', 'Facture du patient', 'Pris en charge par le tiers'], l.map(function (x) { return [x.designation, x.factureNumero, C.money(x.montant, false)]; })),
          el('div.grid.grid-cols-2.gap-2.text-sm', null, [
            el('p', { text: 'Acheteur : ' + f.nomAcheteur + ' (IFU ' + f.ifuAcheteur + ')' }),
            el('p', { text: 'Base : ' + C.money(f.base, false) + (f.statut === 'emise' ? ' · AIB ' + C.money(f.aibMontant || 0, false) + ' · net ' + C.money(f.net, false) : '') }),
            el('p', { text: 'Part restante du patient (à facturer séparément à la caisse) : ' + C.money(f.partPatientRestante || 0, false) }),
            el('p', { text: 'AIB : ' + (dec ? (dec.appliquer ? 'appliqué à ' + dec.taux + ' % (proposition ' + (dec.propositionTaux == null ? 'sans barème' : dec.propositionTaux + ' %') + ')' : 'non appliqué : ' + dec.motif) + ', décidé par ' + dec.decidePar + ' (' + dec.decideRole + ')' : 'à décider par le comptable') }),
            el('p', { text: f.numeroMecef ? 'Numéro MECeF : ' + f.numeroMecef + (f.mecefSimule ? ' (appareil de démonstration)' : '') : 'Aucun numéro MECeF : ' + (f.motifRefusMecef || 'la pièce n’est pas transmise') }),
          ]),
        ]);
        var m = U.modal({ title: (f.numero || 'Brouillon') + ' · ' + f.tiersNom, size: 'lg', body: corps, footer: [K.btn('Fermer', { onclick: function () { m.close(); } })] });
      }
      function imprimer(f) {
        var tv = T.versions(f.tiersCode).filter(function (v) { return v.id === f.tiersVersionId; })[0] || {};
        P.etat({
          titre: 'Facture à un tiers payeur', sousTitre: f.numero, date: f.date, filtres: false,
          cartouche: [['N° facture', f.numero], ['Date', C.dateFR(f.date)], ['Acheteur', f.nomAcheteur], ['IFU de l’acheteur', f.ifuAcheteur], ['Adresse', tv.adresse || f.tiersAdresse || 'Non renseignée'],
            ['Patient pris en charge', f.patientNom || 'Non renseigné'], ['Numéro MECeF', f.numeroMecef ? f.numeroMecef + (f.mecefSimule ? ' (démonstration)' : '') : 'Non transmise'], ['Conditions', tv.conditions || (f.delaiPaiementJours != null ? 'Paiement à ' + f.delaiPaiementJours + ' jours' : '—')]],
          contenu: [
            P.tableau([{ label: 'Facture du patient' }, { label: 'Prestation' }, { label: 'Montant pris en charge', align: 'right' }],
              f.lignes.map(function (x) { return [x.factureNumero, x.designation, C.money(x.montant, false)]; })),
            el('div.mt-3.ml-auto.w-72.space-y-1.text-\\[11px\\]', null, [
              el('p.flex.justify-between', null, [el('span', { text: 'Montant hors taxes' }), el('span', { text: C.money(f.ht, false) })]),
              el('p.flex.justify-between', null, [el('span', { text: 'TVA' }), el('span', { text: C.money(f.tva, false) })]),
              el('p.flex.justify-between', null, [el('span', { text: 'Total de la facture' }), el('span', { text: C.money(f.base, false) })]),
              el('p.flex.justify-between', null, [el('span', { text: 'AIB' + (f.aibTaux ? ' (' + f.aibTaux + ' %)' : '') }), el('span', { text: C.money(f.aibMontant || 0, false) })]),
              el('p.flex.justify-between.border-t.border-slate-400.pt-1.font-bold', null, [el('span', { text: 'Net à payer' }), el('span', { text: C.money(f.net, false) })]),
            ]),
            el('p.mt-3.text-\\[10px\\].italic.text-slate-600', { text: 'La part restante du patient (' + C.money(f.partPatientRestante || 0, false) + ') est facturée séparément à la caisse.' }),
          ],
        });
      }
      function decider(f) {
        var prop = T.proposerAib(f.id);
        var fm = U.form([
          { name: 'appliquer', label: 'Appliquer l’AIB à cette facture ?', type: 'select', required: true, col: 'full', value: '', options: [{ value: '', label: 'À décider par le comptable' }, { value: 'oui', label: 'Oui, appliquer' }, { value: 'non', label: 'Non, ne pas appliquer' }] },
          { name: 'situation', label: 'Ligne du barème (situation de l’acheteur)', type: 'select', col: 'full', value: '', options: [{ value: '', label: 'Choisir (si appliqué)' }].concat(B.situations('acheteur').map(function (x) { return { value: x.code, label: x.libelle }; })), condition: { controle: 'appliquer', quand: ['oui'] } },
          { name: 'taux', label: 'Taux retenu (%)', type: 'number', min: 0, max: 100, step: 1, col: 'third', condition: { controle: 'appliquer', quand: ['oui'] } },
          { name: 'motif', label: 'Motif', type: 'textarea', rows: 2, col: 'full', help: 'Obligatoire pour ne pas appliquer, ou si le taux retenu n’est pas celui du barème.' },
        ], {});
        var m = U.modal({ title: 'Décider de l’AIB de ' + f.tiersNom, size: 'lg', body: el('div.space-y-3', null, [
          K.note('<strong>Le logiciel propose, le comptable décide.</strong> Proposition du barème au ' + C.dateFR(f.date) + ' pour cet acheteur (IFU ' + f.ifuAcheteur + ') : ' + (prop.ok ? prop.taux + ' %' + (prop.arrete ? '' : ' (version pas encore arrêtée)') : 'aucune (' + prop.motif + ')') + '.', { tone: 'info', icon: 'scale' }), fm,
        ]), footer: [K.btn('Annuler', { onclick: function () { m.close(); } }), K.btn('Enregistrer la décision', { variant: 'primary', icon: 'check', onclick: function () {
          var v = fm.collect(); if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
          var r = T.deciderAib(f.id, { appliquer: v.appliquer === 'oui' ? true : (v.appliquer === 'non' ? false : undefined), situation: v.situation, taux: v.taux, motif: v.motif });
          if (!r.ok) { refuser(r); return; }
          m.close(); U.toast('Décision de l’AIB enregistrée.', { type: 'success' }); dessiner();
        } })] });
      }
      function emettre(f) {
        var r = T.emettre(f.id);
        if (!r.ok) { refuser(r); return; }
        var mec = r.mecef || {};
        U.toast('Facture ' + r.numero + ' émise' + (mec.ok === false ? ' ; normalisation en attente : ' + mec.motif : (mec.numero ? ' et normalisée (' + mec.numero + ')' : '')) + '.', { type: mec.ok === false ? 'warning' : 'success' });
        dessiner();
      }
      function abandonner(f) {
        U.confirm({ title: 'Abandonner le brouillon', message: 'Le brouillon est archivé avec son motif ; les lignes redeviennent facturables.', confirmLabel: 'Abandonner', requireMotif: true }).then(function (rep) {
          if (!rep || !String(rep.motif || '').trim()) return;
          var r = T.abandonner(f.id, rep.motif); if (!r.ok) { refuser(r); return; } dessiner();
        });
      }
      function retransmettre(f) { var r = T.retransmettre(f.id); if (!r.ok) { refuser(r); } else { U.toast('Facture normalisée (' + r.numero + ').', { type: 'success' }); } dessiner(); }
      function avoir(f) {
        U.confirm({ title: 'Avoir total de ' + f.numero, message: 'Une pièce émise ne se réécrit jamais : un avoir total annule la facture (' + C.money(f.net, false) + ').', confirmLabel: 'Émettre l’avoir', danger: true, requireMotif: true }).then(function (rep) {
          if (!rep || !String(rep.motif || '').trim()) return;
          var r = T.avoir(f.id, rep.motif); if (!r.ok) { refuser(r); return; } U.toast('Avoir ' + r.numero + ' émis.', { type: 'success' }); dessiner();
        });
      }
      function formulaireFacture() {
        var tiers = T.actifs(C.iso(AUJ));
        if (!tiers.length) { U.toast('Aucun tiers payeur : en créer un d’abord (onglet « Tiers payeurs »).', { type: 'warning' }); return; }
        var selTiers = U.combo(tiers.map(function (t) { return { value: t.code, label: t.nom, detail: t.code + (t.ifu ? ' · IFU ' + t.ifu : ' · IFU absent') }; }), { placeholder: 'Tiers payeur', searchPlaceholder: 'Nom, code…' });
        var date = el('input.input', { type: 'date', value: C.iso(AUJ) });
        var candidates = C.sortBy(S.collection('factures').active().filter(function (f) { return !f.proforma && (f.montantTTC || 0) > 0 && (f.lignes || []).length; }), 'date', 'desc').slice(0, 300);
        var selFac = U.combo(candidates.map(function (f) { return { value: f.id, label: f.numero + ' · ' + (f.patient || 'Sans dossier'), detail: C.dateFR(f.date) + ' · ' + C.money(f.montantTTC, false) }; }), { placeholder: 'Facture du patient', searchPlaceholder: 'Numéro, patient…' });
        var zone = el('div.mt-3'), champs = [];
        function lignes() {
          C.clear(zone); champs = [];
          if (!selFac.value) { zone.appendChild(el('p.text-xs.text-slate-400', { text: 'Choisir la facture du patient pour voir ses prestations.' })); return; }
          var lf = T.lignesFacturables(selFac.value);
          if (!lf.ok) { zone.appendChild(K.note(lf.motif, { tone: 'warning', icon: 'alert-triangle' })); return; }
          zone.appendChild(el('p.label', { text: 'Prestations prises en charge par le tiers' }));
          lf.lignes.forEach(function (l) {
            var cb = el('input.checkbox', { type: 'checkbox', disabled: l.disponible == null || l.disponible === 0 });
            var inp = el('input.input.w-32', { type: 'number', min: 1, step: 1, value: l.disponible || '', disabled: l.disponible == null || l.disponible === 0 });
            champs.push({ cb: cb, inp: inp, ligne: l });
            zone.appendChild(el('label.flex.items-center.justify-between.gap-3.rounded-lg.border.border-slate-200.px-3.py-2.text-sm', null, [
              el('span.flex.items-center.gap-2', null, [cb, el('span', { text: l.designation })]),
              el('span.flex.items-center.gap-2', null, [el('span.text-xs.text-slate-500', { text: l.disponible == null ? 'prix à valoriser' : 'facturable ' + C.money(l.disponible, false) }), inp]),
            ]));
          });
        }
        selFac.addEventListener('change', lignes); lignes();
        var m = U.modal({ title: 'Nouvelle facture à un tiers payeur', size: 'lg', body: el('div.space-y-3', null, [
          K.note('La facture se rattache aux prestations d’<strong>un patient</strong>. L’IFU et le nom de l’acheteur viennent de la fiche du tiers payeur à la date de la pièce et sont contrôlés avant toute écriture. L’AIB se décide ensuite (le comptable), avant l’émission.', { tone: 'info', icon: 'building-2' }),
          el('div', null, [el('label.label', { text: 'Tiers payeur *' }), selTiers]), el('div', null, [el('label.label', { text: 'Date de la facture *' }), date]),
          el('div', null, [el('label.label', { text: 'Facture du patient *' }), selFac]), zone,
        ]), footer: [K.btn('Annuler', { onclick: function () { m.close(); } }), K.commande('Créer le brouillon', { variant: 'primary', icon: 'check', moduleCode: 'M8', onclick: function () {
          var l = champs.filter(function (c) { return c.cb.checked; }).map(function (c) { return { factureId: selFac.value, ligneId: c.ligne.ligneId, montant: Number(c.inp.value) }; });
          var r = T.proposer({ tiersCode: selTiers.value, date: date.value, lignes: l });
          if (!r.ok) { refuser(r); return; }
          m.close(); U.toast('Brouillon créé : décider de l’AIB, puis émettre.', { type: 'success' }); dessiner();
        } })] });
      }

      /* ---------------- Tiers payeurs ---------------- */
      function ongletTiers() {
        var rows = T.codes().map(function (c) { return T.aLaDate(c, C.iso(AUJ)) || T.versions(c).slice(-1)[0]; }).filter(Boolean);
        return U.dataTable({
          title: 'Tiers payeurs (version en vigueur)', rows: rows, pageSize: 15, searchable: true, exportName: 'tiers-payeurs', emptyMessage: 'Aucun tiers payeur.',
          columns: [
            { key: 'code', label: 'Code', render: function (t) { return el('span.font-mono.text-xs.font-semibold', { text: t.code }); }, text: function (t) { return t.code; } },
            { key: 'nom', label: 'Nom' },
            { key: 'type', label: 'Type', render: function (t) { var x = T.TYPES.filter(function (y) { return y.value === t.type; })[0]; return x ? x.label : t.type; }, text: function (t) { return t.type; } },
            { key: 'ifu', label: 'IFU', render: function (t) { return t.ifu ? el('span.font-mono.text-xs', { text: t.ifu }) : U.badge('IFU à renseigner', 'warning'); }, text: function (t) { return t.ifu || ''; } },
            { key: 'adresse', label: 'Adresse', render: function (t) { return t.adresse || 'Non renseignée'; }, text: function (t) { return t.adresse || ''; } },
            { key: 'delaiPaiementJours', label: 'Délai', align: 'right', render: function (t) { return t.delaiPaiementJours == null ? 'Non convenu' : t.delaiPaiementJours + ' j'; }, text: function (t) { return t.delaiPaiementJours == null ? '' : String(t.delaiPaiementJours); } },
            { key: 'version', label: 'Version', align: 'right', render: function (t) { return 'v' + t.version + ' depuis le ' + C.dateFR(t.dateEffet); }, text: function (t) { return 'v' + t.version; } },
          ],
          rowActions: function (t) { return [T.peutEmettre() ? K.commandeIcone('pencil', 'Nouvelle version datée', function () { formulaireTiers(t); }, { moduleCode: 'M8' }) : null].filter(Boolean); },
          actions: [T.peutEmettre() ? K.commande('Nouveau tiers payeur', { variant: 'primary', size: 'sm', icon: 'plus', moduleCode: 'M8', onclick: function () { formulaireTiers(null); } }) : null].filter(Boolean),
        });
      }
      function formulaireTiers(t) {
        var fm = U.form([
          { name: 'nom', label: 'Nom', required: true, col: 'full', value: t ? t.nom : '' },
          { name: 'type', label: 'Type', type: 'select', required: true, options: T.TYPES, value: t ? t.type : 'entreprise' },
          { name: 'ifu', label: 'IFU (13 chiffres)', value: t && t.ifu ? t.ifu : '', help: 'Exigé à la première facture : une vente normalisée à un professionnel porte son IFU.' },
          { name: 'adresse', label: 'Adresse', col: 'full', value: t && t.adresse ? t.adresse : '' },
          { name: 'delaiPaiementJours', label: 'Délai de paiement (jours)', type: 'number', min: 0, max: 365, step: 1, value: t && t.delaiPaiementJours != null ? t.delaiPaiementJours : '', help: 'Vide : délai non convenu, l’échéance est non calculable.' },
          { name: 'conditions', label: 'Conditions', type: 'textarea', rows: 2, col: 'full', value: t && t.conditions ? t.conditions : '' },
          { name: 'dateEffet', label: 'Date d’effet', type: 'date', value: C.iso(AUJ) },
          t ? { name: 'motif', label: 'Motif de la nouvelle version', type: 'textarea', rows: 2, col: 'full', required: true } : null,
        ].filter(Boolean), {});
        var m = U.modal({ title: t ? 'Nouvelle version de ' + t.code : 'Nouveau tiers payeur', size: 'lg', body: fm, footer: [K.btn('Annuler', { onclick: function () { m.close(); } }), K.commande('Enregistrer', { variant: 'primary', icon: 'check', moduleCode: 'M8', onclick: function () {
          var v = fm.collect(); if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
          var r = t ? T.nouvelleVersion(t.code, v) : T.creerTiers(v);
          if (!r.ok) { refuser(r); return; }
          m.close(); U.toast('Fiche enregistrée.', { type: 'success' }); dessiner();
        } })] });
      }

      /* ---------------- Règlements et lettrage ---------------- */
      function ongletReglements() {
        var rows = T.reglements().slice().sort(function (a, b) { return String(b.date).localeCompare(String(a.date)); });
        var l = T.lettrages().slice().sort(function (a, b) { return String(b.date).localeCompare(String(a.date)); });
        return el('div.space-y-4', null, [
          U.dataTable({
            title: 'Règlements reçus des tiers payeurs', rows: rows, pageSize: 10, searchable: true, exportName: 'reglements-tiers', emptyMessage: 'Aucun règlement reçu.',
            columns: [
              { key: 'numero', label: 'N°', render: function (r) { return el('span.font-mono.text-xs', { text: r.numero }); }, text: function (r) { return r.numero; } },
              { key: 'date', label: 'Date', render: function (r) { return C.dateFR(r.date); }, text: function (r) { return C.dateFR(r.date); } },
              { key: 'tiersCode', label: 'Tiers', render: function (r) { return nom(r.tiersCode); }, text: function (r) { return nom(r.tiersCode); } },
              { key: 'mode', label: 'Mode' }, { key: 'referencePaiement', label: 'Référence' },
              { key: 'montant', label: 'Montant', align: 'right', render: function (r) { return C.money(r.montant, false); }, text: function (r) { return C.money(r.montant, false); } },
              { key: 'reste', label: 'Reste à lettrer', align: 'right', render: function (r) { var x = T.resteNonLettre(r); return x > 0 ? U.badge(C.money(x, false), 'warning') : U.badge('Lettré', 'success'); }, text: function (r) { return String(T.resteNonLettre(r)); } },
            ],
            rowActions: function (r) { return [T.peutCorriger() && T.resteNonLettre(r) > 0 ? K.commandeIcone('link', 'Lettrer sur des factures', function () { formulaireLettrage(r); }, { moduleCode: 'M8' }) : null].filter(Boolean); },
            actions: [T.peutEmettre() ? K.commande('Enregistrer un règlement reçu', { variant: 'primary', size: 'sm', icon: 'plus', moduleCode: 'M8', onclick: formulaireReglement }) : null].filter(Boolean),
          }),
          U.dataTable({
            title: 'Lettrages', rows: l, pageSize: 10, exportName: 'lettrages-tiers', emptyMessage: 'Aucun lettrage.',
            columns: [
              { key: 'date', label: 'Date', render: function (x) { return C.dateFR(x.date); }, text: function (x) { return C.dateFR(x.date); } },
              { key: 'reglementNumero', label: 'Règlement' }, { key: 'factureNumero', label: 'Facture' },
              { key: 'montant', label: 'Montant lettré', align: 'right', render: function (x) { return C.money(x.montant, false); }, text: function (x) { return C.money(x.montant, false); } },
              { key: 'lettrePar', label: 'Par' },
            ],
            rowActions: function (x) { return [T.peutCorriger() ? K.commandeIcone('unlink', 'Délettrer', function () { delettrer(x); }, { moduleCode: 'M8', variant: 'ghost' }) : null].filter(Boolean); },
          }),
        ]);
      }
      function formulaireReglement() {
        var tiers = T.codes().map(function (c) { return { value: c, label: nom(c) }; });
        var fm = U.form([
          { name: 'tiersCode', label: 'Tiers payeur', type: 'select', required: true, col: 'full', value: '', options: [{ value: '', label: 'Choisir' }].concat(tiers) },
          { name: 'date', label: 'Date de réception', type: 'date', required: true, value: C.iso(AUJ) },
          { name: 'montant', label: 'Montant reçu (FCFA)', type: 'money', required: true, min: 1 },
          { name: 'mode', label: 'Mode', type: 'select', required: true, value: 'virement', options: [{ value: 'virement', label: 'Virement' }, { value: 'cheque', label: 'Chèque' }, { value: 'especes', label: 'Espèces' }] },
          { name: 'referencePaiement', label: 'Référence du paiement', required: true, help: 'Numéro de chèque, de virement ou de bordereau.' },
        ], {});
        var m = U.modal({ title: 'Règlement reçu d’un tiers payeur', size: 'lg', body: fm, footer: [K.btn('Annuler', { onclick: function () { m.close(); } }), K.commande('Enregistrer', { variant: 'primary', icon: 'check', moduleCode: 'M8', onclick: function () {
          var v = fm.collect(); if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
          var r = T.reglement({ tiersCode: v.tiersCode, date: v.date, montant: Number(v.montant), mode: v.mode, referencePaiement: v.referencePaiement });
          if (!r.ok) { refuser(r); return; }
          m.close(); U.toast('Règlement ' + r.numero + ' enregistré, à lettrer.', { type: 'success' }); dessiner();
        } })] });
      }
      function formulaireLettrage(r) {
        var dues = T.factures().filter(function (f) { return f.statut === 'emise' && f.tiersCode === r.tiersCode && T.creance(f) > 0; });
        if (!dues.length) { U.toast('Aucune facture due pour ce tiers.', { type: 'warning' }); return; }
        var reste = T.resteNonLettre(r), champs = [];
        var corps = el('div.space-y-2', null, [K.note('Reste à lettrer sur ' + r.numero + ' : <strong>' + C.money(reste, false) + '</strong>. Un lettrage ne dépasse ni ce reste ni ce qui est dû sur la facture.', { tone: 'info', icon: 'link' })]);
        dues.forEach(function (f) {
          var inp = el('input.input.w-32', { type: 'number', min: 0, step: 1, value: '' });
          champs.push({ f: f, inp: inp });
          corps.appendChild(el('label.flex.items-center.justify-between.gap-3.rounded-lg.border.border-slate-200.px-3.py-2.text-sm', null, [
            el('span', { text: f.numero + ' · reste dû ' + C.money(T.creance(f), false) }), inp]));
        });
        var m = U.modal({ title: 'Lettrer ' + r.numero, size: 'lg', body: corps, footer: [K.btn('Annuler', { onclick: function () { m.close(); } }), K.commande('Lettrer', { variant: 'primary', icon: 'check', moduleCode: 'M8', onclick: function () {
          var aff = champs.filter(function (c) { return Number(c.inp.value) > 0; }).map(function (c) { return { factureTiersId: c.f.id, montant: Number(c.inp.value) }; });
          var x = T.lettrer({ reglementId: r.id, affectations: aff }); if (!x.ok) { refuser(x); return; }
          m.close(); U.toast('Lettrage enregistré.', { type: 'success' }); dessiner();
        } })] });
      }
      function delettrer(l) {
        U.confirm({ title: 'Défaire le lettrage', message: 'Le lettrage est archivé avec son motif ; la facture redevient due.', confirmLabel: 'Délettrer', requireMotif: true }).then(function (rep) {
          if (!rep || !String(rep.motif || '').trim()) return;
          var r = T.delettrer(l.id, rep.motif); if (!r.ok) { refuser(r); return; } dessiner();
        });
      }

      /* ---------------- Créances ---------------- */
      function ongletCreances() { return K.tiersCreances(); }
    },
  });

  /* ==========================================================================
   * LA CAISSE PAR SESSIONS (lot SESS-CAISSE, Direction, 23/11/2026, section BK ; PRD EX-01 à EX-30)
   * --------------------------------------------------------------------------
   * Trois écrans : « Sessions de caisse » (ouvrir avec billetage, clôturer avec écart, valider), « Bons de retour et remboursements » (bon validé, versement d'origine, file à effectuer,
   * alimentation depuis le coffre) et « Paramètres de caisse » (coupures du franc, seuils, comptes). Le moteur de la session est écrit UNE FOIS, au domaine Dart (`session_caisse.dart`), et vit
   * au poste : la maquette n'en tient pas de copie JavaScript (une règle écrite en deux exemplaires diverge). Ces trois pages servent à poser les écrans au manifeste, aux droits et aux liens.
   * ======================================================================== */
  function ecranSessionPoste(titre, texte) {
    return function (root) {
      root.appendChild(U.card(titre, el('div.p-4.text-sm.text-slate-700', null, texte)));
      return null;
    };
  }
  global.SIGH.screen('m8-sessions-caisse', {
    title: 'Sessions de caisse',
    description: 'Ouvrir et clôturer sa caisse par billetage, voir le brouillard par mode et par catégorie, valider les clôtures.',
    regle: 'Sans <strong>session ouverte</strong> à son nom et à son poste, la facturation et l’encaissement sont verrouillés (<code>SESSION_CAISSE_ABSENTE</code>, commandes absentes). Le caissier déclare le <strong>fond de caisse reporté</strong> par billetage, clôture seul par un comptage (écart motivé), la clôture est validée ensuite par la DAF ou le comptable, jamais par l’agent de la session. L’écart repose au compte d’attente jusqu’à sa qualification par le comptable.',
    render: ecranSessionPoste('Sessions de caisse', 'Écran tenu au poste Flutter : le moteur de la session de caisse est au domaine Dart.'),
  });
  global.SIGH.screen('m8-remboursements-caisse', {
    title: 'Bons de retour et remboursements',
    description: 'Proposer, valider et payer les remboursements (retour de médicament, erreur de facturation, prise en charge tardive) ; alimenter la caisse depuis le coffre.',
    regle: 'Un remboursement exige un <strong>bon validé</strong> (geste réservé « Valider un remboursement »), rattaché à un avoir et au <strong>versement d’origine</strong> : le cumul des remboursements d’un versement ne dépasse jamais ce versement. Il sort des espèces de la session, ou de la modalité d’origine pour le mobile money et le TPE. L’alimentation depuis le coffre est un mouvement interne tracé et signé. Un trop-perçu se rend ou reste au crédit du patient, au choix tracé du caissier.',
    render: ecranSessionPoste('Bons de retour et remboursements', 'Écran tenu au poste Flutter : le moteur des remboursements est au domaine Dart.'),
  });
  global.SIGH.screen('m8-parametres-caisse', {
    title: 'Paramètres de caisse',
    description: 'Coupures du franc CFA, fond fixe, seuils d’écart et de liquidité, comptes de la caisse, sessions obligatoires.',
    regle: 'Tout est enregistré en base avec un défaut semé : les <strong>coupures</strong> (billets de 10 000 à 500, pièces de 500 à 5, créer, modifier, archiver), les seuils d’écart d’ouverture et de clôture et de liquidité (0 : non évalué), le compte du coffre et les comptes d’écart. Réservé au droit « Régler les coupures et les seuils de la caisse ».',
    render: ecranSessionPoste('Paramètres de caisse', 'Écran tenu au poste Flutter : les réglages sont des paramètres datés en base.'),
  });

})(window);
