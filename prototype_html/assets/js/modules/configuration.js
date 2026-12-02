/* =============================================================================
 * CFG — Configuration Clinique
 * -----------------------------------------------------------------------------
 * draf1 §19 « NASSIERA CONFIGURATION CENTER » — organisation et organigramme,
 * identité et papier à en-tête, référentiel tarifaire, règles métier versionnées,
 * paramètres fiscaux, notifications, compte utilisateur et paramètres système.
 *
 * Principe directeur (draf1 §1) : rien n'est codé en dur ; tout provient des
 * documents de cadrage devenus référentiels administrables.
 * ========================================================================== */
(function (global) {
  'use strict';
  var C = global.SIGH.core, U = global.SIGH.ui, S = global.SIGH.store, D = global.SIGH.data,
      N = global.SIGH.nav, P = global.SIGH.print, G = global.SIGH.charts, K = global.SIGH.kit;
  var el = C.el;
  var AUJ = C.aujourdhui();   /* l’horloge réelle — vague 68 */

  /* ==========================================================================
   * CONFIGURATION FISCALE VALIDÉE ET DATÉE (Direction, 06/11/2026)
   * --------------------------------------------------------------------------
   * Outils partagés par cfg-branding, cfg-fiscalite, cfg-comptabilite et
   * cfg-entetes. Le MOTEUR vit au socle (SIGH.configurationFiscale, parcours.js) ;
   * les écrans ne font que le montrer et l'appeler. Une commande interdite est
   * ABSENTE (K.commande), jamais grisée ; le moteur refait le contrôle.
   * ======================================================================== */
  function CF() { return global.SIGH.configurationFiscale; }
  function peutValiderConfiguration() {
    var role = (S.session() || {}).role;
    return CF().peutValiderConfiguration(role) && K.droits('CFG').editer && !CF().posteFileul();
  }
  /** Le bandeau d'état : à valider, validé le D par P, ou modifié depuis la validation (RG-12). */
  function bandeauEtatConfiguration(nom, libelle) {
    var e = CF().etatConfigurationFiscale(nom);
    var texte, tone, icone;
    if (e.etat === 'valide') {
      texte = '<strong>' + libelle + ' validée</strong> le ' + C.dateHeure(e.valideLe) + ' par ' + e.validePar + '.';
      tone = 'success'; icone = 'check-circle-2';
    } else if (e.etat === 'modifie_depuis') {
      texte = '<strong>' + libelle + ' modifiée</strong> le ' + (e.modifieLe ? C.dateHeure(e.modifieLe) : '(date inconnue)') + ' par '
        + (e.modifiePar || 'un agent non identifié') + ' depuis la validation du ' + C.dateHeure(e.validationAnterieure.valideLe)
        + ' par ' + e.validationAnterieure.validePar + ' : <strong>à revalider</strong>.';
      tone = 'warning'; icone = 'alert-triangle';
    } else {
      texte = '<strong>' + libelle + ' à valider</strong> (première configuration) : vérifier chaque mention, corriger ce qui doit l’être, '
        + 'puis <strong>Valider</strong>. La validation appartient à la Direction ou à l’administrateur système.';
      tone = 'warning'; icone = 'clipboard-check';
    }
    if (CF().posteFileul()) texte += ' <strong>Configuration tenue par la mère : lecture seule</strong> sur ce poste.';
    var n = K.note(texte, { tone: tone, icon: icone });
    n.setAttribute('data-etat-configuration', e.etat);
    return n;
  }
  /** Les versions à venir de l'identité : une bascule datée du mois prochain ne change pas ce que la caisse imprime ce matin. */
  function noteVersionsAVenir() {
    var a = C.iso(AUJ);
    var futures = S.collection('identiteLegale').active().filter(function (v) { return v.debut && String(v.debut) > a; })
      .sort(function (x, y) { return String(x.debut).localeCompare(String(y.debut)); });
    if (!futures.length) return null;
    return K.note('<strong>' + C.num(futures.length) + ' version(s) à venir</strong> : '
      + futures.map(function (v) { return 'version ' + v.version + ' à partir du ' + C.dateFR(v.debut) + (v.motif ? ' (' + v.motif + ')' : ''); }).join(' ; ')
      + '. Jusque-là, les pièces portent la version en force aujourd’hui.', { tone: 'info', icon: 'calendar-clock' });
  }
  /** Le bouton « Valider » : absent sans droit (K.commande) ET réservé aux rôles de validation. */
  function boutonValiderConfiguration(nom, libelle, apres) {
    if (!peutValiderConfiguration()) return null;
    return K.commande('Valider ' + libelle, {
      variant: 'primary', icon: 'shield-check', moduleCode: 'CFG',
      onclick: function () {
        U.confirm({
          title: 'Valider ' + libelle,
          message: 'La validation atteste que chaque mention a été vérifiée par la Direction ou l’administrateur. '
            + 'Elle est <strong>journalisée</strong> et ne modifie aucune valeur. Toute modification ultérieure créera une '
            + '<strong>version datée</strong> et remettra la configuration à l’état « à revalider ».',
          confirmLabel: 'Valider',
        }).then(function (ok) {
          if (!ok) return;
          var r = nom === 'identite' ? CF().validerIdentite() : CF().validerObligations();
          if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
          U.toast(libelle.charAt(0).toUpperCase() + libelle.slice(1) + ' validée.', { type: 'success',
            detail: 'Le ' + C.dateHeure(r.valideLe) + ' par ' + r.validePar + '.' });
          if (apres) apres();
        });
      },
    });
  }
  /* --------------------------------------------------------------------------
   * LA MODALE « PORTÉE DE LA MODIFICATION » (reprise de la grille des primes)
   * --------------------------------------------------------------------------
   * Date d'effet (défaut : aujourd'hui, refusée dans un exercice clos et avant
   * la version en vigueur) et motif OBLIGATOIRES. Pour une obligation, elle
   * annonce ce que la régénération fera des échéances de l'exercice. AUCUNE
   * option rétroactive : une échéance payée ne bouge jamais, une pièce émise
   * garde son en-tête.
   * ----------------------------------------------------------------------- */
  function modalePortee(o) {
    var f = U.form([
      { name: 'dateEffet', label: 'Date d’effet', type: 'date', required: true, value: C.iso(AUJ),
        help: 'À partir de ce jour, la nouvelle version s’applique ; avant, l’ancienne reste en vigueur. Refusée dans un exercice clos'
          + (o.minimum ? ' et avant le ' + C.dateFR(o.minimum) : '') + '.' },
      { name: 'motif', label: 'Motif (consigné au journal)', type: 'textarea', rows: 2, required: true, col: 'full',
        placeholder: o.placeholderMotif || 'Texte, décision ou constat qui justifie la modification' },
    ], {});
    var impact = el('div');
    function peindreImpact() {
      C.clear(impact);
      if (!o.impact) return;
      var t = o.impact(f.controls.dateEffet.value || C.iso(AUJ));
      if (t) impact.appendChild(K.note(t, { tone: 'info', icon: 'calendar-clock' }));
    }
    f.controls.dateEffet.addEventListener('change', peindreImpact);
    f.controls.dateEffet.addEventListener('input', peindreImpact);
    peindreImpact();
    var corps = el('div.space-y-3');
    corps.appendChild(el('div.flex.items-start.gap-3.rounded-lg.border.border-warning-200.bg-warning-50.p-3', null, [
      el('span.shrink-0.text-warning-600', null, C.icon('alert-triangle', 'h-5 w-5')),
      el('div.min-w-0', null, [
        el('p.text-sm.font-semibold.text-warning-900', { text: 'Cette modification a une portée : elle est datée.' }),
        el('p.mt-1.text-xs.text-warning-800', { text: o.explication }),
      ]),
    ]));
    if (o.resume) corps.appendChild(o.resume);
    corps.appendChild(f);
    corps.appendChild(impact);
    U.icons(corps);
    var m = U.modal({
      title: 'Portée de la modification', subtitle: o.sousTitre || null, size: 'lg', body: corps,
      footer: [
        K.btn('Annuler', { onclick: function () { m.close(); } }),
        K.btn(o.libelleAppliquer || 'Appliquer', {
          variant: 'primary', icon: 'check',
          onclick: function () {
            var v = f.collect();
            if (!v) { U.toast('Date d’effet et motif sont obligatoires.', { type: 'error' }); return; }
            var r = o.appliquer(v.dateEffet, String(v.motif).trim());
            if (r && r.ok === false) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
            m.close();
          },
        }),
      ],
    });
    return m;
  }

  /* ==========================================================================
   * ORGANISATION & ORGANIGRAMME
   * ======================================================================== */
  /* --------------------------------------------------------------------------
   * Deux référentiels d'organisation, tous deux administrables :
   *   — les SECTEURS de la note de service NS 145, maille réelle des
   *     habilitations et base d'évaluation de l'activité des services ;
   *   — les POSTES de l'organigramme, dont dérive la matrice RBAC.
   * Ni l'un ni l'autre n'est figé dans le code : la clinique crée, réaffecte et
   * archive. Une note de service ultérieure se traduit ici, pas dans le code.
   * ----------------------------------------------------------------------- */
  function colSecteurs() { return S.collection('secteurs', { module: 'CFG', entite: 'secteur', prefix: 'SEC' }); }
  function colPostes() { return S.collection('postes', { module: 'CFG', entite: 'poste', prefix: 'PST' }); }

  /* L'organigramme du document est un arbre ; la collection est plate, chaque
     poste désignant son rattachement. C'est ce qui permet d'en créer, d'en
     déplacer et d'en archiver sans toucher au code. */
  function amorcerPostes() {
    var db = S.raw();
    if (db.postes && db.postes.length) return;
    /* La semence suit la photo de l'organigramme papier (D.postesDeLaSemence, identifiants stables). */
    db.postes = D.postesDeLaSemence();
    S.save();
  }

  /* L'arbre vient du moteur (SIGH.organigramme) : chaque nœud porte le titre de son titulaire (`titreAgent`, porté par l'agent). */
  function arbreDepuisCollection() { return global.SIGH.organigramme.arbre(); }

  function effectifTotal(noeuds) {
    return noeuds.reduce(function (s, n) { return s + (n.effectif || 0) + effectifTotal(n.enfants || []); }, 0);
  }

  global.SIGH.screen('cfg-organisation', {
    title: 'Organisation & organigramme',
    description: 'Secteurs de la clinique, structure hiérarchique et rôles qui en découlent.',
    regle: 'Deux référentiels administrables. Les <strong>secteurs</strong> donnent la maille '
      + 'réelle des habilitations et de l’évaluation des services. L’<strong>organigramme</strong> pilote la matrice RBAC : '
      + 'chaque poste porte un rôle qui détermine son périmètre d’accès. '
      + '<strong>RG-14</strong> — retirer un secteur ou un poste l’archive : rien n’est supprimé, tout se restaure.',
    actions: function () {
      return [
        K.btn('Personnel', { icon: 'users', onclick: function () { global.SIGH.app.go('m10-personnel'); } }),
        K.btn('Rôles & permissions', { icon: 'key-round', onclick: function () { global.SIGH.app.go('m14-roles'); } }),
      ];
    },
    render: function (root) {
      amorcerPostes();
      var host = el('div.space-y-4');

      host.appendChild(U.kpiGrid([
        { label: 'Secteurs de la clinique', value: C.num(colSecteurs().active().length), icon: 'layers', tone: 'navy', hint: 'note de service du 06/08/2026' },
        { label: 'Postes de l’organigramme', value: C.num(colPostes().active().length), icon: 'network', tone: 'info' },
        { label: 'Effectif porté', value: C.num(effectifTotal(arbreDepuisCollection())), icon: 'users-round', tone: 'success' },
        { label: 'Rôles RBAC', value: C.num(Object.keys(N.ROLES).length), icon: 'shield', tone: 'neutral' },
      ]));

      host.appendChild(U.tabs([
        { id: 'secteurs', label: 'Secteurs', badge: colSecteurs().active().length, render: ongletSecteurs },
        { id: 'organigramme', label: 'Organigramme', badge: colPostes().active().length, render: ongletOrganigramme },
        { id: 'roles', label: 'Poste → rôle → accès', render: ongletRoles },
      ]));

      root.appendChild(host);
      return null;
    },
  });

  /* --- Onglet « Secteurs » ------------------------------------------------- */
  function champsSecteur() {
    return [
      { name: 'libelle', label: 'Secteur', required: true, col: 'full' },
      { name: 'code', label: 'Code', help: 'Trois lettres, laisser vide pour une attribution automatique.' },
      {
        name: 'role', label: 'Rôle RBAC rattaché', type: 'select', required: true,
        options: Object.keys(N.ROLES).map(function (r) { return { value: r, label: N.ROLES[r].label }; }),
        help: 'Détermine ce que les agents de ce secteur peuvent voir et faire.',
      },
      { name: 'responsable', label: 'Responsable', col: 'full' },
      { name: 'adjoint', label: 'Responsable adjoint', col: 'full' },
      { name: 'qualification', label: 'Qualification' },
      { name: 'source', label: 'Note de service d’origine', col: 'full' },
    ];
  }

  function ongletSecteurs(panneau) {
    dessiner();
    return null;

    function dessiner() {
      C.clear(panneau);
      var rows = C.sortBy(colSecteurs().active(), 'ordre');
      var host = el('div.space-y-3');

      host.appendChild(K.note('<strong>' + D.NS145.reference + '</strong> — ' + D.NS145.objet
        + ', signée le ' + C.dateFR(D.NS145.dateSignature) + ' par ' + D.NS145.signataire
        + ', avec effet au <strong>' + C.dateFR(D.NS145.dateEffet) + '</strong>. '
        + 'Une note ultérieure se saisit ici : le référentiel est versionné par sa source, pas par le code.',
      { tone: 'info', icon: 'file-check-2' }));

      host.appendChild(U.dataTable({
        rows: rows, exportName: 'secteurs', pageSize: 20, searchable: true, defaultSort: 'ordre',
        columns: [
          { key: 'code', label: 'Code', nowrap: true, render: function (s) { return el('span.font-mono.text-xs', { text: s.code }); } },
          { key: 'libelle', label: 'Secteur', render: function (s) { return el('span.font-medium.text-slate-800', { text: s.libelle }); } },
          {
            key: 'responsable', label: 'Responsable',
            render: function (s) {
              return el('div.min-w-0', null, [
                el('p.truncate.text-sm.text-slate-700', { text: s.responsable || '—' }),
                el('p.truncate.text-xs.text-slate-400', { text: s.qualification || '' }),
              ]);
            },
          },
          {
            key: 'adjoint', label: 'Adjoint',
            render: function (s) {
              return s.adjoint
                ? el('span.text-sm.text-slate-700', { text: s.adjoint })
                : el('span.text-xs.text-slate-300', { text: 'non désigné' });
            },
          },
          {
            key: 'role', label: 'Rôle RBAC',
            text: function (s) { return N.ROLES[s.role] ? N.ROLES[s.role].label : s.role; },
            render: function (s) { return U.badge(N.ROLES[s.role] ? N.ROLES[s.role].label : s.role, 'navy'); },
          },
        ],
        rowActions: K.actionsLigne(colSecteurs(), champsSecteur, { entite: 'secteur' }),
        actions: [
          K.creer(colSecteurs(), champsSecteur, {
            titre: 'Nouveau secteur', entite: 'Secteur',
            defauts: function () { return { role: 'agentadmin', source: 'Décision de la Direction' }; },
            transform: function (v) {
              if (!v.code) v.code = (v.libelle || 'SEC').slice(0, 3).toUpperCase();
              v.ordre = colSecteurs().all().length + 1;
              return v;
            },
            apres: dessiner,
          }),
          K.btn('Imprimer la répartition', {
            size: 'sm', icon: 'printer',
            onclick: function () {
              P.etat({
                titre: 'Répartition des secteurs de la clinique',
                sousTitre: D.NS145.reference,
                cartouche: [['Objet', D.NS145.objet], ['Secteurs', C.num(rows.length)],
                  ['Date d’effet', C.dateFR(D.NS145.dateEffet)], ['Date d’édition', C.dateFR(AUJ)]],
                contenu: P.tableau([
                  { label: 'N°', align: 'right', key: 'ordre' },
                  { label: 'Secteur', key: 'libelle' },
                  { label: 'Responsable', value: function (s) { return s.responsable || '—'; } },
                  { label: 'Responsable adjoint', value: function (s) { return s.adjoint || '—'; } },
                  { label: 'Qualification', value: function (s) { return s.qualification || '—'; } },
                ], rows),
                signatures: [{ role: 'La Directrice Administrative', nom: 'TAKI Alimatou épse BASSONGUI' }],
              });
            },
          }),
        ],
      }));

      host.appendChild(K.source(D.NS145.source));
      panneau.appendChild(host);
      U.icons(panneau);
    }
  }

  /* --- Onglet « Organigramme » --------------------------------------------- */
  function champsPoste(record) {
    var autres = colPostes().active().filter(function (p) { return !record || p.id !== record.id; });
    /* Un poste ne peut pas être rattaché à ce qu'il porte lui-même (cycle) : on ne propose que les postes hors de sa descendance ; le moteur
       refuse de toute façon, en nommant la raison. */
    var interdits = record ? global.SIGH.organigramme.descendants(record.id) : [];
    var champs = [
      { name: 'poste', label: 'Intitulé du poste', required: true, col: 'full' },
      {
        name: 'parentId', label: 'Rattaché à', type: 'select',
        options: [{ value: '', label: '— Sommet de l’organigramme —' }].concat(
          C.sortBy(autres.filter(function (p) { return interdits.indexOf(p.id) < 0; }), 'poste').map(function (p) { return { value: p.id, label: p.poste }; })),
        help: 'Déplacer un poste ici le réaffecte, lui et les postes qu’il porte. Un poste ne se rattache ni à lui-même ni à l’un de ses rattachés.',
      },
      { name: 'effectif', label: 'Effectif', type: 'number', min: 0, required: true },
      { name: 'titulaire', label: 'Titulaire / chef de service', col: 'full', help: 'Une autre personne est affectée au poste : renommer le titulaire ici, la feuille imprimée suit.' },
      {
        name: 'role', label: 'Rôle RBAC', type: 'select', required: true,
        options: Object.keys(N.ROLES).map(function (r) { return { value: r, label: N.ROLES[r].label }; }),
      },
      { name: 'chef', label: 'Chef de service (C/S)', type: 'checkbox' },
    ];
    if (record) {
      champs.push({ name: 'titreAgent', label: 'Titre du titulaire dans l’organigramme', col: 'full',
        help: 'Porté par l’AGENT, pas par le poste (par exemple « SG » pour le surveillant général, qui est un infirmier). Il ne change aucun droit. Vide : aucun titre.' });
    }
    return champs;
  }

  /* Un refus du moteur se DIT : motif et geste de correction, jamais un échec muet. */
  function direRefusOrg(r) {
    U.toast(r.motif, { type: 'error', detail: r.geste });
    return false;
  }

  function ongletOrganigramme(panneau) {
    dessiner();
    return null;

    function dessiner() {
      C.clear(panneau);
      var racines = arbreDepuisCollection();
      var plats = colPostes().active();
      var host = el('div.space-y-3');

      host.appendChild(K.note('L’organigramme imprimé suit la <strong>collection des postes</strong> de cet écran : un intitulé, un effectif, un titulaire, un titre ou un rattachement corrigé ici se retrouve sur la feuille. Il part de l’organigramme papier de la clinique mais n’est <strong>pas figé</strong> : réaffecter un poste, renommer son titulaire quand une autre personne est affectée, poser le titre d’un agent (« SG » pour le surveillant général, qui est un infirmier : le titre est porté par l’agent, pas par le poste) ou archiver un poste se fait ici, et chaque geste est journalisé. Aucune étoile n’est tracée.', { tone: 'info', icon: 'printer' }));

      var carte = el('div');
      racines.forEach(function (r) { carte.appendChild(arbre(r, 0)); });
      host.appendChild(U.card('Organigramme de la Clinique NASSIERA TOO', carte, [
        K.btn('Imprimer l’organigramme', { size: 'sm', icon: 'printer', onclick: imprimer }),
      ]));

      host.appendChild(U.dataTable({
        title: 'Postes — création, réaffectation et archivage',
        rows: plats, exportName: 'postes', pageSize: 20, searchable: true,
        columns: [
          { key: 'poste', label: 'Poste', render: function (p) { return el('span.font-medium.text-slate-800', { text: p.poste }); } },
          {
            key: 'parentId', label: 'Rattaché à',
            text: function (p) { return nomDe(p.parentId); },
            render: function (p) {
              return p.parentId
                ? el('span.text-sm.text-slate-600', { text: nomDe(p.parentId) })
                : U.badge('Sommet', 'navy');
            },
          },
          { key: 'effectif', label: 'Effectif', align: 'right' },
          {
            key: 'titulaire', label: 'Titulaire',
            text: function (p) { return p.titulaire ? p.titulaire + titreEntreParentheses(p) + (p.chef ? ' — chef de service' : '') : 'vacant'; },
            render: function (p) {
              return p.titulaire
                ? el('span.text-sm.text-slate-700', { text: p.titulaire + titreEntreParentheses(p) + (p.chef ? ' — chef de service' : '') })
                : el('span.text-xs.text-slate-300', { text: 'vacant' });
            },
          },
          {
            key: 'role', label: 'Rôle RBAC',
            text: function (p) { return N.ROLES[p.role] ? N.ROLES[p.role].label : p.role; },
            render: function (p) { return U.badge(N.ROLES[p.role] ? N.ROLES[p.role].label : p.role, 'navy'); },
          },
        ],
        rowActions: actionsPoste,
        actions: [K.creer(colPostes(), champsPoste, {
          titre: 'Nouveau poste ou département', entite: 'Poste',
          defauts: function () { return { effectif: 1, role: 'agentadmin' }; },
          /* Le moteur refuse en nommant (rattachement à un poste archivé, effectif non entier…) : rien n'est écrit. */
          avant: function (v) { var r = global.SIGH.organigramme.controler(null, v); return r ? direRefusOrg(r) : true; },
          transform: function (v) { if (!v.parentId) v.parentId = null; return v; },
          apres: dessiner,
        })],
      }));

      host.appendChild(K.source('Organigramme de la Clinique NASSIERA TOO — document de cadrage, désormais administrable.'));
      panneau.appendChild(host);
      U.icons(panneau);

      function nomDe(id) {
        var p = plats.filter(function (x) { return x.id === id; })[0];
        return p ? p.poste : '—';
      }

      function titreEntreParentheses(p) {
        var t = global.SIGH.organigramme.titreDe(p);
        return t ? ' (' + t + ')' : '';
      }

      /* LES GESTES SUR UN POSTE PASSENT PAR LE MOTEUR : réaffecter, renommer le titulaire, poser le titre de l'agent et archiver sont contrôlés
         (cycle, parent archivé, agent introuvable, sommet qui porte des postes sans poste d'accueil), refusés en le nommant, et journalisés. */
      function actionsPoste(p) {
        var actes = [];
        var dr = K.droits('CFG');
        if (dr.editer) actes.push(K.iconBtn('pencil', 'Modifier', function () { modifierUnPoste(p); }));
        if (dr.annuler) actes.push(K.iconBtn('archive', 'Archiver', function () { archiverUnPoste(p); }, 'ghost'));
        return actes;
      }

      /* ARCHIVER UN POSTE QUI PORTE DES POSTES LES RÉAFFECTE (lot ORG3, décision de la Direction du 11/11/2026). La modale NOMME les postes concernés et le poste
         d'accueil (par défaut le rattachement du poste archivé, au choix un autre), exige un motif, et jamais d'action silencieuse ; un sommet qui porte des
         postes n'a pas de rattachement : l'accueil est à choisir, sans quoi le moteur refuse en le disant. L'annulation remet chaque poste à sa place. */
      function archiverUnPoste(p) {
        var ORG = global.SIGH.organigramme;
        var plan = ORG.planArchivage(p.id);
        if (!plan.ok && plan.code !== 'CIBLE_REQUISE') { direRefusOrg(plan); return; }
        var portes = plan.ok ? plan.portes : plan.portes.map(function (id) { return { id: id, poste: nomDe(id) }; });
        var candidats = plan.ok ? plan.candidats : plan.candidats.map(function (id) { return { id: id, poste: nomDe(id) }; });
        var corps = null, choix = null;
        if (portes.length) {
          corps = el('div.space-y-2', { 'data-archivage-postes': '1' });
          corps.appendChild(el('p.text-sm.text-slate-700', { 'data-archivage-liste': '1', text: portes.length + ' poste' + (portes.length > 1 ? 's' : '') + ' réaffecté' + (portes.length > 1 ? 's' : '') + ' : ' + portes.map(function (x) { return x.poste; }).join(', ') + '.' }));
          corps.appendChild(el('label.label', { text: 'Poste d’accueil de ces postes' }));
          choix = el('select.select', { 'data-archivage-cible': '1' });
          if (!plan.ok) choix.appendChild(el('option', { value: '', text: 'Choisir le poste d’accueil' }));
          C.sortBy(candidats, 'poste').forEach(function (c) { choix.appendChild(el('option', { value: c.id, text: c.poste + (plan.ok && plan.parDefaut && plan.cible.id === c.id ? ' (son rattachement)' : '') })); });
          if (plan.ok) choix.value = plan.cible.id;
          corps.appendChild(choix);
          corps.appendChild(el('p.text-xs.text-slate-500', { text: plan.ok
            ? 'Par défaut ces postes remontent d’un cran, sous le rattachement du poste archivé : la hiérarchie ne se creuse pas.'
            : 'Ce poste est au sommet de l’organigramme : il n’a pas de rattachement vers lequel faire remonter ces postes, le poste d’accueil est à choisir.' }));
        }
        U.confirm({
          title: 'Archiver ce poste ?', size: portes.length ? 'md' : 'sm',
          message: 'Archivage logique : le poste « ' + p.poste + ' » reste consultable à la corbeille et l’opération est annulable' + (portes.length ? ' (les postes réaffectés retrouvent leur place).' : '.'),
          corps: corps, lire: choix ? function () { return choix.value || null; } : null,
          confirmLabel: portes.length ? 'Archiver et réaffecter' : 'Archiver', danger: true, requireMotif: true,
        }).then(function (rep) {
          if (!rep) return;
          var r = ORG.archiver(p.id, rep.motif, { cibleId: rep.choix || undefined });
          if (!r.ok) { direRefusOrg(r); return; }
          dessiner();
          var n = r.reaffectes.length;
          U.toast('Poste archivé' + (n ? ' ; ' + n + ' poste' + (n > 1 ? 's' : '') + ' réaffecté' + (n > 1 ? 's' : '') + ' sous « ' + r.cible.poste + ' ».' : '.'), { type: 'success', undo: function () {
            var b = r.undo();
            dessiner();
            if (!b.ok) { direRefusOrg(b); return false; }
            if (b.laisses.length) {
              U.toast('Archivage annulé, mais ' + b.laisses.length + ' poste' + (b.laisses.length > 1 ? 's' : '') + ' laissé' + (b.laisses.length > 1 ? 's' : '') + ' où ' + (b.laisses.length > 1 ? 'ils sont' : 'il est') + '.',
                { type: 'warning', detail: b.laisses.map(function (l) { return '« ' + l.poste + ' » : ' + l.motif; }).join(' ; ') });
            }
          }, undoMessage: 'Archivage annulé.' });
        });
      }

      function modifierUnPoste(p) {
        var f = U.form(champsPoste(p), Object.assign({}, p, { titreAgent: global.SIGH.organigramme.titreDe(p) || '' }));
        var m = U.modal({
          title: 'Modifier le poste', subtitle: p.poste, size: 'lg', body: f,
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Enregistrer', {
              variant: 'primary', icon: 'save',
              onclick: function () {
                var v = f.collect();
                if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
                var r = global.SIGH.organigramme.modifier(p.id, v);
                if (!r.ok) { direRefusOrg(r); return; }
                m.close();
                dessiner();
                U.toast(r.inchange ? 'Aucune modification.' : 'Modifications enregistrées.', r.inchange ? { type: 'info' } : { type: 'success', undo: function () { r.undo(); dessiner(); } });
              },
            }),
          ],
        });
      }

      function arbre(noeud, niveau) {
        var wrap = el('div', { class: niveau ? 'ml-6 border-l border-slate-200 pl-4' : '' });
        var carteN = el('div.mb-2.flex.flex-wrap.items-center.gap-2.rounded-lg.border.px-3.py-2', {
          class: niveau === 0 ? 'border-navy-300 bg-navy-50' : 'border-slate-200 bg-white',
        });
        carteN.appendChild(el('span.grid.h-7.w-7.shrink-0.place-items-center.rounded-lg', {
          class: niveau === 0 ? 'bg-navy-900 text-white' : 'bg-slate-100 text-slate-500',
        }, C.icon(niveau === 0 ? 'crown' : 'user', 'h-3.5 w-3.5')));
        carteN.appendChild(el('span.text-sm.font-semibold.text-slate-800', { text: noeud.poste }));
        carteN.appendChild(U.badge('(' + C.pad(noeud.effectif, 2) + ')', 'neutral'));
        if (noeud.titulaire) {
          carteN.appendChild(el('span.text-xs.text-slate-500', { text: noeud.titulaire + (noeud.titreAgent ? ' (' + noeud.titreAgent + ')' : '') + (noeud.chef ? ' — chef de service' : '') }));
        }
        if (noeud.role && N.ROLES[noeud.role]) {
          carteN.appendChild(el('span.ml-auto', null, U.badge(N.ROLES[noeud.role].label, 'navy')));
        }
        wrap.appendChild(carteN);
        (noeud.enfants || []).forEach(function (e) { wrap.appendChild(arbre(e, niveau + 1)); });
        return wrap;
      }

      /* L'IMPRESSION REPRODUIT LA MISE EN PAGE DE L'ORGANIGRAMME PAPIER (10/11/2026) : titre, boîtes par niveau,
         connecteurs, A4 paysage. Le contenu vient de la collection des postes, jamais d'un texte en dur : ce qui
         s'y corrige se retrouve sur la feuille. L'ancien état (tableau poste, rattachement, rôle) quitte cet
         écran ; le tableau « Postes » ci-dessus et l'onglet « Poste → rôle → accès » le portent déjà. */
      function imprimer() {
        P.etat({
          titre: 'ORGANIGRAMME DE LA CLINIQUE NASSIERA TOO',
          orientation: 'paysage',
          lieuDate: false, filtres: false,
          contenu: el('div', null, [
            P.organigramme(racines),
            el('p.mt-3.text-\\[9px\\].text-slate-600', { text: 'Effectif entre parenthèses. C/S : chef de service.' }),
          ]),
        });
      }
    }
  }

  /* --- Onglet « Poste → rôle → accès » ------------------------------------- */
  function ongletRoles(panneau) {
    var plats = colPostes().active();
    var lignes = plats.map(function (p) {
      return {
        poste: p.poste, effectif: p.effectif, titulaire: p.titulaire || '—',
        role: p.role, modules: modulesRole(p.role).join(', '),
      };
    });
    panneau.appendChild(el('div.space-y-3', null, [
      K.lectureSeule('Cette correspondance est <strong>calculée</strong> depuis l’organigramme et la matrice RBAC. '
        + 'Pour la modifier, changer le rôle du poste dans l’onglet Organigramme, ou la matrice dans Rôles & permissions.'),
      U.dataTable({
        rows: lignes, exportName: 'organigramme-rbac', pageSize: 20, searchable: true,
        columns: [
          { key: 'poste', label: 'Poste' },
          { key: 'effectif', label: 'Effectif', align: 'right' },
          { key: 'titulaire', label: 'Titulaire / chef de service' },
          {
            key: 'role', label: 'Rôle RBAC',
            text: function (l) { return N.ROLES[l.role] ? N.ROLES[l.role].label : l.role; },
            render: function (l) { return U.badge(N.ROLES[l.role] ? N.ROLES[l.role].label : l.role, 'navy'); },
          },
          {
            key: 'modules', label: 'Modules accessibles',
            render: function (l) {
              return el('div.flex.flex-wrap.gap-1', null, modulesRole(l.role).map(function (m) {
                return U.badge(m, 'neutral');
              }));
            },
          },
        ],
      }),
    ]));
    U.icons(panneau);
    return null;
  }

  function modulesRole(roleId) {
    var out = [];
    N.NAV.forEach(function (dom) {
      dom.modules.forEach(function (mod) {
        var ok = mod.items.some(function (it) {
          /* L’identifiant compte : il porte les drapeaux de l’écran. */
          return N.can(roleId, { id: it.id, roles: it.roles || mod.roles || N.ALL, module: mod.code });
        });
        if (ok) out.push(mod.code);
      });
    });
    return out;
  }

  /* ==========================================================================
   * IDENTITÉ & PAPIER À EN-TÊTE
   * ======================================================================== */
  /* --------------------------------------------------------------------------
   * CFG-BRANDING ÉCRIT VRAIMENT (E2270, 06/11/2026). « Enregistrer » ne faisait
   * qu'un S.log et un toast : rien n'était persisté, rien n'était relu, et
   * C.BRAND restait une constante de core.js. L'identité vit désormais dans
   * la collection `identiteLegale`, par versions datées ; cet écran en écrit la
   * part VISIBLE (dénomination, slogan, logo, adresse, téléphones, courriel).
   * Les mentions FISCALES (forme, IFU, RCCM, autorisation, adresse fiscale,
   * devise, TVA) se saisissent et se VALIDENT à l'écran « Paramètres fiscaux » :
   * c'est la MÊME fiche, chaque écran ses champs.
   * ----------------------------------------------------------------------- */
  var CHAMPS_BRANDING = ['nom', 'sigle', 'slogan', 'logo', 'adresse', 'pays', 'telephones', 'telephoneRdv', 'email'];
  function enregistrerIdentiteDepuis(ecran, champs, apres) {
    if (CF().identiteExigeVersion()) {
      modalePortee({
        sousTitre: 'Identité légale (version ' + ((CF().identiteEnForce() || {}).version || 1) + ' en force)',
        explication: 'L’identité légale a déjà été validée : la modification crée une NOUVELLE VERSION, datée. Les pièces émises '
          + 'avant la date d’effet gardent l’en-tête sous lequel elles ont été imprimées ; la nouvelle version devra être revalidée.',
        minimum: (CF().identiteEnForce() || {}).debut || null,
        placeholderMotif: 'Changement de RCCM, nouvelle adresse, nouveau numéro…',
        libelleAppliquer: 'Créer la version',
        appliquer: function (dateEffet, motif) {
          var r = CF().nouvelleVersionIdentite(champs, { dateEffet: dateEffet, motif: motif, origine: ecran });
          if (!r.ok) return r;
          U.toast('Version ' + r.version + ' de l’identité légale créée.', { type: 'success',
            detail: (r.enForceAujourdhui ? 'En force dès aujourd’hui.' : 'Prend effet le ' + C.dateFR(dateEffet) + '.') + ' À revalider par la Direction ou l’administrateur.' });
          if (apres) apres();
          return r;
        },
      });
      return;
    }
    var r = CF().enregistrerIdentite(champs, { origine: ecran });
    if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
    U.toast('Identité enregistrée (version ' + r.version + ').', { type: 'success',
      detail: 'Tous les états édités reprennent ces mentions. À valider par la Direction ou l’administrateur (écran Paramètres fiscaux).' });
    if (apres) apres();
  }

  global.SIGH.screen('cfg-branding', {
    title: 'Identité & papier à en-tête',
    description: 'Paramétrage de l’identité visuelle et des coordonnées reprises sur tous les documents édités.',
    regle: 'Ces paramètres alimentent <strong>automatiquement tous les états imprimables</strong> : facture, ordonnance, bulletin de paie, bon de sortie, état comptable. Aucune mention légale n’est saisie document par document. L’identité est une donnée de référence <strong>datée</strong> : après validation, toute modification crée une version avec sa date d’effet.',
    render: function (root) {
      peindre();
      return null;

      function peindre() {
        C.clear(root);
        var I = CF().identiteEnForce() || C.BRAND;
        var host = el('div.space-y-4');
        host.appendChild(bandeauEtatConfiguration('identite', 'identité légale'));
        var futures = noteVersionsAVenir();
        if (futures) host.appendChild(futures);
        var grille = el('div.grid.gap-4.lg\\:grid-cols-2');
        host.appendChild(grille);

        var f = U.form([
          { type: 'section', label: 'Dénomination' },
          { name: 'nom', label: 'Dénomination sociale', required: true, col: 'full', value: I.nom },
          { name: 'sigle', label: 'Sigle', value: I.sigle },
          { name: 'logo', label: 'Logo (chemin de la ressource)', value: I.logo, help: 'Un chemin de ressource, pas un fichier : le fichier se dépose dans « Ressources graphiques ».' },
          { name: 'slogan', label: 'Devise ou slogan', col: 'full', value: I.slogan },

          { type: 'section', label: 'Coordonnées' },
          { name: 'adresse', label: 'Adresse géographique', col: 'full', value: I.adresse },
          { name: 'pays', label: 'Pays', value: I.pays },
          { name: 'email', label: 'Adresse électronique', type: 'email', value: I.email },
          { name: 'telephones', label: 'Téléphones (séparés par « / »)', required: true, value: (I.telephones || []).join(' / ') },
          { name: 'telephoneRdv', label: 'Ligne rendez-vous', value: I.telephoneRdv },

          { type: 'section', label: 'Options d’impression (réglages d’exploitation, lus par le moteur d’impression)' },
          { name: 'doubleLogo', label: 'Logo de part et d’autre de la dénomination', type: 'checkbox', value: S.reglage('impression.doubleLogo', true) !== false },
          { name: 'filigrane', label: 'Filigrane par défaut', type: 'select', options: ['', 'Document officiel', 'Confidentiel'], value: S.reglage('impression.filigrane', '') },
        ], {});

        var gauche = el('div.space-y-4');
        gauche.appendChild(U.card('Paramètres de l’identité (part visible)', el('div', null, [
          f,
          el('div.mt-4.flex.flex-wrap.gap-2', null, [
            K.commande('Enregistrer', {
              variant: 'primary', icon: 'save', moduleCode: 'CFG',
              onclick: function () {
                var v = f.collect();
                if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
                /* Les options d'impression ne sont pas des champs de l'identité : des réglages, lus par print.js. */
                S.setReglage('impression.doubleLogo', !!v.doubleLogo);
                S.setReglage('impression.filigrane', v.filigrane || '');
                var champs = {};
                CHAMPS_BRANDING.forEach(function (k) { champs[k] = v[k]; });
                enregistrerIdentiteDepuis('cfg-branding', champs, peindre);
              },
            }),
            K.btn('Prévisualiser un état', {
              icon: 'eye',
              onclick: function () {
                var J = CF().identiteEnForce() || C.BRAND;
                P.etat({
                  titre: 'Aperçu du papier à en-tête',
                  sousTitre: 'Modèle appliqué à tous les documents édités',
                  contenu: el('div.space-y-3', null, [
                    el('p', { text: 'Ce document illustre le gabarit officiel appliqué automatiquement à l’ensemble des états produits par le système : factures normalisées, ordonnances, bulletins de paie, bons de commande et de sortie, résultats de laboratoire, états comptables et rapports de direction.' }),
                    P.tableau([{ label: 'Mention', key: 'k' }, { label: 'Valeur', key: 'v' }], [
                      { k: 'Dénomination', v: J.nom },
                      { k: 'Adresse postale', v: J.bp },
                      { k: 'Téléphones', v: (J.telephones || []).join(' / ') },
                      { k: 'Adresse électronique', v: J.email },
                      { k: 'Autorisation d’ouverture', v: J.autorisation },
                      { k: 'IFU', v: J.ifu },
                      { k: 'RCCM', v: J.rccm },
                    ]),
                  ]),
                  signatures: [{ role: 'La Directrice Administrative', nom: 'TAKI Alimatou' }],
                });
              },
            }),
          ]),
        ])));
        gauche.appendChild(K.note('Les <strong>mentions fiscales</strong> (forme juridique, IFU, RCCM, autorisation d’ouverture, adresse fiscale, devise, régime de TVA) '
          + 'se saisissent et se <strong>valident</strong> à l’écran Paramètres fiscaux : c’est la même fiche, chaque écran y écrit ses champs.',
        { tone: 'info', icon: 'landmark' }));
        gauche.appendChild(el('div', null, K.lien('cfg-fiscalite', 'Paramètres fiscaux (IFU / RCCM) et validation', { size: 'sm', icon: 'arrow-right' })));
        grille.appendChild(gauche);

        var droite = el('div.space-y-4');

        /* Aperçu visuel de l'entête, lu sur la version en force */
        var apercu = el('div.rounded-lg.border.border-slate-300.bg-white.p-4');
        var top = el('div.flex.items-center.justify-center.gap-4');
        var logos = S.reglage('impression.doubleLogo', true) !== false ? [1, 2] : [1];
        logos.forEach(function () {
          top.appendChild(el('img.h-12.w-12.object-contain', {
            src: global.SIGH.app.base() + I.logo, alt: 'CNT',
            onerror: function () { this.style.visibility = 'hidden'; },
          }));
        });
        var mid = el('div.text-center');
        mid.appendChild(el('p.text-base.font-bold.text-navy-950', { text: 'CLINIQUE NASSIERA TOO' }));
        mid.appendChild(el('p.text-\\[9px\\].text-slate-700', { text: I.bp + ' TÉL. : ' + (I.telephones || []).join(' / ') }));
        mid.appendChild(el('p.text-\\[8px\\].text-slate-700', { text: 'AUTORISATION D’OUVERTURE ' + I.autorisation }));
        mid.appendChild(el('p.text-\\[8px\\].font-semibold.text-slate-800', { text: 'IFU : ' + I.ifu + '   RCCM : ' + I.rccm }));
        mid.appendChild(el('p.text-\\[8px\\].text-slate-700', { text: 'E-mail : ' + I.email }));
        mid.appendChild(el('p.text-\\[8px\\].font-semibold.italic.text-navy-800', { text: I.slogan }));
        top.insertBefore(mid, top.childNodes[1] || null);
        apercu.appendChild(top);
        apercu.appendChild(el('div.mt-2.border-b-2.border-navy-900'));
        apercu.appendChild(el('p.mt-4.text-center.text-xs.italic.text-slate-400', { text: '(corps du document)' }));
        apercu.appendChild(el('div.mt-4.border-t.border-slate-300.pt-2', null,
          el('p.text-\\[8px\\].text-slate-500', {
            text: I.nom + ' — ' + I.rccm + ' — IFU ' + I.ifu
              + ' · Document généré par ' + S.currentUser() + ' le ' + C.dateHeure(AUJ) + ' · Réf. CNT-XXXXXXXX-0001',
          })));
        droite.appendChild(U.card('Aperçu du papier à en-tête (version ' + (I.version || 1) + ' en force)', apercu));

        var carteRessources = el('div');
        droite.appendChild(carteRessources);
        dessinerRessources(carteRessources);

        droite.appendChild(K.note('Le pied de page normalisé (dénomination, RCCM, IFU, utilisateur, date, identifiant du document) est <strong>obligatoire</strong> sur tout état : il ne se désactive pas.', { tone: 'info', icon: 'file-check-2' }));

        grille.appendChild(droite);
        root.appendChild(host);
        U.icons(root);
      }
    },
  });

  /* --------------------------------------------------------------------------
   * RESSOURCES GRAPHIQUES — déposées, conservées, diffusées
   * --------------------------------------------------------------------------
   * L'écran se contentait d'annoncer ce qui manquait. La clinique dépose
   * désormais ses fichiers : ils sont conservés dans le magasin et alimentent
   * les états imprimables. Le dépôt reste local — aucune requête réseau.
   * ----------------------------------------------------------------------- */
  function colRessources() { return S.collection('ressources', { module: 'CFG', entite: 'ressource graphique', prefix: 'RES' }); }

  var RESSOURCES_ATTENDUES = [
    ['logo', 'Logo principal', 'Utilisé sur tous les états et dans l’application'],
    ['logo_mono', 'Logo monochrome', 'Pour les impressions en noir et blanc'],
    ['cachet', 'Cachet de l’établissement', 'Apposé sur les documents officiels'],
    ['signature_dm', 'Signature numérisée du Directeur', 'Documents médicaux et administratifs'],
    ['photos', 'Photographies du site', 'Supports de communication'],
  ];

  function dessinerRessources(hote) {
    C.clear(hote);
    var deposees = colRessources().active();

    var liste = el('div.space-y-2');
    RESSOURCES_ATTENDUES.forEach(function (r) {
      var d = deposees.filter(function (x) { return x.type === r[0]; });
      liste.appendChild(ligneRessource(r[0], r[1], r[2], d));
    });

    /* Une ressource hors catalogue reste possible : filigrane, en-tête d'un
       service, papier spécifique à un état. */
    var libres = deposees.filter(function (x) {
      return !RESSOURCES_ATTENDUES.some(function (r) { return r[0] === x.type; });
    });
    libres.forEach(function (x) {
      liste.appendChild(ligneRessource(x.type, x.libelle, 'Ressource ajoutée par la clinique', [x]));
    });

    hote.appendChild(U.card('Ressources graphiques', liste, [
      K.btn('Déposer une ressource', { size: 'sm', variant: 'primary', icon: 'upload', onclick: function () { deposer(null); } }),
    ]));
    U.icons(hote);

    function ligneRessource(type, nom, usage, fichiers) {
      var fourni = fichiers.length > 0;
      var f = fichiers[0];
      var vignette = fourni && f.donnees
        ? el('img.h-9.w-9.shrink-0.rounded-lg.border.border-slate-200.object-cover', { src: f.donnees, alt: nom })
        : el('span.grid.h-9.w-9.shrink-0.place-items-center.rounded-lg', {
          class: fourni ? 'bg-success-50 text-success-600' : 'bg-slate-100 text-slate-400',
        }, C.icon(fourni ? 'image' : 'image-off', 'h-4 w-4'));

      var actions = el('div.flex.shrink-0.items-center.gap-1');
      if (fourni) {
        if (fichiers.length > 1) actions.appendChild(U.badge(fichiers.length + ' fichiers', 'info'));
        actions.appendChild(U.badge('Déposé', 'success'));
        actions.appendChild(K.iconBtn('replace', 'Remplacer', function () { deposer(type, f); }));
        actions.appendChild(K.iconBtn('trash-2', 'Retirer', function () { retirer(f); }));
      } else {
        actions.appendChild(U.badge('À fournir', 'warning'));
        actions.appendChild(K.iconBtn('upload', 'Déposer', function () { deposer(type); }));
      }

      return el('div.flex.items-center.gap-3.rounded-lg.border.border-slate-200.px-3.py-2', null, [
        vignette,
        el('div.min-w-0.flex-1', null, [
          el('p.text-sm.font-medium.text-slate-800', { text: nom }),
          el('p.truncate.text-xs.text-slate-400', {
            text: fourni ? (f.fichier + ' · ' + poids(f.taille) + ' · déposé le ' + C.dateFR(f._creeLe)) : usage,
          }),
        ]),
        actions,
      ]);
    }

    function poids(o) {
      if (!o) return '—';
      return o > 1024 * 1024 ? (o / 1024 / 1024).toFixed(1) + ' Mo' : Math.round(o / 1024) + ' ko';
    }

    function retirer(f) {
      U.confirm({
        title: 'Retirer « ' + f.libelle + ' » ?',
        message: 'La ressource est archivée, non supprimée : elle reste restaurable depuis la corbeille. '
          + 'Les états édités après ce retrait ne la reprendront plus.',
        confirmLabel: 'Retirer', danger: true,
      }).then(function (ok) {
        if (!ok) return;
        var res = colRessources().archive(f.id, 'Retirée du papier à en-tête');
        dessinerRessources(hote);
        U.toast('Ressource retirée.', {
          type: 'success',
          undo: function () { res.undo(); dessinerRessources(hote); },
        });
      });
    }

    function deposer(type, remplace) {
      var attendue = RESSOURCES_ATTENDUES.filter(function (r) { return r[0] === type; })[0];
      var input = el('input.input', {
        type: 'file', accept: 'image/png,image/jpeg,image/webp,image/svg+xml',
        'aria-label': 'Fichier image',
      });
      var apercu = el('div');
      var meta = { donnees: null, fichier: null, taille: 0 };

      input.addEventListener('change', function () {
        var file = input.files && input.files[0];
        C.clear(apercu);
        if (!file) return;
        if (file.size > 1024 * 1024) {
          apercu.appendChild(K.note('Fichier de ' + poids(file.size) + ' — au-delà d’un mégaoctet, '
            + 'le stockage local du navigateur sature vite. Préférer une image allégée.', { tone: 'warning', icon: 'alert-triangle' }));
        }
        var lecteur = new FileReader();
        lecteur.onload = function () {
          meta.donnees = lecteur.result;
          meta.fichier = file.name;
          meta.taille = file.size;
          apercu.appendChild(el('img.mt-2.max-h-32.rounded-lg.border.border-slate-200.object-contain', { src: meta.donnees, alt: 'Aperçu' }));
        };
        lecteur.readAsDataURL(file);
      });

      var f = U.form([
        { name: 'libelle', label: 'Intitulé', required: true, col: 'full', value: attendue ? attendue[1] : '' },
        {
          name: 'type', label: 'Emploi', type: 'select', required: true,
          options: RESSOURCES_ATTENDUES.map(function (r) { return { value: r[0], label: r[1] }; })
            .concat([{ value: 'autre', label: 'Autre usage' }]),
          value: type || 'autre',
        },
        { name: 'usage', label: 'Où elle apparaît', col: 'full', value: attendue ? attendue[2] : '' },
      ], {});

      var corps = el('div.space-y-3', null, [
        f,
        el('div', null, [el('label.label', { text: 'Fichier image *' }), input, apercu]),
        K.note('Le fichier est conservé <strong>dans le poste</strong>, avec le reste des données : '
          + 'aucune requête réseau, conformément à la contrainte hors ligne de la clinique. '
          + '<strong>Les états imprimés ne le reprennent pas encore</strong> : ils gardent l’en-tête officiel.', { tone: 'info' }),
      ]);

      var m = U.modal({
        title: remplace ? 'Remplacer la ressource' : 'Déposer une ressource graphique',
        subtitle: attendue ? attendue[1] : null, size: 'md', body: corps,
        footer: [
          K.btn('Annuler', { onclick: function () { m.close(); } }),
          K.btn(remplace ? 'Remplacer' : 'Déposer', {
            variant: 'primary', icon: 'upload',
            onclick: function () {
              var v = f.collect();
              if (!v) return;
              if (!meta.donnees) { U.toast('Choisir un fichier image.', { type: 'warning' }); return; }
              v.donnees = meta.donnees; v.fichier = meta.fichier; v.taille = meta.taille;
              if (remplace) colRessources().archive(remplace.id, 'Remplacée par une version plus récente');
              colRessources().insert(v);
              m.close();
              dessinerRessources(hote);
              U.toast('Ressource « ' + v.libelle + ' » enregistrée.', {
                type: 'success', detail: 'Elle est conservée au poste. L’impression ne la reprend pas encore : les états gardent le logo de l’en-tête officiel.',
              });
            },
          }),
        ],
      });
    }
  }

  /* ==========================================================================
   * TARIFS ET PRIX : l'écran unique du référentiel de prix (PRD-TARIFS, lot T2)
   * --------------------------------------------------------------------------
   * Il remplace trois écrans qui portaient chacun un morceau des prix (le référentiel tarifaire, le catalogue tarifaire à deux prix, et le prix des
   * analyses du laboratoire) : la caisse, la prescription, les soins, l'imagerie et les certificats lisent désormais UNE liste, au prix EN VIGUEUR à la
   * date de la pièce. Il n'écrit que dans `tarifs` et `versionsTarif` : les anciennes collections (`actes`, `analyses`, `catalogueTarifs`) sont des
   * projections de lecture, que le moteur reconstruit.
   *
   * PROPOSER et DÉCIDER sont deux droits. Une proposition ne change rien tant qu'elle n'est pas validée (Oui) ; à la date d'effet, le prix bascule sans
   * rechargement ni connexion ; une pièce émise garde son prix. Le produit (médicament) reste au prix d'achat sans marge (RG-02) : il se lit ici, il
   * se modifie au référentiel des produits.
   * ======================================================================== */
  var FAMILLES_PRESTATIONS = [
    ['CONSULTATION', 'Consultations'], ['ACTE', 'Actes'], ['HOSPITALISATION', 'Hospitalisation'],
    ['AMI', 'Actes médico-infirmiers'], ['GYNECO', 'Gynéco-obstétrique et kits'], ['CERTIFICAT', 'Certificats et attestations'],
  ];
  var ETATS_PRIX = ['En vigueur', 'Proposition en attente', 'Changement à venir', 'Provisoire', 'Sans prix en vigueur'];
  var LIBELLE_ORIGINE = { migration: 'Migration des listes d’avant', reprise: 'Reprise de la fiche', creation: 'Création de l’article', 'semence-grille': 'Grille imprimée des analyses', ecran: 'Saisie à l’écran', import: 'Importation' };

  function PRC() { return global.SIGH.parcours; }
  function jourPrix() { return C.iso(C.aujourdhui()); }
  function argent(x) { return x == null ? 'Non renseigné' : C.money(x, false); }

  /** Les lignes du tableau : une par prestation, avec ce qui est en vigueur AUJOURD'HUI et ce qui attend. */
  function lignesTarifs(filtre) {
    var h = D.TARIFS.lire(), jour = jourPrix();
    if (!h) return [];
    /* Les PRODUITS (famille `PRODUIT`, lot T5) ne sont pas des prestations : ils ont leur onglet, en lecture seule. */
    return h.tarifs.filter(function (p) { return p.statut !== 'archive' && p.famille !== 'PRODUIT' && filtre(p); }).map(function (p) {
      var s = D.TARIFS.instantane(h, p, jour);
      var vs = h.vers[p.code] || [];
      var attente = vs.filter(function (v) { return v.statut === 'propose'; }).length;
      var avenir = vs.filter(function (v) { return v.statut === 'valide' && v.dateEffet && v.dateEffet > jour; }).length;
      var etat = !s ? 'Sans prix en vigueur' : attente ? 'Proposition en attente' : avenir ? 'Changement à venir' : s.provisoire ? 'Provisoire' : 'En vigueur';
      var couv = p.assurable === 'sos' ? 'SOS seule' : (p.assurable === false || (s && s.nc) ? 'Non couvert' : 'Toutes compagnies');
      return { id: p.id, code: p.code, libelle: p.libelle, famille: p.famille, secteur: p.secteur || null, na: s ? s.na : null, pa: s ? s.pa : null,
        etatAssure: s ? s.etatAssure : null, nc: s ? s.nc : false, depuis: s ? s.dateEffet : null, version: s ? s.version : null, attente: attente, avenir: avenir,
        etat: etat, couverture: couv, libelleGrille: p.libelleGrille || null, alias: (p.codesAlias || []).join(', '), source: p.source || null };
    });
  }

  /** La commande « Valider » des familles « Tarifs des actes » et « Tarifs des analyses » (E2366, levée au lot T3) : l'élément de la fiche de lecture qui porte
      encore son marquage « tarif d'attente ». Rend `{ famille, id }` ou null. */
  function marquageDeLaLigne(code) {
    var h = D.TARIFS.lire(), p = h && h.parCode[code], V = global.SIGH.validations;
    if (!p || !V) return null;
    var cands = [['actes', p.codeActe], ['analyses', p.codeAnalyse]];
    for (var i = 0; i < cands.length; i++) {
      if (!cands[i][1]) continue;
      var fiche = S.collection(cands[i][0]).all().filter(function (f) { return f.code === cands[i][1] && f.statut !== 'archive'; })[0];
      var e = fiche && V.etatValidation(cands[i][0], fiche.id);
      if (e && e.enAttente) return { famille: cands[i][0], id: fiche.id };
    }
    return null;
  }

  /** La comparaison LIGNE À LIGNE des propositions : ancien et nouveau prix, variation, colonne assurée, date d'effet, pièces des 30 derniers jours. */
  function lignesComparaison(versions) {
    var h = D.TARIFS.lire();
    return versions.map(function (v) {
      var p = h.parCode[v.code] || {};
      var s = D.TARIFS.instantane(h, p, v.dateEffet || jourPrix());
      var pct = PRC().variationPropositionPct(v);
      return { v: v, code: v.code, libelle: (p.libelle || v.code) + (p.famille === 'PRODUIT' ? ' (prix d’achat)' : ''), actuelNA: s ? s.na : null, propose: v.etatNonAssure === 'manquant' ? null : v.prixNonAssure, pct: pct,
        actuelA: s ? (s.etatAssure === 'nc' ? 'NON COUVERT' : s.etatAssure === 'unique' ? 'prix unique' : s.etatAssure === 'montant' ? C.money(s.pa, false) : 'à valider') : 'Sans prix',
        proposeA: v.etatAssure === 'nc' ? 'NON COUVERT' : v.etatAssure === 'unique' ? 'prix unique' : v.etatAssure === 'montant' ? C.money(v.prixAssure, false) : 'à valider',
        pieces: p.code ? PRC().piecesRecentesTarif(p, 30) : 0 };
    });
  }

  function badgeEtatPrix(r) {
    var ton = { 'En vigueur': 'success', 'Proposition en attente': 'warning', 'Changement à venir': 'info', 'Provisoire': 'warning', 'Sans prix en vigueur': 'danger' }[r.etat] || 'neutral';
    return U.badge(r.etat, ton);
  }
  function celluleAssure(r) {
    if (r.etat === 'Sans prix en vigueur') return el('span.text-xs.italic.text-rose-600', { text: 'à valider' });
    if (r.etatAssure === 'nc') return U.badge('NON COUVERT', 'warning');
    if (r.etatAssure === 'manquant') return el('span.text-xs.italic.text-rose-600', { text: 'à valider' });
    if (r.etatAssure === 'unique') return el('span.text-xs.text-slate-500', { text: 'prix unique' });
    return el('span', { text: C.money(r.pa, false) });
  }

  /** L'historique d'un prix : toutes les versions, la comparaison de deux d'entre elles. */
  function blocHistorique(code) {
    var h = D.TARIFS.lire();
    var vs = PRC().versionsTarifDe(code);
    var wrap = el('div.space-y-3');
    if (!vs.length) { wrap.appendChild(K.note('Aucune version de prix pour cette prestation.', { tone: 'info' })); return wrap; }
    var jour = jourPrix();
    var enVigueur = h ? D.TARIFS.enVigueur(h, code, jour) : null;
    function etatVersion(v) {
      if (v.statut === 'propose') return U.badge('Proposée', 'warning');
      if (v.statut === 'refuse') return U.badge('Refusée', 'danger');
      if (v.statut === 'retire') return U.badge('Retirée', 'neutral');
      if (enVigueur && enVigueur.id === v.id) return U.badge('En vigueur', 'success');
      if (v.dateEffet && v.dateEffet > jour) return U.badge('À venir', 'info');
      return U.badge('Remplacée', 'neutral');
    }
    function colonneAssure(v) {
      return v.etatAssure === 'nc' ? 'NON COUVERT' : v.etatAssure === 'manquant' ? 'à valider' : v.etatAssure === 'unique' ? 'prix unique' : C.money(v.prixAssure, false);
    }
    wrap.appendChild(U.dataTable({
      rows: vs.slice().reverse(), searchable: false, pageSize: 20, exportName: 'historique-prix-' + code,
      columns: [
        { key: 'version', label: 'Version', align: 'right', nowrap: true },
        { key: 'dateEffet', label: 'Date d’effet', nowrap: true, render: function (v) { return v.dateEffet ? C.dateFR(v.dateEffet) : (v.aDater ? el('span.text-xs.italic.text-slate-500', { text: 'à fixer à la décision' }) : 'Depuis l’origine'); } },
        { key: 'prixNonAssure', label: 'Non assuré', align: 'right', render: function (v) { return argent(v.etatNonAssure === 'manquant' ? null : v.prixNonAssure); } },
        { key: 'prixAssure', label: 'Assuré', align: 'right', render: function (v) { return colonneAssure(v); }, text: colonneAssure },
        { key: 'statut', label: 'Statut', render: etatVersion, text: function (v) { return v.statut; } },
        { key: 'origine', label: 'Origine', render: function (v) { return LIBELLE_ORIGINE[v.origine] || v.origine || 'Non renseigné'; } },
        { key: 'proposePar', label: 'Proposée par', render: function (v) { return v.proposePar ? v.proposePar + (v.proposeLe ? ' le ' + C.dateFR(v.proposeLe) : '') : 'Non renseigné'; } },
        { key: 'decidePar', label: 'Décidée par', render: function (v) { return v.decidePar ? v.decidePar + (v.roleDecision ? ' (' + v.roleDecision + ')' : '') + (v.decideLe ? ' le ' + C.dateFR(v.decideLe) : '') : (v.statut === 'propose' ? 'En attente' : 'Non renseigné'); } },
        { key: 'motif', label: 'Motif', render: function (v) { return v.motifDecision ? v.motif + ' / ' + v.motifDecision : (v.motif || 'Non renseigné'); } },
      ],
    }));
    if (vs.length > 1) {
      var opts = vs.map(function (v) { return { value: String(v.version), label: 'Version ' + v.version + (v.dateEffet ? ' (' + C.dateFR(v.dateEffet) + ')' : '') }; });
      var a = el('select.select.w-auto', { 'aria-label': 'Version de départ' }), b = el('select.select.w-auto', { 'aria-label': 'Version comparée' });
      opts.forEach(function (o) { a.appendChild(el('option', { value: o.value }, o.label)); b.appendChild(el('option', { value: o.value }, o.label)); });
      a.value = String(vs[vs.length - 2].version); b.value = String(vs[vs.length - 1].version);
      var sortie = el('div');
      function comparer() {
        C.clear(sortie);
        var va = vs.filter(function (v) { return String(v.version) === a.value; })[0], vb = vs.filter(function (v) { return String(v.version) === b.value; })[0];
        if (!va || !vb) return;
        function ecart(x, y) { return x == null || y == null ? 'non comparable' : (y - x >= 0 ? '+' : '') + C.money(y - x, false) + (x ? ' (' + (Math.round((y - x) / x * 1000) / 10).toLocaleString('fr-FR') + ' %)' : ''); }
        sortie.appendChild(U.descList([
          ['Prix non assuré', argent(va.etatNonAssure === 'manquant' ? null : va.prixNonAssure) + ' vers ' + argent(vb.etatNonAssure === 'manquant' ? null : vb.prixNonAssure)],
          ['Variation du non assuré', ecart(va.etatNonAssure === 'manquant' ? null : va.prixNonAssure, vb.etatNonAssure === 'manquant' ? null : vb.prixNonAssure)],
          ['Prix assuré', colonneAssure(va) + ' vers ' + colonneAssure(vb)],
          ['Variation de l’assuré', va.etatAssure === 'montant' && vb.etatAssure === 'montant' ? ecart(va.prixAssure, vb.prixAssure) : 'non comparable'],
        ], 'grid-cols-1'));
      }
      a.addEventListener('change', comparer); b.addEventListener('change', comparer);
      wrap.appendChild(U.card('Comparer deux versions', el('div.space-y-3', null, [el('div.flex.flex-wrap.items-center.gap-2', null, [a, el('span.text-sm.text-slate-500', { text: 'vers' }), b]), sortie])));
      comparer();
    }
    return wrap;
  }

  /** La modale de proposition d'un changement de prix (ou, avec `creation`, d'une nouvelle prestation). */
  function modaleProposition(ligne, apres) {
    var h = D.TARIFS.lire();
    var p = ligne ? h.parCode[ligne.code] : null;
    var s = p ? D.TARIFS.instantane(h, p, jourPrix()) : null;
    var champs = [];
    if (!ligne) {
      champs.push({ name: 'code', label: 'Code', type: 'text', required: true });
      champs.push({ name: 'libelle', label: 'Libellé de facturation', type: 'text', required: true, col: 'full' });
      champs.push({ name: 'famille', label: 'Famille', type: 'select', required: true,
        options: FAMILLES_PRESTATIONS.map(function (f) { return { value: f[0], label: f[1] }; }).concat([{ value: 'LABO', label: 'Analyses de laboratoire' }, { value: 'IMAGERIE', label: 'Imagerie médicale' }]) });
      champs.push({ name: 'secteur', label: 'Secteur', type: 'text' });
    }
    champs.push({ name: 'prixNonAssure', label: 'Prix non assuré (FCFA)', type: 'money', required: true, value: s ? s.na : null, hint: 'Un montant entier, strictement positif.' });
    champs.push({ name: 'etatAssure', label: 'Colonne assurée', type: 'select', required: true, value: s ? s.etatAssure : 'montant',
      options: [{ value: 'montant', label: 'Un montant' }, { value: 'nc', label: 'NON COUVERT par les assurances' }, { value: 'manquant', label: 'Non renseignée (ligne non facturable à l’assuré)' }, { value: 'unique', label: 'Prix unique (aucune colonne assurée)' }] });
    champs.push({ name: 'prixAssure', label: 'Prix assuré (FCFA)', type: 'money', value: s && s.etatAssure === 'montant' ? s.pa : null, hint: 'Renseigné seulement quand la colonne assurée est un montant.' });
    var peutPassee = PRC().peutDatePasseeTarif(), peutValider = PRC().peutDeciderTarif();
    champs.push({ name: 'dateEffet', label: 'Date d’effet', type: 'date', required: true, value: jourPrix(), hint: peutPassee
      ? 'Aujourd’hui ou plus tard ; une date antérieure se coche ci-dessous et se motive. Le prix en vigueur ne change qu’à cette date, et seulement après un Oui.'
      : 'Au plus tôt aujourd’hui. Le prix en vigueur ne change qu’à cette date, et seulement après un Oui.' });
    if (peutPassee) champs.push({ name: 'datePassee', label: 'Date antérieure à aujourd’hui (refusée si une pièce porte déjà cette prestation depuis cette date)', type: 'checkbox', col: 'full' });
    champs.push({ name: 'motif', label: 'Motif du changement', type: 'textarea', required: true, col: 'full' });
    var f = U.form(champs, {});
    /* L'INFO-BULLE (T6, Direction, 11/11/2026) : l'utilisateur qui modifie un prix apprend que la date passée est une autorité de la DAF et de la Direction. Les profils sont
       lus du moteur, jamais écrits ici. */
    var msgInfo = peutPassee
      ? 'Vous détenez l’autorité de la date d’effet antérieure : cochez la case et motivez. Elle est refusée si une pièce porte déjà cette prestation depuis cette date.'
      : 'Une date d’effet antérieure à aujourd’hui est une autorité de ' + PRC().profilsDatePassee() + ' : demandez-la à l’un de ces profils.';
    var champDate = f.querySelector('#f_dateEffet'), lblDate = f.querySelector('label[for="f_dateEffet"]');
    if (champDate) champDate.title = msgInfo;
    if (lblDate) lblDate.appendChild(el('span.ml-1.inline-flex.align-middle.text-slate-400', { title: msgInfo, tabindex: '0', 'aria-label': msgInfo, 'data-info-date-passee': '' }, C.icon('info', 'h-3.5 w-3.5')));
    var info = ligne
      ? K.note('Prix en vigueur aujourd’hui : <strong>' + argent(s ? s.na : null) + '</strong> non assuré. Une proposition <strong>ne change rien</strong> tant que la Direction, la Directrice Administrative ou l’administrateur n’a pas répondu Oui ; les pièces déjà émises gardent leur prix.', { tone: 'info' })
      : K.note('La prestation est créée sans prix en vigueur : elle ne se facture qu’après le Oui qui valide sa première version.', { tone: 'info' });
    var etats = K.note('<strong>Deux états, visibles :</strong> « Enregistrer » dépose une <strong>proposition</strong> (à valider : rien ne change) ; '
      + (peutValider ? '« Valider » la met <strong>en vigueur</strong> à sa date d’effet, en un geste tracé avec votre rôle.' : '« Valider » est réservé à la Direction, à la Directrice Administrative et à l’administrateur : leur décision suit votre proposition.'), { tone: 'info', icon: 'git-compare' });
    function envoyer(valider) {
      var v = f.collect(); if (!v) return;
      var o = { code: ligne ? ligne.code : v.code, prixNonAssure: v.prixNonAssure, etatAssure: v.etatAssure, prixAssure: v.prixAssure, dateEffet: v.dateEffet, motif: v.motif, datePassee: v.datePassee === true, valider: valider };
      if (!ligne) o.creation = { libelle: v.libelle, famille: v.famille, secteur: v.secteur || null, source: 'Saisi à l’écran « Tarifs et prix »' };
      var r = PRC().proposerTarif(o);
      if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
      m.close();
      if (r.valideeEnUnGeste) U.toast('Changement de prix validé : il prend effet le ' + C.dateFR(r.version.dateEffet) + '.', { type: 'success', detail: 'Validé en un geste par votre rôle ; les pièces déjà émises gardent leur prix.' });
      else U.toast('Proposition enregistrée : elle attend la décision (Oui ou Non).', { type: 'success', detail: 'Le prix en vigueur ne change pas avant le Oui.' });
      if (apres) apres(r.valideeEnUnGeste ? null : 'alertes');
    }
    var m = U.modal({
      title: ligne ? 'Proposer un changement de prix' : 'Nouvelle prestation', subtitle: ligne ? ligne.code + ' : ' + ligne.libelle : null, size: 'md',
      body: el('div.space-y-3', null, [info, etats, f]),
      footer: [
        K.btn('Annuler', { onclick: function () { m.close(); } }),
        K.btn('Enregistrer', { icon: 'send', title: 'Enregistrer comme proposition : à valider', onclick: function () { envoyer(false); } }),
        /* La commande « Valider » est ABSENTE hors de la liste de rôles de la famille ; le moteur refuse de toute façon (VALIDATION_RESERVEE). */
        peutValider ? K.btn('Valider', { variant: 'primary', icon: 'shield-check', title: 'Mettre en vigueur à la date d’effet, en un geste', onclick: function () { envoyer(true); } }) : null,
      ].filter(Boolean),
    });
    U.icons(document.body);
  }

  function decider(v, decision, apres) {
    var r;
    if (decision === 'oui') {
      var champDate = v.dateEffet ? null : el('input.input', { type: 'date', value: jourPrix(), min: jourPrix(), 'aria-label': 'Date d’effet' });
      var msg = 'Le prix <strong>' + v.code + '</strong> passera à <strong>' + argent(v.prixNonAssure) + '</strong> non assuré'
        + (v.etatAssure === 'montant' ? ' et <strong>' + C.money(v.prixAssure, false) + '</strong> assuré' : '') + (v.dateEffet ? ', à partir du <strong>' + C.dateFR(v.dateEffet) + '</strong>' : ', à la date que vous fixez ci-dessous')
        + '. Les pièces déjà émises gardent leur prix.';
      var corps = el('div.space-y-3', null, [K.note(msg, { tone: 'info' }), champDate ? el('div', null, [el('label.label', { text: 'Date d’effet' }), champDate]) : null]);
      var mo = U.modal({
        title: 'Valider ce changement de prix ?', size: 'sm', body: corps,
        footer: [K.btn('Annuler', { onclick: function () { mo.close(); } }), K.btn('Oui, valider', { variant: 'primary', icon: 'check', onclick: function () {
          r = PRC().deciderTarif(v.id, 'oui', { dateEffet: champDate ? champDate.value : null });
          if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
          mo.close(); U.toast('Changement de prix validé.', { type: 'success' }); apres('alertes');
        } })],
      });
      return;
    }
    U.confirm({ title: 'Refuser ce changement de prix ?', message: 'Le prix de <strong>' + v.code + '</strong> ne change pas. Le refus reste lisible à l’historique avec son motif.', confirmLabel: 'Non, refuser', danger: true, requireMotif: true })
      .then(function (rep) {
        if (!rep) return;
        r = PRC().deciderTarif(v.id, 'non', { motif: rep.motif });
        if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
        U.toast('Changement de prix refusé.', { type: 'success' }); apres('alertes');
      });
  }

  /** « Oui à tout », ENCADRÉ : jamais sans la comparaison ligne à ligne sous les yeux. Chaque ligne passe par la décision ordinaire ; celles qui ne passent pas sont nommées. */
  function ouiATout(versions, apres) {
    var lignes = lignesComparaison(versions);
    var seuil = PRC().seuilVariationAlerte();
    var aDater = versions.some(function (v) { return !v.dateEffet; });
    var champDate = aDater ? el('input.input', { type: 'date', value: jourPrix(), min: jourPrix(), 'aria-label': 'Date d’effet des propositions à dater' }) : null;
    var table = K.miniTable(['Code', 'Prestation', 'Non assuré en vigueur', 'Non assuré proposé', 'Variation', 'Assuré en vigueur', 'Assuré proposé', 'Date d’effet', 'Pièces (30 jours)'],
      lignes.map(function (r) {
        return [r.code, r.libelle, argent(r.actuelNA), argent(r.propose), r.pct == null ? 'non comparable' : (r.pct > 0 ? '+' : '') + r.pct.toLocaleString('fr-FR') + ' %', r.actuelA, r.proposeA,
          r.v.dateEffet ? C.dateFR(r.v.dateEffet) : 'à fixer', C.num(r.pieces)];
      }));
    var corps = el('div.space-y-3', { 'data-comparaison-oui-a-tout': '' }, [
      K.note('<strong>' + lignes.length + ' changement(s) de prix</strong> vont être acceptés après lecture de cette comparaison. Chaque ligne passe par le contrôle d’usage : celles qu’une pièce déjà émise empêche sont refusées en nommant la pièce, les autres prennent effet. Les pièces déjà émises gardent leur prix.'
        + (seuil != null ? ' Une variation au-delà de ' + seuil + ' % n’est jamais acceptée en bloc : elle se décide seule.' : ''), { tone: 'warning', icon: 'triangle-alert' }),
      champDate ? el('div', null, [el('label.label', { text: 'Date d’effet des propositions à dater' }), champDate]) : null,
      el('div.max-h-96.overflow-auto', null, table),
    ].filter(Boolean));
    var mo = U.modal({
      title: 'Oui à tout : comparaison ligne à ligne', size: 'xl', body: corps,
      footer: [K.btn('Annuler', { onclick: function () { mo.close(); } }), K.btn('Oui à tout (' + lignes.length + ')', { variant: 'primary', icon: 'check-check', onclick: function () {
        var r = PRC().deciderTousTarifs({ comparaisonAffichee: true, ids: versions.map(function (v) { return v.id; }), dateEffet: champDate ? champDate.value : null });
        if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
        mo.close();
        U.toast(r.acceptees.length + ' changement(s) accepté(s)' + (r.refusees.length ? ', ' + r.refusees.length + ' refusé(s) par le moteur' : '') + (r.exclues.length ? ', ' + r.exclues.length + ' à décider seul(s)' : '') + '.',
          { type: r.refusees.length || r.exclues.length ? 'warning' : 'success', detail: r.refusees.slice(0, 3).map(function (x) { return x.code + ' : ' + x.refus; }).join(' ; ') || null });
        if (apres) apres('alertes');
      } })],
    });
    U.icons(document.body);
  }

  function imprimerGrille(lignes, titre) {
    P.etat({
      titre: titre, sousTitre: 'Prix en vigueur au ' + C.dateFR(jourPrix()) + ' : ' + lignes.length + ' prestations',
      contenu: P.tableau([
        { label: 'Code', key: 'code' }, { label: 'Libellé', key: 'libelle' },
        { label: 'Non assuré', align: 'right', value: function (r) { return argent(r.na); } },
        { label: 'Assuré', align: 'right', value: function (r) { return r.etatAssure === 'nc' ? 'NON COUVERT' : r.etatAssure === 'unique' ? 'prix unique' : argent(r.pa); } },
        { label: 'Version', align: 'right', value: function (r) { return r.version == null ? '' : String(r.version); } },
      ], lignes),
      signatures: [{ role: 'La Directrice Administrative', nom: 'TAKI Alimatou' }, { role: 'La Direction', nom: '' }],
    });
  }

  global.SIGH.screen('cfg-tarifs', {
    title: 'Tarifs et prix',
    description: 'Le référentiel de prix unique : prestations, analyses, imagerie et produits (prix d’achat), l’historique de chaque prix et les changements en attente de décision.',
    regle: 'Une <strong>seule liste de prix</strong> est lue par la caisse, la prescription, les soins, l’imagerie et les certificats. Le prix d’une pièce est celui '
      + 'qui était en vigueur à la <strong>date de la pièce</strong> : un changement <strong>ne touche jamais une pièce déjà émise</strong>, il se versionne par date d’effet. '
      + '<strong>Proposer</strong> un changement et le <strong>valider</strong> (Oui ou Non) sont deux droits distincts ; une proposition ne change rien avant le Oui. '
      + 'Un prix absent se dit « à valider », jamais zéro.',
    actions: function () {
      var a = [
        K.commande('Nouvelle prestation', { variant: 'primary', icon: 'plus', onclick: function () { modaleProposition(null, rafraichirEcran); } }),
        /* « Importer les données » : le jeu `tarifs`, selon le droit d'IMPORTER de ce jeu (lot IMP-A) ; chaque ligne passe par la MÊME proposition que la saisie à l'écran. */
        K.importer(['tarifs', 'tarifs-produits']),
        K.btn('Imprimer la grille', { icon: 'printer', onclick: function () { imprimerGrille(lignesTarifs(function () { return true; }).filter(function (r) { return r.etat !== 'Sans prix en vigueur'; }), 'Grille tarifaire'); } }),
      ];
      return a.filter(Boolean);
    },
    render: function (root) {
      var host = el('div.space-y-4');
      root.appendChild(host);
      var onglet = null, tabs = null;
      rafraichirEcran = function (vers) { onglet = vers || onglet; peindre(); };
      peindre();
      return null;

      function peindre() {
        var tous = lignesTarifs(function () { return true; });
        var h = D.TARIFS.lire();
        var peutDecider = PRC().peutDeciderTarif();
        var enAttente = h ? h.versions.filter(function (v) { return v.statut === 'propose'; }) : [];
        C.clear(host);
        host.appendChild(U.kpiGrid([
          { label: 'Prestations tarifées', value: C.num(tous.length), icon: 'tags', tone: 'navy', hint: 'au jour du ' + C.dateFR(jourPrix()) },
          { label: 'Prix en vigueur', value: C.num(tous.filter(function (r) { return r.etat !== 'Sans prix en vigueur'; }).length), icon: 'badge-check', tone: 'success' },
          { label: 'Propositions en attente', value: C.num(enAttente.length), icon: 'hourglass', tone: enAttente.length ? 'warning' : 'success', hint: 'Oui ou Non à donner' },
          { label: 'Sans prix en vigueur', value: C.num(tous.filter(function (r) { return r.etat === 'Sans prix en vigueur'; }).length), icon: 'triangle-alert', tone: tous.some(function (r) { return r.etat === 'Sans prix en vigueur'; }) ? 'danger' : 'success', hint: 'ligne non facturable' },
        ]));

        function tableauPrestations(lignes, vide) {
          return U.dataTable({
            rows: C.sortBy(lignes, 'code'), pageSize: 15, exportName: 'tarifs-et-prix', emptyMessage: vide || 'Aucune prestation.',
            filters: [{ name: 'etat', label: 'État du prix', options: ETATS_PRIX }, { name: 'couverture', label: 'Couverture', options: ['Toutes compagnies', 'SOS seule', 'Non couvert'] }],
            columns: [
              { key: 'code', label: 'Code', nowrap: true, render: function (r) { return el('span.font-mono.text-xs.font-semibold.text-navy-800', { text: r.code }); } },
              { key: 'libelle', label: 'Libellé de facturation' },
              { key: 'famille', label: 'Famille', render: function (r) { var f = FAMILLES_PRESTATIONS.filter(function (x) { return x[0] === r.famille; })[0]; return f ? f[1] : (r.famille === 'LABO' ? 'Analyses' : r.famille === 'IMAGERIE' ? 'Imagerie' : r.famille); } },
              { key: 'secteur', label: 'Secteur', render: function (r) { return r.secteur || el('span.text-xs.italic.text-slate-400', { text: 'Non renseigné' }); } },
              { key: 'na', label: 'Prix non assuré', align: 'right', render: function (r) { return r.na == null ? el('span.text-xs.italic.text-rose-600', { text: 'à valider' }) : el('span.font-semibold', { text: C.money(r.na, false) }); }, text: function (r) { return r.na == null ? 'à valider' : C.money(r.na, false); } },
              { key: 'pa', label: 'Prix assuré', align: 'right', render: celluleAssure, text: function (r) { return r.etatAssure === 'nc' ? 'NON COUVERT' : r.pa == null ? 'à valider' : C.money(r.pa, false); } },
              { key: 'couverture', label: 'Couverture' },
              { key: 'depuis', label: 'En vigueur depuis', nowrap: true, render: function (r) { return r.version == null ? '' : (r.depuis ? C.dateFR(r.depuis) : 'L’origine'); }, text: function (r) { return r.depuis || ''; } },
              { key: 'version', label: 'Version', align: 'right', render: function (r) { return r.version == null ? '' : 'v' + r.version; }, text: function (r) { return r.version == null ? '' : 'v' + r.version; } },
              { key: 'etat', label: 'État', render: badgeEtatPrix, text: function (r) { return r.etat; } },
            ],
            rowActions: function (r) {
              return [
                K.iconBtn('eye', 'Consulter', function () {
                  U.drawer({
                    title: r.code + ' : ' + r.libelle, subtitle: 'Version en vigueur et historique des prix', width: 'max-w-3xl',
                    body: el('div.space-y-4', null, [
                      K.grid([['Code', r.code], ['Libellé de facturation', r.libelle], ['Libellé de la grille', r.libelleGrille || 'Identique'], ['Famille', r.famille],
                        ['Autres codes', r.alias || 'Aucun'], ['Secteur', r.secteur || 'Non renseigné'], ['Couverture', r.couverture],
                        ['Origine du prix', r.source || 'Non renseigné']]),
                      r.attente ? K.note('<strong>' + r.attente + ' proposition(s) en attente</strong> pour cette prestation : le prix en vigueur ne change pas avant le Oui.', { tone: 'warning', icon: 'hourglass' }) : null,
                      blocHistorique(r.code),
                    ]),
                  });
                }),
                K.commandeIcone('pencil', 'Proposer un changement', function () { modaleProposition(r, rafraichirEcran); }),
                (function () { var mq = marquageDeLaLigne(r.code); return mq ? K.boutonValider(mq.famille, mq.id, { size: 'sm', apres: function () { rafraichirEcran(); } }) : null; })(),
              ].filter(Boolean);
            },
          });
        }

        var enveloppeFamille = function (codes) { return function (p) { return codes.indexOf(p.famille) >= 0; }; };
        var items = [
          { id: 'prestations', label: 'Prestations', badge: tous.filter(function (r) { return FAMILLES_PRESTATIONS.some(function (f) { return f[0] === r.famille; }); }).length,
            render: function () {
              var lignes = lignesTarifs(enveloppeFamille(FAMILLES_PRESTATIONS.map(function (f) { return f[0]; })));
              return el('div.space-y-3', null, [
                K.note('Consultations, actes, hospitalisation (la journée par type de chambre), actes médico-infirmiers, gynéco-obstétrique et certificats. Le <strong>libellé de facturation</strong> est celui sur lequel les conventions d’assurance s’appuient pour leurs exclusions : il ne se change pas à la légère.', { tone: 'info', icon: 'tags' }),
                tableauPrestations(lignes, 'Aucune prestation dans cette famille.'),
              ]);
            } },
          { id: 'analyses', label: 'Analyses', badge: tous.filter(function (r) { return r.famille === 'LABO'; }).length,
            render: function () {
              var lignes = lignesTarifs(enveloppeFamille(['LABO']));
              var sansGrille = h.tarifs.filter(function (p) { return p.codeAnalyse && !p.codeGrille; }).map(function (p) { return p.code; });
              var sansAnalyse = h.tarifs.filter(function (p) { return p.famille === 'LABO' && p.codeGrille && !p.codeAnalyse && !p.codeActe; }).map(function (p) { return p.code; });
              return el('div.space-y-3', null, [
                K.note('Le <strong>prix</strong> des analyses se propose et se décide ici. La désignation, l’échantillon, le délai et le modèle de résultat restent au <strong>catalogue des analyses</strong> du laboratoire. Les prix de la grille imprimée sont des <strong>propositions</strong> (onglet Alertes) : le prix facturé aujourd’hui reste en vigueur tant que la Direction n’a pas répondu.', { tone: 'info', icon: 'flask-conical' }),
                (sansGrille.length || sansAnalyse.length) ? K.note('<strong>Écarts entre les sources.</strong> ' + sansGrille.length + ' analyse(s) n’ont aucune ligne de grille de même libellé (' + sansGrille.join(', ') + ') : un seul prix, celui de la caisse. '
                  + sansAnalyse.length + ' ligne(s) de grille LABO n’ont pas d’analyse (' + (sansAnalyse.join(', ') || 'aucune') + ').', { tone: 'warning', icon: 'scale' }) : null,
                K.btn('Ouvrir le catalogue des analyses', { icon: 'list-checks', onclick: function () { global.SIGH.app.go('m5-catalogue'); } }),
                tableauPrestations(lignes, 'Aucune analyse.'),
              ]);
            } },
          { id: 'imagerie', label: 'Imagerie', badge: tous.filter(function (r) { return r.famille === 'IMAGERIE'; }).length,
            render: function () {
              var lignes = lignesTarifs(enveloppeFamille(['IMAGERIE']));
              return el('div.space-y-3', null, [
                K.note('Les prix des examens d’imagerie. Le modèle de compte rendu (variables, modalités) reste au <strong>catalogue de l’imagerie</strong>. Les seize tarifs d’attente (radiographie, mammographie, scanner, IRM) sont marqués « provisoire » tant que la Direction ne les a pas arrêtés.', { tone: 'info', icon: 'scan-line' }),
                K.btn('Ouvrir le catalogue de l’imagerie', { icon: 'scan-line', onclick: function () { global.SIGH.app.go('cfg-imagerie-catalogue'); } }),
                tableauPrestations(lignes, 'Aucun examen d’imagerie.'),
              ]);
            } },
          { id: 'produits', label: 'Produits', badge: S.collection('produits').active().length,
            render: function () {
              /* LECTURE SEULE (option B, Direction, 11/11/2026) : le prix d'achat est VERSIONNÉ par le même moteur que les prestations (famille PRODUIT) mais il se change au
                 « Référentiel produits » (« Changer le prix d'achat ») ou par l'import des prix d'achat ; ici, aucune commande d'écriture. Le prix de vente est DÉRIVÉ. */
              var jour = jourPrix(), hh = D.TARIFS.lire();
              /* LA LISTE « À VALORISER » (lot T5b) : les articles repris avec leur stock mais sans prix d'achat, lus à la source UNIQUE (`PR.produitsAValoriser`). */
              var aValoriser = {}, nbAValoriser = 0;
              PRC().produitsAValoriser().forEach(function (x) { aValoriser[x.code] = x; nbAValoriser++; });
              var lignes = S.collection('produits').active().map(function (pr) {
                var p = hh && hh.parProduit[pr.code], s = p ? D.TARIFS.instantane(hh, p, jour) : null;
                var vs = p ? (hh.vers[p.code] || []) : [];
                var attente = vs.filter(function (v) { return v.statut === 'propose'; }).length;
                var avenir = vs.filter(function (v) { return v.statut === 'valide' && v.dateEffet && v.dateEffet > jour; }).length;
                var etat = !s ? 'Sans prix en vigueur' : s.na == null ? 'Prix d’achat à valider' : attente ? 'Proposition en attente' : avenir ? 'Changement à venir' : 'En vigueur';
                return { id: pr.id, produit: pr, code: pr.code, designation: pr.designation, categorie: pr.categorie, achat: s ? s.na : null, aValoriser: !!aValoriser[pr.code],
                  vente: s && s.na != null ? D.TARIFS.prixVenteProduit(pr.categorie, s.vrs) : null, depuis: s ? s.dateEffet : null, version: s ? s.version : null, etat: etat };
              });
              var ETATS_PRODUIT = ['En vigueur', 'Proposition en attente', 'Changement à venir', 'Prix d’achat à valider', 'Sans prix en vigueur'];
              var peutOuvrir = global.SIGH.nav.can(S.session().role, global.SIGH.nav.get('m6-produits'));
              return el('div.space-y-3', { 'data-onglet-produits': '' }, [
                nbAValoriser ? el('div', { 'data-produits-a-valoriser': String(nbAValoriser) }, [K.note('<strong>' + C.num(nbAValoriser) + ' produit(s) à valoriser</strong> : prix d’achat non renseigné. Ces articles ont été repris avec leur stock '
                  + 'et ne se facturent pas tant qu’un premier prix n’est pas décidé. Le filtre « À valoriser » les liste ; le premier prix se propose au Référentiel produits (« Changer le prix d’achat »), puis la Directrice Administrative décide (Oui ou Non).', { tone: 'warning', icon: 'triangle-alert' })]) : null,
                K.note('<strong>Lecture seule.</strong> RG-02 : un médicament se facture au <strong>prix d’achat, sans marge</strong> ; son prix de vente est <strong>dérivé</strong> du prix d’achat en vigueur. '
                  + 'Le prix d’achat se versionne par date d’effet comme un prix de prestation (une pièce déjà émise garde le prix de sa date) et se change <strong>au Référentiel produits</strong> '
                  + '(« Changer le prix d’achat », décision Oui ou Non) ou par l’importation des prix d’achat. Le bouton « Historique de prix » de chaque ligne ouvre toutes ses versions.', { tone: 'info', icon: 'pill' }),
                peutOuvrir
                  ? K.btn('Modifier dans Référentiel produits', { icon: 'pill', onclick: function () { global.SIGH.app.go('m6-produits'); } })
                  : el('p.text-xs.text-slate-500', { text: 'Modifier dans Référentiel produits : écran que votre profil n’ouvre pas ; le prix d’achat se change par le gestionnaire de stock ou la Directrice Administrative.' }),
                U.dataTable({
                  rows: lignes, pageSize: 15, exportName: 'produits-prix-en-vigueur', defaultSort: 'designation', emptyMessage: 'Aucun produit.',
                  filters: [
                    { name: 'categorie', label: 'Catégorie', options: D.CATEGORIES_PRODUIT.map(function (c) { return { value: c.id, label: c.label }; }) },
                    { name: 'etat', label: 'État du prix', options: ETATS_PRODUIT },
                    { name: 'valoriser', label: 'À valoriser', options: [{ value: 'oui', label: 'À valoriser (prix d’achat non renseigné)' }], match: function (r) { return r.aValoriser; } },
                  ],
                  columns: [
                    { key: 'code', label: 'Code', nowrap: true, render: function (r) { return el('span.font-mono.text-xs.font-semibold.text-navy-800', { text: r.code }); } },
                    { key: 'designation', label: 'Désignation' },
                    { key: 'categorie', label: 'Catégorie', text: function (r) { var c = D.CATEGORIES_PRODUIT.filter(function (x) { return x.id === r.categorie; })[0]; return c ? c.label : r.categorie; } },
                    { key: 'achat', label: 'Prix d’achat en vigueur', align: 'right', render: function (r) { return r.achat == null ? el('span.text-xs.italic.text-rose-600', { text: 'à valider' }) : el('span.font-semibold', { text: C.money(r.achat, false) }); }, text: function (r) { return r.achat == null ? 'à valider' : C.money(r.achat, false); } },
                    { key: 'vente', label: 'Prix de vente (dérivé)', align: 'right', render: function (r) { return r.vente == null ? el('span.text-xs.italic.text-rose-600', { text: 'à valider' }) : C.money(r.vente, false); }, text: function (r) { return r.vente == null ? 'à valider' : C.money(r.vente, false); } },
                    { key: 'marge', label: 'Marge', align: 'right', value: function (r) { return r.vente == null || r.achat == null ? null : r.vente - r.achat; },
                      render: function (r) { if (r.vente == null || r.achat == null) return ''; var m = r.vente - r.achat; return m === 0 ? U.badge('Sans marge', 'success') : el('span.font-semibold.text-warning-600', { text: C.money(m, false) }); } },
                    { key: 'depuis', label: 'En vigueur depuis', nowrap: true, render: function (r) { return r.version == null ? '' : (r.depuis ? C.dateFR(r.depuis) : 'L’origine'); }, text: function (r) { return r.depuis || ''; } },
                    { key: 'version', label: 'Version', align: 'right', render: function (r) { return r.version == null ? '' : 'v' + r.version; }, text: function (r) { return r.version == null ? '' : 'v' + r.version; } },
                    { key: 'etat', label: 'État', render: function (r) { return U.badge(r.etat, { 'En vigueur': 'success', 'Proposition en attente': 'warning', 'Changement à venir': 'info', 'Prix d’achat à valider': 'danger', 'Sans prix en vigueur': 'danger' }[r.etat] || 'neutral'); }, text: function (r) { return r.etat; } },
                  ],
                  /* Une LECTURE par ligne : « Historique de prix », offerte à tout profil qui voit la ligne. Aucune commande d'écriture. */
                  rowActions: function (r) { return [K.boutonHistoriquePrix(r.produit, {})]; },
                }),
              ].filter(Boolean));
            } },
          { id: 'alertes', label: 'Alertes', badge: enAttente.length,
            render: function () {
              var lignes = enAttente.map(function (v) {
                var p = h.parCode[v.code] || {};
                var s = D.TARIFS.instantane(h, p, v.dateEffet || jourPrix());
                var delta = s && s.na != null && v.prixNonAssure != null && s.na ? Math.round((v.prixNonAssure - s.na) / s.na * 1000) / 10 : null;
                return { id: v.id, v: v, code: v.code, libelle: (p.libelle || v.code) + (p.famille === 'PRODUIT' ? ' (prix d’achat, prix de vente dérivé)' : ''), actuelNA: s ? s.na : null, actuelPA: s ? s.pa : null, actuelEtat: s ? s.etatAssure : null,
                  propose: v.prixNonAssure, proposeA: v.etatAssure === 'montant' ? v.prixAssure : null, etatA: v.etatAssure, delta: delta, lot: LIBELLE_ORIGINE[v.origine] || v.origine,
                  dateEffet: v.dateEffet || '', par: v.proposePar || '', motif: v.motif || '', pieces: p.code ? PRC().piecesRecentesTarif(p, 30) : 0 };
              });
              var tableauAlertes = null;
              return el('div.space-y-3', null, [
                (peutDecider && enAttente.length) ? el('div.flex.flex-wrap.items-center.gap-2', null, [
                  K.btn('Oui à tout', { icon: 'check-check', title: 'Accepter les propositions affichées (filtres compris), après lecture de la comparaison ligne à ligne', onclick: function () {
                    var choisies = tableauAlertes ? tableauAlertes.lignesFiltrees().map(function (r) { return r.v; }) : enAttente;
                    if (!choisies.length) { U.toast('Aucune proposition affichée.', { type: 'warning' }); return; }
                    ouiATout(choisies, rafraichirEcran);
                  } }),
                  el('span.text-xs.text-slate-500', { text: 'Porte sur les lignes affichées (filtres et recherche compris) ; la comparaison ligne à ligne s’affiche avant toute acceptation en bloc.' }),
                ]) : null,
                K.note('Chaque ligne est un <strong>changement de prix en attente</strong> : l’ancien prix reste en vigueur, le nouveau ne s’applique qu’après le <strong>Oui</strong>, à sa date d’effet. Un <strong>Non</strong> exige son motif. '
                  + (peutDecider ? 'Vous pouvez décider.' : 'Décider revient aux rôles qui détiennent le droit « Décider un changement de prix » (aujourd’hui : ' + PRC().libellesDecidentPrix() + ') : vous lisez les propositions sans les trancher.'), { tone: 'warning', icon: 'hourglass' }),
                (tableauAlertes = U.dataTable({
                  rows: lignes, pageSize: 15, exportName: 'prix-en-attente', emptyMessage: 'Aucun changement de prix en attente.',
                  filters: [{ name: 'lot', label: 'Origine', options: Object.keys(LIBELLE_ORIGINE).map(function (k) { return LIBELLE_ORIGINE[k]; }) }],
                  columns: [
                    { key: 'code', label: 'Code', nowrap: true, render: function (r) { return el('span.font-mono.text-xs.font-semibold.text-navy-800', { text: r.code }); } },
                    { key: 'libelle', label: 'Prestation' },
                    { key: 'actuelNA', label: 'Non assuré en vigueur', align: 'right', render: function (r) { return argent(r.actuelNA); }, text: function (r) { return argent(r.actuelNA); } },
                    { key: 'propose', label: 'Non assuré proposé', align: 'right', render: function (r) { return el('span.font-semibold', { text: argent(r.propose) }); }, text: function (r) { return argent(r.propose); } },
                    { key: 'delta', label: 'Variation', align: 'right', render: function (r) { return r.delta == null ? 'non comparable' : (r.delta > 0 ? '+' : '') + r.delta.toLocaleString('fr-FR') + ' %'; }, text: function (r) { return r.delta == null ? '' : String(r.delta); } },
                    { key: 'proposeA', label: 'Assuré proposé', align: 'right', render: function (r) { return r.etatA === 'nc' ? 'NON COUVERT' : r.etatA === 'montant' ? C.money(r.proposeA, false) : r.etatA === 'unique' ? 'prix unique' : 'à valider'; }, text: function (r) { return r.etatA === 'montant' ? C.money(r.proposeA, false) : r.etatA; } },
                    { key: 'dateEffet', label: 'Date d’effet', nowrap: true, render: function (r) { return r.dateEffet ? C.dateFR(r.dateEffet) : el('span.text-xs.italic.text-slate-500', { text: 'à fixer au Oui' }); } },
                    { key: 'pieces', label: 'Pièces (30 jours)', align: 'right', render: function (r) { return el('span', { title: 'Pièces de vente portant cette prestation sur les trente derniers jours : ce que le changement touchera', text: C.num(r.pieces) }); } },
                    { key: 'lot', label: 'Origine' },
                    { key: 'par', label: 'Proposée par' },
                    { key: 'motif', label: 'Motif', render: function (r) { return el('span.text-xs.text-slate-600', { text: r.motif.length > 90 ? r.motif.slice(0, 90) + '…' : r.motif }); } },
                  ],
                  rowActions: function (r) {
                    if (!peutDecider) return [];
                    return [
                      K.btn('Oui', { size: 'sm', variant: 'primary', icon: 'check', onclick: function () { decider(r.v, 'oui', rafraichirEcran); } }),
                      K.btn('Non', { size: 'sm', icon: 'x', onclick: function () { decider(r.v, 'non', rafraichirEcran); } }),
                    ];
                  },
                })),
              ]);
            } },
          { id: 'historique', label: 'Historique',
            render: function (panneau) {
              var cadre = el('div.space-y-3');
              var sel = U.combo(C.sortBy(h.tarifs.filter(function (p) { return p.statut !== 'archive' && p.famille !== 'PRODUIT'; }), 'code').map(function (p) { return { value: p.code, label: p.code + ' : ' + p.libelle }; }), { placeholder: 'Choisir une prestation', searchPlaceholder: 'Code ou libellé…' });
              sel.addEventListener('change', function () { C.clear(cadre); if (sel.value) cadre.appendChild(blocHistorique(sel.value)); U.icons(cadre); });
              return el('div.space-y-3', null, [K.note('Toutes les versions d’un prix, y compris les propositions refusées ou retirées : l’historique ne vit pas au journal d’audit, qui est plafonné.', { tone: 'info', icon: 'history' }), el('div.max-w-xl', null, sel), cadre]);
            } },
        ];
        tabs = U.tabs(items, { onChange: function (id) { onglet = id; } });
        host.appendChild(tabs);
        if (onglet) setTimeout(function () { tabs.selectTab(onglet); }, 0);
        U.icons(host);
      }
    },
  });
  var rafraichirEcran = function () { /* posé au rendu */ };

  /* ==========================================================================
   * NATURES DE FACTURE
   * --------------------------------------------------------------------------
   * L'écran de facturation proposait cinq natures écrites dans son code, sans
   * Maternité ni Mise en observation — deux activités pourtant facturées tous
   * les jours. La liste devient un référentiel : la caisse en ajoute une sans
   * attendre une livraison logicielle.
   * ======================================================================== */
  function colNatures() { return S.collection('naturesFacture', { module: 'CFG', entite: 'nature de facture', prefix: 'NAT' }); }

  function champsNature() {
    return [
      { name: 'libelle', label: 'Nature de la facture', required: true, col: 'full' },
      { name: 'code', label: 'Code', help: 'Quatre lettres, laisser vide pour une attribution automatique.' },
      {
        name: 'secteur', label: 'Secteur émetteur', type: 'select', required: true,
        options: D.SECTEURS_ACTIVITE,
      },
      { name: 'source', label: 'Origine', col: 'full' },
    ];
  }

  global.SIGH.screen('cfg-natures-facture', {
    title: 'Natures de facture',
    description: 'Liste des natures proposées à l’émission d’une facture, administrable par la clinique.',
    regle: 'La caisse choisit la nature d’une facture dans cette liste. En ajouter une ici la rend '
      + '<strong>immédiatement disponible à l’émission</strong>, sans intervention sur le logiciel — '
      + 'c’est l’option « Ajouter » demandée par la Direction.',
    actions: function () {
      return [
        K.btn('Émettre une facture', { variant: 'primary', icon: 'receipt', onclick: function () { global.SIGH.app.go('m8-facturation'); } }),
        K.btn('Tarifs et prix', { icon: 'tag', onclick: function () { global.SIGH.app.go('cfg-tarifs'); } }),
        /* « Importer les données » : le jeu des natures de facture, selon le droit d'IMPORTER de ce jeu (lot IMP-B2). */
        K.importer('natures-facture'),
      ].filter(Boolean);
    },
    render: function (root) {
      dessiner();
      return null;

      function dessiner() {
        C.clear(root);
        var rows = C.sortBy(colNatures().active(), 'ordre');
        var host = el('div.space-y-4');

        host.appendChild(U.kpiGrid([
          { label: 'Natures disponibles', value: C.num(rows.length), icon: 'receipt-text', tone: 'navy' },
          { label: 'Secteurs couverts', value: C.num(Object.keys(C.groupBy(rows, 'secteur')).length), icon: 'layers', tone: 'info' },
          { label: 'Natures archivées', value: C.num(colNatures().archived().length), icon: 'archive', tone: 'neutral', hint: 'Restaurables depuis la corbeille' },
        ]));

        host.appendChild(U.dataTable({
          title: 'Natures proposées à l’émission', rows: rows, exportName: 'natures-facture',
          pageSize: 20, searchable: true, defaultSort: 'ordre',
          filters: [{ name: 'secteur', label: 'Secteur', options: Object.keys(C.groupBy(rows, 'secteur')).sort() }],
          columns: [
            { key: 'code', label: 'Code', nowrap: true, render: function (n) { return el('span.font-mono.text-xs', { text: n.code }); } },
            { key: 'libelle', label: 'Nature', render: function (n) { return el('span.font-medium.text-slate-800', { text: n.libelle }); } },
            { key: 'secteur', label: 'Secteur émetteur', render: function (n) { return U.badge(n.secteur, 'navy'); } },
            {
              key: 'source', label: 'Origine',
              render: function (n) { return el('span.text-xs.text-slate-500', { text: n.source || '—' }); },
            },
          ],
          rowActions: K.actionsLigne(colNatures(), champsNature, { entite: 'nature de facture' }),
          actions: [K.creer(colNatures(), champsNature, {
            titre: 'Nouvelle nature de facture', entite: 'Nature',
            defauts: function () { return { secteur: D.SECTEURS_ACTIVITE[0], source: 'Décision de la Direction' }; },
            transform: function (v) {
              if (!v.code) v.code = (v.libelle || 'NAT').slice(0, 4).toUpperCase();
              v.ordre = colNatures().all().length + 1;
              return v;
            },
            apres: dessiner,
          })],
        }));

        root.appendChild(host);
        U.icons(root);
      }
    },
  });

  /* ==========================================================================
   * CENTRES DE COÛTS
   * ======================================================================== */
  function colCentres() { return S.collection('centresCouts', { module: 'M12', entite: 'centre de coûts', prefix: 'CC' }); }

  function champsCentre() {
    return [
      { name: 'libelle', label: 'Intitulé du centre', required: true, col: 'full' },
      { name: 'code', label: 'Code', help: 'Laisser vide pour une attribution automatique.' },
      {
        name: 'type', label: 'Type', type: 'select', required: true,
        options: [{ value: 'exploitation', label: 'Centre d’exploitation' },
          { value: 'support', label: 'Centre de support' }],
      },
      { name: 'responsable', label: 'Responsable', col: 'full' },
      { name: 'source', label: 'Origine', col: 'full' },
    ];
  }

  global.SIGH.screen('cfg-centres-couts', {
    title: 'Centres de coûts',
    description: 'Axes d’imputation analytique des écritures comptables, administrables par la clinique.',
    regle: 'Chaque écriture peut être imputée à un centre de coûts : c’est ce qui permet de mesurer '
      + 'ce que coûte et ce que rapporte chaque service. La liste se complète ici — ou directement '
      + 'depuis la saisie des écritures, sans quitter l’écran.',
    actions: function () {
      return [
        K.btn('Saisie des écritures', { variant: 'primary', icon: 'pencil-line', onclick: function () { global.SIGH.app.go('m12-ecritures'); } }),
        K.btn('Comptabilité analytique', { icon: 'pie-chart', onclick: function () { global.SIGH.app.go('m12-analytique'); } }),
        /* « Importer les données » : le jeu des centres de coûts, selon le droit d'IMPORTER de ce jeu (lot IMP-B2). */
        K.importer('centres-couts'),
      ].filter(Boolean);
    },
    render: function (root) {
      dessiner();
      return null;

      function dessiner() {
        C.clear(root);
        var rows = colCentres().active();
        var host = el('div.space-y-4');

        host.appendChild(U.kpiGrid([
          { label: 'Centres de coûts', value: C.num(rows.length), icon: 'target', tone: 'navy' },
          { label: 'Centres d’exploitation', value: C.num(rows.filter(function (c) { return c.type === 'exploitation'; }).length), icon: 'activity', tone: 'success' },
          { label: 'Centres de support', value: C.num(rows.filter(function (c) { return c.type === 'support'; }).length), icon: 'life-buoy', tone: 'info' },
          { label: 'Sans responsable', value: C.num(rows.filter(function (c) { return !c.responsable; }).length), icon: 'user-x', tone: 'warning' },
        ]));

        host.appendChild(U.dataTable({
          title: 'Axes analytiques', rows: rows, exportName: 'centres-couts',
          pageSize: 20, searchable: true, defaultSort: 'code',
          filters: [{
            name: 'type', label: 'Type',
            options: [{ value: 'exploitation', label: 'Exploitation' }, { value: 'support', label: 'Support' }],
          }],
          columns: [
            { key: 'code', label: 'Code', nowrap: true, render: function (c) { return el('span.font-mono.text-xs', { text: c.code }); } },
            { key: 'libelle', label: 'Centre', render: function (c) { return el('span.font-medium.text-slate-800', { text: c.libelle }); } },
            {
              key: 'type', label: 'Type',
              text: function (c) { return c.type === 'support' ? 'Support' : 'Exploitation'; },
              render: function (c) {
                return c.type === 'support' ? U.badge('Support', 'info') : U.badge('Exploitation', 'success');
              },
            },
            {
              key: 'responsable', label: 'Responsable',
              render: function (c) {
                return c.responsable
                  ? el('span.text-sm.text-slate-700', { text: c.responsable })
                  : el('span.text-xs.text-slate-300', { text: 'non désigné' });
              },
            },
          ],
          rowActions: K.actionsLigne(colCentres(), champsCentre, { entite: 'centre de coûts' }),
          actions: [K.creer(colCentres(), champsCentre, {
            titre: 'Nouveau centre de coûts', entite: 'Centre',
            defauts: function () { return { type: 'exploitation', source: 'Décision de la Direction' }; },
            transform: function (v) {
              if (!v.code) v.code = 'CC' + C.pad(colCentres().all().length + 1, 2);
              return v;
            },
            apres: dessiner,
          })],
        }));

        root.appendChild(host);
        U.icons(root);
      }
    },
  });

  /* ==========================================================================
   * RÈGLES MÉTIER VERSIONNÉES
   * ======================================================================== */
  global.SIGH.screen('cfg-regles', {
    title: 'Règles métier versionnées',
    description: 'Matrice de traçabilité : chaque règle du système est rattachée au document de cadrage qui la fonde.',
    regle: 'Chaque donnée issue d’un document de cadrage est <strong>reliée à sa source</strong>. '
      + 'Une nouvelle note de service crée une nouvelle version : l’historique antérieur demeure intact.',
    render: function (root) {
      var host = el('div.space-y-4');

      /* --------------------------------------------------------------------
       * LES PARAMÈTRES DE CLINIQUE DATÉS (lot PARAM-CLINIQUE, décisions 10 et 14
       * de la Direction du 15/11/2026) : le préavis de péremption (RG-05) et les
       * tranches de la balance âgée. Une version datée, jamais réécrite, bornée,
       * motivée, journalisée. « Régler » est ABSENT sans le geste réservé
       * `regler_parametres_clinique` ; le moteur refuse aussi.
       * ------------------------------------------------------------------ */
      var PC = global.SIGH.parametresClinique;
      var carteParam = el('div', { 'data-carte': 'parametres-clinique' });
      host.appendChild(carteParam);
      dessinerParametresClinique();

      function dessinerParametresClinique() {
        C.clear(carteParam);
        var auj = C.iso(C.aujourdhui()), peut = PC.peutRegler();
        var lignes = PC.definitions().map(function (d) {
          var r = PC.aLaDate(d.cle, auj);
          var aVenir = PC.versions(d.cle).filter(function (v) { return v.dateEffet && String(v.dateEffet).slice(0, 10) > auj; });
          return { id: d.cle, def: d, valeur: r.valeur, depuis: r.dateEffet, origine: r.origine, version: r.version, aVenir: aVenir, nb: PC.versions(d.cle).length };
        });
        var tableau = K.miniTable([
          { label: 'Paramètre', render: function (x) { return el('div', null, [el('p.text-sm.font-medium.text-slate-800', { text: x.def.libelle }), el('p.text-xs.text-slate-500', { text: x.def.aide })]); } },
          { label: 'En vigueur', align: 'right', render: function (x) { return el('span.font-semibold', { 'data-parametre-clinique': x.id, text: C.num(x.valeur) + ' ' + x.def.unite }); } },
          { label: 'Depuis', render: function (x) { return x.depuis ? C.dateFR(String(x.depuis).slice(0, 10)) : 'défaut semé'; } },
          { label: 'Bornes', render: function (x) { return x.def.min + ' à ' + x.def.max + ' ' + x.def.unite; } },
          { label: 'Version à venir', render: function (x) {
            if (!x.aVenir.length) return el('span.text-xs.text-slate-400', { text: 'aucune' });
            var v = x.aVenir[x.aVenir.length - 1];
            return el('div.flex.items-center.gap-2', null, [
              el('span.text-xs', { text: C.num(v.valeur) + ' ' + x.def.unite + ' au ' + C.dateFR(String(v.dateEffet).slice(0, 10)) }),
              peut ? el('button.btn.btn-ghost.btn-sm', { type: 'button', 'data-annuler-version': v.id, onclick: function () { annulerVersion(v); } }, 'Annuler la version à venir') : null,
            ].filter(Boolean));
          } },
          { label: '', render: function (x) {
            return peut ? el('button.btn.btn-secondary.btn-sm', { type: 'button', 'data-regler-parametre': x.id, onclick: function () { regler(x); } }, 'Régler') : null;
          } },
        ], lignes, { nom: 'parametres-clinique', titre: 'Paramètres de clinique' });
        carteParam.appendChild(U.card('Paramètres de clinique (datés)', el('div.space-y-3', null, [
          K.note('Le préavis de péremption et les tranches de la balance âgée des créances sont des paramètres de la clinique, <strong>en base</strong> : '
            + 'une nouvelle valeur s’applique à partir de sa date d’effet, l’ancienne reste lisible ; alertes, tableaux de bord et états lisent la valeur en vigueur à leur date. '
            + 'Les bornes sont une proposition à valider. Réglage de la clinique, posé à la mère, jamais envoyé aux téléphones.'
            + (peut ? '' : ' Votre profil consulte sans régler (droit « Régler les paramètres de clinique » de la matrice).'), { tone: 'info', icon: 'calendar-clock' }),
          tableau,
        ])));
        U.icons(carteParam);
      }
      function regler(x) {
        var f = U.form([
          { name: 'valeur', label: x.def.libelle, type: 'number', required: true, value: x.valeur, min: x.def.min, max: x.def.max },
          { name: 'dateEffet', label: 'Date d’effet', type: 'date', required: true, value: C.iso(C.aujourdhui()) },
          { name: 'motif', label: 'Motif du changement', required: true },
        ], {});
        var m = U.modal({ title: 'Régler : ' + x.def.libelle, size: 'sm', body: [
          el('p.mb-3.text-sm.text-slate-600', { text: 'Une NOUVELLE version, à partir de la date d’effet ; la version en vigueur reste lisible. ' + x.def.aide }), f],
        footer: [
          el('button.btn.btn-secondary', { type: 'button', onclick: function () { m.close(); } }, 'Annuler'),
          el('button.btn.btn-primary', { type: 'button', 'data-enregistrer-parametre': x.id, onclick: function () {
            var v = f.collect(); if (!v) return;
            var r = PC.definir({ cle: x.id, valeur: v.valeur, dateEffet: v.dateEffet, motif: v.motif });
            if (!r.ok) { U.toast('Réglage refusé (' + r.code + ') : ' + r.motif, { type: 'error', detail: r.geste || '' }); return; }
            m.close(); dessinerParametresClinique();
            U.toast('Nouvelle version : ' + C.num(r.valeur) + ' ' + x.def.unite + ' à partir du ' + C.dateFR(r.dateEffet) + '.', { type: 'success' });
          } }, 'Enregistrer'),
        ] });
      }
      function annulerVersion(v) {
        var f = U.form([{ name: 'motif', label: 'Motif de l’annulation', required: true }], {});
        var m = U.modal({ title: 'Annuler la version à venir', size: 'sm', body: [f], footer: [
          el('button.btn.btn-secondary', { type: 'button', onclick: function () { m.close(); } }, 'Fermer'),
          el('button.btn.btn-danger', { type: 'button', onclick: function () {
            var w = f.collect(); if (!w) return;
            var r = PC.annuler(v.id, w.motif);
            if (!r.ok) { U.toast('Annulation refusée (' + r.code + ') : ' + r.motif, { type: 'error', detail: r.geste || '' }); return; }
            m.close(); dessinerParametresClinique(); U.toast('Version à venir annulée (archivée).', { type: 'success' });
          } }, 'Annuler la version'),
        ] });
      }

      /* --------------------------------------------------------------------
       * Valorisation des sorties de stock — le paramètre demandé par la
       * Direction, avec la mesure de ce qu'il change réellement.
       * ------------------------------------------------------------------ */
      /* La bascule vit au SOCLE : le moteur de stock, les états de la Direction
         et les points du gestionnaire la lisent depuis des pages qui ne
         chargent pas cet écran. */
      function methodeCourante() { return S.valorisationSortie(); }

      var carteValo = el('div');
      host.appendChild(carteValo);
      dessinerValorisation();

      function dessinerValorisation() {
        C.clear(carteValo);
        var methode = methodeCourante();
        var produits = S.collection('produits').active();

        /* L'écart réel sur le stock détenu, calculé et non supposé. */
        var ecart = 0, divergents = 0;
        produits.forEach(function (p) {
          var pv = (p.prixVente != null ? p.prixVente : p.prixAchat) || 0;
          var cump = p.cump != null ? p.cump : pv;
          var q = p.stock || 0;
          var d = (pv - cump) * q;
          if (Math.abs(pv - cump) > 0.0001) divergents++;
          ecart += d;
        });

        var choix = el('div.space-y-2');
        D.PARAM_STOCK.options.forEach(function (o) {
          var actif = o.id === methode;
          var ligne = el('button.flex.w-full.items-start.gap-3.rounded-lg.border.p-3.text-left.transition-colors', {
            type: 'button',
            class: actif ? 'border-navy-400 bg-navy-50' : 'border-slate-200 bg-white hover:border-navy-300',
            onclick: function () { basculer(o); },
          });
          ligne.appendChild(el('span.mt-0\\.5.grid.h-5.w-5.shrink-0.place-items-center.rounded-full.border-2', {
            class: actif ? 'border-navy-700 bg-navy-700 text-white' : 'border-slate-300',
          }, actif ? C.icon('check', 'h-3 w-3') : null));
          ligne.appendChild(el('div.min-w-0.flex-1', null, [
            el('p.text-sm.font-semibold.text-slate-800', { text: o.label }),
            el('p.mt-0\\.5.text-xs.text-slate-500', { text: o.note }),
          ]));
          if (actif) ligne.appendChild(U.badge('En vigueur', 'success'));
          choix.appendChild(ligne);
        });

        carteValo.appendChild(U.card('Valorisation des sorties de stock', el('div.space-y-3', null, [
          K.note('Annotation manuscrite de la réunion du 30/12/2024 : <em>« Paramétrer pour que les produits '
            + 'sortent au Prix de Vente et non au CUMP »</em>. La Direction demandait un paramètre — le voici, '
            + 'avec la mesure de ce qu’il change.', { tone: 'info', icon: 'file-check-2' }),
          choix,
          el('div.rounded-lg.border.border-slate-200.bg-slate-50.p-3', null, [
            el('p.text-xs.font-semibold.uppercase.tracking-wide.text-slate-500', { text: 'Effet mesuré sur le stock détenu' }),
            el('p.mt-1.text-sm.text-slate-700', {
              text: Math.abs(ecart) < 5000
                ? 'Écart entre les deux méthodes : ' + C.money(Math.abs(Math.round(ecart)))
                  + ' sur l’ensemble du stock — un effet d’arrondi, non une différence de méthode.'
                : 'Écart entre les deux méthodes : ' + C.money(Math.abs(Math.round(ecart))) + ' sur l’ensemble du stock.',
            }),
            el('p.mt-1.text-xs.text-slate-500', {
              text: divergents + ' article(s) sur ' + produits.length + ' présentent un prix de vente différent du CUMP. '
                + 'Tant que les médicaments sont facturés au prix d’achat, sans marge, les deux valorisations coïncident. '
                + 'Elles divergeront le jour où une marge sera appliquée à un article hors médicament.',
            }),
          ]),
        ])));
        U.icons(carteValo);
      }

      function basculer(o) {
        if (o.id === methodeCourante()) return;
        U.confirm({
          title: 'Valoriser les sorties au ' + o.label.toLowerCase() + ' ?',
          message: o.note + ' Le changement s’applique aux sorties à venir ; les mouvements déjà enregistrés '
            + 'conservent la valeur retenue au moment de leur saisie, ainsi que les deux valorisations, '
            + 'de sorte que l’historique reste comparable.',
          confirmLabel: 'Appliquer',
        }).then(function (ok) {
          if (!ok) return;
          var avant = methodeCourante();
          /* E880 : une ancienne ligne `S.storage.set(CLE_VALO, …)` lisait une constante que personne ne déclare — ReferenceError dans la
             promesse, donc ni bascule, ni journal, ni message : le paramètre de valorisation ne s'appliquait JAMAIS. La bascule vit au socle. */
          S.setValorisationSortie(o.id);
          S.log('Paramétrage', 'M6', 'Valorisation des sorties', o.id, { methode: avant }, { methode: o.id });
          dessinerValorisation();
          U.toast('Sorties valorisées au ' + o.label.toLowerCase() + '.', {
            type: 'success', detail: 'Applicable aux prochaines sorties de stock.',
          });
        });
      }

      /* --------------------------------------------------------------------
       * Groupes et familles d'articles.
       * ------------------------------------------------------------------ */
      var produitsTous = S.collection('produits').active();
      var parFamille = D.FAMILLES_ARTICLES.map(function (f) {
        var lot = produitsTous.filter(function (p) { return p.categorie === f.id; });
        var g = D.GROUPES_ARTICLES.filter(function (x) { return x.id === f.groupe; })[0];
        return {
          famille: f.label, groupe: g ? g.label : '—',
          articles: lot.length,
          quantite: C.sum(lot, function (p) { return p.stock || 0; }),
          valeur: C.sum(lot, function (p) { return (p.prixAchat || 0) * (p.stock || 0); }),
        };
      });

      host.appendChild(U.card('Groupes et familles d’articles', el('div.space-y-3', null, [
        K.note('Les <strong>familles</strong> viennent du document : l’inventaire initial (reprise) « Grand Stock » classe '
          + 'ses articles en sept catégories. Les <strong>groupes</strong>, eux, ne figurent dans aucun document — '
          + 'ce regroupement en quatre ensembles est une <strong>proposition</strong> soumise à la Direction, '
          + 'et non une donnée reprise d’une source.', { tone: 'warning', icon: 'help-circle' }),
        K.miniTable([
          { label: 'Groupe', key: 'groupe' },
          { label: 'Famille', key: 'famille' },
          { label: 'Articles', align: 'right', render: function (r) { return C.num(r.articles); } },
          { label: 'Quantité en stock', align: 'right', render: function (r) { return C.num(r.quantite); } },
          { label: 'Valeur', align: 'right', render: function (r) { return C.money(r.valeur, false); } },
        ], C.sortBy(parFamille, 'groupe')),
      ])));


      host.appendChild(U.kpiGrid([
        { label: 'Documents sources', value: C.num(D.SOURCES_VERITE.length), icon: 'file-check-2', tone: 'navy' },
        { label: 'Intégrés au système', value: C.num(D.SOURCES_VERITE.filter(function (s) { return s.statut.indexOf('Intégré') === 0; }).length), icon: 'check-circle-2', tone: 'success' },
        { label: 'À importer', value: C.num(D.SOURCES_VERITE.filter(function (s) { return s.statut.indexOf('À') === 0; }).length), icon: 'upload', tone: 'warning' },
        { label: 'Règles de gestion', value: '14', icon: 'scale', tone: 'info', hint: 'Toutes les règles en vigueur' },
      ]));

      /* Matrice document → système */
      host.appendChild(U.dataTable({
        title: 'Matrice « document collecté → rôle dans le logiciel »',
        rows: D.SOURCES_VERITE, exportName: 'sources-verite', pageSize: 20, searchable: true,
        columns: [
          { key: 'document', label: 'Document collecté' },
          { key: 'devient', label: 'Devient dans le logiciel' },
          { key: 'module', label: 'Module', render: function (s) { return U.badge(s.module, 'navy'); } },
          {
            key: 'ecran', label: 'Écran',
            render: function (s) {
              return s.ecran
                ? el('a.btn.btn-secondary.btn-sm', { href: global.SIGH.app.href(s.ecran) }, 'Ouvrir')
                : el('span.text-xs.text-slate-400', { text: '—' });
            },
          },
          {
            key: 'statut', label: 'Statut',
            render: function (s) {
              if (s.statut.indexOf('Intégré') === 0) {
                return U.badge(s.statut, s.statut.indexOf('partiel') > 0 || s.statut.indexOf('confirmer') > 0 ? 'warning' : 'success');
              }
              return U.badge(s.statut, 'warning');
            },
          },
        ],
      }));

      /* Règles de gestion RG-01 à RG-14 */
      var RG = [
        ['RG-01', 'Identifiant patient CNT/[n°]/[année] généré automatiquement, unique et non modifiable', 'M1', 'm1-patients'],
        ['RG-02', 'Médicaments facturés au prix d’achat, sans marge bénéficiaire', 'M6 / M8', 'm6-produits'],
        ['RG-03', 'Toute sortie de stock rattachée à un justificatif ; stock jamais négatif', 'M6', 'm6-mouvements'],
        ['RG-04', 'Commande de stock gros validée par la Directrice Administrative', 'M7', 'm7-commandes'],
        ['RG-05', 'Rangement FEFO et alertes de péremption automatiques', 'M6', 'm6-lots'],
        ['RG-06', 'Sortie d’hospitalisation conditionnée à l’apurement du solde', 'M3', 'm3-sorties'],
        ['RG-07', 'Sortie requérant signature patient, signature infirmier et constat du gardien', 'M3', 'm3-sorties'],
        ['RG-08', 'Sortie contre avis médical motivée ; avis du Procureur si nécessaire', 'M3', 'm3-sortie-avis-medical'],
        ['RG-09', 'Prise en charge assurance appliquée uniquement si la carte est valide', 'M9', 'm9-assures'],
        ['RG-10', 'Toute écriture comptable équilibrée avant validation', 'M12', 'm12-ecritures'],
        ['RG-11', 'Primes de garde et de permanence calculées depuis le planning validé', 'M10 / M11', 'm10-primes'],
        ['RG-12', 'Journalisation de toute action ; aucune action anonyme', 'M14', 'm14-audit'],
        ['RG-13', 'Cloisonnement des données médicales, financières et RH', 'M14', 'm14-roles'],
        ['RG-14', 'Suppression logique uniquement, jamais de suppression physique', 'Transverse', 'm14-audit'],
      ].map(function (r) { return { code: r[0], regle: r[1], module: r[2], ecran: r[3] }; });

      host.appendChild(U.dataTable({
        title: 'Règles de gestion transversales',
        rows: RG, exportName: 'regles-gestion', pageSize: 20, searchable: true,
        columns: [
          { key: 'code', label: 'Code', nowrap: true, render: function (r) { return el('span.font-mono.text-xs.font-semibold.text-navy-800', { text: r.code }); } },
          { key: 'regle', label: 'Règle appliquée' },
          { key: 'module', label: 'Module', render: function (r) { return U.badge(r.module, 'navy'); } },
          {
            key: 'ecran', label: 'Écran d’application',
            render: function (r) { return el('a.btn.btn-secondary.btn-sm', { href: global.SIGH.app.href(r.ecran) }, 'Voir'); },
          },
        ],
        actions: [K.btn('Imprimer la matrice', {
          size: 'sm', icon: 'printer',
          onclick: function () {
            P.etat({
              titre: 'Matrice de traçabilité des règles métier',
              sousTitre: 'Documents de cadrage et règles de gestion appliquées',
              cartouche: [['Documents sources', C.num(D.SOURCES_VERITE.length)],
                ['Règles de gestion', C.num(RG.length)],
                ['Date d’édition', C.dateFR(AUJ)], ['Établi par', S.currentUser()]],
              contenu: el('div.space-y-4', null, [
                el('p.text-\\[11px\\].font-bold.uppercase.text-navy-900', { text: 'Documents collectés et leur rôle dans le logiciel' }),
                P.tableau([
                  { label: 'Document collecté', key: 'document' },
                  { label: 'Devient dans le logiciel', key: 'devient' },
                  { label: 'Module', key: 'module' },
                  { label: 'Statut', key: 'statut' },
                ], D.SOURCES_VERITE),
                el('p.mt-4.text-\\[11px\\].font-bold.uppercase.text-navy-900', { text: 'Règles de gestion transversales' }),
                P.tableau([
                  { label: 'Code', key: 'code' },
                  { label: 'Règle appliquée', key: 'regle' },
                  { label: 'Module', key: 'module' },
                ], RG),
              ]),
              signatures: [{ role: 'La Directrice Administrative', nom: 'TAKI Alimatou' },
                { role: 'Le Directeur Médical', nom: 'BASSONGUI Chabi Séko' }],
            });
          },
        })],
      }));

      /* Versions des règles */
      host.appendChild(U.card('Règles métier versionnées', K.miniTable([
        { label: 'Référence', render: function (n) { return el('span.font-mono.text-xs.font-semibold', { text: n.reference }); } },
        { label: 'Objet', key: 'objet' },
        { label: 'Version', render: function (n) { return U.badge('v' + n.version, 'navy'); } },
        { label: 'Date d’effet', render: function (n) { return C.dateFR(n.dateEffet); } },
        { label: 'Statut', render: function (n) { return U.badge(n.statut, 'success'); } },
        { label: 'Moteur piloté', render: function (n) { return n === D.NS131 ? 'Évaluation et sanctions' : 'Primes diverses'; } },
      ], [D.NS131, D.NS132]), [K.lien('m13-notes-service', 'Consulter les notes', { size: 'sm', icon: 'arrow-right' })]));

      root.appendChild(host);
      return null;
    },
  });

  /* ==========================================================================
   * PARAMÈTRES FISCAUX
   * ======================================================================== */
  /* --------------------------------------------------------------------------
   * LA PART FISCALE DE L'IDENTITÉ SE SAISIT ET SE VALIDE ICI (06/11/2026). Le
   * formulaire écrit la MÊME fiche que cfg-branding (ses champs à lui : forme,
   * IFU, RCCM, autorisation, adresse fiscale, devise, régime de TVA). Avant la
   * première validation, « Enregistrer » corrige la version en force ; après,
   * il ouvre la modale de portée (date d'effet, motif) et crée une version.
   * « Valider » est réservé à la Direction, à la DAF et à l'administrateur.
   * ----------------------------------------------------------------------- */
  var CHAMPS_FISCAUX = ['forme', 'ifu', 'rccm', 'autorisation', 'bp', 'devise', 'codeDevise', 'regimeTva', 'coordonneesBancaires'];
  function tableVersionsIdentite() {
    var versions = S.collection('identiteLegale').active().slice()
      .sort(function (a, b) { return (b.version || 0) - (a.version || 0); });
    var a = C.iso(AUJ);
    return K.miniTable([
      { label: 'Version', render: function (v) { return el('span.font-mono.text-xs.font-semibold', { text: 'v' + v.version }); } },
      { label: 'En force', render: function (v) {
        var enForce = (!v.debut || String(v.debut) <= a) && (!v.fin || String(v.fin) >= a);
        return enForce ? U.badge('Aujourd’hui', 'success') : (v.debut && String(v.debut) > a ? U.badge('À venir', 'info') : U.badge('Antérieure', 'neutral'));
      } },
      { label: 'Du', render: function (v) { return v.debut ? C.dateFR(v.debut) : 'ouverture du dossier'; } },
      { label: 'Au', render: function (v) { return v.fin ? C.dateFR(v.fin) : 'en force'; } },
      { label: 'IFU / RCCM', render: function (v) { return v.ifu + ' / ' + v.rccm; } },
      { label: 'Validée', render: function (v) { return v.valideLe ? C.dateHeure(v.valideLe) + ' par ' + v.validePar : U.badge('À valider', 'warning'); } },
      { label: 'Motif', render: function (v) { return v.motif || (v.version === 1 ? 'semence (arbitrage du 31/08/2026)' : '—'); } },
    ], versions, { empty: 'Aucune version : réinitialiser le jeu de démonstration.' });
  }
  /** La table des obligations déclaratives est DÉRIVÉE des obligations mensuelles en vigueur (E2273 : elle disait « CNSS le 15 » contre le calendrier). */
  function tableObligationsDeclaratives() {
    var mensuelles = D.obligationsALaDate(AUJ).filter(function (o) { return o.periodicite === 'mensuelle'; });
    var etatsFin = D.obligationsALaDate(AUJ).filter(function (o) { return o.code === 'ETATS-FIN'; })[0];
    var lignes = mensuelles.map(function (o) {
      return { d: o.libelle + ' (' + o.code + ')', p: 'Mensuelle', e: D.libelleEcheance(o), ecran: 'm11-cotisations' };
    }).concat([
      { d: 'Transmission des factures normalisées', p: 'Continue', e: 'À l’émission', ecran: 'mecef-transmission' },
      /* Le jour du dépôt est LU de l'obligation en vigueur (ETATS-FIN), jamais écrit ici : il suit une modification. */
      { d: 'États financiers de synthèse', p: 'Annuelle', e: 'Clôture de l’exercice' + (etatsFin ? ', dépôt ' + D.libelleEcheance(etatsFin) : ''), ecran: 'm12-etats-financiers' },
    ]);
    return K.miniTable([
      { label: 'Déclaration', key: 'd' },
      { label: 'Périodicité', key: 'p' },
      { label: 'Échéance', key: 'e' },
      { label: 'Écran producteur', render: function (x) { return el('a.btn.btn-secondary.btn-sm', { href: global.SIGH.app.href(x.ecran) }, 'Éditer'); } },
    ], lignes);
  }

  global.SIGH.screen('cfg-fiscalite', {
    title: 'Paramètres fiscaux (IFU / RCCM)',
    description: 'Identité fiscale de l’établissement (vérifiée et validée), numérotation des documents et calendrier des obligations.',
    regle: 'L’identité légale se <strong>vérifie et se valide</strong> à la première configuration, puis se modifie par <strong>versions datées</strong> : '
      + 'une pièce émise garde l’en-tête de sa date. La validation appartient à la Direction ou à l’administrateur système ; '
      + 'elle est journalisée et ne modifie aucune valeur.',
    render: function (root) {
      peindre();
      return null;

      function peindre() {
      C.clear(root);
      var host = el('div.space-y-4');
      var I = CF().identiteEnForce() || C.BRAND;
      host.appendChild(bandeauEtatConfiguration('identite', 'identité légale'));
      var futures = noteVersionsAVenir();
      if (futures) host.appendChild(futures);
      host.appendChild(K.note('Ces paramètres sont partagés avec le module <strong>MECeF</strong>. Une modification s’applique aux documents émis '
        + 'à partir de sa <strong>date d’effet</strong> ; les pièces antérieures gardent leur en-tête.', { tone: 'info' }));

      var f = U.form([
        { type: 'section', label: 'Identification fiscale de l’établissement (version ' + (I.version || 1) + ' en force)' },
        { name: 'nom', label: 'Dénomination sociale', col: 'full', value: I.nom, readonly: true, help: 'Se modifie à l’écran Identité & papier à en-tête.' },
        { name: 'forme', label: 'Forme juridique', col: 'full', value: I.forme },
        { name: 'ifu', label: 'IFU (13 chiffres)', required: true, value: I.ifu },
        { name: 'rccm', label: 'RCCM', required: true, value: I.rccm },
        { name: 'autorisation', label: 'Autorisation d’ouverture', col: 'full', value: I.autorisation },
        { name: 'bp', label: 'Adresse fiscale (adresse postale imprimée)', col: 'full', value: I.bp },
        { name: 'devise', label: 'Devise', type: 'text', col: 'third', value: I.devise },
        { name: 'codeDevise', label: 'Code ISO de la devise', type: 'text', col: 'third', value: I.codeDevise },
        { name: 'regimeTva', label: 'Régime de TVA', type: 'text', col: 'third', value: I.regimeTva || 'Taux normal 18 %',
          help: 'Porté tel qu’affiché ; le MECeF applique l’exonération relevée sur la facture de référence.' },
        { name: 'coordonneesBancaires', label: 'Coordonnées bancaires (facultatif)', type: 'text', col: 'full', value: I.coordonneesBancaires || '',
          help: 'Banque, guichet, numéro de compte, clé RIB et domiciliation, tels que sur le relevé d’identité bancaire de la clinique. Vide par défaut ; imprimé en pied de la facture normalisée s’il est renseigné.' },
      ], {});
      var actions = el('div.mt-4.flex.flex-wrap.gap-2', null, [
        K.commande('Enregistrer', {
          variant: 'primary', icon: 'save', moduleCode: 'CFG',
          onclick: function () {
            var v = f.collect();
            if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
            var champs = {};
            CHAMPS_FISCAUX.forEach(function (k) { champs[k] = v[k]; });
            enregistrerIdentiteDepuis('cfg-fiscalite', champs, peindre);
          },
        }),
        boutonValiderConfiguration('identite', 'l’identité légale', peindre),
        K.lien('mecef-config', 'Configuration MECeF', { size: 'sm', icon: 'arrow-right' }),
      ]);
      host.appendChild(U.card('Identification fiscale de l’établissement', el('div', null, [f, actions])));
      host.appendChild(U.card('Versions de l’identité légale', tableVersionsIdentite()));

      var anneeNum = C.aujourdhui().getFullYear();   /* lot MIL : l'année affichée est celle du jour ; un numéro prend celle de la date de SA pièce (`C.referenceAnnuelle`) */
      host.appendChild(U.card('Numérotation des documents', K.miniTable([
        { label: 'Type de document', key: 'type' },
        { label: 'Préfixe', render: function (x) { return el('span.font-mono.text-xs.font-semibold', { text: x.prefixe }); } },
        { label: 'Format', key: 'format' },
        { label: 'Séquence', key: 'sequence' },
      ], [
        { type: 'Facture normalisée', prefixe: 'FN-' + anneeNum + '-', format: 'FN-AAAA-NNNNN', sequence: 'Strictement séquentielle' },
        { type: 'Facture pro-forma', prefixe: 'PRO-' + anneeNum + '-', format: 'PRO-AAAA-NNNNN', sequence: 'Indépendante' },
        { type: 'Avoir', prefixe: 'AV-' + anneeNum + '-', format: 'AV-AAAA-NNNN', sequence: 'Strictement séquentielle' },
        { type: 'Dossier patient', prefixe: 'CNT', format: 'CNT/[n°]/[AA]', sequence: 'Par année civile' },
        { type: 'Bon de commande', prefixe: 'BC-' + anneeNum + '-', format: 'BC-AAAA-NNNN', sequence: 'Par exercice' },
        { type: 'Bon d’expression de besoins', prefixe: 'BEB-' + anneeNum + '-', format: 'BEB-AAAA-NNNN', sequence: 'Par exercice' },
        { type: 'Bulletin de paie', prefixe: 'BP-', format: 'BP-NNNNN', sequence: 'Par période de paie' },
        { type: 'Écriture comptable', prefixe: '[JOURNAL]-' + anneeNum + '-', format: 'JJJ-AAAA-NNNNN', sequence: 'Par journal' },
      ])));

      host.appendChild(U.card('Obligations déclaratives (dérivées des obligations en vigueur)', tableObligationsDeclaratives()));

      /* --------------------------------------------------------------------
       * Calendrier fiscal et social — les échéances dictées par le comptable.
       * Une échéance qui tombe un week-end se reporte au jour ouvrable suivant.
       * ------------------------------------------------------------------ */
      var AN = AUJ.getFullYear();

      /* UN SEUL CALCUL DU JOUR, celui du socle (C.jourDuMois : le dernier jour réel du mois si le jour le dépasse ; C.reporterJourOuvrable :
         jamais avancé). Cet écran avait le sien et ne disait plus le même jour que le suivi (E-A3-01). La prochaine échéance est la
         première, à partir d'aujourd'hui, dont la date REPORTÉE n'est pas passée : un samedi reporté au lundi reste « à venir » le dimanche. */
      function prochaineEcheance(e) {
        for (var k = 0; k < 14; k++) {
          var theorique = e.periodicite === 'mensuelle'
            ? C.jourDuMois(AN, AUJ.getMonth() + k, e.jour)
            : C.jourDuMois(AN + k, e.mois, e.jour);
          var echue = C.reporterJourOuvrable(theorique);
          if (C.iso(echue) >= C.iso(AUJ)) return { echue: echue, theorique: theorique };
        }
        return null;
      }

      var echeances = D.obligationsALaDate(AUJ).map(function (e) {
        var p = prochaineEcheance(e);
        return Object.assign({}, e, {
          echeance: C.iso(p.echue),
          jours: C.daysBetween(AUJ, p.echue),
          reporte: C.iso(p.echue) !== C.iso(p.theorique),
        });
      });
      /* « Proche » et « déclaration attendue » sont les PARAMÈTRES du calendrier (cfg-comptabilite), les mêmes que le suivi. */
      var DELAIS = D.delaisFiscauxALaDate(AUJ);
      var CCIB = D.montantCcibALaDate(AUJ);
      var proches = echeances.filter(function (e) { return e.jours >= 0 && e.jours <= DELAIS.delaiDeclaration; });
      var mensuellesCodes = echeances.filter(function (e) { return e.periodicite === 'mensuelle'; }).map(function (e) { return e.code; });
      function jourDe(code) { return echeances.filter(function (e) { return e.code === code; })[0]; }
      function quand(code) { var o = jourDe(code); return o ? D.libelleEcheance(o) : 'à une date que l’obligation ' + code + ' ne porte plus (retirée)'; }
      var acomptesIS = echeances.filter(function (e) { return /^IS-\d$/.test(e.code); })
        .sort(function (a, b) { return a.mois - b.mois; });
      var listeAcomptes = acomptesIS.map(function (e) { return D.libelleEcheance(e).replace(/^le /, ''); });

      host.appendChild(U.kpiGrid([
        { label: 'Échéances suivies', value: C.num(echeances.length), icon: 'landmark', tone: 'navy' },
        { label: 'Mensuelles', value: C.num(echeances.filter(function (e) { return e.periodicite === 'mensuelle'; }).length), icon: 'calendar-days', tone: 'info', hint: mensuellesCodes.join(', ') },
        {
          label: 'Dans les ' + DELAIS.delaiDeclaration + ' jours', value: C.num(proches.length), icon: 'alarm-clock',
          tone: proches.length ? 'warning' : 'success',
        },
        { label: 'CCIB annuelle', value: C.money(CCIB.total), icon: 'coins', tone: 'neutral', hint: CCIB.tranches + ' tranches de ' + C.money(CCIB.tranche, false) + ' F' },
      ], 'grid-cols-2 lg:grid-cols-4'));

      if (proches.length) {
        host.appendChild(K.note('<strong>' + proches.length + ' échéance(s) dans les ' + DELAIS.delaiDeclaration + ' jours</strong> : '
          + proches.slice(0, 4).map(function (e) { return e.code + ' le ' + C.dateFR(e.echeance); }).join(' · ')
          + (proches.length > 4 ? ' …' : '') + '. Une déclaration précède généralement le paiement.',
        { tone: 'warning', icon: 'alarm-clock' }));
      }

      host.appendChild(U.dataTable({
        title: 'Calendrier fiscal et social',
        rows: echeances, exportName: 'calendrier-fiscal', pageSize: 20, searchable: true,
        defaultSort: 'jours',
        filters: [
          {
            name: 'periodicite', label: 'Périodicité',
            options: [{ value: 'mensuelle', label: 'Mensuelle' }, { value: 'annuelle', label: 'Annuelle' }],
          },
        ],
        columns: [
          { key: 'code', label: 'Code', nowrap: true, render: function (e) { return el('span.font-mono.text-xs.font-semibold', { text: e.code }); } },
          { key: 'libelle', label: 'Obligation' },
          {
            key: 'periodicite', label: 'Périodicité',
            render: function (e) { return U.badge(e.periodicite === 'mensuelle' ? 'Mensuelle' : 'Annuelle', e.periodicite === 'mensuelle' ? 'info' : 'navy'); },
          },
          {
            key: 'echeance', label: 'Prochaine échéance', nowrap: true,
            text: function (e) { return C.dateFR(e.echeance); },
            render: function (e) {
              return el('div', null, [
                el('p.text-sm.text-slate-700', { text: C.dateFR(e.echeance) }),
                e.reporte ? el('p.text-\[10px\].text-warning-600', { text: 'reportée — jour ouvrable' }) : null,
              ]);
            },
          },
          {
            key: 'jours', label: 'Dans', align: 'right',
            render: function (e) {
              if (e.jours < 0) return el('span.text-xs.text-slate-400', { text: 'passée' });
              return el('span.num', {
                class: e.jours <= DELAIS.delaiAPayer ? 'font-semibold text-danger-600' : (e.jours <= DELAIS.delaiDeclaration ? 'text-warning-600' : 'text-slate-600'),
                text: e.jours + ' j',
              });
            },
          },
          /* Le jour est DÉRIVÉ de l'obligation en vigueur ; la note n'est que le commentaire libre (E-A3-08). */
          { key: 'note', label: 'Règle appliquée', render: function (e) {
            return el('div.text-xs.text-slate-500', null, [el('p.font-medium.text-slate-700', { text: D.libelleEcheance(e) }), el('p', { text: e.note || '' })]);
          } },
        ],
      }));

      /* Les jours de ces phrases sont LUS des obligations en vigueur : modifier un jour aux paramètres les change ici aussi. */
      host.appendChild(K.note('<strong>Impôt sur les sociétés.</strong> L’impôt de l’exercice se paie par '
        + 'anticipation : l’impôt de l’année précédente est divisé en quatre acomptes, versés ' + (listeAcomptes.length ? 'les ' + listeAcomptes.join(', ') : 'aux dates des obligations IS') + '. '
        + 'La <strong>liquidation du solde</strong> (' + quand('IS-SOLDE') + ') ajuste à la hausse ou à la baisse, avec le dépôt des états '
        + 'financiers (' + quand('ETATS-FIN') + ').', { tone: 'info', icon: 'landmark' }));

      host.appendChild(K.source(D.CALENDRIER_FISCAL[0].source
        + ' — le calendrier de la CCIB et des acomptes d’impôt sur les sociétés a été '
          + '<strong>arrêté</strong> (déclaration prévisionnelle puis deux tranches de 50 % pour la CCIB, '
          + 'quatre acomptes pour l’impôt sur les sociétés, liquidation du solde puis dépôt des états financiers). '
          + 'Les jours affichés sont ceux des obligations en vigueur : elles se modifient, datées, à l’écran Paramètres comptables & obligations.'));

      root.appendChild(host);
      U.icons(root);
      }
    },
  });

  /* ==========================================================================
   * NOTIFICATIONS
   * ======================================================================== */
  /**
   * Le bloc « Notifications & son ». Il pilote le CANAL sonore ; les règles
   * métier — quels événements, pour qui, avec quelle priorité — restent
   * définies ailleurs et ne sont pas touchées ici.
   */
  function blocSon() {
    var NT = global.SIGH.notifications;
    var carte = el('div.card');
    var corps = el('div.card-body.space-y-4');

    if (!NT) {
      corps.appendChild(K.note('Moteur de notification indisponible sur ce poste.',
        { tone: 'warning', icon: 'bell-off' }));
      carte.appendChild(corps);
      return carte;
    }

    function peindre() {
      C.clear(corps);
      var p = NT.params();
      var dispo = NT.audioDisponible();

      corps.appendChild(el('div.flex.items-center.justify-between.gap-3', null, [
        el('div', null, [
          el('p.text-sm.font-semibold.text-slate-800', { text: 'Notifications & son' }),
          el('p.text-xs.text-slate-500', {
            text: 'Ces réglages gouvernent la façon dont une alerte se manifeste sur CE poste. '
              + 'Ils ne modifient ni les seuils, ni les destinataires, ni les priorités.' }),
        ]),
        dispo
          ? U.badge('Sonorisation disponible', 'success')
          : U.badge('Sonorisation indisponible', 'warning'),
      ]));

      if (!dispo) {
        corps.appendChild(K.note('Aucun périphérique audio n’a répondu. '
          + '<strong>L’application continue normalement</strong> : la cloche, le badge, les '
          + 'messages et l’historique fonctionnent. La sonorisation est un canal secondaire, '
          + 'jamais un point de défaillance.', { tone: 'info', icon: 'volume-x' }));
      }

      function bascule(cle, libelle, aide) {
        var id = 'ntf_' + cle;
        var input = el('input.checkbox', { type: 'checkbox', id: id });
        input.checked = !!p[cle];
        input.addEventListener('change', function () {
          var o = {}; o[cle] = input.checked;
          NT.setParams(o);
          peindre();
        });
        return el('div.flex.items-start.gap-2', null, [
          input,
          el('label.min-w-0', { for: id }, [
            el('p.text-sm.text-slate-800', { text: libelle }),
            el('p.text-xs.text-slate-500', { text: aide }),
          ]),
        ]);
      }

      corps.appendChild(el('div.grid.gap-3.md\\:grid-cols-2', null, [
        bascule('visuel', 'Notifications visuelles',
          'Message à l’écran lorsqu’une alerte nouvelle apparaît. La cloche et le badge '
          + 'restent actifs même sans cette option.'),
        bascule('son', 'Sons d’alerte',
          'DÉSACTIVER LE SON NE DÉSACTIVE PAS L’ALERTE : cloche, badge, message et '
          + 'historique continuent de fonctionner.'),
      ]));

      /* Le profil sonore : volume, durée, répétition. Il ne crée aucune
         catégorie métier — il applique une politique aux priorités qui
         existent déjà. */
      var selProfil = el('select.select');
      NT.PROFILS_AUDIO.forEach(function (x) {
        selProfil.appendChild(el('option', { value: x.id }, x.label));
      });
      selProfil.value = p.profil;
      selProfil.disabled = !p.son;
      selProfil.addEventListener('change', function () {
        NT.setParams({ profil: selProfil.value });
        peindre();
      });

      var selTempo = el('select.select');
      [[5, '5 minutes'], [15, '15 minutes'], [30, '30 minutes'],
        [60, '1 heure'], [240, '4 heures']].forEach(function (t) {
        selTempo.appendChild(el('option', { value: String(t[0]) }, t[1]));
      });
      selTempo.value = String(p.temporisation);
      selTempo.disabled = !p.son;
      selTempo.addEventListener('change', function () {
        NT.setParams({ temporisation: Number(selTempo.value) });
        peindre();
      });

      corps.appendChild(el('div.grid.gap-3.md\\:grid-cols-2', null, [
        el('div', null, [
          el('label.label', { text: 'Profil sonore' }), selProfil,
          el('p.mt-1.text-xs.text-slate-500', { text: NT.profilAudio().note }),
        ]),
        el('div', null, [
          el('label.label', { text: 'Ne pas resonner la même alerte avant' }), selTempo,
          el('p.mt-1.text-xs.text-slate-500', {
            text: 'Une alerte persistante — un stock sous son seuil le reste des jours — ne doit '
              + 'pas sonner à chaque passage. L’alerte, elle, demeure entière.' }),
        ]),
      ]));

      /* Tester SANS créer de fausse alerte : aucun enregistrement, aucun
         workflow, aucune donnée touchée. Un test qui laisserait une trace
         serait pire qu'aucun test — il faudrait la nettoyer ensuite. */
      corps.appendChild(el('div.flex.flex-wrap.items-center.gap-2', null, [
        K.btn('Tester la sonorisation', {
          icon: 'volume-2', variant: 'secondary',
          onclick: function () {
            var r = NT.tester();
            U.toast(r.joue ? 'Son de test émis.' : 'Son de test non émis.', {
              type: r.joue ? 'success' : 'warning',
              detail: r.joue
                ? 'Aucune alerte n’a été créée : ce test ne touche ni les données ni les workflows.'
                : r.motif,
              silencieux: true,
            });
          },
        }),
        el('span.text-xs.text-slate-500', {
          text: 'Ce test ne crée aucune notification métier et ne modifie aucune donnée.' }),
      ]));

      var att = NT.enAttente().length;
      corps.appendChild(K.note('<strong>' + att + ' alerte(s) en attente</strong> pour votre poste. '
        + 'Le moteur route chaque alerte selon les <strong>rôles et les droits déjà définis</strong> : '
        + 'une alerte qui renverrait vers un écran interdit à votre profil ne vous est pas présentée.',
      { tone: att ? 'warning' : 'success', icon: 'bell' }));

      U.icons(corps);
    }

    peindre();
    carte.appendChild(corps);
    return carte;
  }

  global.SIGH.screen('cfg-notifications', {
    title: 'Notifications',
    description: 'Paramétrage des alertes adressées au personnel, par événement et par canal.',
    render: function (root) {
      var host = el('div.space-y-4');

      /* ------------------------------------------------------------------
       * NOTIFICATIONS & SON — le canal, jamais la règle
       * ------------------------------------------------------------------
       * Ces réglages ne touchent AUCUN paramètre métier : ni seuil, ni
       * destinataire, ni priorité. Ils décident seulement si, et comment, une
       * alerte déjà déterminée se fait entendre.
       *
       * COUPER LE SON NE COUPE PAS L'ALERTE. C'est ce qui rend le mode
       * silencieux utilisable en salle : le poste se tait sans rien perdre.
       * ---------------------------------------------------------------- */
      host.appendChild(blocSon());

      /* Les modèles de messages en attente se valident ICI aussi, un par un : le geste est celui de la Direction, absent pour tout autre profil. */
      (function () {
        if (!K.peutValider('modeles_messages')) return;
        var attente = S.collection('modelesMessage', { module: 'CFG', entite: 'modèle de message', prefix: 'MSG' }).active()
          .filter(function (m) { return m.aValider === true; });
        if (!attente.length) return;
        host.appendChild(U.card('Modèles de messages à valider (' + attente.length + ')', el('div.space-y-2', null, attente.map(function (m) {
          return el('div.flex.flex-wrap.items-center.justify-between.gap-2.rounded-lg.border.border-slate-200.px-3.py-2', null, [
            el('div.min-w-0', null, [
              el('p.text-sm.font-medium.text-slate-800', { text: m.libelle }),
              el('p.text-xs.text-slate-400', { text: String(m.texte || '').slice(0, 100) }),
            ]),
            K.boutonValider('modeles_messages', m.id, { size: 'sm', apres: function () { global.SIGH.app.go('cfg-notifications'); } }),
          ].filter(Boolean));
        }))));
      })();

      var NOTIFS = [
        { id: 'admission', libelle: 'Nouvelle admission', detail: 'Alerte à l’admission d’un patient', dest: 'Infirmiers, Direction médicale', app: true, sms: false, mail: false },
        { id: 'sortie', libelle: 'Sortie d’hospitalisation', detail: 'Alerte à la caisse pour vérification du solde', dest: 'Caisse, Infirmiers', app: true, sms: false, mail: false },
        { id: 'rupture', libelle: 'Rupture de stock', detail: 'Produit passant sous le seuil d’alerte', dest: 'Gestionnaire de stock, Pharmacie', app: true, sms: true, mail: false },
        { id: 'peremption', libelle: 'Péremption proche', detail: 'Lot arrivant à échéance sous 90 jours', dest: 'Pharmacie, Gestionnaire de stock', app: true, sms: false, mail: false },
        { id: 'resultat', libelle: 'Résultat de laboratoire disponible', detail: 'Notification au médecin prescripteur', dest: 'Médecins', app: true, sms: true, mail: false },
        { id: 'facture', libelle: 'Facture générée', detail: 'Notification à la caisse et à la comptabilité', dest: 'Caisse, Comptabilité', app: true, sms: false, mail: false },
        { id: 'commande', libelle: 'Commande à valider', detail: 'Demande de validation', dest: 'Directrice Administrative', app: true, sms: false, mail: true },
        { id: 'paie', libelle: 'Paie à valider', detail: 'Soumission des bulletins à la Direction', dest: 'Direction', app: true, sms: false, mail: true },
        { id: 'carte', libelle: 'Carte d’assurance expirée', detail: 'Alerte à la facturation', dest: 'Caisse', app: true, sms: false, mail: false },
        { id: 'mecef', libelle: 'Facture MECeF rejetée', detail: 'Anomalie fiscale à corriger', dest: 'Caisse, Comptabilité', app: true, sms: false, mail: true },
        { id: 'securite', libelle: 'Tentative de connexion infructueuse', detail: 'Alerte de sécurité', dest: 'Administrateur système', app: true, sms: false, mail: true },
        { id: 'sauvegarde', libelle: 'Échec de sauvegarde', detail: 'Alerte technique', dest: 'Administrateur système', app: true, sms: true, mail: true },
      ];

      /* La matrice enregistrée l'emporte sur les valeurs d'origine : sans cette relecture,
         tout décochage revenait à la constante au rechargement (fausse sauvegarde). */
      var CLE_MATRICE = 'notifications.matrice';
      var matriceEnregistree = S.reglage(CLE_MATRICE, null) || {};
      NOTIFS.forEach(function (n) {
        var m = matriceEnregistree[n.id];
        if (m) ['app', 'sms', 'mail'].forEach(function (c) { if (typeof m[c] === 'boolean') n[c] = m[c]; });
      });

      var etats = {};
      var liste = el('div.overflow-x-auto');
      var t = el('table.tbl');
      t.appendChild(el('thead', null, el('tr', null, [
        el('th', { text: 'Événement déclencheur' }),
        el('th', { text: 'Destinataires' }),
        el('th.text-center', { text: 'Dans l’application' }),
        el('th.text-center', { text: 'SMS' }),
        el('th.text-center', { text: 'Courriel' }),
      ])));
      var tb = el('tbody');
      NOTIFS.forEach(function (n) {
        var tr = el('tr');
        tr.appendChild(el('td', null, el('div.min-w-0', null, [
          el('p.text-sm.font-medium.text-slate-800', { text: n.libelle }),
          el('p.text-xs.text-slate-400', { text: n.detail }),
        ])));
        tr.appendChild(el('td.text-xs.text-slate-600', { text: n.dest }));
        etats[n.id] = {};
        ['app', 'sms', 'mail'].forEach(function (canal) {
          var cb = el('input.checkbox', { type: 'checkbox' });
          cb.checked = n[canal];
          etats[n.id][canal] = cb;
          tr.appendChild(el('td.text-center', null, cb));
        });
        tb.appendChild(tr);
      });
      t.appendChild(tb);
      liste.appendChild(t);

      host.appendChild(U.kpiGrid([
        { label: 'Événements paramétrés', value: C.num(NOTIFS.length), icon: 'bell', tone: 'navy' },
        { label: 'Notifications dans l’application', value: C.num(NOTIFS.filter(function (n) { return n.app; }).length), icon: 'monitor', tone: 'success' },
        { label: 'Notifications par SMS', value: C.num(NOTIFS.filter(function (n) { return n.sms; }).length), icon: 'smartphone', tone: 'info' },
        { label: 'Notifications par courriel', value: C.num(NOTIFS.filter(function (n) { return n.mail; }).length), icon: 'mail', tone: 'warning' },
      ]));

      host.appendChild(U.card('Matrice des notifications', liste, [
        K.btn('Enregistrer le paramétrage', {
          size: 'sm', variant: 'primary', icon: 'save',
          onclick: function () {
            var actifs = 0;
            var apres = {};
            Object.keys(etats).forEach(function (id) {
              apres[id] = {};
              ['app', 'sms', 'mail'].forEach(function (c) {
                apres[id][c] = !!etats[id][c].checked;
                if (apres[id][c]) actifs++;
              });
            });
            var avant = S.reglage(CLE_MATRICE, null);
            S.setReglage(CLE_MATRICE, apres);
            S.log('Modification', 'CFG', 'ParametrageNotifications', 'NOTIF',
              avant ? { canauxActifs: null, matrice: avant } : null,
              { canauxActifs: actifs, matrice: apres });
            U.toast('Paramétrage enregistré.', {
              type: 'success',
              detail: actifs + ' canal(aux) actif(s). La grille est conservée ; le moteur d’alertes route encore par rôle et droits, et les envois SMS et courriel ne sont pas pilotés par la maquette.',
            });
          },
        }),
      ]));

      host.appendChild(K.note('Les envois par SMS et par courriel nécessitent une connexion Internet. En son absence, les notifications restent disponibles dans l’application et sont transmises dès le rétablissement de la liaison.', { tone: 'warning', icon: 'wifi-off' }));

      root.appendChild(host);
      return null;
    },
  });

  /* ==========================================================================
   * MON COMPTE
   * ======================================================================== */
  global.SIGH.screen('cfg-compte', {
    title: 'Mon compte',
    description: 'Informations personnelles, sécurité du compte et préférences d’affichage.',
    render: function (root) {
      var s = S.session() || { nom: 'Utilisateur', role: 'admin' };
      var host = el('div.grid.gap-4.lg\\:grid-cols-3');

      var principal = el('div.space-y-4.lg\\:col-span-2');

      var profil = U.form([
        { name: 'nom', label: 'Nom et prénoms', readonly: true, col: 'full', value: s.nom },
        { name: 'identifiant', label: 'Identifiant de connexion', readonly: true, value: s.identifiant || 'admin.systeme' },
        { name: 'poste', label: 'Poste', readonly: true, value: N.ROLES[s.role] ? N.ROLES[s.role].label : '' },
      ], {});
      /* Aucune commande d'enregistrement : le nom, le téléphone et le courriel ne
         s'écrivaient nulle part (la session est reconstruite depuis le serveur à la
         connexion suivante). Une commande absente vaut mieux qu'un faux succès. */
      principal.appendChild(U.card('Informations personnelles', el('div', null, [
        profil,
        el('div.mt-3', null, K.note('Ces informations viennent du compte tenu par l’administrateur (écran « Utilisateurs »). Elles ne se modifient pas depuis cet écran dans la maquette.', { tone: 'info' })),
      ])));

      /* Pas de formulaire ni de bouton : aucune action serveur ne change un mot de passe
         (api/auth.php : comptes, moi, deconnexion, connexion) et le double facteur n'est
         pas persisté. Le geste existant vit à l'écran « Utilisateurs » (réinitialisation
         par l'administrateur, haché côté serveur). */
      principal.appendChild(U.card('Sécurité du compte', el('div', null, [
        K.note('Le changement du mot de passe personnel et l’authentification à deux facteurs ne sont <strong>pas disponibles dans la maquette</strong> : rien ne serait enregistré. L’administrateur définit ou réinitialise le mot de passe depuis « Utilisateurs ».', { tone: 'warning' }),
        el('div.mt-3', null, K.note('Politique en vigueur : 8 caractères minimum, majuscules, minuscules, chiffre et caractère spécial, renouvellement tous les 90 jours, aucun verrouillage après tentatives infructueuses (réglable par la Direction).', { tone: 'info' })),
      ])));

      host.appendChild(principal);

      var lateral = el('div.space-y-4');
      var carte = el('div.card');
      var b = el('div.card-body.text-center');
      b.appendChild(el('span.mx-auto.grid.h-16.w-16.place-items-center.rounded-full.bg-navy-900.text-lg.font-semibold.text-white', { text: C.initials(s.nom) }));
      b.appendChild(el('p.mt-3.text-sm.font-semibold.text-slate-900', { text: s.nom }));
      b.appendChild(el('p.text-xs.text-slate-500', { text: N.ROLES[s.role] ? N.ROLES[s.role].label : '' }));
      b.appendChild(el('div.mt-3.flex.justify-center', null, U.badge('Compte actif', 'success')));
      carte.appendChild(b);
      lateral.appendChild(carte);

      lateral.appendChild(U.card('Périmètre d’accès', el('div.flex.flex-wrap.gap-1', null,
        (function () {
          var out = [];
          N.NAV.forEach(function (dom) {
            dom.modules.forEach(function (mod) {
              var ok = mod.items.some(function (it) { return N.can(s.role, { roles: it.roles || mod.roles || N.ALL, module: mod.code }); });
              if (ok) out.push(U.badge(mod.code, 'navy'));
            });
          });
          return out;
        })()
      ), [K.lien('m14-roles', 'Matrice RBAC', { size: 'sm', icon: 'arrow-right' })]));

      lateral.appendChild(U.card('Activité récente', U.timeline(
        (S.raw().audit || []).filter(function (a) { return a.utilisateur === s.nom; }).slice(0, 6).map(function (a) {
          return { title: a.action + ' — ' + a.entite, detail: 'Module ' + a.module, date: C.ilYA(a.dateHeure), tone: 'navy' };
        })
      )));

      host.appendChild(lateral);
      root.appendChild(host);
      return null;
    },
  });

  /* ==========================================================================
   * PARAMÈTRES SYSTÈME
   * ======================================================================== */
  /* ==========================================================================
   * ACTIVITÉ DES MODULES
   * --------------------------------------------------------------------------
   * Le logiciel sait tenir des activités que la clinique n'exerce pas. Laisser
   * leurs écrans au méga-menu donne à croire qu'ils attendent d'être remplis —
   * et un utilisateur finit par y saisir quelque chose.
   *
   * Fermer une activité la retire du menu, de la recherche globale ET de ses
   * propres adresses, pour TOUS les rôles, administrateur compris : ce n'est
   * pas une habilitation, c'est une activité qui n'a pas lieu. Rien n'est
   * supprimé : la clinique peut ouvrir l'activité demain, et ses données
   * l'attendent intactes.
   * ======================================================================== */
  global.SIGH.screen('cfg-modules', {
    title: 'Activité des modules',
    description: 'Ouvrir ou fermer les activités que la clinique exerce. Un module fermé disparaît du menu sans rien perdre.',
    regle: 'Fermer une activité la retire du méga-menu, de la recherche et de ses adresses, '
      + '<strong>pour tous les rôles</strong>. Ce n’est pas une habilitation : c’est une activité que '
      + 'l’établissement ne pratique pas. <strong>Rien n’est supprimé</strong> — la réouverture rend '
      + 'l’écran et ses données en l’état. Depuis la vague 50, <strong>chaque module M1…M14 se pilote '
      + 'ici d’une bascule</strong> — un autre établissement active seulement ce qu’il exerce — et '
      + '<strong>fermer un module n’empêche jamais un autre de travailler</strong> : les stocks, la '
      + 'paie ou les RH fonctionnent Accueil et Soins fermés. Seul le NOYAU (Configuration, tableaux '
      + 'de bord) ne se ferme pas : un interrupteur qui se coupe lui-même ne se rallume plus.',
    render: function (root) {
      /* Déclaré AVANT le premier afficher() : une affectation `var` placée
         après le `return` ne s'exécute jamais — le piège déjà payé sur
         CODES_PANSEMENT (phase 7). */
      var NOYAU = {
        CFG: 'porte cet interrupteur — un interrupteur qui se coupe lui-même ne se rallume plus',
        DASH: 'porte la page d’accueil de chaque rôle — la fermer laisserait la connexion sans destination',
      };
      var vue = el('div.space-y-4');
      root.appendChild(vue);
      afficher();
      return null;

      function col() {
        return S.collection('modulesActifs', { module: 'CFG', entite: 'activité', prefix: 'MOD' });
      }

      /** Tous les écrans du manifeste, à plat, avec leur module. */
      function tousEcrans() {
        var out = [];
        N.NAV.forEach(function (dom) {
          dom.modules.forEach(function (m) {
            if (m.alias) return;
            m.items.forEach(function (it) {
              if (it.alias) return;
              out.push({ id: it.id, label: it.label, module: m.code, moduleLabel: m.label, domaine: dom.domain });
            });
          });
        });
        return out;
      }

      /* --------------------------------------------------------------------
       * VAGUE 50 — LE PILOTAGE PAR MODULE, dérivé du manifeste
       * --------------------------------------------------------------------
       * Une autre clinique n'active que ce qu'elle exerce : chaque module
       * du ruban se bascule ici. Le NOYAU ne se ferme pas — CFG porte cet
       * interrupteur même, DASH porte la page d'accueil de chaque rôle.
       * Fermer un module ne touche NI ses données NI les autres modules :
       * les files qu'il alimentait cessent de se remplir, la saisie directe
       * des autres postes reste ouverte (c'est déjà la doctrine du
       * laboratoire et de l'accueil externe).
       * ------------------------------------------------------------------ */
      function listeModules() {
        var vus = {}, out = [];
        N.NAV.forEach(function (dom) {
          dom.modules.forEach(function (m) {
            if (m.alias || vus[m.code]) return;
            vus[m.code] = true;
            out.push({ code: m.code, label: m.label, icon: m.icon, domaine: dom.domain,
              nbEcrans: m.items.filter(function (it) { return !it.alias; }).length });
          });
        });
        return out;
      }

      /** La fiche MODULE-niveau (sans liste d'écrans) d'un code, s'il en a une. */
      function ficheModule(code) {
        return col().active().filter(function (x) {
          return x.module === code && !(x.ecrans && x.ecrans.length);
        })[0] || null;
      }

      function basculerModule(m) {
        var fiche = ficheModule(m.code);
        if (!fiche) {
          /* La fiche naît OUVERTE au premier geste : basculer() porte ensuite
             la fermeture, avec son motif obligatoire. */
          fiche = col().insert({
            code: 'MODULE-' + m.code, module: m.code,
            libelle: 'Module — ' + m.label,
            actif: true,
            motif: null,
          }).record;
        }
        basculer(fiche);
      }

      function afficher() {
        var fiches = col().active();
        var fermes = fiches.filter(function (f) { return f.actif === false; });
        var ecrans = tousEcrans();
        var ecransFermes = ecrans.filter(function (e) { return !N.ecranActif(e.id, e.module); });

        C.clear(vue);
        vue.appendChild(U.kpiGrid([
          { label: 'Écrans au périmètre', value: C.num(ecrans.length), icon: 'layout-grid', tone: 'navy' },
          {
            label: 'Activités fermées', value: C.num(fermes.length), icon: 'toggle-left',
            tone: fermes.length ? 'warning' : 'success',
          },
          {
            label: 'Écrans retirés du menu', value: C.num(ecransFermes.length), icon: 'eye-off',
            tone: ecransFermes.length ? 'warning' : 'neutral',
          },
          {
            label: 'Écrans ouverts', value: C.num(ecrans.length - ecransFermes.length),
            icon: 'eye', tone: 'success',
          },
        ]));

        vue.appendChild(K.note('Une activité fermée n’est <strong>pas supprimée</strong>. Ses écrans, ses données de '
          + 'démonstration et son paramétrage restent en place : rouvrir l’activité les rend en l’état. '
          + 'C’est ce qui distingue cette page d’une suppression, et ce qui permet de fermer sans crainte.',
        { tone: 'info', icon: 'archive-restore' }));

        var rows = fiches.map(function (f) {
          return Object.assign({}, f, {
            nbEcrans: (f.ecrans && f.ecrans.length) || 0,
            portee: f.ecrans && f.ecrans.length
              ? C.num(f.ecrans.length) + ' écran(s)'
              : 'Module ' + f.module + ' entier',
          });
        });

        vue.appendChild(U.dataTable({
          title: 'Activités pilotées', rows: rows, exportName: 'activite-modules', pageSize: 15,
          emptyMessage: 'Aucune activité pilotée — toutes les activités du logiciel sont ouvertes.',
          columns: [
            {
              key: 'libelle', label: 'Activité',
              render: function (f) {
                return el('div.min-w-0', null, [
                  el('p.truncate.text-sm.font-medium.text-slate-800', { text: f.libelle }),
                  el('p.text-xs.text-slate-400', { text: f.portee }),
                ]);
              },
            },
            { key: 'module', label: 'Module', nowrap: true, render: function (f) { return U.badge(f.module, 'navy'); } },
            {
              key: 'actif', label: 'État',
              text: function (f) { return f.actif === false ? 'fermée' : 'ouverte'; },
              render: function (f) {
                return f.actif === false ? U.badge('Fermée', 'warning') : U.badge('Ouverte', 'success');
              },
            },
            { key: 'motif', label: 'Motif', render: function (f) { return el('span.text-xs.text-slate-500', { text: f.motif || '—' }); } },
            {
              key: 'fermeLe', label: 'Depuis le', nowrap: true, align: 'right',
              render: function (f) {
                return f.actif === false && f.fermeLe
                  ? el('span.text-xs.text-slate-500', { text: C.dateFR(f.fermeLe) })
                  : el('span.text-xs.text-slate-300', { text: '—' });
              },
            },
          ],
          actions: K.droits('CFG').editer ? [K.btn('Piloter une activité', {
            variant: 'primary', size: 'sm', icon: 'plus', onclick: function () { declarer(); },
          })] : [],
          rowActions: function (f) {
            if (!K.droits('CFG').editer) return [];
            return [K.iconBtn(f.actif === false ? 'toggle-right' : 'toggle-left',
              f.actif === false ? 'Rouvrir cette activité' : 'Fermer cette activité',
              function () { basculer(f); })];
          },
        }));

        /* ------------------------------------------------------------------
         * LES MODULES DU LOGICIEL — une bascule par module, dérivée du
         * manifeste (jamais recopiée : un module ajouté paraît ici seul).
         * ---------------------------------------------------------------- */
        var grilleModules = el('div.grid.gap-3.md:grid-cols-2.xl:grid-cols-3');
        listeModules().forEach(function (m) {
          var fiche = ficheModule(m.code);
          var ferme = !!(fiche && fiche.actif === false);
          var noyau = NOYAU[m.code];
          var carte = el('div.card', { class: ferme ? 'opacity-75' : '' });
          carte.appendChild(el('div.card-body.flex.items-center.gap-3', null, [
            el('span.shrink-0', { class: ferme ? 'text-slate-400' : 'text-navy-600' },
              C.icon(m.icon || 'box', 'h-6 w-6')),
            el('div.min-w-0.flex-1', null, [
              el('p.truncate.text-sm.font-medium.text-slate-800', { text: m.code + ' — ' + m.label }),
              el('p.text-xs.text-slate-400', {
                text: noyau
                  ? 'NOYAU : ' + noyau
                  : C.num(m.nbEcrans) + ' écran(s) · ' + m.domaine
                    + (ferme && fiche.fermeLe ? ' · fermé le ' + C.dateFR(fiche.fermeLe) : ''),
              }),
            ]),
            noyau
              ? U.badge('Toujours ouvert', 'navy')
              : (ferme ? U.badge('Fermé', 'warning') : U.badge('Ouvert', 'success')),
            !noyau && K.droits('CFG').editer
              ? K.iconBtn(ferme ? 'toggle-right' : 'toggle-left',
                ferme ? 'Rouvrir le module ' + m.code : 'Fermer le module ' + m.code,
                function () { basculerModule(m); })
              : null,
          ].filter(Boolean)));
          grilleModules.appendChild(carte);
        });
        vue.appendChild(U.card('Modules du logiciel — activer seulement ce que l’établissement exerce',
          el('div.space-y-3', null, [
            K.note('<strong>Fermer un module n’empêche jamais un autre de travailler.</strong> Les stocks, '
              + 'la paie ou les ressources humaines fonctionnent Accueil et Soins fermés : les files que '
              + 'le module fermé alimentait cessent simplement de se remplir, ses données restent en '
              + 'place, et la saisie directe des autres postes demeure ouverte — c’est la doctrine du '
              + 'laboratoire (saisie manuelle) et de l’accueil externe, appliquée partout.',
            { tone: 'info', icon: 'unplug' }),
            grilleModules,
          ])));

        /* Les écrans effectivement retirés, pour que la conséquence se voie. */
        if (ecransFermes.length) {
          vue.appendChild(U.card('Écrans actuellement retirés du méga-menu',
            K.miniTable([
              { label: 'Écran', key: 'label' },
              { label: 'Module', render: function (e) { return e.moduleLabel; } },
              { label: 'Domaine', key: 'domaine' },
              {
                label: 'Motif', render: function (e) {
                  var f = N.fermeturePour(e.id, e.module);
                  return el('span.text-xs.text-slate-500', { text: f ? f.motif : '—' });
                },
              },
            ], ecransFermes)));
        }
        U.icons(vue);
      }

      function declarer() {
        var ecrans = tousEcrans();
        var f = U.form([
          { name: 'libelle', label: 'Intitulé de l’activité', type: 'text', required: true, col: 'full' },
          {
            name: 'module', label: 'Module concerné', type: 'select', required: true,
            options: Object.keys(C.groupBy(ecrans, 'module')).map(function (c) {
              var m = N.module(c);
              return { value: c, label: c + ' — ' + (m ? m.label : c) };
            }),
          },
          {
            name: 'ecrans', label: 'Écrans concernés', type: 'multiselect', col: 'full',
            options: ecrans.map(function (e) { return { value: e.id, label: e.moduleLabel + ' · ' + e.label }; }),
            hint: 'Laisser vide pour piloter le module entier.',
          },
          { name: 'motif', label: 'Motif', type: 'textarea', rows: 2, required: true, col: 'full',
            hint: 'Pourquoi la clinique n’exerce pas cette activité — le motif s’affiche à l’écran.' },
        ], {});

        var m = U.modal({
          title: 'Piloter une activité', size: 'lg',
          body: el('div.space-y-3', null, [
            K.note('Déclarer une activité permet de l’<strong>ouvrir ou la fermer</strong> par la suite. '
              + 'Elle est créée <strong>ouverte</strong> : la fermeture est un second geste, délibéré.',
            { tone: 'info' }),
            f,
          ]),
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Déclarer', {
              variant: 'primary', icon: 'plus',
              onclick: function () {
                var v = f.collect();
                if (!v) return;
                v.code = v.module + '-' + String(v.libelle).toUpperCase().replace(/[^A-Z0-9]+/g, '').slice(0, 8);
                v.actif = true;
                col().insert(v);
                N.invaliderModules();
                m.close(); afficher();
                U.toast('Activité déclarée.', { type: 'success', detail: v.libelle + ' — ouverte.' });
              },
            }),
          ],
        });
      }

      function basculer(f) {
        var fermer = f.actif !== false;
        var nb = (f.ecrans && f.ecrans.length) || 0;
        /* Le NOYAU ne se ferme pas, quelle que soit la porte : refuser EN LE
           DISANT vaut mieux qu'un interrupteur qui se coupe lui-même. */
        if (fermer && !nb && NOYAU[f.module]) {
          U.toast('Le module ' + f.module + ' ne se ferme pas.', {
            type: 'error', detail: 'Il ' + NOYAU[f.module] + '.',
          });
          return;
        }
        U.confirm({
          title: fermer ? 'Fermer « ' + f.libelle + ' » ?' : 'Rouvrir « ' + f.libelle + ' » ?',
          message: fermer
            ? (nb ? '<strong>' + C.num(nb) + ' écran(s)</strong> disparaîtront du méga-menu, de la recherche '
              + 'globale et de leurs propres adresses'
              : 'Le <strong>module ' + f.module + ' entier</strong> disparaîtra du méga-menu, de la recherche '
              + 'globale et de ses adresses')
              + ', <strong>pour tous les rôles</strong>, administrateur compris.<br><br>'
              + 'Aucune donnée n’est supprimée : la réouverture rend les écrans en l’état.'
            : (nb ? C.num(nb) + ' écran(s) réapparaîtront' : 'Le module ' + f.module + ' réapparaîtra')
              + ' au méga-menu, avec leurs données inchangées.',
          confirmLabel: fermer ? 'Fermer l’activité' : 'Rouvrir l’activité',
          danger: fermer, requireMotif: fermer,
        }).then(function (rep) {
          if (!rep) return;
          /* E881 : `update` modifie la fiche EN PLACE — le journal lisait `f.actif` APRÈS l'écriture et portait la même valeur avant et après. */
          var actifAvant = f.actif;
          col().update(f.id, {
            actif: !fermer,
            motif: fermer ? (rep.motif || f.motif) : f.motif,
            fermeLe: fermer ? C.iso(AUJ) : null,
            fermePar: fermer ? S.currentUser() : null,
            rouvertLe: fermer ? null : C.iso(AUJ),
            rouvertPar: fermer ? null : S.currentUser(),
          });
          N.invaliderModules();
          S.log(fermer ? 'Fermeture d’une activité' : 'Réouverture d’une activité',
            'CFG', 'Activité', f.code, { actif: actifAvant }, { actif: !fermer });
          afficher();
          U.toast(fermer ? 'Activité fermée.' : 'Activité rouverte.', {
            type: 'success',
            detail: fermer
              ? 'Les écrans concernés quittent le menu ; leurs données restent intactes.'
              : 'Les écrans réapparaissent au menu avec leurs données.',
          });
        });
      }
    },
  });

  global.SIGH.screen('cfg-systeme', {
    title: 'Paramètres système',
    description: 'Configuration technique, environnement d’exécution et outils de maintenance du prototype.',
    regle: 'Les paramètres décrivent l’<strong>installation technique</strong> et ne se saisissent pas ici. '
      + 'L’onglet <strong>Corbeille</strong>, lui, agit : <strong>RG-14</strong> — rien n’est jamais supprimé, '
      + 'tout ce qui a été archivé dans n’importe quel module s’y retrouve et s’y restaure.',
    render: function (root) {
      root.appendChild(U.tabs([
        { id: 'installation', label: 'Installation et données', render: ongletInstallation },
        { id: 'corbeille', label: 'Corbeille', badge: S.corbeille().length, render: ongletCorbeille },
        { id: 'bareme', label: 'Barème d’évaluation', render: ongletBaremeNS131 },
        { id: 'reinitialisation', label: 'Jeux de test', render: ongletReinitialisation },
        { id: 'relais', label: 'Relais en ligne', render: ongletRelais },
      ]));
      return null;
    },
  });

  /* --- Onglet « Relais en ligne » : les écrans du relais, en cartes de hub (ils ont quitté le ruban, arbitrage du 05/11/2026) --------------- */
  function ongletRelais() {
    var role = (S.session() || {}).role;
    var hote = el('div.space-y-4');
    hote.appendChild(K.note('Le <strong>relais en ligne</strong> (apps/web) est opaque : il transporte les opérations chiffrées entre la mère, les fileuls et les mobiles, sans jamais les lire. Ses écrans ne sont plus au ruban : ils sont ici.', { tone: 'info', icon: 'cloud' }));
    hote.appendChild(K.groupesCartes(N.treeParametres(role, ['Relais en ligne'])));
    return hote;
  }

  /* --- Onglet « Installation et données » --------------------------------- */
  /* ==========================================================================
   * LA PORTE DU BARÈME NS 131
   * --------------------------------------------------------------------------
   * Condition posée par la Direction : « on doit autoriser le CRUD depuis
   * paramètres de setting ». Un barème de sanctions ne se retouche pas au
   * détour d'un écran d'évaluation.
   *
   * Fermée, la modification est ABSENTE à l'écran des évaluations et non
   * grisée : un bouton grisé invite à chercher pourquoi, un bouton absent dit
   * que ce n'est pas ici que cela se règle.
   * ======================================================================== */
  function ongletBaremeNS131() {
    var hote = el('div.space-y-3');
    dessiner();
    return hote;

    function dessiner() {
      var ouverte = global.SIGH.baremeModifiable();
      C.clear(hote);
      hote.appendChild(K.note('Le <strong>barème d’évaluation ' + D.NS131.reference + '</strong> fixe les '
        + 'retenues appliquées au salaire brut. Sa modification est <strong>fermée par défaut</strong>. '
        + 'L’ouvrir ici rend le barème modifiable à l’écran « Évaluations » — et l’ouverture est journalisée. '
        + 'Chaque modification demandera ensuite sa <strong>portée</strong> : évaluations à venir seulement, '
        + 'ou évaluations déjà prononcées comprises.',
      { tone: ouverte ? 'warning' : 'info', icon: ouverte ? 'unlock' : 'lock' }));

      hote.appendChild(U.card('Modification du barème', el('div.space-y-3', null, [
        U.descList([
          ['État', ouverte ? U.badge('Ouverte', 'warning') : U.badge('Fermée', 'success')],
          ['Référence', D.NS131.reference],
          ['En vigueur depuis', C.dateFR(D.NS131.dateEffet)],
          ['Critères au barème', C.num(S.collection('baremeNS131').active().length)],
          ['Versions antérieures', C.num(S.collection('historiqueBareme').active().length)],
        ], 'grid-cols-2'),
        K.btn(ouverte ? 'Refermer la modification' : 'Autoriser la modification', {
          variant: ouverte ? 'secondary' : 'danger',
          icon: ouverte ? 'lock' : 'unlock',
          onclick: function () { basculer(ouverte); },
        }),
      ])));
      U.icons(hote);
    }

    function basculer(ouverte) {
      if (ouverte) {
        global.SIGH.setBaremeModifiable(false);
        S.log('Fermeture de la modification du barème', 'M10', 'Barème', D.NS131.reference, null, {});
        dessiner();
        U.toast('Modification du barème refermée.', {
          type: 'success', detail: 'Le barème redevient consultable seulement.',
        });
        return;
      }
      U.confirm({
        title: 'Autoriser la modification du barème d’évaluation ?',
        message: 'Le barème fixe les <strong>retenues sur salaire</strong>. L’ouvrir rend ses critères et ses '
          + 'taux modifiables depuis l’écran « Évaluations ».<br><br>'
          + 'Chaque modification demandera sa <strong>portée</strong> — évaluations à venir seulement, ou '
          + 'évaluations déjà prononcées comprises. <strong>Refermer la porte après usage</strong> évite '
          + 'qu’elle reste ouverte des mois durant.',
        confirmLabel: 'Autoriser la modification', danger: true, requireMotif: true,
      }).then(function (rep) {
        if (!rep) return;
        global.SIGH.setBaremeModifiable(true);
        S.log('Ouverture de la modification du barème', 'M10', 'Barème', D.NS131.reference,
          null, { motif: rep.motif });
        dessiner();
        U.toast('Modification du barème autorisée.', {
          type: 'warning', duration: 8000,
          detail: 'Le CRUD est ouvert à l’écran « Évaluations ». Penser à refermer après usage.',
        });
      });
    }
  }

  function ongletInstallation(panel) {
      var host = el('div.space-y-4');
      var db = S.raw();
      var collections = Object.keys(db).filter(function (k) { return k[0] !== '_' && Array.isArray(db[k]); });
      var total = collections.reduce(function (s, k) { return s + db[k].length; }, 0);

      host.appendChild(U.kpiGrid([
        { label: 'Collections de données', value: C.num(collections.length), icon: 'database', tone: 'navy' },
        { label: 'Enregistrements', value: C.num(total), icon: 'layers', tone: 'info' },
        { label: 'Persistance', value: S.storage.disponible ? 'Navigateur' : 'Mémoire', icon: 'hard-drive', tone: S.storage.disponible ? 'success' : 'warning', hint: S.storage.disponible ? 'Stockage local actif' : 'Stockage local indisponible' },
        { label: 'Version du prototype', value: 'v1.0', icon: 'tag', tone: 'neutral' },
      ]));

      if (!S.storage.disponible) {
        host.appendChild(K.note('Le stockage local du navigateur est indisponible — le prototype fonctionne <strong>en mémoire</strong>. '
          + 'Les modifications restent pleinement opérationnelles mais ne survivent pas au rechargement de la page. '
          + 'Servir le dossier via un petit serveur local rétablit la persistance.', { tone: 'warning', icon: 'hard-drive' }));
      }

      host.appendChild(U.card('Contenu du jeu de données', U.dataTable({
        rows: collections.map(function (k) {
          return {
            id: k, collection: k, nb: db[k].length,
            actifs: db[k].filter(function (r) { return r && r.statut !== 'archive'; }).length,
            archives: db[k].filter(function (r) { return r && r.statut === 'archive'; }).length,
          };
        }),
        exportName: 'collections', pageSize: 30, searchable: true,
        defaultSort: 'nb', defaultDir: 'desc',
        columns: [
          { key: 'collection', label: 'Collection', render: function (r) { return el('span.font-mono.text-xs', { text: r.collection }); } },
          { key: 'nb', label: 'Enregistrements', align: 'right' },
          { key: 'actifs', label: 'Actifs', align: 'right' },
          {
            key: 'archives', label: 'Archivés', align: 'right',
            render: function (r) { return r.archives ? el('span.text-warning-600', { text: String(r.archives) }) : '—'; },
          },
        ],
      })));

      /* La carte « Affichage » (Direction, 11/11/2026) : la case « Afficher le plan du site », décochée par défaut, est un RÉGLAGE EN BASE ; chaque changement est journalisé.
         La case est ABSENTE pour qui ne règle pas (administrateur et Directrice Administrative, avec le droit de l'écran) : le moteur refuse de toute façon en nommant. */
      (function () {
        var PS = global.SIGH.planDuSite, oui = PS.affiche();
        var corps = el('div.space-y-3');
        corps.appendChild(K.note('Le plan du site liste tous les écrans du logiciel. Tant que la case reste <strong>décochée</strong>, ses boutons n’apparaissent ni dans les paramètres ni sur les pages 403 et 404, et son adresse mène à la page 404. '
          + 'Le réglage est enregistré en base et chaque changement est écrit au journal.', { tone: 'info', icon: 'map' }));
        if (PS.peutRegler() && K.droits().editer) {
          var case1 = el('input', { type: 'checkbox', id: 'plan-du-site-affiche', class: 'h-4 w-4 rounded border-slate-300', 'data-plan-site': 'case' });
          case1.checked = oui;
          case1.addEventListener('change', function () {
            var r = PS.definir(case1.checked);
            if (!r.ok) { case1.checked = oui; U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
            U.toast(r.affiche ? 'Le plan du site est affiché.' : 'Le plan du site est masqué.', { type: 'success' });
            C.clear(panel); ongletInstallation(panel);
          });
          corps.appendChild(el('label.flex.items-center.gap-2.text-sm.text-slate-800', { for: 'plan-du-site-affiche' }, [case1, 'Afficher le plan du site']));
        } else {
          corps.appendChild(el('p.text-sm.text-slate-700', { 'data-plan-site': 'etat', text: 'Afficher le plan du site : ' + (oui ? 'oui' : 'non') }));
        }
        host.appendChild(U.card('Affichage', corps));
      })();

      host.appendChild(U.card('Maintenance du prototype', el('div.flex.flex-wrap.gap-2', null, [
        K.btn('Réinitialiser le jeu de données', {
          variant: 'danger', icon: 'rotate-ccw',
          onclick: function () {
            /* RÉINITIALISER = RETIRER LES DONNÉES DE TEST, GARDER L'ESSENTIEL
               (demande du 20/10/2026). Le bouton RÉGÉNÉRAIT le jeu de
               démonstration complet : on cliquait, et tout revenait à
               l'identique — « ça n'a pas marché ». Il vide désormais les
               données d'activité et conserve paramétrage, référentiels,
               comptes, droits et catalogues ; le vidage est journalisé et
               tient au rechargement (drapeau `_jeuVide` du socle). */
            U.confirm({
              title: 'Réinitialiser toutes les données de démonstration ?',
              message: 'Les données de test — patients, consultations, factures, mouvements, écritures — '
                + 'seront retirées. Le paramétrage, les référentiels, les comptes, la matrice des droits '
                + 'et les catalogues sont conservés. L’opération est journalisée et irréversible : '
                + 'générer une sauvegarde d’abord.',
              confirmLabel: 'Réinitialiser', danger: true, requireMotif: true,
            }).then(function (r) {
              if (!r) return;
              var bilan = S.viderActivite(r.motif);
              U.toast(bilan.tables + ' table(s) vidée(s) — ' + C.num(bilan.enregistrements) + ' enregistrements retirés.', {
                type: 'success', detail: 'Paramétrage, référentiels, comptes et droits conservés.',
              });
              recharger();
            });
          },
        }),
        K.btn('Exporter les données', {
          icon: 'download',
          onclick: function () {
            try {
              var blob = new Blob([JSON.stringify(S.raw(), null, 2)], { type: 'application/json' });
              var url = URL.createObjectURL(blob);
              var a = el('a', { href: url, download: 'sigh-cnt-donnees-' + C.iso(AUJ) + '.json' });
              document.body.appendChild(a); a.click(); a.remove();
              setTimeout(function () { URL.revokeObjectURL(url); }, 1000);
              U.toast('Export JSON généré.', { type: 'success' });
            } catch (e) {
              U.toast('Export impossible : ' + e.message, { type: 'error' });
            }
          },
        }),
        N.ouvertParReglage('plan-du-site') ? K.lien('plan-du-site', 'Plan du site', { icon: 'map' }) : null,
        K.lien('m14-sauvegardes', 'Sauvegardes', { icon: 'database-backup' }),
      ])));

      host.appendChild(K.note('Ce prototype fonctionne intégralement <strong>hors ligne</strong> : la feuille de style, les polices, '
        + 'la bibliothèque de graphiques et les icônes sont hébergées dans le dossier du projet. Aucune requête réseau n’est émise.', { tone: 'success', icon: 'wifi-off' }));

      panel.appendChild(host);
      return null;
  }


  /* --- Onglet « Jeux de test » ---------------------------------------------
   * Vider les données de démonstration est utile en recette, désastreux en
   * production. D'où la bascule : tant qu'elle est fermée, la réinitialisation
   * n'est pas seulement refusée, elle est indisponible — un bouton grisé se
   * clique quand même, un bouton absent ne s'atteint pas.
   *
   * Ce qui est préservé dans tous les cas : les PARAMÈTRES et les RÉFÉRENTIELS
   * administrés par la clinique (tarifs, secteurs, conventions, certificats,
   * comptes). Seules les données d'activité engendrées pour la démonstration
   * sont effacées.
   * --------------------------------------------------------------------- */
  var CLE_REINIT = 'sigh-cnt:reinit-autorisee';

  /* CE QUI EST CONSERVÉ VIT AU SOCLE (vague 68) : la liste est lue par le
     magasin lui-même, qui bloque les ré-amorçages d'écran après un vidage.
     Deux listes auraient divergé au premier référentiel ajouté. */
  var COLLECTIONS_PARAMETRAGE = S.COLLECTIONS_ESSENTIELLES;

  /* ON ATTEND QUE LE SERVEUR AIT REÇU le vidage avant de recharger : un
     rechargement lancé pendant l'envoi relisait la base d'AVANT, et l'on
     croyait que rien ne s'était passé. */
  function recharger() { S.rechargerQuandEnvoye(); }

  function ongletReinitialisation(panneau) {
    dessiner();
    return null;

    function autorisee() { return S.storage.get(CLE_REINIT) === 'oui'; }

    function dessiner() {
      C.clear(panneau);
      var db = S.raw();
      var toutes = Object.keys(db).filter(function (k) { return k.charAt(0) !== '_' && Array.isArray(db[k]); });
      var activite = toutes.filter(function (k) { return COLLECTIONS_PARAMETRAGE.indexOf(k) < 0; });
      var host = el('div.space-y-4');

      host.appendChild(U.kpiGrid([
        {
          label: 'Réinitialisation', value: autorisee() ? 'Autorisée' : 'Verrouillée',
          icon: autorisee() ? 'unlock' : 'lock',
          tone: autorisee() ? 'danger' : 'success',
          hint: autorisee() ? 'Le poste accepte l’effacement des jeux de test' : 'Aucun effacement possible',
        },
        {
          label: 'Tables d’activité', value: C.num(activite.length), icon: 'database', tone: 'info',
          hint: C.num(activite.reduce(function (n, k) { return n + db[k].length; }, 0)) + ' enregistrements',
        },
        {
          label: 'Tables de paramétrage préservées', value: C.num(toutes.length - activite.length),
          icon: 'shield-check', tone: 'success', hint: 'Tarifs, secteurs, conventions, comptes',
        },
      ], 'grid-cols-1 sm:grid-cols-3'));

      /* La bascule */
      var bascule = el('input.checkbox', { type: 'checkbox', id: 'f_reinit', checked: autorisee() });
      bascule.addEventListener('change', function () {
        if (bascule.checked) {
          U.confirm({
            title: 'Autoriser la réinitialisation des jeux de test ?',
            message: 'Une fois autorisée, la réinitialisation devient possible depuis ce poste. '
              + 'Sur un poste en production, la laisser fermée est la seule position raisonnable : '
              + 'elle protège les données réelles de l’établissement.',
            confirmLabel: 'Autoriser', danger: true,
          }).then(function (ok) {
            if (!ok) { bascule.checked = false; return; }
            S.storage.set(CLE_REINIT, 'oui');
            S.log('Déverrouillage', 'CFG', 'Réinitialisation', 'jeux de test', { etat: 'verrouillée' }, { etat: 'autorisée' });
            dessiner();
          });
        } else {
          S.storage.remove(CLE_REINIT);
          S.log('Verrouillage', 'CFG', 'Réinitialisation', 'jeux de test', { etat: 'autorisée' }, { etat: 'verrouillée' });
          dessiner();
        }
      });

      host.appendChild(U.card('Autorisation', el('div.space-y-3', null, [
        el('label.flex.cursor-pointer.items-start.gap-3', { for: 'f_reinit' }, [
          bascule,
          el('div', null, [
            el('p.text-sm.font-medium.text-slate-800', { text: 'Autoriser la réinitialisation des jeux de test sur ce poste' }),
            el('p.mt-0\\.5.text-xs.text-slate-500', {
              text: 'À laisser fermé sur un poste en service. Le déverrouillage et le verrouillage sont journalisés.',
            }),
          ]),
        ]),
      ])));

      host.appendChild(U.card('Ce qui serait effacé, ce qui serait conservé', el('div.grid.gap-3.sm\\:grid-cols-2', null, [
        el('div.rounded-lg.border.border-danger-200.bg-danger-50.p-3', null, [
          el('p.mb-2.text-xs.font-semibold.uppercase.tracking-wide.text-danger-700', { text: 'Effacé — données d’activité' }),
          el('div.flex.flex-wrap.gap-1', null, activite.slice(0, 24).map(function (k) {
            return el('span.rounded.bg-white.px-1\\.5.py-0\\.5.text-\\[10px\\].text-danger-700', {
              text: k + ' (' + db[k].length + ')',
            });
          })),
        ]),
        el('div.rounded-lg.border.border-success-200.bg-success-50.p-3', null, [
          el('p.mb-2.text-xs.font-semibold.uppercase.tracking-wide.text-success-700', { text: 'Conservé — paramétrage et référentiels' }),
          el('div.flex.flex-wrap.gap-1', null, COLLECTIONS_PARAMETRAGE.filter(function (k) { return db[k]; }).map(function (k) {
            return el('span.rounded.bg-white.px-1\\.5.py-0\\.5.text-\\[10px\\].text-success-700', {
              text: k + ' (' + db[k].length + ')',
            });
          })),
        ]),
      ])));

      host.appendChild(K.note('L’administrateur, les réglages et les référentiels administrés par la clinique '
        + '<strong>ne sont jamais effacés</strong>. La réinitialisation ne retire que les données engendrées '
        + 'pour la démonstration — patients, consultations, factures, mouvements.', { tone: 'info' }));

      if (autorisee()) {
        host.appendChild(U.card('Réinitialisation', el('div.flex.flex-wrap.gap-2', null, [
          K.btn('Vider les jeux de test', {
            variant: 'danger', icon: 'trash-2',
            onclick: function () { vider(activite); },
          }),
          K.btn('Régénérer le jeu de démonstration complet', {
            icon: 'rotate-ccw',
            onclick: function () {
              U.confirm({
                title: 'Régénérer entièrement le jeu de démonstration ?',
                message: 'Toute la base est remplacée par le jeu initial, paramétrage compris. '
                  + 'À n’utiliser que sur un poste de démonstration.',
                confirmLabel: 'Régénérer', danger: true, requireMotif: true,
              }).then(function (ok) {
                if (!ok) return;
                S.reset();
                U.toast('Jeu de démonstration régénéré.', { type: 'success' });
                recharger();
              });
            },
          }),
        ])));
      } else {
        host.appendChild(U.card('Réinitialisation',
          U.empty('Réinitialisation verrouillée — activer l’autorisation ci-dessus pour la rendre possible.',
            { icon: 'lock' })));
      }

      panneau.appendChild(host);
      U.icons(panneau);
    }

    function vider(activite) {
      U.confirm({
        title: 'Vider les jeux de test ?',
        message: 'Les ' + activite.length + ' tables d’activité seront vidées : patients, consultations, '
          + 'factures, mouvements, ordonnances. Les paramètres, les référentiels et le compte administrateur '
          + 'sont conservés. L’opération est journalisée et irréversible — générer une sauvegarde d’abord.',
        confirmLabel: 'Vider les jeux de test', danger: true, requireMotif: true,
      }).then(function (r) {
        if (!r) return;
        /* Le vidage est un geste du SOCLE : la même fabrique sert ici et au
           bouton de maintenance — deux vidages auraient divergé. */
        var bilan = S.viderActivite(r.motif);
        U.toast(bilan.tables + ' table(s) vidée(s) — ' + C.num(bilan.enregistrements) + ' enregistrements retirés.', {
          type: 'success', detail: 'Paramétrage, référentiels, comptes et droits conservés.',
        });
        recharger();
      });
    }
  }

  /* --- Onglet « Corbeille » ------------------------------------------------
   * Le pendant de RG-14 : puisque rien n'est supprimé, il faut un endroit d'où
   * tout se retrouve. La vue balaie les collections du magasin ; l'utilisateur
   * n'a pas à savoir de quel écran venait la fiche pour la remettre en service.
   * --------------------------------------------------------------------- */
  function ongletCorbeille(panel) {
    dessiner();
    return null;

    function dessiner() {
      C.clear(panel);
      var rows = S.corbeille();
      var host = el('div.space-y-4');

      var modules = {};
      rows.forEach(function (r) { modules[r.module] = true; });

      host.appendChild(U.kpiGrid([
        { label: 'Fiches archivées', value: C.num(rows.length), icon: 'trash-2', tone: rows.length ? 'warning' : 'success' },
        { label: 'Modules concernés', value: C.num(Object.keys(modules).length), icon: 'layers', tone: 'info' },
        { label: 'Suppression définitive', value: 'Impossible', icon: 'shield-check', tone: 'success', hint: 'Archivage logique' },
      ]));

      host.appendChild(K.note('<strong>RG-14</strong> — aucune donnée n’est jamais supprimée physiquement. '
        + 'Archiver retire la fiche des listes de travail ; la restaurer la remet exactement où elle était, '
        + 'et l’opération est journalisée dans les deux sens.', { tone: 'info' }));

      if (!rows.length) {
        host.appendChild(U.card('Corbeille', U.empty('La corbeille est vide — aucune fiche archivée.', { icon: 'trash-2' })));
        panel.appendChild(host);
        U.icons(panel);
        return;
      }

      host.appendChild(U.card('Fiches archivées', U.dataTable({
        rows: rows, exportName: 'corbeille', pageSize: 15, searchable: true,
        defaultSort: 'archiveLe', defaultDir: 'desc',
        filters: [{
          name: 'module', label: 'Module',
          options: Object.keys(modules).sort().map(function (m) { return { value: m, label: m }; }),
        }],
        columns: [
          { key: 'module', label: 'Module', nowrap: true, render: function (r) { return U.badge(r.module, 'neutral'); } },
          { key: 'entite', label: 'Type de fiche' },
          {
            key: 'libelle', label: 'Élément',
            render: function (r) {
              return el('div.min-w-0', null, [
                el('p.truncate.text-sm.font-medium.text-slate-800', { text: r.libelle }),
                el('p.font-mono.text-xs.text-slate-400', { text: r.refId }),
              ]);
            },
          },
          {
            key: 'archiveLe', label: 'Archivée le', nowrap: true,
            text: function (r) { return r.archiveLe ? C.dateFR(r.archiveLe) : '—'; },
            render: function (r) { return r.archiveLe ? C.dateFR(r.archiveLe) : '—'; },
            sortValue: function (r) { return String(r.archiveLe || ''); },
          },
          { key: 'archivePar', label: 'Par', nowrap: true },
          {
            key: 'motif', label: 'Motif',
            render: function (r) { return r.motif || el('span.text-slate-300', { text: '—' }); },
          },
        ],
        rowActions: function (r) {
          return [K.iconBtn('undo-2', 'Restaurer', function () { restaurer(r); })];
        },
      })));

      panel.appendChild(host);
      U.icons(panel);
    }

    function restaurer(r) {
      U.confirm({
        title: 'Restaurer « ' + r.libelle + ' » ?',
        message: 'La fiche réapparaîtra dans ' + r.entite + ' (' + r.module + ') et redeviendra modifiable. '
          + 'La restauration est journalisée.',
        confirmLabel: 'Restaurer',
      }).then(function (ok) {
        if (!ok) return;
        S.collection(r.collection).restore(r.refId);
        U.toast('Fiche restaurée dans ' + r.entite + '.', { type: 'success' });
        dessiner();
      });
    }
  }
  /* ==========================================================================
   * CERTIFICATS MÉDICAUX
   * --------------------------------------------------------------------------
   * « Au lieu d'écrire ça à part, à partir du logiciel on peut déjà générer le
   * certificat médical » — la Direction en a énuméré les types en réunion.
   *
   * Un certificat est un acte engageant : il porte l'en-tête officielle, le nom
   * du praticien signataire, un numéro unique et reste archivé au dossier du
   * patient. Le modèle fournit la trame ; le praticien complète et signe.
   * ======================================================================== */
  var TYPES_CERTIFICAT = [
    {
      id: 'repos', libelle: 'Certificat médical de repos',
      champs: ['duree', 'dateDebut'],
      trame: 'Je soussigné(e), {praticien}, certifie avoir examiné ce jour {patient}, '
        + 'et atteste que son état de santé nécessite un repos de {duree} jour(s) '
        + 'à compter du {dateDebut}.',
    },
    {
      id: 'grossesse', libelle: 'Certificat médical de grossesse',
      champs: ['termeSemaines', 'datePresumee'],
      trame: 'Je soussigné(e), {praticien}, certifie avoir examiné ce jour {patient}, '
        + 'et atteste qu’elle présente une grossesse évolutive de {termeSemaines} semaines '
        + 'd’aménorrhée, dont le terme est présumé au {datePresumee}.',
    },
    {
      id: 'accouchement', libelle: 'Attestation d’accouchement',
      champs: ['dateAccouchement', 'sexeEnfant'],
      trame: 'Je soussigné(e), {praticien}, atteste que {patient} a accouché dans notre '
        + 'établissement le {dateAccouchement} d’un enfant de sexe {sexeEnfant}.',
    },
    {
      id: 'coups', libelle: 'Certificat médical de coups et blessures involontaires',
      champs: ['constatations', 'itt'],
      trame: 'Je soussigné(e), {praticien}, certifie avoir examiné ce jour {patient} '
        + 'et avoir constaté : {constatations}. Ces lésions entraînent une incapacité '
        + 'totale de travail de {itt} jour(s), sauf complications.',
    },
    {
      id: 'initial', libelle: 'Certificat médical initial',
      champs: ['constatations', 'itt'],
      trame: 'Je soussigné(e), {praticien}, certifie avoir examiné ce jour {patient} '
        + 'et avoir constaté : {constatations}. Incapacité totale de travail estimée '
        + 'à {itt} jour(s), sous réserve de complications ultérieures.',
    },
    {
      id: 'guerison', libelle: 'Certificat médical de guérison',
      champs: ['affection', 'dateGuerison'],
      trame: 'Je soussigné(e), {praticien}, certifie que {patient}, traité(e) pour '
        + '{affection}, est déclaré(e) guéri(e) depuis le {dateGuerison} et peut '
        + 'reprendre ses activités.',
    },
    {
      id: 'prenuptial', libelle: 'Certificat prénuptial',
      champs: ['examens'],
      trame: 'Je soussigné(e), {praticien}, certifie avoir examiné ce jour {patient} '
        + 'dans le cadre d’un examen prénuptial. Examens pratiqués : {examens}. '
        + 'Aucune contre-indication médicale au mariage n’a été relevée.',
    },
    {
      id: 'aptitude', libelle: 'Certificat d’aptitude physique',
      champs: ['activite'],
      trame: 'Je soussigné(e), {praticien}, certifie avoir examiné ce jour {patient} '
        + 'et n’avoir constaté aucune contre-indication à la pratique de : {activite}.',
    },
  ];

  var CHAMPS_CERTIFICAT = {
    duree: { label: 'Durée du repos (jours)', type: 'number', min: 1 },
    dateDebut: { label: 'À compter du', type: 'date' },
    termeSemaines: { label: 'Terme (semaines d’aménorrhée)', type: 'number', min: 1, max: 45 },
    datePresumee: { label: 'Terme présumé', type: 'date' },
    dateAccouchement: { label: 'Date d’accouchement', type: 'date' },
    sexeEnfant: { label: 'Sexe de l’enfant', type: 'select', options: ['masculin', 'féminin'] },
    constatations: { label: 'Constatations médicales', type: 'textarea', rows: 3, col: 'full' },
    itt: { label: 'Incapacité totale de travail (jours)', type: 'number', min: 0 },
    affection: { label: 'Affection traitée', col: 'full' },
    dateGuerison: { label: 'Date de guérison', type: 'date' },
    examens: { label: 'Examens pratiqués', type: 'textarea', rows: 2, col: 'full' },
    activite: { label: 'Activité concernée', col: 'full' },
  };

  function colCertificats() { return S.collection('certificats', { module: 'CFG', entite: 'certificat', prefix: 'CERT' }); }

  function typeCertificat(id) {
    return TYPES_CERTIFICAT.filter(function (t) { return t.id === id; })[0] || null;
  }

  /** Remplace les {jetons} de la trame par les valeurs saisies. */
  function composer(trame, valeurs) {
    return String(trame).replace(/\{(\w+)\}/g, function (m, cle) {
      var v = valeurs[cle];
      if (v == null || v === '') return '……………';
      if (/^\d{4}-\d{2}-\d{2}$/.test(String(v))) return C.dateFR(v);
      return String(v);
    });
  }

  global.SIGH.screen('cfg-certificats', {
    title: 'Certificats médicaux',
    description: 'Génération, numérotation et archivage des certificats délivrés par la clinique.',
    regle: 'Un certificat est un <strong>acte engageant</strong> : il porte l’en-tête officielle, le nom du '
      + 'praticien signataire, un numéro unique et reste archivé au dossier du patient. '
      + 'Le modèle fournit la trame — le praticien la complète et la signe. '
      + '<strong>RG-14</strong> — un certificat délivré s’annule par archivage motivé, il ne s’efface pas.',
    render: function (root) {
      dessiner();
      return null;

      function dessiner() {
        C.clear(root);
        var rows = colCertificats().active();
        var host = el('div.space-y-4');

        host.appendChild(U.kpiGrid([
          { label: 'Certificats délivrés', value: C.num(rows.length), icon: 'file-badge', tone: 'navy' },
          { label: 'Types au catalogue', value: C.num(TYPES_CERTIFICAT.length), icon: 'list', tone: 'info' },
          {
            label: 'Délivrés ce mois',
            value: C.num(rows.filter(function (r) { return C.toDate(r.date).getMonth() === AUJ.getMonth(); }).length),
            icon: 'calendar-check', tone: 'success',
          },
          { label: 'Praticiens signataires', value: C.num(Object.keys(C.groupBy(rows, 'praticien')).length), icon: 'stethoscope', tone: 'neutral' },
        ]));

        /* Le catalogue : un clic sur un type ouvre sa rédaction. */
        var grille = el('div.grid.gap-3.sm\\:grid-cols-2.lg\\:grid-cols-4');
        TYPES_CERTIFICAT.forEach(function (t) {
          var n = rows.filter(function (r) { return r.type === t.id; }).length;
          var carte = el('button.rounded-xl.border.border-slate-200.bg-white.p-4.text-left.shadow-card.transition-colors.hover\\:border-navy-300.hover\\:bg-navy-50', {
            type: 'button', onclick: function () { rediger(t); },
          });
          carte.appendChild(el('span.mb-2.grid.h-9.w-9.place-items-center.rounded-lg.bg-navy-50.text-navy-700', null, C.icon('file-badge', 'h-4 w-4')));
          carte.appendChild(el('p.text-sm.font-semibold.text-slate-800', { text: t.libelle }));
          carte.appendChild(el('p.mt-1.text-xs.text-slate-400', { text: n ? C.num(n) + ' délivré(s)' : 'Aucun délivré' }));
          grille.appendChild(carte);
        });
        host.appendChild(U.card('Types de certificats — cliquer pour rédiger', grille));

        host.appendChild(U.dataTable({
          title: 'Registre des certificats délivrés',
          rows: rows, exportName: 'certificats', pageSize: 15, searchable: true,
          defaultSort: 'date', defaultDir: 'desc',
          emptyMessage: 'Aucun certificat délivré.',
          filters: [{ name: 'type', label: 'Type', options: TYPES_CERTIFICAT.map(function (t) { return { value: t.id, label: t.libelle }; }) }],
          columns: [
            { key: 'numero', label: 'N°', nowrap: true, render: function (r) { return el('span.font-mono.text-xs', { text: r.numero }); } },
            { key: 'date', label: 'Date', nowrap: true, text: function (r) { return C.dateFR(r.date); }, render: function (r) { return C.dateFR(r.date); } },
            {
              key: 'patient', label: 'Patient',
              render: function (r) {
                return el('div.min-w-0', null, [
                  el('p.truncate.text-sm.text-slate-800', { text: r.patient }),
                  el('p.font-mono.text-xs.text-slate-400', { text: r.patientCode }),
                ]);
              },
            },
            {
              key: 'type', label: 'Type',
              text: function (r) { var t = typeCertificat(r.type); return t ? t.libelle : r.type; },
              render: function (r) { var t = typeCertificat(r.type); return U.badge(t ? t.libelle : r.type, 'navy'); },
            },
            { key: 'praticien', label: 'Praticien signataire' },
          ],
          rowActions: function (r) {
            return [
              K.iconBtn('printer', 'Rééditer', function () { imprimer(r); }),
              K.iconBtn('archive', 'Annuler le certificat', function () { annuler(r); }),
            ];
          },
        }));

        root.appendChild(host);
        U.icons(root);
      }

      function rediger(t) {
        var champs = [
          {
            name: 'patientCode', label: 'Patient', type: 'select', required: true, col: 'full',
            options: C.sortBy(S.collection('patients').active(), 'code').map(function (p) {
              return { value: p.code, label: p.code + ' — ' + p.nom + ' ' + p.prenom };
            }),
          },
          {
            name: 'praticien', label: 'Praticien signataire', type: 'select', required: true,
            options: S.collection('personnel').active()
              .filter(function (e) { return e.fonction === 'medecin' || e.fonction === 'sage_femme'; })
              .map(function (e) { return { value: e.nomComplet, label: e.nomComplet }; }),
          },
          { name: 'date', label: 'Date de délivrance', type: 'date', required: true, value: C.iso(AUJ) },
        ].concat(t.champs.map(function (c) {
          return Object.assign({ name: c, required: true }, CHAMPS_CERTIFICAT[c]);
        }));

        var f = U.form(champs, {});
        var apercu = el('div.rounded-lg.border.border-slate-200.bg-slate-50.p-3.text-sm.leading-relaxed.text-slate-700');

        function majApercu() {
          var v = {};
          Object.keys(f.controls).forEach(function (k) { v[k] = f.controls[k].value; });
          var p = S.collection('patients').active().filter(function (x) { return x.code === v.patientCode; })[0];
          v.patient = p ? p.nom + ' ' + p.prenom : '……………';
          apercu.textContent = composer(t.trame, v);
        }
        f.addEventListener('input', majApercu);
        f.addEventListener('change', majApercu);
        majApercu();

        var m = U.modal({
          title: t.libelle, subtitle: 'Le texte se compose au fil de la saisie', size: 'lg',
          body: el('div.space-y-3', null, [
            f,
            el('div', null, [
              el('p.mb-1.text-xs.font-semibold.uppercase.tracking-wide.text-slate-500', { text: 'Aperçu du texte' }),
              apercu,
            ]),
            K.note('Le certificat sera numéroté, archivé au dossier du patient et journalisé. '
              + 'Il porte l’en-tête officielle et la signature du praticien.', { tone: 'info' }),
          ]),
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Délivrer le certificat', {
              variant: 'primary', icon: 'file-badge',
              onclick: function () {
                var v = f.collect();
                if (!v) return;
                var p = S.collection('patients').active().filter(function (x) { return x.code === v.patientCode; })[0];
                v.type = t.id;
                v.numero = C.referenceAnnuelle('CERT-', C.iso(C.aujourdhui()), 4, colCertificats().all(), 'numero');
                v.patientId = p ? p.id : null;
                v.patient = p ? p.nom + ' ' + p.prenom : '—';
                v.texte = composer(t.trame, Object.assign({}, v, { patient: v.patient }));
                var res = colCertificats().insert(v);
                S.log('Délivrance de certificat', 'CFG', t.libelle, v.numero, null, { patient: v.patient });
                m.close(); dessiner();
                U.toast('Certificat ' + v.numero + ' délivré.', {
                  type: 'success', detail: t.libelle + ' — ' + v.patient,
                  undo: function () { res.undo(); dessiner(); },
                });
                imprimer(res.record);
              },
            }),
          ],
        });
      }

      function annuler(r) {
        U.confirm({
          title: 'Annuler le certificat ' + r.numero + ' ?',
          message: 'Le certificat est archivé, non supprimé : il reste au registre et restaurable. '
            + 'Un certificat déjà remis au patient garde sa valeur — l’annulation doit être motivée.',
          confirmLabel: 'Annuler le certificat', danger: true, requireMotif: true,
        }).then(function (ok) {
          if (!ok) return;
          var res = colCertificats().archive(r.id, ok.motif);
          dessiner();
          U.toast('Certificat annulé.', { type: 'success', undo: function () { res.undo(); dessiner(); } });
        });
      }

      function imprimer(r) {
        var t = typeCertificat(r.type);
        var p = S.collection('patients').get(r.patientId);
        P.etat({
          titre: t ? t.libelle.toUpperCase() : 'CERTIFICAT MÉDICAL',
          sousTitre: r.numero,
          cartouche: [['Patient', r.patient], ['Dossier', r.patientCode],
            ['Âge', C.ageTexte(p)],
            ['Date de délivrance', C.dateFR(r.date)],
            ['Praticien', r.praticien], ['N° du certificat', r.numero]],
          contenu: el('div.space-y-4', null, [
            el('p.mt-4.text-\\[11px\\].leading-loose.text-slate-800', { text: r.texte || composer(t ? t.trame : '', r) }),
            el('p.mt-6.text-\\[10px\\].italic.text-slate-500', {
              text: 'Certificat établi à la demande de l’intéressé(e) et remis en main propre pour servir '
                + 'et valoir ce que de droit.',
            }),
          ]),
          signatures: [{ role: 'Le praticien', nom: r.praticien, mention: 'Signature et cachet' }],
        });
      }
    },
  });

  /* ==========================================================================
   * PARAMÈTRES COMPTABLES & OBLIGATIONS
   * --------------------------------------------------------------------------
   * Documentation de référence des obligations fiscales et sociales de la
   * clinique, telle que le comptable les a précisées en réunion. Cet écran ne
   * calcule rien : il dit ce qui est dû, quand, sur quelle base et après quelle
   * déclaration. Le suivi des paiements se tient à l'écran « Échéances
   * fiscales & paiements » du module M12.
   *
   * L'écrire ici plutôt que dans un document extérieur a une raison : une règle
   * fiscale qui vit dans un fichier séparé cesse d'être lue.
   * ======================================================================== */
  /* --------------------------------------------------------------------------
   * LES OBLIGATIONS SE MODIFIENT ICI, DATÉES (E2273, 06/11/2026). Chaque ligne
   * du calendrier est une fiche de `obligationsFiscales` ; une modification ou
   * un retrait passe par la modale de portée (date d'effet, motif), copie la
   * version sortante dans `historiqueObligations` et RÉGÉNÈRE les échéances non
   * payées de l'exercice à partir de la date d'effet : les payées gardent leur
   * quittance. Les paramètres ORTB (seuil, montants, mois) suivent la même
   * règle (E2274). CNSS, VPS et ITS restent arrêtés par le CDCT : lecture seule.
   * ----------------------------------------------------------------------- */
  var MOIS_OPTIONS = C.MOIS.map(function (m, i) { return { value: String(i), label: m.charAt(0).toUpperCase() + m.slice(1) }; });
  /* Le jour en toutes lettres vient de data.js (D.libelleEcheance) : une seule phrase pour tous les écrans. */
  function libelleEcheanceObligation(o) { return D.libelleEcheance(o); }
  /** « À compter du 01/12/2026 : le 15 du mois suivant » : la version PROGRAMMÉE d'une obligation, ou rien (E-A3-02). */
  function resumeVersion(v) { return D.libelleEcheance(v) + (v.part && v.part < 100 ? ', ' + v.part + ' %' : ''); }
  function mentionAVenir(code) {
    var v = CF().versionAVenirDe(code);
    if (!v) return null;
    return el('span.version-a-venir.block.text-xs.text-info-700', { 'data-code': code, 'data-date-effet': String(v.dateEffet).slice(0, 10),
      text: 'À compter du ' + C.dateFR(v.dateEffet) + ' : ' + resumeVersion(v) });
  }
  function celluleEcheance(o) {
    return el('div', null, [el('span', { text: libelleEcheanceObligation(o) }), mentionAVenir(o.code)]);
  }
  /** Un motif seul : l'annulation d'une version à venir n'a pas de date d'effet, elle demande POURQUOI. */
  function modaleMotifAnnulation(o) {
    var f = U.form([
      { name: 'motif', label: 'Motif (consigné au journal)', type: 'textarea', rows: 2, required: true, col: 'full', placeholder: 'Pourquoi cette version à venir est abandonnée' },
    ], {});
    var m = U.modal({
      title: o.titre, subtitle: o.sousTitre || null, size: 'lg',
      body: el('div.space-y-3', null, [K.note(o.explication, { tone: 'warning', icon: 'undo-2' }), f]),
      footer: [
        K.btn('Garder la version', { onclick: function () { m.close(); } }),
        K.btn('Annuler la version à venir', { variant: 'primary', icon: 'undo-2', onclick: function () {
          var v = f.collect();
          if (!v) { U.toast('Le motif est obligatoire.', { type: 'error' }); return; }
          var r = o.appliquer(String(v.motif).trim());
          if (r && r.ok === false) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
          m.close();
        } }),
      ],
    });
    return m;
  }
  function annulerVersionUI(o, apres) {
    var v = CF().versionAVenirDe(o.code);
    if (!v) return;
    modaleMotifAnnulation({
      titre: 'Annuler la version à venir de ' + o.code, sousTitre: o.libelle,
      explication: 'La version du ' + C.dateFR(v.dateEffet) + ' (' + resumeVersion(v) + ') est archivée avec son motif ; la version précédente est rouverte ; '
        + 'les échéances non payées à partir de cette date reviennent à l’ancienne, les payées ne bougent pas.',
      appliquer: function (motif) {
        var r = CF().annulerVersionAVenir({ code: o.code, motif: motif });
        if (!r.ok) return r;
        annoncerEcheances(r, 'rétablie (version à venir annulée)');
        if (apres) apres();
        return r;
      },
    });
  }
  function champsObligation(o, creation) {
    o = o || {};
    return [
      { name: 'code', label: 'Code', required: creation, readonly: !creation, value: o.code || '',
        help: creation ? 'Majuscules, chiffres et traits d’union (ex. : TPS-1). Il identifie l’obligation au journal et ne change plus.' : 'Le code identifie l’obligation : il ne change pas.' },
      { name: 'libelle', label: 'Intitulé', required: true, col: 'full', value: o.libelle || '' },
      { name: 'periodicite', label: 'Périodicité', type: 'select', required: true, col: 'third', value: o.periodicite || 'annuelle',
        options: [{ value: 'mensuelle', label: 'Mensuelle' }, { value: 'annuelle', label: 'Annuelle' }] },
      { name: 'jour', label: 'Jour de l’échéance', type: 'number', required: true, min: 1, max: 31, col: 'third', value: o.jour != null ? o.jour : 10 },
      { name: 'mois', label: 'Mois (annuelle)', type: 'select', col: 'third', value: o.mois != null ? String(o.mois) : '', options: MOIS_OPTIONS,
        condition: { controle: 'periodicite', quand: ['annuelle'] } },
      { name: 'part', label: 'Part réglée à cette échéance (%)', type: 'number', min: 1, max: 100, col: 'third', value: o.part != null ? o.part : '', help: 'Vide si l’échéance règle l’obligation entière.' },
      { name: 'declaration', label: 'Déclaration préalable', value: o.declaration || '' },
      { name: 'note', label: 'Règle appliquée', type: 'textarea', rows: 2, col: 'full', value: o.note || '' },
    ];
  }
  function noteImpactEcheances(code) {
    return function (dateIso) {
      var i = CF().echeancesImpactees(code, dateIso);
      return 'Sur l’exercice ' + i.exercice + ' : <strong>' + C.num(i.payees) + ' échéance(s) payée(s) CONSERVÉE(S)</strong> (leur quittance ne bouge pas), '
        + '<strong>' + C.num(i.nonPayees) + ' échéance(s) non payée(s) RÉGÉNÉRÉE(S)</strong> à partir du ' + C.dateFR(dateIso) + '. Le comptable en est informé.';
    };
  }
  function annoncerEcheances(r, verbe) {
    var e = r.echeances || {};
    U.toast('Obligation ' + verbe + '.', { type: 'success',
      detail: C.num(e.conservees || 0) + ' échéance(s) payée(s) conservée(s), ' + C.num(e.archivees || 0) + ' non payée(s) régénérée(s), '
        + C.num(e.creees || 0) + ' recréée(s) depuis la version en vigueur au ' + C.dateFR(e.dateEffet) + '.' });
  }
  function modifierObligationUI(o, apres) {
    var f = U.form(champsObligation(o, false), {});
    var m = U.modal({
      title: 'Modifier l’obligation ' + o.code, subtitle: o.libelle, size: 'lg',
      body: el('div.space-y-3', null, [
        K.note('La modification est <strong>datée</strong> : la version actuelle reste en vigueur jusqu’à la veille de la date d’effet, '
          + 'et les échéances déjà payées ne bougent pas.', { tone: 'info', icon: 'calendar-clock' }),
        f,
      ]),
      footer: [
        K.btn('Annuler', { onclick: function () { m.close(); } }),
        K.btn('Continuer', {
          variant: 'primary', icon: 'arrow-right',
          onclick: function () {
            var v = f.collect();
            if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
            m.close();
            modalePortee({
              sousTitre: o.code + ' : ' + o.libelle,
              explication: 'L’échéance change pour l’avenir : à partir de la date d’effet, les échéances non payées sont régénérées ; avant, rien ne bouge.',
              minimum: o.dateEffet || null,
              impact: noteImpactEcheances(o.code),
              appliquer: function (dateEffet, motif) {
                var r = CF().modifierObligation({ id: o.id, valeurs: v, dateEffet: dateEffet, motif: motif });
                if (!r.ok) return r;
                annoncerEcheances(r, 'modifiée');
                if (apres) apres();
                return r;
              },
            });
          },
        }),
      ],
    });
  }
  function creerObligationUI(apres) {
    var f = U.form(champsObligation(null, true), {});
    var m = U.modal({
      title: 'Nouvelle obligation fiscale ou sociale', size: 'lg',
      body: el('div.space-y-3', null, [
        K.note('Une obligation nouvelle prend effet à une <strong>date</strong> et cite le texte qui l’institue (motif). Ses échéances de l’exercice '
          + 'sont engendrées à partir de la date d’effet, et elle devra être <strong>validée</strong>.', { tone: 'info', icon: 'calendar-plus' }),
        f,
      ]),
      footer: [
        K.btn('Annuler', { onclick: function () { m.close(); } }),
        K.btn('Continuer', {
          variant: 'primary', icon: 'arrow-right',
          onclick: function () {
            var v = f.collect();
            if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
            m.close();
            modalePortee({
              sousTitre: String(v.code || '').toUpperCase() + ' : ' + v.libelle,
              explication: 'L’obligation existe à partir de la date d’effet ; ses échéances antérieures ne sont pas créées.',
              placeholderMotif: 'Texte de loi, note de la DGI, décision de la Direction…',
              libelleAppliquer: 'Créer l’obligation',
              appliquer: function (dateEffet, motif) {
                var r = CF().creerObligation({ valeurs: v, dateEffet: dateEffet, motif: motif });
                if (!r.ok) return r;
                annoncerEcheances(r, String(v.code).toUpperCase() + ' créée');
                if (apres) apres();
                return r;
              },
            });
          },
        }),
      ],
    });
  }
  function retirerObligationUI(o, apres) {
    modalePortee({
      sousTitre: 'Retrait de ' + o.code + ' : ' + o.libelle,
      explication: 'L’obligation cesse à la veille de la date d’effet : ses échéances non payées à partir de cette date sont archivées, '
        + 'les payées restent. La dernière version va à l’historique, marquée retirée.',
      minimum: o.dateEffet || null,
      impact: noteImpactEcheances(o.code),
      placeholderMotif: 'Texte qui supprime l’obligation, ou décision de la Direction',
      libelleAppliquer: 'Retirer l’obligation',
      appliquer: function (dateEffet, motif) {
        var r = CF().retirerObligation({ id: o.id, dateEffet: dateEffet, motif: motif });
        if (!r.ok) return r;
        annoncerEcheances(r, o.code + ' retirée');
        if (apres) apres();
        return r;
      },
    });
  }
  function modifierOrtbUI(ortb, apres) {
    var radio = (ortb.redevances || []).filter(function (x) { return x.id === 'radio'; })[0] || {};
    var tele = (ortb.redevances || []).filter(function (x) { return x.id === 'tele'; })[0] || {};
    var f = U.form([
      { type: 'section', label: 'Redevance Radio (tous les salariés)' },
      { name: 'radioMontant', label: 'Montant annuel (FCFA)', type: 'money', required: true, min: 0, value: radio.montant },
      { name: 'radioMois', label: 'Mois de prélèvement', type: 'select', required: true, options: MOIS_OPTIONS, value: String(radio.mois) },
      { type: 'section', label: 'Redevance Télé (au-delà du seuil de salaire brut)' },
      { name: 'seuilTele', label: 'Seuil de salaire brut (FCFA)', type: 'money', required: true, min: 0, value: ortb.seuilTele,
        help: 'La télé est due STRICTEMENT au-dessus de ce seuil, en sus de la radio.' },
      { name: 'teleMontant', label: 'Montant annuel (FCFA)', type: 'money', required: true, min: 0, value: tele.montant },
      { name: 'teleMois', label: 'Mois de prélèvement', type: 'select', required: true, options: MOIS_OPTIONS, value: String(tele.mois) },
    ], {});
    var m = U.modal({
      title: 'Modifier les paramètres ORTB', subtitle: 'Deux redevances qui se cumulent', size: 'lg',
      body: el('div.space-y-3', null, [
        K.note('Les paramètres sont lus <strong>à la date du bulletin</strong> : un bulletin déjà émis garde ses lignes ORTB, '
          + 'un seuil relevé en septembre ne touche pas le bulletin de juin.', { tone: 'info', icon: 'radio' }),
        f,
      ]),
      footer: [
        K.btn('Annuler', { onclick: function () { m.close(); } }),
        K.btn('Continuer', {
          variant: 'primary', icon: 'arrow-right',
          onclick: function () {
            var v = f.collect();
            if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
            m.close();
            modalePortee({
              sousTitre: 'Paramètres ORTB',
              explication: 'Les bulletins dont la période de paie commence à la date d’effet ou après lisent les nouveaux paramètres ; les bulletins antérieurs ne sont jamais recalculés.',
              minimum: ortb.dateEffet || null,
              placeholderMotif: 'Décision de la Direction, texte de l’ORTB…',
              appliquer: function (dateEffet, motif) {
                var r = CF().modifierOrtb({ valeurs: { seuilTele: v.seuilTele, radio: { montant: v.radioMontant, mois: v.radioMois }, tele: { montant: v.teleMontant, mois: v.teleMois } }, dateEffet: dateEffet, motif: motif });
                if (!r.ok) return r;
                U.toast('Paramètres ORTB modifiés.', { type: 'success', detail: 'En vigueur à partir du ' + C.dateFR(dateEffet) + ' ; à revalider.' });
                if (apres) apres();
                return r;
              },
            });
          },
        }),
      ],
    });
  }
  /** Les commandes d'une ligne d'obligation : Modifier (éditer), Retirer (annuler). Absentes sans droit. */
  /* Lot FISC-2 (Direction, 16/11/2026) : « Confirmer » une obligation « à confirmer par la CNSS ». La commande est ABSENTE sans le geste réservé `confirmer_obligation_fiscale` ; le moteur refuse aussi.
     La référence est obligatoire (la pièce de la CNSS qui confirme) ; la confirmation est signée, journalisée et versionnée par date (la version « à confirmer » reste à l'historique). */
  function confirmerObligationUI(o, apres) {
    var f = U.form([
      { name: 'reference', label: 'Référence de la confirmation', required: true, col: 'full', help: 'Courrier, e-mail ou page de la CNSS qui confirme, avec sa date. Sans référence, l’obligation ne passe pas à « confirmée ».' },
      { name: 'dateEffet', label: 'Confirmée à compter du', type: 'date', required: true, col: 'full', help: 'La version « à confirmer » reste lue pour les dates antérieures.' },
    ], { dateEffet: C.iso(C.aujourdhui()) });
    var m = U.modal({
      title: 'Confirmer : ' + o.libelle, size: 'md',
      body: el('div.space-y-3', null, [
        K.note('La confirmation est <strong>signée</strong> (votre compte, la date et l’heure), <strong>journalisée</strong> et <strong>versionnée par date</strong> : la version « à confirmer » part à l’historique, elle n’est pas réécrite.', { tone: 'info', icon: 'shield-check' }),
        f,
      ]),
      footer: [
        K.btn('Annuler', { onclick: function () { m.close(); } }),
        K.commande('Confirmer', { variant: 'primary', icon: 'check', moduleCode: 'CFG', onclick: function () {
          var v = f.collect();
          if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
          var r = CF().confirmerObligation({ code: o.code, reference: v.reference, dateEffet: v.dateEffet });
          if (!r.ok) { U.toast(r.code + ' : ' + r.motif, { type: 'error', detail: r.geste, duration: 12000 }); return; }
          m.close();
          U.toast(o.code + ' confirmée.', { type: 'success', detail: 'Référence ' + r.reference + ', signée par ' + r.confirmeePar + ', à compter du ' + C.dateFR(r.dateEffet) + '.' });
          if (apres) apres();
        } }),
      ],
    });
  }
  function commandesObligation(o, apres) {
    if (CF().posteFileul()) return el('span.text-xs.text-slate-400', { text: 'tenue par la mère' });
    return el('div.flex.items-center.justify-end.gap-1', null, [
      o.aConfirmer && CF().peutConfirmerObligation() ? K.commande('Confirmer', { size: 'sm', icon: 'check', moduleCode: 'CFG', onclick: function () { confirmerObligationUI(o, apres); } }) : null,
      K.commandeIcone('pencil', 'Modifier (version datée)', function () { modifierObligationUI(o, apres); }, { moduleCode: 'CFG' }),
      CF().versionAVenirDe(o.code) ? K.commandeIcone('undo-2', 'Annuler la version à venir', function () { annulerVersionUI(o, apres); }, { moduleCode: 'CFG' }) : null,
      K.commandeIcone('archive', 'Retirer (version datée)', function () { retirerObligationUI(o, apres); }, { moduleCode: 'CFG', droit: 'annuler' }),
    ]);
  }
  /* --- Paramètres du calendrier fiscal (délais d'alerte, montant de la CCIB), versionnés par date (lot A3b) --- */
  function champsParametre(code, base) {
    base = base || {};
    if (code === 'DELAIS-ALERTE') {
      return [
        { name: 'delaiAPayer', label: 'Délai « à payer » (jours avant l’échéance)', type: 'number', required: true, min: 1, max: 365, col: 'third', value: base.delaiAPayer,
          help: 'À partir de ce délai, une échéance non réglée est « à payer » ; la cloche et le planificateur du serveur l’annoncent aussi.' },
        { name: 'delaiDeclaration', label: 'Délai de déclaration (jours avant l’échéance)', type: 'number', required: true, min: 1, max: 365, col: 'third', value: base.delaiDeclaration,
          help: 'À partir de ce délai, la déclaration préalable est « attendue ». Jamais plus court que le délai « à payer ».' },
      ];
    }
    return [{ name: 'montantTotal', label: 'Montant annuel de la CCIB (FCFA)', type: 'money', required: true, min: 1, value: base.montantTotal,
      help: 'Réparti en tranches égales selon les obligations CCIB en vigueur.' }];
  }
  function modifierParametreUI(code, libelle, apres) {
    var versions = CF().versionsParametresFiscaux(code);
    var derniere = versions[versions.length - 1] || D.versionsParametreFiscal(code)[0];
    var f = U.form(champsParametre(code, derniere), {});
    var m = U.modal({
      title: 'Modifier : ' + libelle, size: 'lg',
      body: el('div.space-y-3', null, [
        K.note('La modification est <strong>datée</strong> : la version actuelle reste en vigueur jusqu’à la veille de la date d’effet. Une version à venir s’annule tant que sa date n’est pas atteinte.', { tone: 'info', icon: 'calendar-clock' }),
        f,
      ]),
      footer: [
        K.btn('Annuler', { onclick: function () { m.close(); } }),
        K.btn('Continuer', { variant: 'primary', icon: 'arrow-right', onclick: function () {
          var v = f.collect();
          if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
          m.close();
          modalePortee({
            sousTitre: libelle,
            explication: 'Le suivi des échéances, la vue mensuelle, la cloche et le planificateur du serveur lisent la nouvelle valeur à partir de la date d’effet ; avant, rien ne bouge.',
            minimum: derniere && derniere.dateEffet || null,
            placeholderMotif: 'Décision de la Direction, avis du cabinet comptable…',
            appliquer: function (dateEffet, motif) {
              var r = CF().modifierParametreFiscal({ code: code, valeurs: v, dateEffet: dateEffet, motif: motif });
              if (!r.ok) return r;
              U.toast('Paramètre modifié.', { type: 'success', detail: libelle + ' : ' + CF().resumeParametre(r.fiche) + ', à compter du ' + C.dateFR(dateEffet) + '.' });
              if (apres) apres();
              return r;
            },
          });
        } }),
      ],
    });
  }
  function annulerParametreUI(fiche, apres) {
    modaleMotifAnnulation({
      titre: 'Annuler la version à venir', sousTitre: fiche.libelle,
      explication: 'La version du ' + C.dateFR(fiche.dateEffet) + ' (' + CF().resumeParametre(fiche) + ') est archivée avec son motif ; la version précédente reste en vigueur.',
      appliquer: function (motif) {
        var r = CF().annulerParametreFiscal({ id: fiche.id, motif: motif });
        if (!r.ok) return r;
        U.toast('Version à venir annulée.', { type: 'success', detail: fiche.libelle + ' reste à sa valeur en vigueur.' });
        if (apres) apres();
        return r;
      },
    });
  }
  function cartesParametres(apres) {
    var fileul = CF().posteFileul();
    var lignes = D.semenceParametresFiscaux().map(function (s) {
      var enVigueur = D.parametreFiscalALaDate(s.code, AUJ) || s;
      var avenir = CF().versionsParametresFiscaux(s.code).filter(function (p) { return p.dateEffet && String(p.dateEffet).slice(0, 10) > C.iso(AUJ); });
      return { code: s.code, libelle: s.libelle, v: enVigueur, avenir: avenir };
    });
    return U.card('Paramètres du calendrier : délais d’alerte et montant de la CCIB', el('div.space-y-3', null, [
      K.note('Ces valeurs <strong>vivaient dans le code</strong>. Elles sont des paramètres datés, lus par le suivi des échéances, la vue mensuelle, '
        + 'l’écran des paramètres fiscaux, la cloche et le planificateur du serveur : <strong>une seule définition de « proche »</strong> pour les cinq.', { tone: 'info', icon: 'sliders-horizontal' }),
      K.miniTable([
        { label: 'Paramètre', render: function (p) { return el('div', null, [el('p.text-sm.font-medium.text-slate-800', { text: p.libelle }), el('p.font-mono.text-xs.text-slate-500', { text: p.code })]); } },
        { label: 'Valeur en vigueur', render: function (p) { return el('span.valeur-parametre', { 'data-code': p.code, text: CF().resumeParametre(p.v) }); } },
        { label: 'Version', render: function (p) { return (p.v.dateEffet ? 'depuis le ' + C.dateFR(p.v.dateEffet) : 'd’origine') + (p.v.aValider ? ', à confirmer' : ''); } },
        { label: 'À venir', render: function (p) {
          if (!p.avenir.length) return el('span.text-xs.text-slate-400', { text: 'aucune' });
          return el('div.space-y-1', null, p.avenir.map(function (f) {
            return el('div.version-a-venir.flex.items-center.gap-2.text-xs.text-info-700', { 'data-code': p.code, 'data-date-effet': String(f.dateEffet).slice(0, 10) }, [
              el('span', { text: 'À compter du ' + C.dateFR(f.dateEffet) + ' : ' + CF().resumeParametre(f) }),
              fileul ? null : K.commandeIcone('undo-2', 'Annuler la version à venir', function () { annulerParametreUI(f, apres); }, { moduleCode: 'CFG' }),
            ]);
          }));
        } },
        { label: '', align: 'right', render: function (p) {
          if (fileul) return el('span.text-xs.text-slate-400', { text: 'tenue par la mère' });
          return K.commandeIcone('pencil', 'Modifier (version datée)', function () { modifierParametreUI(p.code, p.libelle, apres); }, { moduleCode: 'CFG' });
        } },
      ], lignes),
    ]));
  }
  /** Les versions d'obligation PROGRAMMÉES (date d'effet non atteinte) : visibles et annulables, jamais cachées derrière l'ancienne (E-A3-02). */
  function carteVersionsAVenir(apres) {
    var venir = CF().versionsAVenir();
    if (!venir.length) return null;
    var enVigueur = {};
    D.obligationsALaDate(AUJ).forEach(function (o) { enVigueur[o.code] = o; });
    return U.card('Versions programmées à venir', el('div#versions-a-venir.space-y-3', null, [
      K.note('Ces versions <strong>ne sont pas encore en vigueur</strong> : la version actuelle reste celle des tableaux ci-dessous jusqu’à la date d’effet. '
        + 'Une version à venir peut être annulée tant que sa date n’est pas atteinte.', { tone: 'warning', icon: 'calendar-clock' }),
      K.miniTable([
        { label: 'Code', render: function (f) { return el('span.font-mono.text-xs.font-semibold', { text: f.code }); } },
        { label: 'En vigueur aujourd’hui', render: function (f) { return enVigueur[f.code] ? resumeVersion(enVigueur[f.code]) : '—'; } },
        { label: 'À compter du', render: function (f) { return C.dateFR(f.dateEffet); } },
        { label: 'Version programmée', render: function (f) { return resumeVersion(f); } },
        { label: 'Motif', render: function (f) { return el('span.text-xs', { text: f.motif || '—' }); } },
        { label: '', align: 'right', render: function (f) {
          if (CF().posteFileul()) return el('span.text-xs.text-slate-400', { text: 'tenue par la mère' });
          return K.commandeIcone('undo-2', 'Annuler la version à venir', function () { annulerVersionUI(f, apres); }, { moduleCode: 'CFG' });
        } },
      ], venir),
    ]));
  }
  function tableHistoriqueObligations() {
    var rows = S.collection('historiqueObligations').active().slice()
      .sort(function (a, b) { return String(b.remplaceeLe || '').localeCompare(String(a.remplaceeLe || '')); });
    return K.miniTable([
      { label: 'Code', render: function (h) { return el('span.font-mono.text-xs.font-semibold', { text: h.code }); } },
      { label: 'Version', render: function (h) {
        if (h.type === 'parametres') return 'Seuil télé ' + C.money(h.seuilTele, false) + ', cumul ' + C.money(h.cumulMaximum, false);
        return libelleEcheanceObligation(h) + (h.part && h.part < 100 ? ', ' + h.part + ' %' : '');
      } },
      { label: 'En vigueur du', render: function (h) { return h.dateEffet ? C.dateFR(h.dateEffet) : 'ouverture'; } },
      { label: 'Au', render: function (h) { return h.dateFin ? C.dateFR(h.dateFin) : (h.memeDate ? 'remplacée le même jour' : '—'); } },
      { label: 'Remplacée le', render: function (h) { return (h.remplaceeLe ? C.dateHeure(h.remplaceeLe) : '—') + ' par ' + (h.remplaceePar || '—'); } },
      { label: 'Motif', render: function (h) { return [h.retiree ? U.badge('Retirée', 'danger') : null, el('span.text-xs', { text: ' ' + (h.motifRemplacement || '—') })]; } },
    ], rows, { empty: 'Aucune version antérieure : les obligations sont celles du calendrier confirmé le 25/08/2026.' });
  }

  global.SIGH.screen('cfg-comptabilite', {
    title: 'Paramètres comptables & obligations',
    description: 'Obligations fiscales et sociales de la clinique : périodicités, tranches, déclarations préalables et redevances, vérifiées et validées, modifiables par versions datées.',
    regle: 'Cet écran est la <strong>référence documentaire</strong> des obligations, <strong>validée</strong> par la Direction. Il ne calcule ni ne paie : '
      + 'le suivi des paiements et leur validation se tiennent à l’écran <strong>Échéances fiscales & paiements</strong>. '
      + 'Une obligation se modifie à une <strong>date d’effet</strong> : les échéances payées sont conservées, les non payées régénérées. '
      + 'Toute échéance tombant un week-end est reportée au <strong>jour ouvrable suivant</strong>.',
    render: function (root) {
      peindre();
      return null;

      function peindre() {
      C.clear(root);
      var host = el('div.space-y-4');
      var cal = D.obligationsALaDate(AUJ);
      var CCIB = D.montantCcibALaDate(AUJ);
      var mensuelles = cal.filter(function (e) { return e.periodicite === 'mensuelle'; });
      var annuelles = cal.filter(function (e) { return e.periodicite === 'annuelle'; });
      var fileul = CF().posteFileul();

      host.appendChild(bandeauEtatConfiguration('obligations', 'liste des obligations'));
      var barre = el('div.flex.flex-wrap.gap-2', null, [
        fileul ? null : K.commande('Nouvelle obligation', { icon: 'plus', moduleCode: 'CFG', onclick: function () { creerObligationUI(peindre); } }),
        boutonValiderConfiguration('obligations', 'les obligations', peindre),
        K.btn('Suivi des échéances', { icon: 'calendar-clock', onclick: function () { global.SIGH.app.go('m12-echeances'); } }),
      ]);
      host.appendChild(barre);

      host.appendChild(U.kpiGrid([
        { label: 'Obligations en vigueur', value: C.num(cal.length), icon: 'book-open-check', tone: 'navy' },
        { label: 'Mensuelles', value: C.num(mensuelles.length), icon: 'calendar-days', tone: 'info', hint: mensuelles.map(function (e) { return e.code; }).join(', ') },
        { label: 'Annuelles', value: C.num(annuelles.length), icon: 'calendar-range', tone: 'neutral',
          hint: annuelles.map(function (e) { return e.famille; }).filter(function (f, i, t) { return t.indexOf(f) === i; }).join(', ') },
        { label: 'Réglées en tranches', value: C.num(cal.filter(function (e) { return e.part && e.part < 100; }).length), icon: 'divide', tone: 'warning' },
      ]));

      var carteAVenir = carteVersionsAVenir(peindre);
      if (carteAVenir) host.appendChild(carteAVenir);
      host.appendChild(cartesParametres(peindre));

      /* --- Obligations mensuelles --------------------------------------- */
      var joursMensuels = [];
      mensuelles.forEach(function (e) { if (joursMensuels.indexOf(e.jour) < 0) joursMensuels.push(e.jour); });
      var titreMensuelles = 'Obligations mensuelles' + (joursMensuels.length === 1 ? ' : le ' + joursMensuels[0] + ' du mois suivant' : '');
      host.appendChild(U.card(titreMensuelles, el('div.space-y-3', null, [
        K.note('<strong>' + mensuelles.map(function (e) { return e.code; }).join(', ') + ' se paient chaque mois</strong>, pour le mois d’exercice '
          + 'précédent, au jour porté par chaque obligation. Une <strong>déclaration précède le paiement</strong>. Si le jour tombe un samedi ou un '
          + 'dimanche, le jour ouvrable qui suit immédiatement fait foi.', { tone: 'info' }),
        K.miniTable([
          { label: 'Code', render: function (e) { return el('span.font-mono.text-xs.font-semibold', { text: e.code }); } },
          { label: 'Obligation', render: function (e) {
            return el('div', null, [el('span', { text: e.libelle }),
              e.aConfirmer ? el('span.a-confirmer.block.text-xs.text-warning-700', { 'data-code': e.code, text: 'À confirmer, non arrêtée. Source : ' + (e.source || 'non citée') }) : null,
              e.confirmationReference ? el('span.confirmee.block.text-xs.text-success-700', { 'data-code': e.code, text: 'Confirmée (référence ' + e.confirmationReference + ')' + (e.confirmeePar ? ', signée par ' + e.confirmeePar : '') }) : null]);
          } },
          { label: 'Échéance', render: celluleEcheance },
          { label: 'Déclaration préalable', render: function (e) { return e.declaration || '—'; } },
          { label: 'Version', render: function (e) { return e.dateEffet ? 'depuis le ' + C.dateFR(e.dateEffet) : 'd’origine'; } },
          { label: '', align: 'right', render: function (e) { return commandesObligation(e, peindre); } },
        ], mensuelles),
        el('div.rounded-lg.border.border-slate-200.bg-slate-50.p-3', null, [
          el('p.text-xs.font-semibold.uppercase.tracking-wide.text-slate-500', { text: 'Assiettes arrêtées par le CDCT §10.10 (lecture seule)' }),
          el('p.mt-1.text-sm.text-slate-700', {
            text: 'CNSS : part patronale ' + D.PARAM_PAIE.cnss.patronale + ' %, part ouvrière '
              + D.PARAM_PAIE.cnss.ouvriere + ' %. VPS : ' + D.PARAM_PAIE.vps.taux + ' % du salaire brut. '
              + 'ITS : barème progressif par tranches. AIB : acompte assis sur les bénéfices. '
              + 'Ces taux ne se modifient pas ici : ils sont arrêtés par le cahier des charges ; les rendre datés est un chantier nommé.',
          }),
        ]),
      ])));

      /* --- Barème de l'ITS : une pièce à valider (constante du code, validation au moteur commun) --- */
      var tranchesIts = (D.PARAM_PAIE.its && D.PARAM_PAIE.its.bareme) || [];
      host.appendChild(U.card('Barème de l’ITS', el('div.space-y-3', null, [
        el('div.flex.flex-wrap.items-center.justify-between.gap-2', null, [
          el('div.flex.items-center.gap-2', null, [
            el('span.text-sm.text-slate-600', { text: (D.PARAM_PAIE.its && D.PARAM_PAIE.its.source) || '' }),
            K.badgeValidation('bareme_its', 'bareme-its'),
          ]),
          K.boutonValider('bareme_its', 'bareme-its', { apres: peindre }),
        ].filter(Boolean)),
        K.miniTable([
          { label: 'Tranche de salaire', render: function (t) { return C.money(t.de, false) + (t.a == null ? ' et plus' : ' à ' + C.money(t.a, false)); } },
          { label: 'Taux', align: 'right', render: function (t) { return t.taux + ' %'; } },
        ], tranchesIts),
      ])));

      /* --- Impôt sur les sociétés --------------------------------------- */
      var acomptes = cal.filter(function (e) { return /^IS-\d$/.test(e.code); });
      host.appendChild(U.card('Impôt sur les sociétés : quatre acomptes et une liquidation', el('div.space-y-3', null, [
        K.note('L’impôt se paie <strong>par anticipation</strong> : l’impôt de l’exercice précédent est divisé '
          + 'en quatre acomptes égaux, versés au cours de l’exercice courant. Exemple donné par le comptable : '
          + 'un impôt de 2 000 000 FCFA en 2025 donne quatre acomptes de 500 000 FCFA en 2026.',
        { tone: 'info', icon: 'landmark' }),
        K.miniTable([
          { label: 'Acompte', key: 'libelle' },
          { label: 'Échéance', render: celluleEcheance },
          { label: 'Part', render: function (e) { return e.part + ' % de l’impôt de l’exercice précédent'; } },
          { label: '', align: 'right', render: function (e) { return commandesObligation(e, peindre); } },
        ], acomptes),
        el('div.rounded-lg.border.border-navy-200.bg-navy-50.p-3', null, [
          el('p.text-xs.font-semibold.uppercase.tracking-wide.text-navy-700', { text: (function () {
            var s = cal.filter(function (e) { return e.code === 'IS-SOLDE'; })[0];
            return s ? libelleEcheanceObligation(s).replace(/^le /, 'Le ') + ' de l’année suivante' : 'À l’échéance de la liquidation du solde';
          })() }),
          el('p.mt-1.text-sm.text-slate-700', {
            text: 'Deux opérations, dans cet ordre : la liquidation du solde ajuste ce qui a été versé en acomptes '
              + '(la clinique complète si l’impôt réel dépasse les acomptes, l’État rembourse dans le cas inverse), '
              + 'puis intervient le dépôt des états financiers de l’exercice clos.',
          }),
        ]),
        K.miniTable([
          { label: 'Code', render: function (e) { return el('span.font-mono.text-xs.font-semibold', { text: e.code }); } },
          { label: 'Obligation', key: 'libelle' },
          { label: 'Échéance', render: celluleEcheance },
          { label: '', align: 'right', render: function (e) { return commandesObligation(e, peindre); } },
        ], cal.filter(function (e) { return e.code === 'IS-SOLDE' || e.code === 'ETATS-FIN'; })),
      ])));

      /* --- Obligations annuelles en tranches (dérivées des obligations en vigueur) --- */
      function lignesFamille(famille) {
        return cal.filter(function (e) { return e.famille === famille; }).map(function (e) {
          var venir = CF().versionAVenirDe(e.code);
          return [libelleEcheanceObligation(e).replace(/^le /, ''), e.libelle + (e.part ? ' (' + e.part + ' %)' : '')
            + (venir ? ' (à compter du ' + C.dateFR(venir.dateEffet) + ' : ' + resumeVersion(venir) + ')' : ''), e];
        });
      }
      host.appendChild(U.card('Patente, CCIB et TVM : une fois par an', el('div.space-y-3', null, [
        el('div.grid.gap-3.md\\:grid-cols-3', null, [
          bloc('Patente', 'Une fois par an, avec possibilité de régler en deux tranches.', lignesFamille('PATENTE')),
          bloc('CCIB', C.money(CCIB.total) + ' par an, en ' + CCIB.tranches + ' tranches égales de '
            + C.money(CCIB.tranche) + (CCIB.version.aValider ? ' (montant à confirmer par le cabinet comptable).' : ' (paramètre du calendrier).'), lignesFamille('CCIB')),
          bloc('TVM', 'Taxe sur véhicules à moteur. Une fois par an, en une seule fois.', lignesFamille('TVM')),
        ]),
      ])));

      /* --- Redevances ORTB (paramètres en vigueur à la date du jour) ---- */
      var ortb = D.ortbALaDate(AUJ);
      var radio = (ortb.redevances || []).filter(function (x) { return x.id === 'radio'; })[0] || { montant: 0, moisLabel: '—' };
      var tele = (ortb.redevances || []).filter(function (x) { return x.id === 'tele'; })[0] || { montant: 0, moisLabel: '—' };
      host.appendChild(U.card('Redevances ORTB : prélevées sur les salaires', el('div.space-y-3', null, [
        K.note('<strong>Deux redevances distinctes, qui se cumulent</strong>, et non deux tranches '
          + 'exclusives d’un même barème. La <strong>radio est due par tous les salariés sans exception</strong> ; '
          + 'la <strong>télé s’y ajoute</strong> au-delà de ' + C.money(ortb.seuilTele, false) + ' de salaire brut. '
          + 'Un agent au-dessus du seuil acquitte donc ' + C.money(ortb.cumulMaximum, false) + ' sur l’exercice, '
          + 'et non ' + C.money(tele.montant, false) + ' seulement.', { tone: 'warning', icon: 'radio' }),
        K.miniTable([
          { label: 'Redevance', key: 'libelle' },
          { label: 'Catégorie', render: function (t) { return U.badge(t.categorie, t.id === 'radio' ? 'info' : 'navy'); } },
          { label: 'Assiette', key: 'assiette' },
          { label: 'Montant', align: 'right', render: function (t) { return C.money(t.montant, false); } },
          { label: 'Mois de prélèvement', render: function (t) { return t.moisLabel; } },
        ], ortb.redevances || []),
        el('div.rounded-lg.border.border-slate-200.bg-slate-50.p-3', null, [
          el('p.text-xs.font-semibold.uppercase.tracking-wide.text-slate-500', { text: 'Ce que supporte un agent' }),
          el('p.mt-1.text-sm.text-slate-700', {
            text: 'Salaire brut jusqu’à ' + C.money(ortb.seuilTele, false) + ' : '
              + C.money(radio.montant, false) + ' au titre de la radio, en ' + radio.moisLabel + '. '
              + 'Salaire brut supérieur à ' + C.money(ortb.seuilTele, false) + ' : '
              + C.money(radio.montant, false) + ' en ' + radio.moisLabel + ' pour la radio, puis ' + C.money(tele.montant, false)
              + ' en ' + tele.moisLabel + ' pour la télé, soit ' + C.money(ortb.cumulMaximum, false) + ' sur l’année.',
          }),
        ]),
        K.note('Le prélèvement est <strong>annuel</strong>, non mensuel : chaque redevance n’apparaît que '
          + 'sur le bulletin de son mois. Les porter chaque mois majorerait les retenues de onze douzièmes. '
          + 'Les deux parts restent distinguées jusqu’au bulletin et à l’état des cotisations. Paramètres '
          + (ortb.dateEffet ? 'en vigueur depuis le ' + C.dateFR(ortb.dateEffet) : 'd’origine') + '.',
        { tone: 'info' }),
      ]), [
        fileul ? null : K.commande('Modifier les paramètres ORTB', { size: 'sm', icon: 'pencil', moduleCode: 'CFG', onclick: function () { modifierOrtbUI(ortb, peindre); } }),
        K.btn('Suivi nominatif', { size: 'sm', icon: 'radio', onclick: function () { global.SIGH.app.go('m11-ortb'); } }),
      ]));

      /* --- Versions antérieures ----------------------------------------- */
      host.appendChild(U.card('Versions antérieures des obligations et des paramètres ORTB', tableHistoriqueObligations()));

      /* --- Principes de tenue ------------------------------------------- */
      host.appendChild(U.card('Principes de tenue', U.descList([
        ['Report d’échéance', 'Une échéance tombant un samedi ou un dimanche est reportée au jour ouvrable suivant.'],
        ['Déclaration préalable', C.num(cal.filter(function (e) { return e.declaration; }).length) + ' obligations exigent une déclaration avant paiement : elle est signalée à l’échéance.'],
        ['Versions datées', 'Une obligation modifiée ou retirée garde sa version antérieure à l’historique ; les échéances payées ne bougent jamais.'],
        ['Équilibre des écritures', 'Aucune écriture ne se valide si le débit ne balance pas le crédit.'],
        ['Continuité de l’exercice', 'Le logiciel ne se clôture pas en fin d’année : verrouiller une période empêche d’y saisir, pas d’y lire.'],
        ['Valorisation des sorties', 'Paramétrable, prix de vente par défaut, conformément à l’annotation du 30/12/2024.'],
        ['Journalisation', 'Chaque paiement validé, chaque version et chaque validation porte son auteur et sa date.'],
      ], 'grid-cols-1')));

      host.appendChild(K.source('Précisions du comptable de la clinique (réunion du 19 août 2026), '
        + 'validation et versions datées en base.'));

      root.appendChild(host);
      U.icons(root);
      }

      function bloc(titre, sousTitre, lignes) {
        var d = el('div.rounded-lg.border.border-slate-200.bg-white.p-3');
        d.appendChild(el('p.text-sm.font-semibold.text-slate-800', { text: titre }));
        d.appendChild(el('p.mt-0\\.5.mb-2.text-xs.text-slate-500', { text: sousTitre }));
        lignes.forEach(function (l) {
          d.appendChild(el('div.flex.items-baseline.gap-2.border-t.border-slate-100.py-1\\.5', null, [
            el('span.shrink-0.font-mono.text-xs.font-semibold.text-navy-700', { text: l[0] }),
            el('span.min-w-0.flex-1.text-xs.text-slate-600', { text: l[1] }),
            l[2] ? commandesObligation(l[2], peindre) : null,
          ]));
        });
        return d;
      }
    },
  });


  /* ==========================================================================
   * CATALOGUE TARIFAIRE (DEUX PRIX) : PAGE DE RENVOI (PRD-TARIFS, lot T2)
   * --------------------------------------------------------------------------
   * Les six grilles officielles, avec leurs deux colonnes (non assuré, assuré) et les trois états de la colonne assurée (un montant, NON COUVERT, un
   * tiret), vivent désormais dans le référentiel de prix unique : l'écran « Tarifs et prix ». Ce catalogue-ci n'alimentait AUCUNE facture (mesuré au lot
   * T0) : le garder à part aurait laissé deux écrans, dont l'un sans effet.
   *
   * La page subsiste parce que RETIRER UNE ENTRÉE DU MANIFESTE N'EST JAMAIS LA BONNE FAÇON DE FERMER UN ÉCRAN : elle casserait tout lien qui la vise.
   * ======================================================================== */
  global.SIGH.screen('cfg-catalogue', {
    title: 'Catalogue tarifaire (deux prix)',
    description: 'Page de renvoi : les deux prix de chaque prestation figurent à « Tarifs et prix ».',
    render: function (root) {
      root.appendChild(el('div.mx-auto.max-w-xl.space-y-4.py-10', null, [
        K.note('Le catalogue tarifaire à <strong>deux prix</strong> a rejoint le <strong>référentiel de prix unique</strong> : « Tarifs et prix » porte, pour chaque prestation, '
          + 'le prix non assuré, le prix assuré (ou NON COUVERT), la version en vigueur, l’historique et les changements en attente de décision. '
          + 'Un prix corrigé ici n’aurait atteint aucune facture : il se propose désormais là où la caisse le lit.', { tone: 'info', icon: 'tags' }),
        el('div.text-center', null,
          K.btn('Ouvrir « Tarifs et prix »', {
            variant: 'primary', icon: 'tags',
            onclick: function () { global.SIGH.app.go('cfg-tarifs', { onglet: 'prestations' }); },
          })),
      ]));
      return null;
    },
  });

  /* ==========================================================================
   * PAPIER À EN-TÊTE OFFICIEL — UNIFIÉ
   * --------------------------------------------------------------------------
   * Arbitrage de la Direction du 31/08/2026 (Bugs 7/8/13 des Instructions) :
   * les pièces réelles portaient trois IFU, trois RCCM et deux autorisations
   * selon la famille de document ; le logiciel n'imprime plus qu'UN en-tête
   * légal, celui de C.BRAND. Le référentiel des variantes est retiré — les
   * divergences anciennes restent documentées par les scans de docs/.
   * ======================================================================== */
  global.SIGH.screen('cfg-entetes', {
    title: 'Papier à en-tête officiel',
    description: 'L’unique identité légale imprimée sur tous les états de la clinique.',
    regle: '<strong>Tous les états portent le même '
      + 'en-tête</strong> : celui de la version de l’identité légale <strong>en force à la date de la pièce</strong>. '
      + 'L’identité se corrige en un seul endroit (Identité & papier à en-tête, Paramètres fiscaux), se valide, '
      + 'et chaque pièce imprimée la reprend.',
    render: function (root) {
      var vue = el('div.space-y-4');
      root.appendChild(vue);
      /* L'en-tête RÉSULTANT : la version en force aujourd'hui, et son état de validation. */
      var B = CF().identiteEnForce() || C.BRAND;
      vue.appendChild(bandeauEtatConfiguration('identite', 'identité légale'));
      var futures = noteVersionsAVenir();
      if (futures) vue.appendChild(futures);

      vue.appendChild(U.kpiGrid([
        { label: 'IFU imprimé', value: '1', icon: 'hash', tone: 'success', hint: B.ifu },
        { label: 'RCCM imprimé', value: '1', icon: 'scale', tone: 'success', hint: B.rccm },
        { label: 'Version en force', value: 'v' + (B.version || 1), icon: 'history', tone: 'navy', hint: B.debut ? 'depuis le ' + C.dateFR(B.debut) : 'depuis l’ouverture du dossier' },
        { label: 'États alimentés', value: 'Tous', icon: 'printer', tone: 'navy' },
      ]));

      vue.appendChild(U.card('Identité légale imprimée sur chaque état', el('div.space-y-1', null,
        K.grid([
          ['Dénomination', B.nom + (B.forme ? ' — ' + B.forme : '')],
          ['Devise de l’établissement', B.slogan],
          ['Adresse', B.adresse + ' · ' + B.bp],
          ['Téléphones', (B.telephones || []).join(' / ')],
          ['Ligne rendez-vous', B.telephoneRdv || '—'],
          ['Courriel', B.email],
          ['IFU', B.ifu],
          ['RCCM', B.rccm],
          ['Autorisation d’ouverture', B.autorisation],
          ['Autorisation d’exercice', B.autorisationExercice || 'Non imprimée — ' + (B.autorisationExerciceMotif || '')],
          ['Régime de TVA affiché', B.regimeTva || '—'],
          ['Validation', B.valideLe ? 'Validée le ' + C.dateHeure(B.valideLe) + ' par ' + B.validePar : 'À valider (écran Paramètres fiscaux)'],
        ]))));
      vue.appendChild(el('div.flex.flex-wrap.gap-2', null, [
        K.lien('cfg-fiscalite', 'Paramètres fiscaux et validation', { size: 'sm', icon: 'landmark' }),
        K.lien('cfg-branding', 'Identité & papier à en-tête', { size: 'sm', icon: 'image' }),
      ]));

      vue.appendChild(K.note('Les pièces émises AVANT l’unification portent d’autres identités — trois IFU, '
        + 'trois RCCM et deux autorisations relevés sur les 37 documents collectés (certificats médico-légaux, '
        + 'rapport médical, comptes rendus de laboratoire et d’imagerie). Ces pièces restent valables et '
        + 'documentées par leurs scans dans docs/ ; elles ne sont simplement plus reproduites. Un document '
        + 'ancien qui diverge du présent en-tête n’est donc pas un faux.', { tone: 'info', icon: 'archive' }));

      U.icons(vue);
      return null;
    },
  });

  /* ==========================================================================
   * TYPES DE PIÈCES CERTIFIANTES
   * --------------------------------------------------------------------------
   * Quatorze gabarits officiels relevés sur les documents réels, chacun avec
   * son sigle de référence, sa direction émettrice et sa variante d'en-tête.
   * La numérotation est « <SIGLE> n°/n°/CNT/<direction>/<année> ».
   *
   * DEUX COLLISIONS DE SIGLES existent dans les sources : CMA désigne à la fois
   * l'accouchement et l'aptitude, CMD le décès et le genre de mort. Elles sont
   * CONSERVÉES et signalées — renuméroter d'office romprait la correspondance
   * avec les registres papier tenus depuis des années.
   * ======================================================================== */
  global.SIGH.screen('cfg-types-piece', {
    title: 'Types de pièces certifiantes',
    description: 'Les quatorze certificats et attestations que la clinique délivre.',
    regle: 'Chaque pièce porte son <strong>sigle de référence</strong> et sa direction émettrice ; toutes '
      + 's’impriment sous l’en-tête officiel unifié. Les certificats ne sont couverts par aucune assurance '
      + '<strong>à l’exception de SOS</strong> — la grille tarifaire le porte en toutes lettres.',
    render: function (root) {
      var vue = el('div.space-y-4');
      root.appendChild(vue);
      afficher();
      return null;

      function col3() {
        return S.collection('typesPiece', { module: 'CFG', entite: 'type de pièce', prefix: 'TPC' });
      }

      /* Lot PETITES-CORR, étape 6 : le sigle se compare à tout l'existant (actif et archivé) ; le sens est la direction émettrice. */
      var SPEC_SIGLE = { champ: 'sigle', nom: 'libelle', sens: 'direction', module: 'CFG', entite: 'type de pièce' };
      function typeUtilise(t) {
        return S.collection('pieces', { module: 'M1', entite: 'pièce certifiante', prefix: 'PCE' }).all().some(function (p) { return p.typeId === t.id; });
      }
      function resoudreCollisions() {
        var r = K.sigleResolution(col3().all(), SPEC_SIGLE, typeUtilise);
        var liste = el('ul.text-sm.list-disc.pl-5');
        r.plan.forEach(function (x) { liste.appendChild(el('li', { text: x.de + ' devient ' + x.vers + ' (' + x.nom + ')' })); });
        U.confirm({
          title: 'Résoudre les collisions de sigles',
          message: 'Un type déjà utilisé par une pièce délivrée garde son sigle ; les autres reçoivent le sigle libre suivant. Aucune pièce délivrée n’est renumérotée.',
          corps: liste, confirmLabel: 'Résoudre',
        }).then(function (ok) {
          if (!ok) return;
          r.plan.forEach(function (x) {
            col3().update(x.id, { sigle: x.vers, collision: null });
            S.journaliserAcces({ action: 'Collision de sigle résolue', module: 'CFG', entite: 'type de pièce', reference: x.de + ' > ' + x.vers });
          });
          S.journaliserAcces({ action: 'Collisions de sigles résolues', module: 'CFG', entite: 'type de pièce', reference: String(r.plan.length) + ' sigle(s)' });
          U.toast(r.plan.length + ' sigle(s) renommé(s).', { type: 'success' });
          afficher();
        });
      }

      function champs() {
        return [
          { name: 'sigle', label: 'Sigle de référence', type: 'text', required: true },
          { name: 'libelle', label: 'Intitulé de la pièce', type: 'text', required: true },
          { name: 'direction', label: 'Direction émettrice', type: 'text', required: true,
            hint: 'Le segment du numéro de référence : DG/DE, DA, CN, DM/DA…' },
          { name: 'tarifCode', label: 'Acte du catalogue', type: 'select',
            options: [{ value: '', label: '— non tarifé —' }].concat(
              (D.tarifParFamille ? D.tarifParFamille('CERTIFICAT') : []).map(function (t) {
                return { value: t.code, label: t.libelle + ' — ' + C.money(t.prixNonAssure) };
              })) },
        ];
      }

      function afficher() {
        var rows = col3().active();
        var collisions = rows.filter(function (r) { return r.collision; });
        var tarifes = rows.filter(function (r) { return r.tarifCode; });

        C.clear(vue);
        vue.appendChild(U.kpiGrid([
          { label: 'Types de pièces', value: C.num(rows.length), icon: 'stamp', tone: 'navy' },
          { label: 'Tarifés au catalogue', value: C.num(tarifes.length), icon: 'tag', tone: 'info' },
          { label: 'Sigles en collision', value: C.num(collisions.length), icon: 'triangle-alert',
            tone: collisions.length ? 'warning' : 'success' },
          { label: 'Pièces délivrées', value: C.num(S.collection('pieces').active().length),
            icon: 'file-check', tone: 'neutral' },
        ]));

        if (collisions.length) {
          vue.appendChild(K.note('<strong>Deux sigles servent chacun à deux pièces</strong> dans les documents '
            + 'sources : <strong>CMA</strong> pour l’accouchement et pour l’aptitude, <strong>CMD</strong> pour '
            + 'le décès et pour le genre de mort. Les sigles sont <strong>conservés tels quels</strong> — '
            + 'renuméroter d’office romprait la correspondance avec les registres papier tenus depuis des années. '
            + 'Trancher appartient à la Direction.', { tone: 'warning', icon: 'triangle-alert' }));
        }

        vue.appendChild(U.dataTable({
          rows: C.sortBy(rows, 'libelle'),
          empty: 'Aucun type de pièce enregistré.',
          actions: [K.creer(col3(), champs(), {
            module: 'CFG', label: 'Nouveau type de pièce', titre: 'Type de pièce certifiante',
            entite: 'Type de pièce', apres: afficher, avant: K.avantSigleUnique(col3(), SPEC_SIGLE),
          }), (collisions.length && K.droits && K.droits('CFG').editer)
            ? K.btn('Résoudre les collisions', { variant: 'secondary', size: 'sm', icon: 'wand-sparkles', onclick: resoudreCollisions }) : null].filter(Boolean),
          columns: [
            { key: 'sigle', label: 'Sigle',
              render: function (r) {
                return el('span', null, [
                  el('span.font-mono.text-xs', { text: r.sigle }),
                  r.collision ? el('span.ml-2', null, U.badge('collision', 'warning')) : null,
                ]);
              } },
            { key: 'libelle', label: 'Pièce' },
            { key: 'direction', label: 'Direction' },
            { key: 'tarifCode', label: 'Tarif', align: 'right',
              render: function (r) {
                if (!r.tarifCode || !D.tarif) return '—';
                var t = D.tarif(r.tarifCode);
                return t ? C.money(t.prixNonAssure) : '—';
              } },
          ],
          rowActions: K.actionsLigne(col3(), champs(), {
            module: 'CFG', refresh: afficher, avant: K.avantSigleUnique(col3(), SPEC_SIGLE),
            titre: function (r) { return r.libelle; },
            detail: function (r) {
              var t = r.tarifCode && D.tarif ? D.tarif(r.tarifCode) : null;
              return el('div.space-y-4', null,
                K.grid([
                  ['Sigle', r.sigle], ['Pièce', r.libelle],
                  ['Direction émettrice', r.direction],
                  ['Numérotation', r.sigle + ' n°/n°/CNT/' + r.direction + '/' + new Date().getFullYear()],
                  ['Tarif', t ? C.money(t.prixNonAssure) : 'non tarifé'],
                  ['Couverture', t ? (t.assurable === 'sos' ? 'SOS seule' : 'aucune') : '—'],
                ]),
                r.collision ? K.note(r.collision + ' Le sigle est conservé tel quel : la correspondance avec '
                  + 'les registres papier prime sur la cohérence apparente.',
                { tone: 'warning', icon: 'triangle-alert' }) : null,
                r.examens ? K.note('Cette pièce se remplit depuis les <strong>résultats validés '
                  + 'biologiquement</strong> du patient — ' + r.examens.length + ' examens : '
                  + r.examens.map(function (c) {
                    var x = D.tarif ? D.tarif(c) : null; return x ? x.libelle : c;
                  }).join(', ') + '. Un examen non validé ne peut pas y être coché.',
                { tone: 'info', icon: 'flask-conical' }) : null);
            },
          }),
        }));
        U.icons(vue);
      }
    },
  });


  /* ==========================================================================
   * RAPPELS ET MESSAGES
   * --------------------------------------------------------------------------
   * Deux objets distincts, et la distinction est ce qui rend le module utile :
   *
   *   - le MODÈLE DE MESSAGE est un gabarit administrable, avec ses variables.
   *     Il s'écrit une fois ;
   *   - le RAPPEL est son envoi à une occasion donnée.
   *
   * Les confondre obligerait à ressaisir le texte à chaque anniversaire — ce
   * qui garantit qu'au bout de trois mois personne ne le fait plus.
   *
   * LE LOGICIEL PRÉPARE, IL N'ENVOIE PAS. Le prototype fonctionne hors ligne,
   * sans passerelle SMS ni serveur de messagerie : il compose le message et le
   * met en file. Prétendre l'envoyer serait mentir sur ce qui se passe.
   * ======================================================================== */
  function colModeles() {
    return S.collection('modelesMessage', { module: 'CFG', entite: 'modèle de message', prefix: 'MSG' });
  }
  function colRappels() {
    return S.collection('rappels', { module: 'CFG', entite: 'rappel', prefix: 'RPL' });
  }

  global.SIGH.screen('cfg-rappels', {
    title: 'Rappels & messages',
    description: 'Modèles de message administrables et rappels à échéance : anniversaires, nouvel an, fêtes, rendez-vous.',
    regle: 'Le <strong>modèle</strong> s’écrit une fois, le <strong>rappel</strong> est son envoi. Les '
      + 'confondre obligerait à ressaisir le texte à chaque occasion. Le logiciel <strong>prépare</strong> le '
      + 'message et le met en file : il ne l’envoie pas — le prototype fonctionne hors ligne, sans passerelle.',
    render: function (root) {
      var vue = el('div.space-y-4');
      root.appendChild(vue);
      var OCCASIONS = [
        { code: 'anniversaire', label: 'Anniversaire du patient', icone: 'cake' },
        { code: 'nouvel_an', label: 'Nouvel an', icone: 'party-popper' },
        { code: 'fete', label: 'Fête ou jour férié', icone: 'calendar-heart' },
        { code: 'rdv', label: 'Rappel de rendez-vous', icone: 'calendar-clock' },
        { code: 'resultat', label: 'Résultat disponible', icone: 'file-check-2' },
        { code: 'echeance', label: 'Échéance de règlement', icone: 'wallet' },
      ];

      /* Les variables reconnues dans un modèle. Les nommer évite qu'un agent
         invente « {{nom_du_patient}} » là où le logiciel attend « {{nom}} ». */
      var VARIABLES = [
        { jeton: '{{nom}}', description: 'Nom et prénoms du patient' },
        { jeton: '{{clinique}}', description: 'Dénomination de la clinique' },
        { jeton: '{{date}}', description: 'Date de l’occasion' },
        { jeton: '{{telephone}}', description: 'Ligne téléphonique de la clinique' },
        { jeton: '{{rdv}}', description: 'Date et heure du rendez-vous' },
      ];

      /* Les deux listes ci-dessus doivent être INITIALISÉES avant le premier
         rendu : var les hisse, il ne les remplit pas. */
      amorcer();
      afficher();
      return null;

      function amorcer() {
        var col = colModeles();
        if (col.all().length) return;
        [
          ['anniversaire', 'Anniversaire',
            'Bonjour {{nom}}, toute l’équipe de {{clinique}} vous souhaite un très joyeux anniversaire '
            + 'et une excellente santé. Votre santé, notre raison de vivre.'],
          ['nouvel_an', 'Vœux de nouvel an',
            'Bonjour {{nom}}, {{clinique}} vous présente ses meilleurs vœux pour la nouvelle année : '
            + 'santé, paix et prospérité à vous et à toute votre famille.'],
          ['fete', 'Vœux de fête',
            'Bonjour {{nom}}, {{clinique}} vous souhaite une excellente fête, entouré des vôtres.'],
          ['rdv', 'Rappel de rendez-vous',
            'Bonjour {{nom}}, nous vous rappelons votre rendez-vous à {{clinique}} le {{rdv}}. '
            + 'Pour toute modification, appelez le {{telephone}}.'],
          ['resultat', 'Résultat disponible',
            'Bonjour {{nom}}, votre résultat est disponible à {{clinique}}. '
            + 'Vous pouvez le retirer aux heures d’ouverture.'],
          ['echeance', 'Rappel de règlement',
            'Bonjour {{nom}}, un reliquat reste dû sur votre dossier à {{clinique}}. '
            + 'Nous vous remercions de bien vouloir passer à la caisse.'],
        ].forEach(function (m) {
          col.insert({ occasion: m[0], libelle: m[1], texte: m[2], actif: true, aValider: true,
            source: 'Modèle proposé — à valider par la Direction' });
        });
        S.save();
      }

      function champsModele() {
        return [
          { name: 'occasion', label: 'Occasion', type: 'select', required: true,
            options: OCCASIONS.map(function (x) { return { value: x.code, label: x.label }; }) },
          { name: 'libelle', label: 'Intitulé du modèle', type: 'text', required: true },
          { name: 'texte', label: 'Texte du message', type: 'textarea', rows: 5, required: true,
            hint: 'Variables reconnues : ' + VARIABLES.map(function (v) { return v.jeton; }).join(' · ') },
          { name: 'actif', label: 'Modèle actif', type: 'checkbox' },
        ];
      }

      /* L'aperçu remplace les variables par des valeurs d'exemple : un modèle
         qu'on ne peut pas relire en clair se relit mal. */
      function apercu(texte) {
        return String(texte || '')
          .replace(/\{\{nom\}\}/g, 'OROU YO Marguerite')
          .replace(/\{\{clinique\}\}/g, C.BRAND.nom)
          .replace(/\{\{date\}\}/g, C.dateFR(C.iso(new Date())))
          .replace(/\{\{telephone\}\}/g, C.BRAND.telephoneRdv || C.BRAND.telephones[0])
          .replace(/\{\{rdv\}\}/g, C.dateFR(C.iso(new Date())) + ' à 09h00');
      }

      function afficher() {
        var modeles = colModeles().active();
        var rappels = colRappels().active();
        var enFile = rappels.filter(function (r) { return r.etat === 'en_file'; });

        C.clear(vue);
        vue.appendChild(U.kpiGrid([
          { label: 'Modèles de message', value: C.num(modeles.length), icon: 'message-square', tone: 'navy' },
          { label: 'Modèles actifs', value: C.num(modeles.filter(function (m) { return m.actif; }).length),
            icon: 'check-check', tone: 'success' },
          { label: 'Rappels préparés', value: C.num(rappels.length), icon: 'bell-ring', tone: 'info' },
          { label: 'En file d’envoi', value: C.num(enFile.length), icon: 'send',
            tone: enFile.length ? 'warning' : 'neutral', hint: 'le logiciel prépare, il n’envoie pas' },
        ]));

        vue.appendChild(K.note('Le prototype <strong>compose</strong> les messages et les met en file. '
          + 'Il ne les envoie pas : la solution fonctionne <strong>hors ligne</strong>, sans passerelle SMS ni '
          + 'serveur de messagerie. Prétendre l’envoi serait mentir sur ce qui se passe — et la clinique '
          + 'croirait ses patients prévenus.', { tone: 'warning', icon: 'wifi-off' }));

        vue.appendChild(U.tabs([
          { id: 'modeles', label: 'Modèles de message', badge: modeles.length, render: ongletModeles },
          { id: 'rappels', label: 'Rappels préparés', badge: rappels.length, render: ongletRappels },
          { id: 'variables', label: 'Variables', badge: VARIABLES.length, render: ongletVariables },
        ]));
        U.icons(vue);
      }

      function ongletModeles() {
        return U.dataTable({
          rows: colModeles().active(),
          empty: 'Aucun modèle de message.',
          actions: [K.creer(colModeles(), champsModele(), {
            module: 'CFG', label: 'Nouveau modèle', titre: 'Modèle de message',
            entite: 'Modèle', apres: afficher, validation: { famille: 'modeles_messages' },
            transform: function (v) {
              /* Un modèle rédigé ici naît « à valider » hors famille (la Direction l'arrête par le moteur commun) ; validé s'il est rédigé par la famille (lot L1, Q5). */
              return Object.assign({ source: 'Rédigé par l’administrateur', aValider: true }, v);
            },
          })].filter(Boolean),
          columns: [
            { key: 'libelle', label: 'Modèle' },
            { key: 'occasion', label: 'Occasion', render: function (r) {
              var o = OCCASIONS.filter(function (x) { return x.code === r.occasion; })[0];
              return o ? o.label : r.occasion;
            } },
            { key: 'texte', label: 'Texte',
              render: function (r) {
                return el('span.text-xs.text-slate-500', {
                  text: r.texte.length > 90 ? r.texte.slice(0, 90) + '…' : r.texte,
                });
              } },
            { key: 'actif', label: 'Actif', align: 'center',
              render: function (r) { return r.actif ? U.badge('Oui', 'success') : U.badge('Non', 'neutral'); } },
            { key: 'aValider', label: 'Validation', render: function (r) {
              return r.aValider || r.valideLe ? K.badgeValidation('modeles_messages', r.id) : el('span.text-xs.text-slate-300', { text: 'sans objet' });
            } },
          ],
          rowActions: K.actionsLigne(colModeles(), champsModele(), {
            module: 'CFG', refresh: afficher, validation: { famille: 'modeles_messages' },
            titre: function (r) { return r.libelle; },
            detail: function (r) {
              return el('div.space-y-4', null,
                K.grid([
                  ['Intitulé', r.libelle],
                  ['Occasion', (OCCASIONS.filter(function (x) { return x.code === r.occasion; })[0] || {}).label || r.occasion],
                  ['Actif', r.actif ? 'Oui' : 'Non'],
                  ['Origine', r.source || '—'],
                ]),
                K.section('Texte du modèle',
                  el('p.whitespace-pre-line.text-sm.text-slate-600', { text: r.texte })),
                K.section('Aperçu, variables remplacées',
                  el('p.whitespace-pre-line.rounded-lg.bg-slate-50.p-3.text-sm.text-slate-700',
                    { text: apercu(r.texte) })));
            },
          }),
        });
      }

      function ongletRappels() {
        return U.dataTable({
          rows: C.sortBy(colRappels().active(), 'dateEcheance').reverse(),
          empty: 'Aucun rappel préparé.',
          actions: K.droits('CFG').editer ? [K.btn('Préparer les anniversaires du jour', {
            variant: 'primary', size: 'sm', icon: 'cake', onclick: preparerAnniversaires,
          })] : [],
          columns: [
            { key: 'reference', label: 'Référence' },
            { key: 'occasion', label: 'Occasion' },
            { key: 'destinataire', label: 'Destinataire' },
            { key: 'telephone', label: 'Téléphone' },
            { key: 'dateEcheance', label: 'Échéance',
              render: function (r) { return C.dateFR(r.dateEcheance); } },
            { key: 'etat', label: 'État', render: function (r) {
              return r.etat === 'en_file' ? U.badge('En file', 'warning') : U.badge(r.etat, 'neutral');
            } },
          ],
          rowActions: K.actionsLigne(colRappels(), null, {
            module: 'CFG', refresh: afficher,
            titre: function (r) { return r.reference; },
            detail: function (r) {
              return el('div.space-y-4', null,
                K.grid([
                  ['Référence', r.reference], ['Occasion', r.occasion],
                  ['Destinataire', r.destinataire], ['Téléphone', r.telephone || '—'],
                  ['Échéance', C.dateFR(r.dateEcheance)], ['État', r.etat],
                ]),
                K.section('Message composé',
                  el('p.whitespace-pre-line.rounded-lg.bg-slate-50.p-3.text-sm.text-slate-700',
                    { text: r.message })));
            },
          }),
        });
      }

      function ongletVariables() {
        return el('div.space-y-3', null,
          K.note('Ces jetons sont remplacés au moment de composer le message. Un jeton inconnu reste tel quel '
            + 'dans le texte — visible, donc corrigeable, plutôt que remplacé par du vide.',
          { tone: 'info', icon: 'braces' }),
          K.miniTable(['Jeton', 'Remplacé par'],
            VARIABLES.map(function (v) { return [v.jeton, v.description]; })));
      }

      function preparerAnniversaires() {
        var modele = colModeles().active().filter(function (m) {
          return m.occasion === 'anniversaire' && m.actif;
        })[0];
        if (!modele) { U.toast('Aucun modèle d’anniversaire actif.', { type: 'error' }); return; }
        var auj = new Date();
        var jour = C.pad(auj.getMonth() + 1, 2) + '-' + C.pad(auj.getDate(), 2);
        var concernes = S.collection('patients').active().filter(function (p2) {
          return p2.dateNaissance && String(p2.dateNaissance).slice(5, 10) === jour;
        });
        if (!concernes.length) {
          U.toast('Aucun patient ne fête son anniversaire aujourd’hui.', { type: 'info' });
          return;
        }
        var col = colRappels();
        var faits = 0;
        concernes.forEach(function (p2) {
          var nom = p2.nom + ' ' + p2.prenom;
          /* Un rappel déjà préparé pour ce patient et cette date ne se
             redouble pas : le patient recevrait deux fois le même message. */
          var deja = col.all().some(function (r) {
            return r.patientId === p2.id && r.dateEcheance === C.iso(auj) && r.occasion === 'Anniversaire';
          });
          if (deja) return;
          col.insert({
            reference: C.nextRef('RPL-', 5), occasion: 'Anniversaire',
            patientId: p2.id, destinataire: nom, telephone: p2.telephone,
            dateEcheance: C.iso(auj), etat: 'en_file',
            message: apercu(modele.texte).replace('OROU YO Marguerite', nom),
          });
          faits++;
        });
        afficher();
        U.toast(faits + ' rappel(s) préparé(s) — ' + concernes.length + ' anniversaire(s) aujourd’hui.', {
          type: faits ? 'success' : 'info',
          detail: 'Les messages sont EN FILE : le logiciel ne les envoie pas.',
        });
      }
    },
  });


  /* ==========================================================================
   * CATALOGUE DE L'IMAGERIE (phase 8)
   * --------------------------------------------------------------------------
   * Les examens et leurs variables quittent le code pour le magasin — la
   * doctrine du laboratoire, appliquée à l'imagerie. Les listes de choix
   * viennent du BROUILLON MANUSCRIT de l'échographiste et des cinq comptes
   * rendus réels ; les modifier ici, c'est faire évoluer le formulaire de
   * saisie sans toucher au code. D.IMAGERIE n'est que la semence.
   * ======================================================================== */
  global.SIGH.screen('cfg-imagerie-catalogue', {
    title: 'Catalogue de l\u2019imagerie',
    description: 'Examens d\u2019imagerie et variables de leurs comptes rendus : listes de choix, mesures, rubriques.',
    regle: 'Les listes pr\u00e9-ins\u00e9r\u00e9es viennent du <strong>brouillon manuscrit de l\u2019\u00e9chographiste</strong> '
      + 'et des cinq comptes rendus r\u00e9els. Une variable se <strong>ferme</strong> sans se supprimer : les '
      + 'comptes rendus d\u00e9j\u00e0 rendus la conservent. \u00ab Annexes \u00bb et \u00ab Conclusion \u00bb ne se '
      + 'param\u00e8trent pas : elles restent en texte libre \u2014 \u00ab \u00e0 remplir par moi-m\u00eame \u00bb, '
      + '\u00e9crit de sa main.',
    /* « Importer les données » : le jeu du catalogue de l'imagerie, selon le droit d'IMPORTER de ce jeu (lot IMP-B2). Les examens importés naissent « à valider ». */
    actions: function () { return [K.importer('catalogue-imagerie')].filter(Boolean); },
    render: function (root) {
      var vue = el('div.space-y-4');
      root.appendChild(vue);
      afficher();
      return null;

      function colExamensIm() {
        return S.collection('examensImagerie', { module: 'CFG', entite: 'examen d\u2019imagerie', prefix: 'EXI' });
      }
      function colVariablesIm() {
        return S.collection('variablesImagerie', { module: 'CFG', entite: 'variable d\u2019imagerie', prefix: 'VIM' });
      }
      function types() { return (D.IMAGERIE && D.IMAGERIE.TYPES) || []; }

      function champsExamen() {
        return [
          { name: 'code', label: 'Code', type: 'text', required: true,
            hint: 'Align\u00e9 sur le code du r\u00e9f\u00e9rentiel tarifaire : un examen est un acte facturable.' },
          { name: 'label', label: 'Intitul\u00e9', type: 'text', required: true, col: 'full' },
          /* Vague 61 \u2014 la modalit\u00e9 range l'examen dans SON tableau (\u00e9chographie,
             radiographie, mammographie, scanner, IRM) : c'est le catalogue qui en
             d\u00e9cide, jamais le compte rendu. */
          { name: 'modalite', label: 'Modalit\u00e9', type: 'select', required: true,
            options: ((D.IMAGERIE && D.IMAGERIE.MODALITES) || []).map(function (m) { return { value: m.code, label: m.label }; }) },
          { name: 'voie', label: 'Voie d\u2019abord', type: 'text', hint: 'sus-pubienne, transpari\u00e9tale\u2026' },
          { name: 'tarifCode', label: 'Code tarifaire (si diff\u00e9rent)', type: 'text',
            hint: 'L\u2019obst\u00e9tricale du 1er trimestre se facture comme l\u2019obst\u00e9tricale.' },
        ];
      }

      function champsVariable(v) {
        /* À l'édition, les choix se relisent dans le champ texte — le
           formulaire est prérempli depuis la fiche. */
        if (v && v.optionsTexte == null) v.optionsTexte = (v.options || []).join('|');
        return [
          { name: 'examen', label: 'Examen', type: 'select', required: true, col: 'full',
            options: colExamensIm().active().map(function (x) { return { value: x.code, label: x.label }; }) },
          { name: 'code', label: 'Code de la variable', type: 'text', required: true },
          { name: 'libelle', label: 'Intitul\u00e9', type: 'text', required: true, col: 'full' },
          { name: 'type', label: 'Type', type: 'select', required: true,
            options: types().map(function (x) { return { value: x.code, label: x.label }; }) },
          { name: 'optionsTexte', label: 'Choix propos\u00e9s (s\u00e9par\u00e9s par |)', type: 'text', col: 'full',
            hint: 'Pour une liste ou un binaire \u2014 par exemple \u00ab homog\u00e8ne|h\u00e9t\u00e9rog\u00e8ne \u00bb.' },
          { name: 'unite', label: 'Unit\u00e9', type: 'text', hint: 'mm, g, ml\u2026 pour une mesure.' },
          { name: 'rubrique', label: 'Rubrique du compte rendu', type: 'text', required: true },
          { name: 'normal', label: 'Valeur normale attendue', type: 'text',
            hint: 'Ce qui s\u2019en \u00e9carte est mis en gras sur la pi\u00e8ce.' },
          { name: 'ordre', label: 'Rang de rendu', type: 'number', min: 1, required: true },
        ];
      }

      function transformVariable(v) {
        v.options = v.optionsTexte
          ? String(v.optionsTexte).split('|').map(function (x) { return x.trim(); }).filter(Boolean)
          : null;
        delete v.optionsTexte;
        if (v.ordre != null) v.ordre = Number(v.ordre);
        return v;
      }

      function afficher() {
        var exams = colExamensIm().active();
        var vars = colVariablesIm().active();
        C.clear(vue);
        vue.appendChild(U.kpiGrid([
          { label: 'Examens au catalogue', value: C.num(exams.length), icon: 'scan-line', tone: 'navy' },
          { label: 'Variables de compte rendu', value: C.num(vars.length), icon: 'list-checks', tone: 'info' },
          { label: 'Variables ferm\u00e9es', value: C.num(colVariablesIm().active().filter(function (v) { return v.actif === false; }).length),
            icon: 'eye-off', tone: 'neutral' },
          { label: 'Listes de choix', value: C.num(vars.filter(function (v) { return v.type === 'liste' || v.type === 'binaire'; }).length),
            icon: 'chevrons-up-down', tone: 'neutral', hint: 'La demande du brouillon manuscrit' },
        ]));

        vue.appendChild(U.tabs([
          {
            id: 'examens', label: 'Examens', badge: exams.length,
            render: function () {
              return U.dataTable({
                rows: function () { return colExamensIm().active(); },
                exportName: 'imagerie-examens', pageSize: 10,
                emptyMessage: 'Aucun examen au catalogue.',
                actions: [K.creer(colExamensIm(), champsExamen(), {
                  module: 'CFG', label: 'Nouvel examen', titre: 'Examen d\u2019imagerie',
                  entite: 'Examen', apres: afficher, validation: { famille: 'imagerie' },
                })].filter(Boolean),
                columns: [
                  { key: 'code', label: 'Code', render: function (x) { return el('span.font-mono.text-xs', { text: x.code }); } },
                  { key: 'label', label: 'Intitul\u00e9' },
                  {
                    key: 'modalite', label: 'Modalit\u00e9',
                    value: function (x) {
                      var m = D.IMAGERIE && D.IMAGERIE.modalite ? D.IMAGERIE.modalite(x.modalite || 'echographie') : null;
                      return m ? m.label : (x.modalite || '\u2014');
                    },
                  },
                  {
                    key: 'aValider', label: 'Origine',
                    value: function (x) { return x.aValider ? 'Proposition \u00e0 valider' : 'Document\u00e9e'; },
                    render: function (x) {
                      return x.aValider || x.valideLe ? K.badgeValidation('imagerie', x.id) : U.badge('Document\u00e9e', 'success');
                    },
                  },
                  { key: 'voie', label: 'Voie d\u2019abord', render: function (x) { return x.voie || '\u2014'; } },
                  {
                    key: 'variables', label: 'Variables', align: 'right',
                    value: function (x) {
                      return colVariablesIm().active().filter(function (v) { return v.examen === x.code; }).length;
                    },
                  },
                ],
                rowActions: K.actionsLigne(colExamensIm(), champsExamen(), {
                  module: 'CFG', refresh: afficher, validation: { famille: 'imagerie' },
                  titre: function (x) { return x.label; },
                }),
              });
            },
          },
          {
            id: 'variables', label: 'Variables', badge: vars.length,
            render: function () {
              return U.dataTable({
                rows: function () { return colVariablesIm().active(); },
                exportName: 'imagerie-variables', pageSize: 15, searchable: true,
                emptyMessage: 'Aucune variable param\u00e9tr\u00e9e.',
                actions: [K.creer(colVariablesIm(), champsVariable, {
                  module: 'CFG', label: 'Nouvelle variable', titre: 'Variable de compte rendu',
                  entite: 'Variable', size: 'lg', apres: afficher, transform: transformVariable, validation: { famille: 'imagerie' },
                })].filter(Boolean),
                columns: [
                  {
                    key: 'examen', label: 'Examen',
                    render: function (v) {
                      var ex = colExamensIm().active().filter(function (x) { return x.code === v.examen; })[0];
                      return el('div.min-w-0', null, [
                        el('p.truncate.text-sm.text-slate-700', { text: ex ? ex.label : v.examen }),
                        el('p.text-xs.text-slate-400', { text: v.rubrique }),
                      ]);
                    },
                  },
                  { key: 'libelle', label: 'Variable' },
                  {
                    key: 'type', label: 'Type',
                    render: function (v) {
                      var ty = types().filter(function (x) { return x.code === v.type; })[0];
                      return U.badge(ty ? ty.label : v.type, 'info');
                    },
                  },
                  {
                    key: 'options', label: 'Choix / unit\u00e9',
                    render: function (v) {
                      if (v.options && v.options.length) {
                        return el('span.text-xs.text-slate-600', { text: v.options.join(' \u00b7 ') });
                      }
                      return el('span.font-mono.text-xs.text-slate-500', { text: v.unite || '\u2014' });
                    },
                  },
                  {
                    key: 'actif', label: '\u00c9tat', align: 'right',
                    render: function (v) {
                      return v.actif === false ? U.badge('Ferm\u00e9e', 'neutral') : U.badge('Active', 'success');
                    },
                  },
                  {
                    key: 'aValider', label: 'Validation', align: 'right',
                    value: function (v) { return v.aValider ? '\u00e0 valider' : (v.valideLe ? 'valid\u00e9e' : ''); },
                    render: function (v) {
                      return v.aValider || v.valideLe ? K.badgeValidation('imagerie', v.id) : el('span.text-xs.text-slate-300', { text: 'sans objet' });
                    },
                  },
                ],
                rowActions: function (v) {
                  var actes = K.actionsLigne(colVariablesIm(), champsVariable, {
                    module: 'CFG', refresh: afficher, transform: transformVariable, validation: { famille: 'imagerie' },
                    titre: function (x) { return x.libelle; },
                  })(v);
                  if (K.droits('CFG').editer) {
                    actes.push(K.iconBtn(v.actif === false ? 'eye' : 'eye-off',
                      v.actif === false ? 'Rouvrir la variable' : 'Fermer la variable',
                      function () {
                        /* E845 : l'état se lit AVANT l'écriture — `update` modifie la fiche en place, et le message
                           disait « rouverte » au moment même de FERMER la variable. */
                        var etaitFermee = v.actif === false;
                        colVariablesIm().update(v.id, { actif: etaitFermee });
                        afficher();
                        U.toast(etaitFermee ? 'Variable rouverte.' : 'Variable ferm\u00e9e.', {
                          type: 'success',
                          detail: etaitFermee ? null : 'Les comptes rendus d\u00e9j\u00e0 rendus la conservent.',
                        });
                      }));
                  }
                  return actes;
                },
              });
            },
          },
        ]));
        U.icons(vue);
      }
    },
  });


  /* ============================================================================
   * CE POSTE — où se décide qu un poste est la MÈRE (30/10/2026)
   * Un seul exécutable ; le mode est un réglage du poste, activé sur le serveur local.
   * Prototype : aucune activation réelle (données de démonstration).
   * ========================================================================== */
  global.SIGH.screen('cfg-poste', {
    title: 'Ce poste',
    description: 'Mode du poste : fileul ou mère. La mère est le même logiciel avec ses modules complémentaires (synchronisation, supervision, sauvegardes).',
    regle: 'Il ne peut y avoir <strong>qu’un seul poste mère par clinique</strong> : le relais refuse une seconde déclaration <strong>en nommant la première</strong>. L’activation est <strong>atomique</strong> : si le service ne démarre pas, le poste reste fileul.',
    render: function (root) {
      var el = C.el, hote = el('div.space-y-4');
      var mere = false;
      function peindre() {
        C.clear(hote);
        hote.appendChild(U.kpiGrid([
          { label: 'Mode de ce poste', value: mere ? 'Mère' : 'Fileul', icon: mere ? 'server' : 'monitor', tone: mere ? 'success' : 'navy' },
          { label: 'Service de synchronisation', value: mere ? 'En marche' : 'Arrêté', icon: 'power', tone: mere ? 'success' : 'neutral' },
        ]));
        /* Lot R45 (Direction, 23/11/2026) : DEUX blocs côte à côte (empilés sous 1024 px, l'activation d'abord) : l'activation, et la santé de la synchronisation. */
        var activation = el('div.space-y-3');
        if (!mere) {
          activation.appendChild(K.note('À faire sur le <strong>serveur local</strong> uniquement. Exige l’adresse du relais, le <strong>secret de la mère</strong> et la <strong>clé de clinique</strong>.', { tone: 'info', icon: 'info' }));
          var b = el('button.btn.btn-primary.btn-sm', { type: 'button', text: 'Activer le mode mère' });
          activation.appendChild(K.note('<strong>Prototype : simulation.</strong> Aucune déclaration au relais ni démarrage de service n’a lieu, et rien n’est enregistré : le poste redevient fileul au rechargement de l’écran.', { tone: 'warning', icon: 'triangle-alert' }));
          b.addEventListener('click', function () { U.toast('Simulation : aucun mode enregistré, l’état n’est tenu que le temps de cet écran.', { type: 'info' }); mere = true; peindre(); });
          activation.appendChild(b);
        } else {
          activation.appendChild(K.note('Les modules du groupe <strong>Poste mère</strong> sont maintenant disponibles pour l’administrateur et la DAF.', { tone: 'success', icon: 'check' }));
          var d = el('button.btn.btn-secondary.btn-sm', { type: 'button', text: 'Désactiver le mode mère' });
          d.addEventListener('click', function () { mere = false; peindre(); });
          activation.appendChild(d);
        }
        /* La santé : le prototype ne synchronise rien, donc il ne mesure rien et le DIT (« non mesuré », jamais « synchronisé » ni zéro). */
        var sante = U.descList([
          ['Mode du poste', mere ? 'Mère' : 'Fileul'],
          ['Service de synchronisation', mere ? 'En marche' : 'Arrêté'],
          ['Liaison avec la mère', 'Non mesurée : le prototype ne synchronise rien'],
          ['Opérations en attente d’envoi', 'Non mesurées'],
          ['Une seule mère par clinique', 'Le relais refuse une seconde déclaration en nommant la première'],
        ], 'grid-cols-1');
        hote.appendChild(el('div.grid.gap-4.lg\\:grid-cols-2', null, [
          U.card('Activation du mode mère', activation),
          U.card('Santé de la synchronisation', sante),
        ]));
      }
      root.appendChild(hote); peindre(); return null;
    },
  });

  /* SYNCHRONISATION D'UN POSTE FILEUL (portage de SIGH-CBG, décision U 12 du 23/11/2026) : le lien avec la mère, le dernier échange, la file d'attente et les refus à traiter. Le
     prototype ne synchronise rien : il le dit. Un poste sans mère travaille seul : ce n'est pas une panne. */
  global.SIGH.screen('cfg-synchronisation', {
    title: 'Synchronisation',
    description: 'Lien avec la mère, dernier échange, file d’attente et refus à traiter.',
    regle: 'Un refus de la mère <strong>se nomme</strong> : un code, un motif, le geste qui le corrige. Un poste <strong>sans mère</strong> travaille seul, ce n’est pas une panne. Les seuils sont des <strong>réglages en base</strong>.',
    render: function (root) {
      var el = C.el, hote = el('div.space-y-4');
      hote.appendChild(U.kpiGrid([
        { label: 'Lien avec la mère', value: 'Non mesuré', icon: 'link', tone: 'neutral' },
        { label: 'Dernier échange', value: 'Aucun mesuré', icon: 'clock', tone: 'neutral' },
        { label: 'File d’attente', value: 'Non mesurée', icon: 'list-ordered', tone: 'neutral' },
        { label: 'Refus à traiter', value: 'Non mesurés', icon: 'triangle-alert', tone: 'neutral' },
      ]));
      hote.appendChild(K.note('Le prototype ne synchronise rien : cet écran ne mesure rien et le dit. Sur un poste fileul rattaché, il montre l’état du lien, le dernier échange réussi, les saisies en attente de la mère et les opérations refusées (code, motif, geste).', { tone: 'neutral', icon: 'info' }));
      hote.appendChild(U.card('Opérations refusées par la mère', U.empty('Aucun refus mesuré.', { icon: 'inbox' })));
      root.appendChild(hote); return null;
    },
  });

  /* ==========================================================================
   * ÉCHANGES ENTRE POSTES (MODE PAIR) — ADR-0006
   * --------------------------------------------------------------------------
   * Le réglage PROPRE à ce poste : où se trouve le relais, sous quelle clé unique de la clinique les opérations sont chiffrées, sous quel nom ce poste
   * s'annonce, et le code d'appairage à usage unique. Rien de tout cela ne voyage : un réglage de poste qui se synchroniserait enverrait la clé aux autres
   * postes par le chemin même qu'elle protège. La clé s'affiche UNE SEULE FOIS, à sa génération ; ensuite l'écran ne la montre plus jamais. La récupération
   * par courriel est un réglage FERMÉ par défaut : la clé n'y part que chiffrée par une phrase secrète que le système ne garde pas.
   * Prototype : simulation locale (aucun relais joint), le geste et ses refus sont ceux du poste.
   * ========================================================================== */
  global.SIGH.screen('cfg-pair', {
    title: 'Échanges entre postes (mode pair)',
    description: 'Réglage de ce poste pour échanger ses opérations avec les autres postes par le relais, sans passer par la mère.',
    regle: 'Les opérations sont <strong>chiffrées de bout en bout</strong> avec la clé unique de la clinique : le relais ne voit que des enveloppes. La clé <strong>ne s’affiche qu’une seule fois</strong>, à sa génération, et ne voyage jamais.',
    render: function (root) {
      var CLE = 'sigh-cnt:pair';
      var lire = function () { try { return JSON.parse(S.storage.get(CLE) || '{}') || {}; } catch (e) { return {}; } };
      var ecrire = function (o) { S.storage.set(CLE, JSON.stringify(o)); };
      var hote = el('div.space-y-4');
      var cleMontree = null; /* la clé en clair n'existe qu'en mémoire, le temps de l'écran */

      function hex() {
        var a = new Uint8Array(32); (global.crypto || global.msCrypto).getRandomValues(a);
        return Array.prototype.map.call(a, function (b) { return ('0' + b.toString(16)).slice(-2); }).join('');
      }

      function peindre() {
        var c = lire();
        C.clear(hote);
        hote.appendChild(U.kpiGrid([
          { label: 'Mode pair', value: c.actif ? 'Activé' : 'Désactivé', icon: 'git-compare-arrows', tone: c.actif ? 'success' : 'neutral' },
          { label: 'Appairage', value: c.appaire ? 'Appairé' : 'Non appairé', icon: 'link', tone: c.appaire ? 'success' : 'warning' },
          { label: 'Conflits à trancher', value: 0, icon: 'git-merge', tone: 'neutral' },
          { label: 'Opérations en attente', value: 0, icon: 'cloud-upload', tone: 'neutral' },
        ]));

        var f = U.form([
          { name: 'relais', label: 'Adresse du relais', required: true, col: 'full', value: c.relais || '', help: 'Exemple : https://relais.exemple.bj' },
          { name: 'nom', label: 'Nom de ce poste', required: true, value: c.nom || '' },
          { name: 'code', label: 'Code d’appairage (usage unique)', value: '', help: 'Délivré par le relais. Consommé au premier lancement, jamais gardé.' },
          { name: 'actif', label: 'Activer le mode pair sur ce poste', type: 'checkbox', col: 'full', value: !!c.actif },
        ], {});
        hote.appendChild(U.card('Configuration du mode pair', el('div', null, [
          f,
          el('div.mt-4', null, K.commande('Enregistrer la configuration', {
            variant: 'primary', icon: 'save',
            onclick: function () {
              var v = f.collect();
              if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
              if (!/^https?:\/\/[^\s/]+/.test(v.relais)) { U.toast('L’adresse du relais doit commencer par http:// ou https://.', { type: 'error' }); return; }
              if (v.actif && !c.cleGeneree) { U.toast('Générer d’abord la clé unique de la clinique : sans elle, aucune opération ne peut être chiffrée.', { type: 'error' }); return; }
              var n = Object.assign({}, c, { relais: v.relais.replace(/\/+$/, ''), nom: v.nom, actif: !!v.actif });
              if (v.code) n.appaire = true; /* le code est consommé, jamais conservé */
              ecrire(n);
              S.log('Modification', 'CFG', 'Mode pair', n.nom, { actif: !!c.actif }, { actif: n.actif, relais: n.relais, appaire: !!n.appaire });
              U.toast('Configuration enregistrée (simulation : aucun relais joint).', { type: 'success' });
              peindre();
            },
          })),
        ])));

        var corpsCle = el('div.space-y-3');
        corpsCle.appendChild(K.note('La clé est <strong>unique pour toute la clinique</strong> : tous les postes doivent porter la même. Notez-la ou copiez-la maintenant, elle ne sera plus affichée.', { tone: 'warning', icon: 'key-round' }));
        if (cleMontree) {
          var champ = el('input.input.font-mono.text-xs', { type: 'text', readonly: true, value: cleMontree, 'aria-label': 'Clé unique de la clinique' });
          corpsCle.appendChild(champ);
          corpsCle.appendChild(el('div.flex.gap-2', null, [
            K.btn('Copier la clé', { variant: 'secondary', icon: 'copy', onclick: function () {
              try { global.navigator.clipboard.writeText(cleMontree); } catch (e) { /* presse-papiers indisponible */ }
              U.toast('Clé copiée.', { type: 'success' });
            } }),
            K.btn('J’ai noté la clé', { variant: 'primary', icon: 'check', onclick: function () { cleMontree = null; peindre(); } }),
          ]));
        } else {
          corpsCle.appendChild(el('p.text-sm.text-slate-600', { text: c.cleGeneree ? 'La clé a été générée le ' + C.dateFR(c.cleLe) + '. Elle n’est plus affichée.' : 'Aucune clé n’a encore été générée sur ce poste.' }));
          corpsCle.appendChild(K.commande(c.cleGeneree ? 'Générer une nouvelle clé' : 'Générer la clé', {
            variant: c.cleGeneree ? 'danger' : 'primary', icon: 'key-round',
            onclick: function () {
              var faire = function () {
                cleMontree = hex();
                ecrire(Object.assign({}, lire(), { cleGeneree: true, cleLe: C.isoLocal ? C.isoLocal().slice(0, 10) : new Date().toISOString().slice(0, 10) }));
                S.log('Création', 'CFG', 'Clé du mode pair', 'clé de la clinique', null, { generee: true });
                peindre();
              };
              if (!c.cleGeneree) { faire(); return; }
              U.confirm({ title: 'Générer une nouvelle clé ?', message: 'Les enveloppes déjà déposées au relais resteront chiffrées avec l’ancienne clé : tous les postes devront recevoir la nouvelle. Cette action ne peut pas être annulée.', confirmLabel: 'Générer une nouvelle clé', danger: true }).then(function (ok) { if (ok) faire(); });
            },
          }));
        }
        hote.appendChild(U.card('Clé unique de la clinique', corpsCle));

        var r = U.form([
          { name: 'recuperation', label: 'Permettre la récupération de la clé par courriel', type: 'checkbox', col: 'full', value: !!c.recuperation },
          c.recuperation ? { name: 'courriel', label: 'Adresse de courriel de récupération', type: 'email', required: true, value: c.courriel || '' } : null,
          c.recuperation ? { name: 'phrase', label: 'Phrase secrète', type: 'password', required: true, help: 'Chiffre la clé avant l’envoi. Le système ne la garde pas : la perdre rend la clé irrécupérable.' } : null,
        ], {});
        var cb = r.querySelector('#f_recuperation');
        if (cb) cb.addEventListener('change', function () { ecrire(Object.assign({}, lire(), { recuperation: cb.checked })); peindre(); });
        hote.appendChild(U.card('Récupération de la clé par courriel', el('div.space-y-3', null, [
          K.note('Réglage <strong>fermé par défaut</strong> : tant qu’il l’est, la perte de la clé ne se rattrape que sur un autre poste de la clinique.', { tone: 'info', icon: 'mail' }),
          r,
          c.recuperation ? K.commande('Envoyer la clé par courriel', {
            variant: 'primary', icon: 'send',
            onclick: function () {
              var v = r.collect();
              if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
              if (String(v.phrase).length < 8) { U.toast('La phrase secrète doit comporter au moins 8 caractères.', { type: 'error' }); return; }
              if (!c.cleGeneree) { U.toast('Aucune clé à envoyer : la générer d’abord.', { type: 'error' }); return; }
              ecrire(Object.assign({}, lire(), { courriel: v.courriel }));
              S.log('Modification', 'CFG', 'Récupération de la clé', v.courriel, null, { envoi: 'simulé' });
              U.toast('Simulation : la clé, chiffrée par la phrase secrète, serait envoyée à ' + v.courriel + '.', { type: 'info' });
            },
          }) : null,
        ])));

        hote.appendChild(U.card('État du mode pair', U.descList([
          ['Relais', c.relais || 'Non renseigné'],
          ['Nom de ce poste', c.nom || 'Non renseigné'],
          ['Clé de la clinique', c.cleGeneree ? 'Générée' : 'Absente'],
          ['Derniers échanges', 'Aucun (simulation)'],
        ])));
      }
      root.appendChild(hote); peindre(); return null;
    },
  });

  /* ==========================================================================
   * MESSAGERIE (SMTP) ET TEST D'ENVOI
   * --------------------------------------------------------------------------
   * Le logiciel n'avait AUCUNE messagerie : « Contactez l'éditeur » rangeait la demande dans une collection locale, sans rien envoyer. Cet écran règle le
   * serveur SMTP de la clinique, et son bouton de test envoie VRAIMENT un message (api/smtp.php), en montrant la suite d'étapes : connecté, chiffré,
   * authentifié, envoyé, ou l'étape où cela échoue. Le mot de passe est saisi, JAMAIS relu : il part au serveur, qui le garde chiffré dans un fichier à part ;
   * il n'entre pas dans le magasin que l'on exporte. Sans serveur (navigateur seul), l'écran le dit au lieu de simuler un envoi.
   * ========================================================================== */
  global.SIGH.screen('cfg-smtp', {
    title: 'Messagerie (SMTP)',
    description: 'Serveur de courriel de la clinique et test d’envoi : sert à écrire à l’éditeur et, plus tard, à tout envoi de la clinique.',
    regle: 'Le <strong>mot de passe n’est jamais relu</strong> : l’écran ne l’affiche pas, le magasin exporté ne le contient pas. Le test envoie un <strong>vrai message</strong> et dit à quelle étape il échoue.',
    render: function (root) {
      var hote = el('div.space-y-4');
      root.appendChild(hote);
      function jeton() { return S.jetonServeur ? S.jetonServeur() : null; }
      function racine() { return (document.documentElement.getAttribute('data-root')) || ''; }
      function appeler(action, corps) {
        var get = !corps;
        return global.fetch(racine() + 'api/smtp.php' + (get ? '?action=' + action : ''), {
          method: get ? 'GET' : 'POST',
          headers: { 'Content-Type': 'application/json', 'X-Sigh-Jeton': jeton() || '' },
          body: get ? undefined : JSON.stringify(Object.assign({ action: action }, corps)),
        }).then(function (r) { return r.json().then(function (o) { if (!r.ok && !o.etapes) throw new Error(o.detail || o.erreur || String(r.status)); return o; }); });
      }
      /* LA CONFIGURATION FOURNIE PAR LA CLINIQUE (valeurs NON secrètes) : proposée dans le formulaire tant que rien n'est enregistré. Le mot de passe n'a AUCUNE valeur
         par défaut : il se saisit, il n'est jamais écrit ici ni dans le dépôt. */
      var DEFAUTS = {
        serveur: 'mail.sighcnt.nassieratoo.com', port: 587, chiffrement: 'starttls', delai: 20,
        identifiant: 'admin@sighcnt.nassieratoo.com', expediteur: 'admin@sighcnt.nassieratoo.com', nom: 'Clinique Nassièra Too',
        repondreA: 'cliniquenassiera@gmail.com', repondreNom: 'Clinique Nassièra Too',
      };
      var ETAPES = { connexion: 'Connexion au serveur', salutation: 'Salutation', 'chiffrement': 'Chiffrement', authentification: 'Authentification', 'expéditeur': 'Expéditeur', destinataire: 'Destinataire', envoi: 'Envoi du message' };
      var dernier = null, adresseTest = '';

      function rendreEtapes(r) {
        var liste = el('ol.space-y-1.text-sm', { 'data-testid': 'etapes-smtp' });
        (r.etapes || []).forEach(function (e) {
          liste.appendChild(el('li.flex.items-start.gap-2', null, [
            el('span.mt-0\\.5.shrink-0.' + (e.ok ? 'text-success-600' : 'text-danger-600'), null, C.icon(e.ok ? 'check-circle-2' : 'x-circle', 'h-4 w-4')),
            el('span', null, [el('strong', { text: (ETAPES[e.etape] || e.etape) + ' : ' }), el('span', { text: e.detail })]),
          ]));
        });
        return el('div.space-y-2', null, [
          K.note(r.ok ? '<strong>Message de test envoyé.</strong> Vérifier sa réception dans la boîte du destinataire.' : '<strong>Échec à l’étape « ' + (ETAPES[r.echec] || r.echec) + ' ».</strong> Corriger ce réglage puis refaire le test.', { tone: r.ok ? 'success' : 'danger', icon: r.ok ? 'mail-check' : 'mail-x' }),
          liste,
        ]);
      }

      function peindre(c) {
        C.clear(hote);
        if (!c) { hote.appendChild(K.note('Messagerie indisponible : aucun serveur n’est joint (navigateur seul). L’envoi réel exige le serveur du poste.', { tone: 'warning', icon: 'plug-zap' })); return; }
        hote.appendChild(U.kpiGrid([
          { label: 'Messagerie', value: c.configure ? 'Configurée' : 'Non configurée', icon: 'mail', tone: c.configure ? 'success' : 'warning' },
          { label: 'Dernier test', value: c.testeOk === true ? 'Réussi' : (c.testeOk === false ? 'Échoué' : 'Jamais fait'), icon: 'send', tone: c.testeOk === true ? 'success' : (c.testeOk === false ? 'danger' : 'neutral') },
          { label: 'Chiffrement', value: ({ aucun: 'Aucun', starttls: 'STARTTLS', ssl: 'SSL' })[c.chiffrement] || '', icon: 'lock', tone: c.chiffrement === 'aucun' ? 'warning' : 'navy' },
          { label: 'Mot de passe', value: c.motDePasseDefini ? 'Défini' : 'Non défini', icon: 'key-round', tone: c.motDePasseDefini ? 'success' : 'neutral' },
        ]));

        /* tant que rien n'est enregistré, le formulaire propose la configuration de la clinique ; une fois enregistrée, c'est elle qui fait foi (un identifiant vidé
           exprès ne se remplit pas de nouveau) */
        var v0 = c.configure ? c : Object.assign({}, c, DEFAUTS);
        var f = U.form([
          { name: 'serveur', label: 'Serveur SMTP', required: true, value: v0.serveur || '', help: 'Exemple : smtp.exemple.bj' },
          { name: 'port', label: 'Port', type: 'number', min: 1, required: true, col: 'third', value: v0.port || 587, help: '587 (STARTTLS), 465 (SSL), 25 (aucun)' },
          { name: 'chiffrement', label: 'Chiffrement', type: 'select', required: true, col: 'third', value: v0.chiffrement || 'starttls', search: false,
            options: [{ value: 'starttls', label: 'STARTTLS' }, { value: 'ssl', label: 'SSL' }, { value: 'aucun', label: 'Aucun (déconseillé)' }] },
          { name: 'delai', label: 'Délai (secondes)', type: 'number', min: 3, col: 'third', value: v0.delai || 15 },
          { name: 'identifiant', label: 'Identifiant', value: v0.identifiant || '', help: 'Laisser vide si le serveur n’exige aucune authentification.' },
          { name: 'motDePasse', label: 'Mot de passe', type: 'password', value: '', help: c.motDePasseDefini ? 'Un mot de passe est enregistré. Laisser vide pour le conserver.' : 'Jamais relu après enregistrement.' },
          { name: 'expediteur', label: 'Adresse d’expéditeur', type: 'email', required: true, value: v0.expediteur || '' },
          { name: 'nom', label: 'Nom affiché de l’expéditeur', value: v0.nom || '' },
          { name: 'repondreA', label: 'Répondre à (adresse)', type: 'email', value: v0.repondreA || '', help: 'Les réponses des destinataires iront à cette adresse (en-tête Reply-To).' },
          { name: 'repondreNom', label: 'Répondre à (nom)', value: v0.repondreNom || '' },
          { name: 'verifierCertificat', label: 'Vérifier le certificat du serveur', type: 'checkbox', col: 'full', value: c.verifierCertificat !== false },
        ], {});
        hote.appendChild(U.card('Serveur de courriel', el('div', null, [
          f,
          el('div.mt-4', null, K.commande('Enregistrer la messagerie', {
            variant: 'primary', icon: 'save',
            onclick: function () {
              var v = f.collect();
              if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
              appeler('enregistrer', v).then(function (n) {
                S.log('Modification', 'CFG', 'Messagerie (SMTP)', v.serveur, null, { serveur: v.serveur, port: v.port, chiffrement: v.chiffrement, motDePasse: v.motDePasse ? 'changé' : 'inchangé' });
                U.toast('Messagerie enregistrée. Le dernier test n’est plus valable : refaire un test d’envoi.', { type: 'success' });
                dernier = null; peindre(n);
              }).catch(function (e) { U.toast(e.message, { type: 'error' }); });
            },
          })),
        ])));

        var ft = U.form([{ name: 'destinataire', label: 'Adresse de test', type: 'email', required: true, col: 'full', value: adresseTest, help: 'Un message de test y sera envoyé avec les réglages ci-dessus, enregistrés ou non.' }], {});
        var resultat = el('div', { 'data-testid': 'resultat-test-smtp' });
        if (dernier) resultat.appendChild(rendreEtapes(dernier));
        else if (c.testeOk !== null && c.testeOk !== undefined) resultat.appendChild(el('p.text-sm.text-slate-600', { text: 'Dernier test (' + C.dateFR(String(c.testeLe).slice(0, 10)) + ') : ' + (c.testeOk ? 'réussi.' : 'échoué à l’étape « ' + (ETAPES[c.testeEchec] || c.testeEchec) + ' ».') }));
        hote.appendChild(U.card('Test d’envoi', el('div.space-y-3', null, [
          ft,
          K.commande('Envoyer un message de test', {
            variant: 'primary', icon: 'send',
            onclick: function () {
              var v = f.collect(), t = ft.collect();
              if (!v || !t) { U.toast('Renseigner les réglages du serveur et l’adresse de test.', { type: 'error' }); return; }
              adresseTest = t.destinataire;
              C.clear(resultat); resultat.appendChild(el('p.text-sm.text-slate-500', { text: 'Envoi en cours…' }));
              appeler('tester', Object.assign({}, v, { destinataire: t.destinataire })).then(function (r) {
                dernier = r;
                S.log('Test d’envoi', 'CFG', 'Messagerie (SMTP)', v.serveur, null, { ok: r.ok, echec: r.echec });
                appeler('etat').then(function (n) { peindre(n); }).catch(function () { C.clear(resultat); resultat.appendChild(rendreEtapes(r)); });
              }).catch(function (e) { C.clear(resultat); resultat.appendChild(K.note(e.message, { tone: 'danger' })); });
            },
          }),
          resultat,
        ])));
      }

      if (!jeton()) { peindre(null); return null; }
      hote.appendChild(el('p.text-sm.text-slate-500', { text: 'Lecture de la configuration…' }));
      appeler('etat').then(peindre).catch(function (e) { C.clear(hote); hote.appendChild(K.note(e.message, { tone: 'danger' })); });
      return null;
    },
  });

  /* ==========================================================================
   * PASSERELLE SMS ET TEST D'ENVOI
   * --------------------------------------------------------------------------
   * Twilio par défaut, Vonage en second (décision de la Direction du 07/11/2026). L'écran règle la passerelle et son bouton « Tester l'envoi »
   * envoie VRAIMENT un message de contrôle (api/sms.php) en montrant la suite d'étapes, ou le refus NOMMÉ (code, motif, geste).
   * Les identifiants du fournisseur sont saisis en ÉCRITURE SEULE : ils partent au serveur, qui les garde chiffrés dans un fichier à part ; l'écran
   * n'affiche que « enregistré ». Ni le magasin exporté, ni le journal, ni l'audit ne les contiennent. Le journal des envois (m13-sms-journal)
   * ne garde que le numéro MASQUÉ, jamais le texte. Sans serveur (navigateur seul), l'écran le dit au lieu de simuler un envoi.
   * La Direction LIT cet écran sans le modifier : la commande d'écriture est ABSENTE de son profil, le formulaire aussi.
   * ========================================================================== */
  global.SIGH.screen('cfg-sms', {
    title: 'Passerelle SMS',
    description: 'Fournisseur de SMS de la clinique (Twilio ou Vonage), plafond, heures calmes et test d’envoi : les patients, et le personnel qui y consent, reçoivent des SMS.',
    regle: 'Les <strong>identifiants du fournisseur ne sont jamais relus</strong> : l’écran affiche « enregistré », le magasin exporté et le journal ne les contiennent pas. Le test envoie un <strong>vrai message</strong> et nomme le refus s’il échoue. Un message accepté par le fournisseur n’est pas un message reçu.',
    render: function (root) {
      var hote = el('div.space-y-4');
      root.appendChild(hote);
      var peutEcrire = !!K.droits().editer;
      function jeton() { return S.jetonServeur ? S.jetonServeur() : null; }
      function racine() { return (document.documentElement.getAttribute('data-root')) || ''; }
      function appeler(action, corps) {
        var get = !corps;
        return global.fetch(racine() + 'api/sms.php' + (get ? '?action=' + action : ''), {
          method: get ? 'GET' : 'POST',
          headers: { 'Content-Type': 'application/json', 'X-Sigh-Jeton': jeton() || '' },
          body: get ? undefined : JSON.stringify(Object.assign({ action: action }, corps)),
        }).then(function (r) { return r.json().then(function (o) { if (!r.ok && !o.etapes) throw new Error(o.motif || o.detail || o.erreur || String(r.status)); return o; }); });
      }
      var ETAPES = { motif: 'Motif', configuration: 'Configuration', numero: 'Numéro', texte: 'Texte', plafond: 'Plafond du jour', heures_calmes: 'Heures calmes', fournisseur: 'Fournisseur' };
      var NOMS = { twilio: 'Twilio', vonage: 'Vonage' };
      var SECRETS = { twilioSid: 'Account SID Twilio', twilioToken: 'Jeton d’authentification Twilio', vonageCle: 'Clé API Vonage', vonageSecret: 'Secret API Vonage' };
      var dernier = null, numeroTest = '';

      function journaliser(r) {
        try {
          if (r && r.entree) S.collection('messagesSms', { module: 'M13', entite: 'message SMS', prefix: 'SMS' }).insert(r.entree);
          S.log('Test d’envoi', 'CFG', 'Passerelle SMS', r.fournisseur, null, { statut: r.statut, code: r.code, a: r.numeroMasque });
        } catch (e) { console.error('[SIGH] journal SMS :', e); }
      }

      function rendreEtapes(r) {
        var liste = el('ol.space-y-1.text-sm', { 'data-testid': 'etapes-sms' });
        (r.etapes || []).forEach(function (e) {
          liste.appendChild(el('li.flex.items-start.gap-2', null, [
            el('span.mt-0\\.5.shrink-0.' + (e.ok ? 'text-success-600' : 'text-danger-600'), null, C.icon(e.ok ? 'check-circle-2' : 'x-circle', 'h-4 w-4')),
            el('span', null, [el('strong', { text: (ETAPES[e.etape] || e.etape) + ' : ' }), el('span', { text: e.detail })]),
          ]));
        });
        var bandeau = r.ok
          ? K.note('<strong>Message accepté par le fournisseur.</strong> Identifiant : ' + r.idMessage + '. Numéro ' + r.numeroMasque + '. Accepté ne veut pas dire reçu : vérifier la réception sur le téléphone.', { tone: 'success', icon: 'message-square-more' })
          : K.note('<strong>Refus : ' + r.code + '.</strong> ' + r.motif + '<br><strong>Geste :</strong> ' + r.geste, { tone: 'danger', icon: 'message-square-x' });
        return el('div.space-y-2', { 'data-testid': 'resultat-sms-' + (r.ok ? 'ok' : r.code) }, [bandeau, liste]);
      }

      function peindre(c) {
        C.clear(hote);
        if (!c) { hote.appendChild(K.note('Passerelle indisponible : aucun serveur n’est joint (navigateur seul). L’envoi réel exige le serveur du poste.', { tone: 'warning', icon: 'plug-zap' })); return; }
        var f = null, ft = null;
        hote.appendChild(U.kpiGrid([
          { label: 'Passerelle', value: c.configure ? 'Configurée' : 'Non configurée', icon: 'message-square', tone: c.configure ? 'success' : 'warning' },
          { label: 'Activation', value: c.actif ? 'Active' : 'Désactivée', icon: 'power', tone: c.actif ? 'success' : 'neutral' },
          { label: 'Dernier test', value: c.testeOk === true ? 'Réussi' : (c.testeOk === false ? 'Refusé' : 'Jamais fait'), icon: 'send', tone: c.testeOk === true ? 'success' : (c.testeOk === false ? 'danger' : 'neutral') },
          { label: 'Envois aujourd’hui', value: c.envoyesAujourdhui + ' sur ' + c.plafondJour, icon: 'gauge', tone: c.envoyesAujourdhui >= c.plafondJour ? 'danger' : 'navy' },
        ]));
        hote.appendChild(K.note('<strong>Couverture du Bénin et expéditeur : déclarés par la Direction, à confirmer chez le fournisseur.</strong> Aucun document du dépôt ne dit si l’identifiant alphanumérique est accepté au Bénin, ni le coût d’un message. Seuls les <strong>patients</strong> reçoivent des SMS ; les alertes du personnel passent par la cloche et le son du poste.', { tone: 'info', icon: 'info' }));

        var secretsEtat = el('ul.space-y-1.text-sm');
        Object.keys(SECRETS).forEach(function (k) {
          secretsEtat.appendChild(el('li', null, [el('strong', { text: SECRETS[k] + ' : ' }), el('span', { text: c.secretsDefinis[k] ? 'enregistré' : 'non défini' })]));
        });

        if (!peutEcrire) {
          hote.appendChild(U.card('Réglages de la passerelle', el('div.space-y-3', null, [
            U.descList([
              ['Fournisseur', NOMS[c.fournisseur] || c.fournisseur],
              ['Expéditeur', c.expediteur || c.serviceSid || 'Non renseigné'],
              ['Plafond par jour', String(c.plafondJour)],
              ['Heures calmes', 'de ' + c.calmeDebut + ' h à ' + c.calmeFin + ' h (heure du Bénin)'],
            ]),
            secretsEtat,
          ])));
          return;
        }

        f = U.form([
          { name: 'fournisseur', label: 'Fournisseur', type: 'select', required: true, col: 'third', value: c.fournisseur || 'twilio', search: false,
            options: [{ value: 'twilio', label: 'Twilio (par défaut)' }, { value: 'vonage', label: 'Vonage' }] },
          { name: 'plafondJour', label: 'Plafond par jour', type: 'number', min: 1, required: true, col: 'third', value: c.plafondJour, help: 'Au-delà, le refus PLAFOND_ATTEINT est rendu.' },
          { name: 'actif', label: 'Passerelle active', type: 'checkbox', col: 'third', value: !!c.actif, help: 'Désactivée, seul le test envoie.' },
          { name: 'twilioSid', label: SECRETS.twilioSid, type: 'password', condition: { controle: 'fournisseur', quand: ['twilio'] }, value: '', help: c.secretsDefinis.twilioSid ? 'Enregistré. Laisser vide pour le conserver.' : 'Jamais relu après enregistrement.' },
          { name: 'twilioToken', label: SECRETS.twilioToken, type: 'password', condition: { controle: 'fournisseur', quand: ['twilio'] }, value: '', help: c.secretsDefinis.twilioToken ? 'Enregistré. Laisser vide pour le conserver.' : 'Jamais relu après enregistrement.' },
          { name: 'serviceSid', label: 'Messaging Service SID Twilio (facultatif)', condition: { controle: 'fournisseur', quand: ['twilio'] }, value: c.serviceSid || '', help: 'Commence par MG. S’il est renseigné, il remplace l’expéditeur.' },
          { name: 'vonageCle', label: SECRETS.vonageCle, type: 'password', condition: { controle: 'fournisseur', quand: ['vonage'] }, value: '', help: c.secretsDefinis.vonageCle ? 'Enregistrée. Laisser vide pour la conserver.' : 'Jamais relue après enregistrement.' },
          { name: 'vonageSecret', label: SECRETS.vonageSecret, type: 'password', condition: { controle: 'fournisseur', quand: ['vonage'] }, value: '', help: c.secretsDefinis.vonageSecret ? 'Enregistré. Laisser vide pour le conserver.' : 'Jamais relu après enregistrement.' },
          { name: 'expediteur', label: 'Expéditeur', col: 'full', value: c.expediteur || '', help: 'Numéro au format +229… acheté chez le fournisseur, ou identifiant de 1 à 11 caractères avec une lettre (à confirmer pour le Bénin).' },
          { name: 'calmeDebut', label: 'Début des heures calmes (heure)', type: 'number', min: 0, col: 'third', value: c.calmeDebut, help: 'Proposition de la Direction : 21 h.' },
          { name: 'calmeFin', label: 'Fin des heures calmes (heure)', type: 'number', min: 0, col: 'third', value: c.calmeFin, help: 'Proposition de la Direction : 7 h. Un message non urgent attend cette heure.' },
        ], {});
        hote.appendChild(U.card('Réglages de la passerelle', el('div', null, [
          f,
          el('div.mt-3', null, secretsEtat),
          el('div.mt-4', null, K.commande('Enregistrer la passerelle', {
            variant: 'primary', icon: 'save',
            onclick: function () {
              var v = f.collect();
              if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
              appeler('enregistrer', v).then(function (n) {
                S.log('Modification', 'CFG', 'Passerelle SMS', v.fournisseur, null, { fournisseur: v.fournisseur, actif: !!v.actif, identifiants: 'jamais journalisés' });
                U.toast('Passerelle enregistrée. Le dernier test n’est plus valable : refaire un test d’envoi.', { type: 'success' });
                dernier = null; peindre(n);
              }).catch(function (e) { U.toast(e.message, { type: 'error' }); });
            },
          })),
        ])));

        ft = U.form([{ name: 'destinataire', label: 'Numéro de test (format international)', required: true, col: 'full', value: numeroTest, help: 'Un message de contrôle y sera envoyé avec les réglages ci-dessus, enregistrés ou non. Le numéro n’est pas conservé : le journal n’en garde que les quatre derniers chiffres.' }], {});
        var resultat = el('div', { 'data-testid': 'resultat-test-sms' });
        if (dernier) resultat.appendChild(rendreEtapes(dernier));
        else if (c.testeOk !== null && c.testeOk !== undefined) resultat.appendChild(el('p.text-sm.text-slate-600', { text: 'Dernier test (' + C.dateFR(String(c.testeLe).slice(0, 10)) + ') : ' + (c.testeOk ? 'accepté par le fournisseur.' : 'refusé (' + c.testeCode + ').') }));
        hote.appendChild(U.card('Test d’envoi', el('div.space-y-3', null, [
          ft,
          K.commande('Tester l’envoi', {
            variant: 'primary', icon: 'send',
            onclick: function () {
              var v = f.collect(), t = ft.collect();
              if (!v || !t) { U.toast('Renseigner les réglages de la passerelle et le numéro de test.', { type: 'error' }); return; }
              numeroTest = t.destinataire;
              C.clear(resultat); resultat.appendChild(el('p.text-sm.text-slate-500', { text: 'Envoi en cours…' }));
              appeler('tester', Object.assign({}, v, { destinataire: t.destinataire })).then(function (r) {
                if (!r.etapes) { C.clear(resultat); resultat.appendChild(K.note(r.motif || r.detail, { tone: 'danger' })); return; }
                dernier = r;
                journaliser(r);
                appeler('etat').then(function (n) { peindre(n); }).catch(function () { C.clear(resultat); resultat.appendChild(rendreEtapes(r)); });
              }).catch(function (e) { C.clear(resultat); resultat.appendChild(K.note(e.message, { tone: 'danger' })); });
            },
          }),
          resultat,
        ])));
      }

      if (!jeton()) { peindre(null); return null; }
      hote.appendChild(el('p.text-sm.text-slate-500', { text: 'Lecture de la configuration…' }));
      appeler('etat').then(peindre).catch(function (e) { C.clear(hote); hote.appendChild(K.note(e.message, { tone: 'danger' })); });
      return null;
    },
  });

  /* ==========================================================================
   * VALIDATIONS DE L'AIB (parité CBG, 29/11/2026) : le barème, la base de la retenue sur les factures fournisseurs, le branchement de l'IFU et les comptes de l'AIB. Chaque validation est une
   * VERSION DATÉE de `parametresAib` (décideur, date de la décision, date d'effet, motif obligatoires). L'écran est porté au poste Flutter ; la maquette n'en tient pas un second exemplaire.
   * ======================================================================== */
  global.SIGH.screen('cfg-validations-aib', {
    title: 'Validations de l’AIB',
    description: 'Quatre validations : le barème de l’AIB, la base de la retenue sur les factures fournisseurs, le branchement de l’IFU de l’acheteur, les comptes de l’AIB.',
    regle: 'Rien n’est écrasé : chaque validation ajoute une <strong>version datée</strong> (décideur, date de la décision, date d’effet, motif), journalisée. Le barème et ses taux restent ceux de l’écran « Barème de l’AIB ».',
    render: function (root) {
      root.appendChild(K.note('<strong>Écran porté au poste.</strong> Les validations de l’AIB (base, branchement de l’IFU, comptes) s’enregistrent au poste de la clinique ; le barème se règle à l’écran « Barème de l’AIB ».', { tone: 'info', icon: 'info' }));
      return null;
    },
  });

  /* ==========================================================================
   * BARÈME DE L'AIB PAR SITUATION DE L'ACHETEUR (Direction, 09/11/2026, lot A1)
   * --------------------------------------------------------------------------
   * L'écran ne contient AUCUN taux, AUCUNE date, AUCUN code de situation : il montre et écrit les collections `situationsAib` et `baremeAib`,
   * que le moteur (`SIGH.baremeAib`, parcours.js) lit. Une version ne se réécrit jamais : « Corriger » en crée une nouvelle à une date
   * d'effet postérieure et ferme la précédente à la veille ; « Retirer » archive (RG-14). Les commandes d'écriture sont ABSENTES sans le
   * droit (comptable, DAF, administrateur écrivent ; la Direction lit) ; le moteur refait le contrôle.
   * ======================================================================== */
  global.SIGH.screen('cfg-bareme-aib', {
    title: 'Barème de l’AIB',
    description: 'Taux de l’acompte sur impôt assis sur les bénéfices par situation de l’acheteur, daté, versionné et modifiable sans toucher au code.',
    regle: 'Chaque taux est une <strong>version datée</strong> d’une situation de l’acheteur (IFU actif, sans IFU actif, prestation de service, ou toute situation ajoutée ici). '
      + 'La fenêtre « Facture normalisée » de la caisse en tire son taux par défaut et ses choix ; la vente garde le taux et la version sous lesquels elle est émise. '
      + 'Une version ne se réécrit pas : la corriger en crée une nouvelle et ferme la précédente à la veille. Un taux sans version est refusé en le nommant, jamais rendu à zéro. '
      + 'L’onglet « Réglages » tient la charge des 5 % (non arrêtée : texte officiel manquant) et le branchement différé sur les achats, désactivé par défaut ; l’onglet « Achats à écrire » liste sans écrire tant qu’il l’est.',
    actions: function () { return []; },
    render: function (root) {
      var B = global.SIGH.baremeAib;
      var colV = S.collection('baremeAib', { module: 'CFG', entite: 'version du barème de l’AIB', prefix: 'BAI' });
      var colS = S.collection('situationsAib', { module: 'CFG', entite: 'situation de l’acheteur (AIB)', prefix: 'SAI' });
      function colReglages() { return S.collection('reglagesAib', { module: 'CFG', entite: 'réglage de l’AIB', prefix: 'RAI' }); }
      /* Déclarés AVANT le premier rendu : une affectation placée après l'appel de dessiner() serait lue sur undefined (piège du dépôt). */
      var RG = global.SIGH.reglagesAib;
      var periodeAchats = { du: null, au: null };
      dessiner();
      return null;

      function aujourdhui() { return C.iso(C.aujourdhui()); }
      function libelleSituation(code) {
        var x = colS.all().filter(function (r) { return r.code === code; })[0];
        return x ? x.libelle : code;
      }
      function etatVersion(v) {
        var a = aujourdhui();
        if (String(v.dateEffet) > a) return { id: 'avenir', label: 'À venir', tone: 'info' };
        if (v.dateFin && String(v.dateFin) < a) return { id: 'cloturee', label: 'Clôturée', tone: 'neutral' };
        return { id: 'envigueur', label: 'En vigueur', tone: 'success' };
      }
      function refuser(r) { U.toast(r.code + ' : ' + r.motif, { type: 'error', detail: r.geste, duration: 12000 }); }

      /* Le formulaire d'une version : une nouvelle version (situation libre) ou la correction d'une version existante (situation figée, taux proposé). */
      function formulaireVersion(base) {
        var sits = B.situations('tous');
        var dernieres = base ? B.versionsDe(base.situation) : [];
        var minimum = dernieres.length ? C.iso(C.addDays(dernieres[dernieres.length - 1].dateEffet, 1)) : aujourdhui();
        var defauts = base
          ? { situation: base.situation, taux: base.taux, dateEffet: minimum > aujourdhui() ? minimum : aujourdhui() > minimum ? aujourdhui() : minimum, source: '', motif: '' }
          : { situation: sits[0] ? sits[0].code : '', dateEffet: aujourdhui() };
        var f = U.form([
          { name: 'situation', label: 'Situation de l’acheteur', type: 'select', required: true, disabled: !!base,
            options: sits.map(function (x) { return { value: x.code, label: x.libelle }; }) },
          { name: 'taux', label: 'Taux (%)', type: 'number', required: true, min: 0, max: 100, step: 1, help: 'Pourcentage entier : la maquette calcule en montants entiers.' },
          { name: 'dateEffet', label: 'Date d’effet', type: 'date', required: true, help: 'Postérieure à la version la plus récente de la situation, qui sera fermée à la veille.' },
          { name: 'source', label: 'Source du taux', type: 'textarea', rows: 2, required: true, col: 'full', help: 'Le texte, la décision ou la déclaration d’où vient le taux. On n’invente pas un taux.' },
          { name: 'motif', label: 'Motif', type: 'textarea', rows: 2, required: true, col: 'full' },
        ], defauts);
        var m = U.modal({
          title: base ? 'Corriger : nouvelle version de « ' + libelleSituation(base.situation) + ' »' : 'Nouvelle version du barème',
          subtitle: (K.peutValider('bareme_aib') ? 'La version est arrêtée à l’enregistrement (profil de validation) ; ' : 'La version naît « à valider » ; ') + 'elle ferme la précédente de la même situation à la veille de sa date d’effet.',
          size: 'lg', body: f,
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Enregistrer la version', { variant: 'primary', icon: 'save', onclick: function () {
              var v = f.collect();
              if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
              var r = B.nouvelleVersion(v);
              if (!r.ok) { refuser(r); return; }
              m.close(); dessiner();
              U.toast('Version enregistrée : ' + r.taux + ' % à compter du ' + C.dateFR(r.dateEffet) + (r.enAttenteDeValidation ? ' (à valider).' : ' (arrêtée).'), {
                type: 'success', detail: r.precedenteFermeeLe ? 'La version précédente est fermée le ' + C.dateFR(r.precedenteFermeeLe) + '.' : null,
              });
            } }),
          ],
        });
      }
      function retirer(v) {
        U.confirm({
          title: 'Retirer cette version ?',
          message: 'La version <strong>' + v.taux + ' %</strong> de « ' + libelleSituation(v.situation) + ' » (à compter du ' + C.dateFR(v.dateEffet) + ') est archivée, jamais supprimée. '
            + 'Si elle était la plus récente, la version précédente est rouverte.',
          confirmLabel: 'Retirer', danger: true, requireMotif: true,
        }).then(function (r) {
          if (!r) return;
          var res = B.retirerVersion(v.id, r.motif);
          if (!res.ok) { refuser(res); return; }
          dessiner();
          U.toast('Version retirée.', { type: 'success', undo: function () { if (res.undo) res.undo(); dessiner(); }, undoMessage: 'Retrait annulé.' });
        });
      }
      function detailVersion(v) {
        var historique = B.versionsDe(v.situation).map(function (x) {
          return [C.dateFR(x.dateEffet) + (x.dateFin ? ' au ' + C.dateFR(x.dateFin) : ' et après'), x.taux + ' %' + (x.id === v.id ? ' (cette version)' : '')];
        });
        U.drawer({
          title: libelleSituation(v.situation) + ' : ' + v.taux + ' %', subtitle: 'Version du ' + C.dateFR(v.dateEffet), width: 'max-w-xl',
          body: el('div.space-y-4', null, [
            U.descList([
              ['Situation', libelleSituation(v.situation)], ['Taux', v.taux + ' %'],
              ['Date d’effet', C.dateFR(v.dateEffet)], ['Date de fin', v.dateFin ? C.dateFR(v.dateFin) : 'Ouverte'],
              ['État', etatVersion(v).label], ['Arrêtée', v.aValider === true ? 'Non, proposition à valider' : 'Oui' + (v.valideLe ? ' (' + C.dateFR(String(v.valideLe).slice(0, 10)) + ', ' + (v.validePar || '') + ')' : '')],
              ['Source', v.source || 'Non renseignée'], ['Motif', v.motif || 'Non renseigné'],
              ['Créée', (v.creeLe ? C.dateFR(v.creeLe) : '') + (v.creePar ? ' par ' + v.creePar : '')],
            ]),
            U.card('Versions de cette situation', K.miniTable(['Période', 'Taux'], historique)),
          ]),
        });
      }

      /* --- Les réglages de l'AIB (lot L2) : charge des 5 %, branchement sur les achats, comptes. Une version ne se réécrit pas : « Modifier » en crée une. --- */
      function libelleValeur(def, valeur) {
        if (valeur == null || valeur === '') return 'Non choisi';
        if (def.type === 'choix') return (def.valeurs.filter(function (x) { return x.value === valeur; })[0] || {}).label || valeur;
        var cpt = S.collection('comptes').active().filter(function (c) { return String(c.num) === String(valeur); })[0];
        return valeur + (cpt ? ' : ' + cpt.libelle : '');
      }
      function formulaireReglage(def, courant) {
        var options = def.type === 'choix' ? def.valeurs
          : S.collection('comptes').active().slice().sort(function (a, b) { return String(a.num).localeCompare(String(b.num)); })
            .map(function (c) { return { value: String(c.num), label: c.num + ' : ' + c.libelle }; });
        var f = U.form([
          { name: 'valeur', label: def.libelle, type: 'select', required: true, col: 'full', options: options, help: def.aide },
          { name: 'dateEffet', label: 'Date d’effet', type: 'date', required: true, help: 'Postérieure à la version la plus récente, qui sera fermée à la veille.' },
          { name: 'motif', label: 'Motif', type: 'textarea', rows: 2, required: true, col: 'full', help: 'Obligatoire : il est porté au journal avec l’état, la date et l’auteur.' },
          { name: 'source', label: 'Source (facultative)', type: 'textarea', rows: 2, col: 'full', help: 'Le texte, la décision ou l’avis dont le réglage découle, quand il existe.' },
        ], { valeur: courant && courant.ok ? String(courant.valeur) : (options[0] ? options[0].value : ''), dateEffet: aujourdhui() });
        var m = U.modal({
          title: 'Réglage : ' + def.libelle,
          subtitle: (K.peutValider('bareme_aib') ? 'La version est arrêtée à l’enregistrement (profil de validation) : date, auteur et motif sont portés. ' : 'La version naît « à valider ». ')
            + 'Elle ferme la précédente à la veille de sa date d’effet.',
          size: 'lg', body: f,
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Enregistrer la version', { variant: 'primary', icon: 'save', onclick: function () {
              var v = f.collect();
              if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
              var r = RG.definir({ cle: def.cle, valeur: v.valeur, dateEffet: v.dateEffet, motif: v.motif, source: v.source });
              if (!r.ok) { refuser(r); return; }
              m.close(); dessiner();
              U.toast('Réglage enregistré : ' + libelleValeur(def, r.valeur) + ' à compter du ' + C.dateFR(r.dateEffet) + (r.enAttenteDeValidation ? ' (à valider).' : ' (arrêté).'), { type: 'success' });
            } }),
          ],
        });
      }
      function detailReglage(def, v) {
        var historique = RG.versionsDe(def.cle).map(function (x) {
          return [C.dateFR(x.dateEffet) + (x.dateFin ? ' au ' + C.dateFR(x.dateFin) : ' et après'), libelleValeur(def, x.valeur) + (x.id === v.id ? ' (cette version)' : '')];
        });
        U.drawer({
          title: def.libelle, subtitle: 'Version du ' + C.dateFR(v.dateEffet), width: 'max-w-xl',
          body: el('div.space-y-4', null, [
            U.descList([
              ['Valeur', libelleValeur(def, v.valeur)], ['Date d’effet', C.dateFR(v.dateEffet)], ['Date de fin', v.dateFin ? C.dateFR(v.dateFin) : 'Ouverte'],
              ['État', v.aValider === true ? 'À valider : réglage non arrêté' : 'Arrêté'],
              ['Arrêté le', v.valideLe ? C.dateFR(String(v.valideLe).slice(0, 10)) : '—'], ['Arrêté par', v.validePar ? v.validePar + (v.valideRole ? ' (' + v.valideRole + ')' : '') : '—'],
              ['Motif', v.motif || 'Non renseigné'], ['Source', v.source || 'Non renseignée'],
              ['Créée', (v.creeLe ? C.dateFR(v.creeLe) : '') + (v.creePar ? ' par ' + v.creePar : '')],
            ]),
            U.card('Versions de ce réglage', K.miniTable(['Période', 'Valeur'], historique)),
          ]),
        });
      }
      function ongletReglages() {
        var def0 = RG.definitions();
        var charge = RG.charge();
        var br = RG.branchement();
        var lignes = def0.map(function (def) {
          var r = RG.aLaDate(def.cle);
          var rec = r.ok ? S.collection('reglagesAib').get(r.versionId) : null;
          return { def: def, r: r, rec: rec };
        });
        return el('div.space-y-3', null, [
          K.note('<strong>Qui supporte les 5 % : réglage non arrêté.</strong> Le texte officiel manque. Par défaut la clinique supporte le prélèvement (décision de la Direction). '
            + 'Aucun effet comptable n’en découle : la valeur à la date est portée par chaque vente et listée aux achats, l’AIB reste affiché comme un acompte imputable, sans écriture.', { tone: charge.ok && charge.arrete ? 'info' : 'warning', icon: 'scale' }),
          K.note('<strong>Branchement sur les achats : ' + (br.actif ? 'actif' : 'désactivé') + '.</strong> ' + (br.actif ? 'Le moteur écrit ce qui est listé à l’onglet « Achats à écrire ».'
            : 'Le moteur liste ce qu’il faudrait écrire et n’écrit rien. L’activation exige les deux comptes et la charge arrêtés, et un motif.'), { tone: br.actif ? 'success' : 'info', icon: 'plug' }),
          U.dataTable({
            title: 'Réglages de l’AIB', rows: lignes, pageSize: 10, exportName: 'reglages-aib', searchable: false,
            onRowClick: function (l) { if (l.rec) detailReglage(l.def, l.rec); },
            columns: [
              { key: 'libelle', label: 'Réglage', render: function (l) { return el('span.font-medium.text-slate-800', { text: l.def.libelle }); } },
              { key: 'valeur', label: 'Valeur en vigueur', render: function (l) { return l.r.ok ? el('span.font-semibold', { text: libelleValeur(l.def, l.r.valeur) }) : U.badge('Non choisi', 'warning'); } },
              { key: 'depuis', label: 'Depuis', render: function (l) { return l.r.ok ? C.dateFR(l.r.dateEffet) : '—'; } },
              { key: 'etat', label: 'État', render: function (l) { return l.rec ? (K.badgeValidation('bareme_aib', l.rec.id) || U.badge('À valider', 'warning')) : U.badge('Sans version', 'neutral'); } },
              { key: 'valide', label: 'Arrêté le (par)', render: function (l) { return l.rec && l.rec.valideLe ? C.dateFR(String(l.rec.valideLe).slice(0, 10)) + (l.rec.validePar ? ' (' + l.rec.validePar + ')' : '') : '—'; } },
              { key: 'motif', label: 'Motif', render: function (l) { return el('span.text-xs.text-slate-500', { text: l.rec ? String(l.rec.motif || '').slice(0, 90) : '' }); } },
            ],
            rowActions: function (l) {
              return [
                l.rec ? K.iconBtn('eye', 'Consulter', function () { detailReglage(l.def, l.rec); }) : null,
                l.rec ? K.boutonValider('bareme_aib', l.rec.id, { size: 'sm', moduleCode: 'CFG', apres: dessiner }) : null,
                K.commandeIcone('pencil', 'Modifier : nouvelle version', function () { formulaireReglage(l.def, l.r); }, { moduleCode: 'CFG' }),
              ].filter(Boolean);
            },
          }),
        ]);
      }
      function ongletAchats() {
        var ap = RG.achatsAEcrire(periodeAchats);
        var f = U.form([
          { name: 'du', label: 'Factures du', type: 'date', col: 'third', value: ap.du },
          { name: 'au', label: 'au', type: 'date', col: 'third', value: ap.au },
        ], {});
        var lignes = ap.lignes;
        var tableau = U.dataTable({
          title: 'Ce que le branchement écrirait', rows: lignes, pageSize: 15, exportName: 'aib-achats', searchable: true,
          emptyMessage: 'Aucune facture fournisseur sur la période.',
          columns: [
            { key: 'reference', label: 'Facture', render: function (l) { return el('span.font-mono.text-xs', { text: l.reference }); } },
            { key: 'date', label: 'Date', render: function (l) { return C.dateFR(l.date); } },
            { key: 'fournisseur', label: 'Fournisseur' },
            { key: 'ifu', label: 'IFU', render: function (l) { return l.ifu ? el('span.font-mono.text-xs', { text: l.ifu }) : '—'; } },
            { key: 'situation', label: 'Situation', render: function (l) { return l.refus ? U.badge(l.refus, 'warning') : libelleSituation(l.situation); } },
            { key: 'taux', label: 'Taux', align: 'right', render: function (l) { return l.refus ? '—' : l.taux + ' %'; } },
            { key: 'base', label: 'Base', align: 'right', render: function (l) { return C.money(l.base, false); } },
            { key: 'aib', label: 'AIB', align: 'right', render: function (l) { return l.refus ? '—' : C.money(l.aib, false); } },
            { key: 'supporte', label: 'Supporté par', render: function (l) { return l.supporte ? (l.supporte === 'clinique' ? 'La clinique' : 'L’acheteur') + (l.chargeArretee ? '' : ' (non arrêté)') : '—'; } },
            { key: 'ecrite', label: 'Pièce', render: function (l) { return l.ecriteSous ? U.badge(l.ecriteSous, 'success') : el('span.text-xs.text-slate-400', { text: 'Non écrite' }); } },
          ],
        });
        return el('div.space-y-3', null, [
          K.note(ap.message, { tone: ap.ecrire ? 'success' : 'warning', icon: ap.ecrire ? 'check-circle-2' : 'info' }),
          K.note('Base : le montant facturé (la fiche fournisseur ne distingue pas le hors taxes). Situation du fournisseur d’après son IFU ; un fournisseur sans IFU relève de la situation « sans IFU actif ». Une ligne sans taux au barème porte son refus et n’a pas de montant.', { tone: 'info', icon: 'info' }),
          f,
          el('div.flex.gap-2', null, [
            K.btn('Actualiser la période', { icon: 'refresh-cw', onclick: function () { var v = f.collect(); if (v) { periodeAchats = { du: v.du || null, au: v.au || null }; dessiner(); } } }),
            ap.ecrire ? K.commande('Écrire ' + C.num(ap.aEcrire) + ' pièce(s) en brouillon', { variant: 'primary', icon: 'pen-line', moduleCode: 'CFG', onclick: function () {
              var r = RG.ecrireAchats(periodeAchats);
              if (!r.ok) { refuser(r); return; }
              dessiner(); U.toast(C.num(r.pieces.length) + ' pièce(s) posée(s) en brouillon, équilibrées.', { type: 'success' });
            } }) : null,
          ].filter(Boolean)),
          tableau,
        ]);
      }


      /* --- Imputations (lot FISC-2, Direction, 16/11/2026) : l'AIB s'impute OPÉRATION PAR OPÉRATION, par le comptable. Le logiciel propose le taux du barème à la date de l'opération, il ne décide jamais. --- */
      function ongletImputations() {
        var IA = global.SIGH.imputationAib;
        var lignes = IA.liste().sort(function (a, b) { return String(b.dateOperation).localeCompare(String(a.dateOperation)); });
        var libOp = function (v) { var o = IA.OPERATIONS.filter(function (x) { return x.value === v; })[0]; return o ? o.label : v; };
        function formulaireImputation() {
          var comptes = S.collection('comptes').active().slice().sort(function (a, b) { return String(a.num).localeCompare(String(b.num)); })
            .map(function (c) { return { value: String(c.num), label: c.num + ' ' + c.libelle }; });
          var f = U.form([
            { name: 'operation', label: 'Opération', type: 'select', required: true, col: 'full', value: '', options: [{ value: '', label: '— choisir —' }].concat(IA.OPERATIONS) },
            { name: 'reference', label: 'Référence de la pièce', required: true, help: 'Facture, règlement ou relevé auquel l’imputation se rattache.' },
            { name: 'tiers', label: 'Tiers (fournisseur, prescripteur, prestataire, assureur)' },
            { name: 'dateOperation', label: 'Date de l’opération', type: 'date', required: true, value: aujourdhui() },
            { name: 'base', label: 'Base hors taxes (FCFA)', type: 'money', required: true, min: 1 },
            { name: 'appliquer', label: 'Appliquer l’AIB à cette opération ?', type: 'select', required: true, col: 'full', value: '',
              options: [{ value: '', label: '— à décider par le comptable —' }, { value: 'oui', label: 'Oui, appliquer' }, { value: 'non', label: 'Non, ne pas appliquer' }],
              help: 'Le logiciel ne décide jamais : il propose un taux, vous répondez.' },
            { name: 'situation', label: 'Ligne du barème', type: 'select', col: 'full', value: '', options: [{ value: '', label: '— choisir (si appliqué) —' }].concat(B.situations('tous').map(function (x) { return { value: x.code, label: x.libelle }; })),
              condition: { controle: 'appliquer', quand: ['oui'] } },
            { name: 'taux', label: 'Taux retenu (%)', type: 'number', min: 0, max: 100, step: 1, col: 'third', condition: { controle: 'appliquer', quand: ['oui'] } },
            { name: 'compte', label: 'Compte d’imputation', type: 'select', col: 'full', value: '', options: [{ value: '', label: '— choisir (aucun présélectionné) —' }].concat(comptes),
              condition: { controle: 'appliquer', quand: ['oui'] } },
            { name: 'motif', label: 'Motif', type: 'textarea', rows: 2, col: 'full', help: 'Obligatoire pour ne pas appliquer, ou si le taux retenu n’est pas celui du barème à la date de l’opération.' },
          ], {});
          var proposition = el('p.text-xs.text-slate-600', { 'data-proposition': '' });
          function proposer() {
            var c = f.controls, sit = c.situation && c.situation.value, d = c.dateOperation && c.dateOperation.value;
            if (!sit || !d) { proposition.textContent = 'Choisir la ligne et la date pour voir la proposition du barème.'; return; }
            var r = IA.proposer({ situation: sit, date: d });
            proposition.textContent = r.ok ? 'Proposition du barème au ' + C.dateFR(d) + ' : ' + r.taux + ' %' + (r.arrete ? '' : ' (version pas encore arrêtée)') + '. Le taux retenu reste le vôtre.'
              : 'Aucune proposition : ' + r.motif;
          }
          ['situation', 'dateOperation'].forEach(function (n) { if (f.controls[n]) { f.controls[n].addEventListener('change', proposer); f.controls[n].addEventListener('input', proposer); } });
          proposer();
          var m = U.modal({
            title: 'Imputer l’AIB d’une opération', size: 'lg',
            body: el('div.space-y-3', null, [
              K.note('Appliquer ou non, quelle ligne, quel taux, quel compte : <strong>le comptable décide, opération par opération</strong>. Le taux du barème à la date de l’opération est une proposition. L’imputation est signée et journalisée ; elle n’écrit aucune écriture comptable.', { tone: 'info', icon: 'scale' }),
              f, proposition,
            ]),
            footer: [
              K.btn('Annuler', { onclick: function () { m.close(); } }),
              K.commande('Enregistrer l’imputation', { variant: 'primary', icon: 'check', moduleCode: 'M12', onclick: function () {
                var v = f.collect();
                if (!v) { U.toast('Le formulaire comporte des erreurs.', { type: 'error' }); return; }
                var r = IA.imputer({ operation: v.operation, reference: v.reference, tiers: v.tiers, dateOperation: v.dateOperation, base: v.base,
                  appliquer: v.appliquer === 'oui' ? true : (v.appliquer === 'non' ? false : undefined), situation: v.situation, taux: v.taux, compte: v.compte, motif: v.motif });
                if (!r.ok) { refuser(r); return; }
                m.close(); U.toast('Imputation enregistrée.', { type: 'success' }); dessiner();
              } }),
            ],
          });
        }
        function annuler(x) {
          U.confirm({ title: 'Annuler l’imputation ' + x.reference, message: 'L’imputation est archivée avec son motif ; l’opération redevient imputable.', confirmLabel: 'Annuler l’imputation', requireMotif: true }).then(function (rep) {
            if (!rep || !String(rep.motif || '').trim()) return;
            var r = IA.annuler(x.id, rep.motif);
            if (!r.ok) { refuser(r); return; }
            dessiner();
          });
        }
        return el('div.space-y-3', null, [
          K.note('<strong>L’AIB s’impute opération par opération, par le comptable.</strong> Achats auprès des fournisseurs, règlements des prescripteurs et des prestataires externes, règlements reçus des assureurs : '
            + 'appliquer ou non, quelle ligne, quel compte, dépend de conditions que le logiciel ne connaît pas. Il propose le taux du barème à la date de l’opération ; il ne décide jamais. '
            + 'Le patient, lui, paie le montant total : sa facture ne porte aucun AIB.', { tone: 'info', icon: 'scale' }),
          U.dataTable({
            title: 'Imputations de l’AIB', rows: lignes, pageSize: 15, exportName: 'imputations-aib', searchable: true,
            emptyMessage: 'Aucune imputation enregistrée.',
            columns: [
              { key: 'dateOperation', label: 'Date', render: function (x) { return C.dateFR(x.dateOperation); } },
              { key: 'operation', label: 'Opération', render: function (x) { return libOp(x.operation); } },
              { key: 'reference', label: 'Référence', render: function (x) { return el('span.font-mono.text-xs', { text: x.reference }); } },
              { key: 'tiers', label: 'Tiers', render: function (x) { return x.tiers || '—'; } },
              { key: 'base', label: 'Base', align: 'right', render: function (x) { return C.money(x.base, false); } },
              { key: 'appliquer', label: 'Décision', render: function (x) { return x.appliquer ? U.badge('Appliqué ' + x.taux + ' %', x.horsProposition ? 'warning' : 'success') : U.badge('Non appliqué', 'neutral'); } },
              { key: 'montant', label: 'AIB', align: 'right', render: function (x) { return x.appliquer ? C.money(x.montant, false) : '—'; } },
              { key: 'compte', label: 'Compte', render: function (x) { return x.compte || '—'; } },
              { key: 'signeePar', label: 'Signée par', render: function (x) { return x.signeePar + ' (' + x.signeeRole + ')'; } },
            ],
            rowActions: function (x) { return [IA.peut() ? K.commandeIcone('undo-2', 'Annuler l’imputation', function () { annuler(x); }, { moduleCode: 'M12', variant: 'ghost' }) : null].filter(Boolean); },
            actions: [IA.peut() ? K.commande('Imputer une opération', { variant: 'primary', size: 'sm', icon: 'plus', moduleCode: 'M12', onclick: formulaireImputation }) : null].filter(Boolean),
          }),
        ]);
      }

      function dessiner() {
        C.clear(root);
        var host = el('div.space-y-4');
        var actives = colV.active();
        var aValider = actives.filter(function (v) { return v.aValider === true; });
        var enVigueur = actives.filter(function (v) { return etatVersion(v).id === 'envigueur'; });
        var droit = K.droits('CFG');
        if (droit.lectureSeule) host.appendChild(K.bandeauLectureSeule(droit));
        if (aValider.length) {
          var bandeau = K.note('<strong>Proposition à valider.</strong> ' + C.num(aValider.length) + ' version(s) du barème ne sont pas encore arrêtées : la source de chaque taux est écrite sur sa fiche, '
            + 'et aucun texte réglementaire n’est au dépôt. La validation appartient à la Direction, au comptable ou à l’administrateur système.', { tone: 'warning', icon: 'clipboard-check' });
          bandeau.setAttribute('data-bareme-bandeau', 'a-valider');
          host.appendChild(bandeau);
        }
        host.appendChild(K.note('<strong>Un IFU saisi est présumé actif.</strong> La maquette ne peut pas interroger la DGI : elle applique la situation « avec IFU » à tout IFU de 13 chiffres et le dit à la caisse.', { tone: 'info', icon: 'shield-question' }));
        host.appendChild(U.kpiGrid([
          { label: 'Situations actives', value: C.num(B.situations('tous').length), icon: 'users', tone: 'navy' },
          { label: 'Versions en vigueur', value: C.num(enVigueur.length), icon: 'percent', tone: 'success', hint: 'À la date du jour' },
          { label: 'Versions en attente de validation', value: C.num(aValider.length), icon: 'clipboard-check', tone: aValider.length ? 'warning' : 'neutral' },
          { label: 'Versions archivées', value: C.num(colV.archived().length), icon: 'archive', tone: 'neutral', hint: 'Restaurables depuis la corbeille' },
        ]));

        var onglets = [
          { id: 'versions', label: 'Barème par version', badge: actives.length, render: function () {
            var lignes = actives.slice().sort(function (a, b) { return String(a.situation).localeCompare(String(b.situation)) || String(b.dateEffet).localeCompare(String(a.dateEffet)); });
            var derniere = {};
            lignes.forEach(function (v) { var l = B.versionsDe(v.situation); derniere[v.id] = l.length && l[l.length - 1].id === v.id; });
            return U.dataTable({
              title: 'Versions du barème', rows: lignes, exportName: 'bareme-aib', pageSize: 20, searchable: true,
              filters: [{ name: 'situation', label: 'Situation', options: B.situations('tous').map(function (x) { return { value: x.code, label: x.libelle }; }) }],
              emptyMessage: 'Aucune version : sans version, la caisse refuse de proposer un taux (AIB_SANS_BAREME).',
              onRowClick: detailVersion,
              columns: [
                { key: 'situation', label: 'Situation', render: function (v) { return el('span.font-medium.text-slate-800', { text: libelleSituation(v.situation) }); } },
                { key: 'taux', label: 'Taux', align: 'right', render: function (v) { return el('span.font-semibold', { text: v.taux + ' %' }); } },
                { key: 'dateEffet', label: 'Du', render: function (v) { return C.dateFR(v.dateEffet); } },
                { key: 'dateFin', label: 'Au', render: function (v) { return v.dateFin ? C.dateFR(v.dateFin) : 'Ouverte'; } },
                { key: 'etat', label: 'État', render: function (v) { var e = etatVersion(v); return U.badge(e.label, e.tone); } },
                { key: 'arrete', label: 'Arrêtée', render: function (v) { return K.badgeValidation('bareme_aib', v.id) || U.badge('À valider', 'warning'); } },
                { key: 'source', label: 'Source', render: function (v) { return el('span.text-xs.text-slate-500', { text: String(v.source || 'Non renseignée').slice(0, 90) }); } },
              ],
              rowActions: function (v) {
                return [
                  K.iconBtn('eye', 'Consulter', function () { detailVersion(v); }),
                  K.boutonValider('bareme_aib', v.id, { size: 'sm', moduleCode: 'CFG', apres: dessiner }),
                  derniere[v.id] ? K.commandeIcone('pencil', 'Corriger : nouvelle version', function () { formulaireVersion(v); }, { moduleCode: 'CFG' }) : null,
                  K.commandeIcone('archive', 'Retirer la version', function () { retirer(v); }, { droit: 'annuler', variant: 'ghost', moduleCode: 'CFG' }),
                ].filter(Boolean);
              },
              actions: [K.commande('Nouvelle version', { variant: 'primary', size: 'sm', icon: 'plus', moduleCode: 'CFG', onclick: function () { formulaireVersion(null); } })].filter(Boolean),
            });
          } },
          { id: 'situations', label: 'Situations et lignes', badge: colS.active().length, render: function () {
            var h = el('div');
            K.crud({
              collection: 'situationsAib', module: 'CFG', entite: 'situation', entiteP: 'situations', tabLabel: 'Situations actives', defaultSort: 'ordre',
              columns: function () {
                return [
                  { key: 'code', label: 'Code', render: function (r) { return el('span.font-mono.text-xs', { text: r.code }); } },
                  { key: 'libelle', label: 'Libellé' },
                  { key: 'famille', label: 'Barème', render: function (r) { var f = B.FAMILLES.filter(function (x) { return x.value === (r.famille || 'acheteur'); })[0]; return f ? f.label : r.famille; } },
                  { key: 'declencheur', label: 'Choisie', render: function (r) { var d = B.DECLENCHEURS.filter(function (x) { return x.value === r.declencheur; })[0]; return d ? d.label : r.declencheur; } },
                  { key: 'taux', label: 'Taux du jour', align: 'right', render: function (r) { var t = global.SIGH.baremeAib.aLaDate(r.code); return t.ok ? t.taux + ' %' : U.badge('Sans barème', 'warning'); } },
                ];
              },
              fields: function (rec) {
                return [
                  { name: 'code', label: 'Code', required: true, readonly: !!rec, help: 'Minuscules, chiffres et tiret bas. Ne change plus après la création : des versions le citent.' },
                  { name: 'libelle', label: 'Libellé', required: true },
                  { name: 'famille', label: 'Barème', type: 'select', required: true, options: B.FAMILLES, value: (rec && rec.famille) || 'acheteur',
                    help: 'Deux barèmes datés : la situation de l’acheteur, et la retenue sur la facture d’un tiers (jamais proposée à la caisse).' },
                  { name: 'declencheur', label: 'La fenêtre de la caisse la choisit', type: 'select', required: true, options: B.DECLENCHEURS },
                  { name: 'ordre', label: 'Ordre d’affichage', type: 'number', min: 1 },
                  { name: 'description', label: 'Description', type: 'textarea', rows: 3, col: 'full' },
                ];
              },
              beforeSave: function (v, rec) {
                if (!/^[a-z][a-z0-9_]*$/.test(String(v.code || ''))) return 'Le code ne contient que des minuscules, des chiffres et des tirets bas, et commence par une lettre.';
                if (!rec && colS.all().some(function (x) { return x.code === v.code; })) return 'Le code « ' + v.code + ' » existe déjà (éventuellement archivé).';
                var role = (S.session() || {}).role;
                if (!B.peutEcrire(role)) return 'AIB_ECRITURE_RESERVEE : écrire le barème est le droit « ' + B.GESTE_ECRIRE + ' » de la fiche du rôle.';
                return null;
              },
              transform: function (v) { v.ordre = v.ordre ? Number(v.ordre) : colS.all().length + 1; if (!v.famille) v.famille = 'acheteur'; return v; },
            })(h);
            return h;
          } },
          { id: 'imputations', label: 'Imputations', badge: global.SIGH.imputationAib.liste().length || undefined, render: ongletImputations },
          { id: 'reglages', label: 'Réglages', badge: colReglages().active().filter(function (v) { return v.aValider === true; }).length || undefined, render: ongletReglages },
          { id: 'achats', label: 'Achats à écrire', render: ongletAchats },
          { id: 'abrancher', label: 'Ce qu’il faudrait y brancher', badge: B.aBrancher().filter(function (x) { return x.etat !== 'branche'; }).length, render: function () {
            return el('div.space-y-3', null, [
              K.note('Cette liste est en <strong>lecture seule</strong> : le moteur dit ce qu’il faudrait brancher sur le barème, il ne branche rien. Brancher l’AIB sur les écritures d’achat fausserait la comptabilité sans décision de la Direction.', { tone: 'info', icon: 'list-checks' }),
              K.miniTable(['Lieu', 'État', 'Ce qu’il faudrait faire'], B.aBrancher().map(function (x) {
                return [x.lieu, x.etat === 'branche' ? U.badge('Branché', 'success') : U.badge('Non branché', 'warning'), x.detail];
              })),
            ]);
          } },
        ];
        host.appendChild(U.tabs(onglets));
        root.appendChild(host);
        U.icons(root);
      }
    },
  });


  /* ==========================================================================
   * FICHES D'AIDE DE L'ASSISTANT (parité SIGH-CBG, 29/11/2026)
   * --------------------------------------------------------------------------
   * L'assistant (intentions « comment faire » et « c'est quoi ») ne répond JAMAIS de mémoire : il cite une fiche écrite et VALIDÉE, avec son validateur nommé
   * et la date, sinon il dit « pas de fiche validée ». Le CONTENU des fiches est celui de la clinique : le logiciel n'en livre aucune. L'écran vivant est
   * celui du poste (rédiger, valider par le geste réservé « fiches_aide_valider » sans jamais valider sa propre fiche, réviser, archiver) ; la maquette
   * en montre la règle et la liste, sans simuler de validation.
   * ======================================================================== */
  global.SIGH.screen('cfg-fiches-aide', {
    title: 'Fiches d’aide de l’assistant',
    description: 'Rédiger, valider et archiver les fiches d’aide et de définition que l’assistant cite, avec la liste des fiches attendues et leur état.',
    regle: 'L’assistant ne cite qu’une fiche <strong>VALIDÉE</strong>, avec son validateur nommé et la date. Celui qui écrit une fiche <strong>ne la valide pas</strong> ; une fiche validée '
      + 'ne se réécrit pas (on la <strong>révise</strong>) ; rien n’est supprimé (archivage). La validation est un geste réservé de la fiche de rôle. Le contenu des fiches est celui de la clinique : '
      + 'le logiciel n’en livre aucune.',
    actions: function () { return []; },
    render: function (root) {
      var fiches = S.collection('fichesAide', { module: 'CFG', entite: 'fiche d’aide', prefix: 'FAI' }).active();
      var validees = fiches.filter(function (f) { return f.statut === 'validee'; }).length;
      var host = el('div.space-y-4');
      host.appendChild(U.kpiGrid([
        { label: 'Fiches', value: C.num(fiches.length), icon: 'book-open-text', tone: 'navy' },
        { label: 'Validées (citées par l’assistant)', value: C.num(validees), icon: 'badge-check', tone: 'success' },
        { label: 'En attente de validation', value: C.num(fiches.length - validees), icon: 'hourglass', tone: fiches.length - validees ? 'warning' : 'neutral' },
      ]));
      host.appendChild(K.note('Aucune fiche n’est livrée avec le logiciel. La Direction écrit les fiches de la clinique depuis le poste ; tant qu’aucune n’est validée, l’assistant répond « pas de fiche validée ».', { tone: 'info', icon: 'info' }));
      host.appendChild(U.dataTable({
        title: 'Fiches d’aide et de définition', rows: fiches, pageSize: 20, searchable: true,
        columns: [
          { key: 'titre', label: 'Titre' },
          { key: 'type', label: 'Intention', render: function (f) { return f.type === 'definition' ? 'C’est quoi (définition)' : 'Comment faire (aide)'; } },
          { key: 'statut', label: 'État', render: function (f) { return f.statut === 'validee' ? U.badge('Validée', 'success') : U.badge('En attente', 'warning'); } },
          { key: 'validePar', label: 'Validée par', render: function (f) { return f.validePar || '—'; } },
        ],
      }));
      root.appendChild(host);
      U.icons(root);
    },
  });

})(window);
