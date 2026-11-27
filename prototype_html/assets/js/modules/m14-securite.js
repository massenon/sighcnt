/* =============================================================================
 * M14 — Sécurité, Utilisateurs & Audit
 * -----------------------------------------------------------------------------
 * CDCT §12 — matrice RBAC, authentification et sessions, protection des
 * données, journal d'audit et sauvegardes.
 * RG-12 — toute action est journalisée : aucune action anonyme n'est permise.
 * RG-13 — cloisonnement des données médicales, financières et RH.
 * ========================================================================== */
(function (global) {
  'use strict';
  var C = global.SIGH.core, U = global.SIGH.ui, S = global.SIGH.store, D = global.SIGH.data,
      N = global.SIGH.nav, P = global.SIGH.print, G = global.SIGH.charts, K = global.SIGH.kit;
  var el = C.el;
  var AUJ = C.aujourdhui();   /* l’horloge réelle — vague 68 */

  var NIVEAUX = ['Consultation', 'Création', 'Modification', 'Validation', 'Suppression', 'Impression'];

  function personnel() { return S.collection('personnel').active(); }
  function roleLabel(id) { return N.ROLES[id] ? N.ROLES[id].label : id; }

  /* --- Appel SYNCHRONE à api/auth.php ---------------------------------------
     Une création de compte doit être acceptée ou refusée par le serveur AVANT
     que la fiche n'existe : la fiche sans compte de connexion serait un compte
     qui n'ouvre rien. L'appel est donc synchrone (la modale du kit n'offre pas
     de point d'attente), court, et porte le jeton de la session de l'appelant.
     Retourne { ok, status, corps } ; status 0 = serveur injoignable (repli
     navigateur : aucune connexion n'existe alors, la fiche seule est écrite). */
  function appelAuth(corps) {
    var racine = '';
    try { racine = (global.document.documentElement.getAttribute('data-root')) || ''; } catch (e) { racine = ''; }
    var jeton = '';
    try { jeton = (S.session() || {}).jeton || global.localStorage.getItem('sigh-cnt:jeton') || ''; } catch (e) { jeton = ''; }
    try {
      var x = new global.XMLHttpRequest();
      x.open('POST', racine + 'api/auth.php', false);
      x.setRequestHeader('Content-Type', 'application/json');
      if (jeton) x.setRequestHeader('X-Sigh-Jeton', jeton);
      x.send(JSON.stringify(corps));
      var o = null;
      try { o = JSON.parse(x.responseText); } catch (e) { o = null; }
      return { ok: x.status >= 200 && x.status < 300, status: x.status, corps: o };
    } catch (e) {
      return { ok: false, status: 0, corps: null };
    }
  }

  /* --- Amorçage des comptes utilisateurs ----------------------------------- */
  function utilisateurs() {
    var col = S.collection('utilisateurs', { module: 'M14', entite: 'Utilisateur' });
    if (col.all().length) return col;
    var rnd = C.seeded(3319);
    /* Les quatorze comptes NOMMÉS par la Direction le 25/08/2026. Cette liste
       est celle des agents qui OUVRENT UNE SESSION — ce n'est pas l'effectif
       soignant : la clinique compte 3 médecins, 3 sages-femmes et 7 infirmiers,
       dont tous n'ont pas de compte. Les confondre fermerait le logiciel à dix
       agents ou ouvrirait des sessions à des agents qui n'en ont pas. */
    var mapping = {
      'BASSONGUI Chabi Séko': 'dm',
      'TAKI Alimatou': 'da',
      'KASSA Augustin': 'comptable',
      'GBEDJI Hervé': 'assistant_comptable',
      'MAMAN Zoukanéri': 'stock',
      'AHOHOU Rodrigue': 'echographiste',
      'BADO BANI A. B. Zoulehath': 'infirmier',
      /* Rectifié le 26/08/2026 : KINNOU reste au laboratoire. */
      'KINNOU A. Ganiou': 'laborantin',
      'OROU YO Edmond': 'reception',
      'IDRISSOU ANIKI Baba-Toundé': 'infirmier',
      'DIEYABIDI Aïssatou': 'caissier',
      'NKOUÉ Jean': 'infirmier',
      'GARBA Yahouza': 'surveillant',
      'BAGRI Elvyre': 'infirmier',
      /* Hors liste remise, mais titulaires d'un poste au dossier RH. */
      'YENI M’PO Florent': 'medecin',
      'TCHANE Nourou': 'ambulancier',
      'OURTCHA Tereyama': 'agentadmin',
      'ISSA Rabiatou': 'agentadmin',
      'TEPA Séraphine': 'aide_soignant',
    };
    personnel().forEach(function (e, i) {
      var role = mapping[e.nomComplet];
      if (!role) {
        role = { medecin: 'medecin', infirmier: 'infirmier', sage_femme: 'infirmier',
          aide_soignant: 'infirmier', tsl: 'laborantin', biomedical: 'laborantin', dispensatrice: 'caissier',
          caissiere: 'caissier', accueil: 'reception', comptable: 'comptable',
          stock: 'stock', securite: 'agentadmin', entretien: 'agentadmin',
          chauffeur: 'ambulancier', direction: 'direction' }[e.fonction] || 'reception';
      }
      var parts = e.nomComplet.split(' ');
      col.all().push({
        id: 'USR' + C.pad(i + 1, 3), statut: 'actif',
        identifiant: (parts[parts.length - 1] || 'u').toLowerCase().charAt(0) + '.' + C.slug(parts[0]),
        nomComplet: e.nomComplet, employeId: e.id, matricule: e.matricule,
        role: role, service: e.service, poste: e.poste,
        actif: rnd() > 0.06,
        mfa: ['dm', 'da', 'direction', 'admin'].indexOf(role) !== -1,
        dernierAcces: C.iso(C.addDays(AUJ, -C.between(rnd, 0, 45))),
        echecs: C.between(rnd, 0, 2),
        creeLe: e.dateEmbauche,
      });
    });
    /* ======================================================================
     * LES COMPTES DES RÔLES CRÉÉS PAR LA DIRECTION
     * ----------------------------------------------------------------------
     * Les rôles existaient depuis le 24/08/2026, les comptes qui les portent
     * non : personne ne pouvait ouvrir une session en aide-soignante ou en
     * assistant de direction, et la matrice des droits ne se vérifiait donc
     * pas à l'usage — seulement sur le papier.
     *
     * L'identifiant suit la convention déjà en place, initiale du nom puis
     * prénom : un agent nouveau n'a pas à retenir une autre règle.
     * ==================================================================== */
    [
      ['TEPA Séraphine', 'aide_soignant', 'Soins infirmiers', 'Aide-soignante — Chef de service'],
      ['AHOHOU Rodrigue', 'echographiste', 'Imagerie / Échographie', 'Échographiste'],
      ['GARBA Yahouza', 'surveillant', 'Soins infirmiers', 'Surveillant'],
      ['GBEDJI Hervé', 'assistant_comptable', 'Direction', 'Assistant de Direction'],
      /* PHASE 2 (31/08/2026) — le chirurgien a un titulaire réel (NS 145 :
         responsable du secteur CHI) ; anesthésiste et assistant comptable
         sont des comptes À POURVOIR, aucun document ne les nomme. */
      ['BASSONGUI Chabi Séko', 'chirurgien', 'Chirurgie', 'Chirurgien généraliste', 'c.bassongui.chi'],
      ['Compte à pourvoir', 'anesthesiste', 'Chirurgie', 'Anesthésiste — Réanimateur', 'demo.anesthesiste'],
      ['Compte à pourvoir', 'aide_comptable', 'Comptabilité', 'Assistant Comptable', 'demo.assist-comptable'],
    ].forEach(function (c, i) {
      var agent = personnel().filter(function (e) { return e.nomComplet === c[0]; })[0];
      var deja = col.all().some(function (u) { return u.nomComplet === c[0] && u.role === c[1]; });
      if (deja) return;
      var parts = c[0].split(' ');
      col.all().push({
        id: 'USRC' + C.pad(i + 1, 2), statut: 'actif',
        identifiant: c[4] || ((parts[parts.length - 1] || 'u').toLowerCase().charAt(0) + '.' + C.slug(parts[0])),
        nomComplet: c[0], employeId: agent ? agent.id : null,
        matricule: agent ? agent.matricule : null,
        role: c[1], service: c[2], poste: c[3],
        actif: true, mfa: false,
        dernierAcces: C.iso(AUJ), echecs: 0,
        creeLe: '2026-08-24',
        note: 'Compte ouvert sur décision de la Direction du 24/08/2026.',
      });
    });

    /* Compte administrateur système dédié */
    col.all().unshift({
      id: 'USR000', statut: 'actif', identifiant: 'admin.systeme',
      nomComplet: 'Administrateur système', role: 'admin', service: 'Administration',
      poste: 'Administrateur système', actif: true, mfa: true,
      dernierAcces: C.iso(AUJ), echecs: 0, creeLe: '2026-01-15',
    });
    S.save();
    return col;
  }

  /* ==========================================================================
   * UTILISATEURS
   * ======================================================================== */
  global.SIGH.screen('m14-utilisateurs', {
    title: 'Utilisateurs',
    description: 'Registre des comptes individuels : rôles attribués, état d’activation et double facteur (fiches de gestion).',
    regle: '<strong>Aucun compte partagé</strong> : chaque agent dispose d’un identifiant individuel. '
      + 'Le double facteur est marqué pour les profils à privilèges élevés (Administrateur et Direction). '
      + 'La connexion croise la fiche à chaque ouverture de session : un compte <strong>archivé ou désactivé</strong> est refusé, '
      + 'un compte <strong>bloqué</strong> aussi, et le <strong>rôle de la fiche</strong> est celui de la session. Un compte créé ici reçoit '
      + 'un mot de passe provisoire (haché par le serveur, jamais conservé dans la fiche) à changer à la première connexion. '
      + 'Le double facteur est marqué mais pas encore vérifié par le serveur de la maquette ; une modification faite ici vaut à la <strong>prochaine</strong> connexion, '
      + 'pas pour une session déjà ouverte.',
    render: function (root) {
      utilisateurs();
      return K.crud({
        collection: 'utilisateurs', entite: 'compte', entiteP: 'comptes', module: 'M14',
        defaultSort: 'nomComplet', pageSize: 20,
        source: 'Organigramme de la clinique — un compte par agent.',
        columns: [
          { key: 'identifiant', label: 'Identifiant', nowrap: true, render: function (u) { return el('span.font-mono.text-xs.font-semibold.text-navy-800', { text: u.identifiant }); } },
          {
            key: 'nomComplet', label: 'Utilisateur',
            render: function (u) {
              return el('div.flex.items-center.gap-2', null, [
                el('span.grid.h-7.w-7.shrink-0.place-items-center.rounded-full.bg-slate-100.text-\\[10px\\].font-semibold.text-slate-600', { text: C.initials(u.nomComplet) }),
                el('div.min-w-0', null, [
                  el('p.truncate.text-sm.font-medium.text-slate-800', { text: u.nomComplet }),
                  el('p.truncate.text-xs.text-slate-400', { text: u.poste || '' }),
                ]),
              ]);
            },
          },
          { key: 'role', label: 'Rôle', text: roleLabel, render: function (u) { return U.badge(roleLabel(u.role), 'navy'); } },
          { key: 'service', label: 'Service' },
          {
            key: 'actif', label: 'État',
            text: function (u) { return u.actif ? 'Actif' : 'Désactivé'; },
            render: function (u) { return u.actif ? U.badge('Actif', 'success') : U.badge('Désactivé', 'danger'); },
          },
          {
            key: 'mfa', label: 'Double facteur',
            text: function (u) { return u.mfa ? 'Activé' : 'Non requis'; },
            render: function (u) { return u.mfa ? U.badge('Activé', 'info') : el('span.text-xs.text-slate-400', { text: 'Non requis' }); },
          },
          {
            key: 'dernierAcces', label: 'Dernier accès', nowrap: true,
            text: function (u) { return C.dateFR(u.dernierAcces); },
            render: function (u) {
              var j = C.daysBetween(u.dernierAcces, AUJ);
              return el('div', null, [
                el('p.text-sm.text-slate-700', { text: C.dateFR(u.dernierAcces) }),
                el('p.text-xs', { class: j > 30 ? 'text-warning-600' : 'text-slate-400', text: 'il y a ' + j + ' j' }),
              ]);
            },
          },
          {
            key: 'echecs', label: 'Échecs', align: 'right',
            render: function (u) { return u.echecs ? el('span.font-semibold.text-warning-600', { text: String(u.echecs) }) : '—'; },
          },
        ],
        fields: function (record) {
          return [
            { name: 'identifiant', label: 'Identifiant de connexion', required: true, help: 'Format usuel : initiale du prénom, point, nom.' },
            {
              name: 'employeId', label: 'Agent rattaché', type: 'select', col: 'full',
              options: C.sortBy(personnel(), 'nomComplet').map(function (e) { return { value: e.id, label: e.matricule + ' — ' + e.nomComplet }; }),
            },
            { name: 'role', label: 'Rôle (RBAC)', type: 'select', required: true, options: Object.keys(N.ROLES).map(function (r) { return { value: r, label: N.ROLES[r].label }; }) },
            { name: 'service', label: 'Service', type: 'select', options: D.SERVICES },
            { name: 'actif', label: 'Compte actif', type: 'checkbox' },
            { name: 'mfa', label: 'Authentification à deux facteurs', type: 'checkbox' },
            /* ================================================================
             * LE MOT DE PASSE — À LA CRÉATION, ET NULLE PART AILLEURS
             * ----------------------------------------------------------------
             * Un compte ouvert sans mot de passe est un compte que n'importe
             * qui endosse : l'identifiant seul ne prouve rien, et RG-12 exige
             * qu'aucune action ne soit anonyme.
             *
             * IL N'APPARAÎT PAS À LA MODIFICATION, et c'est délibéré : changer
             * le mot de passe de quelqu'un n'est pas « corriger une fiche »,
             * c'est un geste distinct qui doit se voir au journal. La
             * réinitialisation a son propre bouton, à la ligne du compte.
             *
             * CE QUI EST SAISI N'EST PAS CE QUI EST GARDÉ : le magasin ne
             * conserve que la DATE de définition et l'obligation de changer
             * à la première connexion. Écrire un mot de passe en clair dans
             * un magasin que l'on exporte, que l'on sauvegarde et que l'on
             * relit à l'écran serait pire que pas de mot de passe du tout.
             * ============================================================== */
            record ? null : { type: 'section', label: 'Mot de passe' },
            record ? null : {
              name: 'motDePasse', label: 'Mot de passe', type: 'password', required: true,
              help: 'Huit caractères au minimum. Mot de passe provisoire : le serveur le hache et ne le renvoie jamais ; '
                + 'la fiche ne garde que la date de définition. L’agent devra le changer à sa première connexion.',
            },
            record ? null : {
              name: 'motDePasseConfirmation', label: 'Confirmer le mot de passe',
              type: 'password', required: true,
            },
            record ? null : {
              name: 'doitChangerMotDePasse', label: 'Changement obligatoire à la première connexion',
              type: 'checkbox',
            },
          ].filter(Boolean);
        },
        transform: function (v, record) {
          /* Le secret ne franchit pas cette ligne : on note qu'il a été posé,
             par qui et quand — c'est ce que le journal doit pouvoir montrer —
             et l'on efface la saisie avant l'écriture. */
          if (v.motDePasse) {
            v.motDePasseDefiniLe = new Date().toISOString();
            v.motDePasseDefiniPar = S.currentUser();
            if (v.doitChangerMotDePasse == null) v.doitChangerMotDePasse = true;
          }
          delete v.motDePasse;
          delete v.motDePasseConfirmation;
          var e = personnel().filter(function (x) { return x.id === v.employeId; })[0];
          if (e) { v.nomComplet = e.nomComplet; v.matricule = e.matricule; v.poste = e.poste; v.service = v.service || e.service; }
          /* E591 — ces deux valeurs sont celles d’un compte NEUF. À la modification, le formulaire ne les porte pas : les poser ici remettait le « dernier
             accès » à aujourd’hui et les échecs de connexion à zéro à chaque correction d’une fiche — la trace même que cet écran existe pour montrer. */
          if (!record) {
            if (!v.dernierAcces) v.dernierAcces = C.iso(AUJ);
            if (v.echecs == null) v.echecs = 0;
          }
          if (['dm', 'da', 'direction', 'admin'].indexOf(v.role) !== -1) v.mfa = true;
          return v;
        },
        beforeSave: function (v, record) {
          var existe = S.collection('utilisateurs').all().some(function (u) {
            return u.identifiant === v.identifiant && (!record || u.id !== record.id);
          });
          if (existe) return 'Cet identifiant est déjà attribué : aucun compte ne peut être partagé.';
          if (!record) {
            var mdp = String(v.motDePasse || '');
            if (mdp.length < 8) {
              return 'Le mot de passe doit compter au moins huit caractères.';
            }
            if (mdp !== String(v.motDePasseConfirmation || '')) {
              return 'Les deux mots de passe saisis ne correspondent pas.';
            }
            /* Le serveur crée le compte de connexion (haché, changement imposé) ou refuse, en nommant pourquoi. */
            var r = appelAuth({ action: 'creer_compte', identifiant: v.identifiant, role: v.role,
              nom: (personnel().filter(function (x) { return x.id === v.employeId; })[0] || {}).nomComplet || v.identifiant,
              motDePasse: mdp });
            if (!r.ok && r.status !== 0) {
              return (r.corps && r.corps.detail) || 'Le serveur a refusé la création du compte.';
            }
          }
          return null;
        },
        onCreate: function () {
          return { actif: true, mfa: false, role: 'reception', doitChangerMotDePasse: true };
        },
        filters: [
          { name: 'role', label: 'Rôle', options: Object.keys(N.ROLES).map(function (r) { return { value: r, label: N.ROLES[r].label }; }) },
          { name: 'actif', label: 'État', options: [{ value: 'oui', label: 'Actifs' }, { value: 'non', label: 'Désactivés' }], match: function (u, v) { return v === 'oui' ? !!u.actif : !u.actif; } },
          { name: 'service', label: 'Service', options: D.SERVICES },
        ],
        kpis: function (rows) {
          return [
            { label: 'Comptes utilisateurs', value: C.num(rows.length), icon: 'users-round', tone: 'navy' },
            { label: 'Comptes actifs', value: C.num(rows.filter(function (u) { return u.actif; }).length), icon: 'user-check', tone: 'success' },
            { label: 'Désactivés', value: C.num(rows.filter(function (u) { return !u.actif; }).length), icon: 'user-x', tone: 'danger' },
            { label: 'Avec double facteur', value: C.num(rows.filter(function (u) { return u.mfa; }).length), icon: 'shield-check', tone: 'info' },
          ];
        },
        detail: function (u) {
          var perms = permissionsRole(u.role);
          return el('div.space-y-4', null, [
            U.descList([
              ['Identifiant', el('span.font-mono', { text: u.identifiant })],
              ['Nom complet', u.nomComplet], ['Matricule', u.matricule || '—'],
              ['Rôle', U.badge(roleLabel(u.role), 'navy')],
              ['Service', u.service], ['Poste', u.poste || '—'],
              ['Compte actif', u.actif ? U.badge('Actif', 'success') : U.badge('Désactivé', 'danger')],
              ['Double facteur', u.mfa ? U.badge('Activé', 'info') : U.badge('Non requis', 'neutral')],
              ['Dernier accès', C.dateFR(u.dernierAcces)],
              ['Tentatives infructueuses', String(u.echecs || 0)],
              ['Compte créé le', C.dateFR(u.creeLe)],
            ]),
            U.card('Périmètre d’accès (RBAC)', el('div.space-y-2', null, [
              el('p.text-xs.text-slate-500', { text: perms.length + ' module(s) accessible(s) avec ce rôle.' }),
              el('div.flex.flex-wrap.gap-1', null, perms.map(function (p) { return U.badge(p, 'navy'); })),
            ])),
          ]);
        },
        etat: function (u) {
          P.etat({
            titre: 'Fiche de compte utilisateur',
            sousTitre: u.identifiant,
            cartouche: [['Identifiant', u.identifiant], ['Nom complet', u.nomComplet],
              ['Rôle', roleLabel(u.role)], ['Service', u.service],
              ['État', u.actif ? 'Actif' : 'Désactivé'], ['Double facteur', u.mfa ? 'Activé' : 'Non requis']],
            contenu: el('div.space-y-3', null, [
              P.tableau([{ label: 'Rubrique', key: 'k' }, { label: 'Information', key: 'v' }], [
                { k: 'Matricule de l’agent', v: u.matricule || '—' },
                { k: 'Poste occupé', v: u.poste || '—' },
                { k: 'Date de création du compte', v: C.dateFR(u.creeLe) },
                { k: 'Dernier accès', v: C.dateFR(u.dernierAcces) },
                { k: 'Modules accessibles', v: permissionsRole(u.role).join(', ') },
              ]),
              el('p.mt-3.text-\\[10px\\].italic', {
                text: 'L’utilisateur s’engage à ne pas communiquer ses identifiants et reconnaît que toute action '
                  + 'réalisée sous son compte lui est imputable, conformément à la politique de sécurité de l’établissement (RG-12).',
              }),
            ]),
            signatures: [{ role: 'L’Utilisateur', nom: u.nomComplet, mention: 'Lu et approuvé' },
              { role: 'L’Administrateur système' }],
          });
        },
      })(root);
    },
  });

  /** Codes des modules ouverts à un rôle, surcharges comprises. */
  function permissionsRole(roleId) {
    var out = [];
    N.NAV.forEach(function (dom) {
      dom.modules.forEach(function (mod) {
        if (N.droits(roleId, mod.code).voir) out.push(mod.code);
      });
    });
    return out;
  }

  /** La collection des surcharges, une fiche par rôle. */
  function colRbac() {
    return S.collection('rbac', { module: 'M14', entite: 'rôle', prefix: 'RBAC' });
  }

  /** La fiche d'un rôle, créée à la volée au premier enregistrement. */
  function ficheRole(roleId) {
    return colRbac().all().filter(function (f) { return f.role === roleId; })[0] || null;
  }

  /** Les tentatives de connexion refusées, portées à la connaissance de l'admin. */
  function colTentatives() {
    return S.collection('tentativesConnexion', { module: 'M14', entite: 'tentative', prefix: 'TNT' });
  }

  /** Tous les modules du manifeste, à plat, avec leur domaine. */
  function tousModules() {
    var out = [];
    N.NAV.forEach(function (dom) {
      dom.modules.forEach(function (m) {
        out.push({ code: m.code, label: m.label, domaine: dom.domain, icon: m.icon });
      });
    });
    return out;
  }

  /* ==========================================================================
   * RÔLES & PERMISSIONS (matrice RBAC)
   * --------------------------------------------------------------------------
   * Trois choses que cet écran doit faire, et qu'il ne faisait pas :
   *
   * 1. Ses modifications doivent PRENDRE EFFET. Elles étaient écrites dans une
   *    collection que personne ne relisait ; elles vivent maintenant dans la
   *    couche de surcharges consultée par N.can() — fermer M1 au laborantin
   *    retire réellement le module de son ruban et de ses adresses.
   * 2. Un rôle doit pouvoir être RENOMMÉ (Laborantin → Biologiste médical) sans
   *    toucher au code : le libellé surchargé se propage partout, parce que
   *    tout le prototype lit N.ROLES[x].label.
   * 3. Un rôle doit pouvoir être ARCHIVÉ — jamais supprimé (RG-14). Ses comptes
   *    cessent d'ouvrir une session, la tentative est refusée par une modale
   *    explicite, et l'administrateur la retrouve ici.
   *
   * La granularité demandée est de quatre droits par module et par rôle :
   * voir, éditer, annuler, et la lecture seule qui en découle.
   * ======================================================================== */
  /* La création d'un rôle est une COMMANDE DE L'ÉCRAN : sa place est
     l'en-tête, avec les autres. Elle flottait entre les indicateurs et les
     onglets, seule et alignée à droite — le seul bouton du prototype à cet
     endroit, donc le seul qu'on ne pensait pas à chercher. */
  var creerRoleRef = { fn: null };

  global.SIGH.screen('m14-roles', {
    title: 'Rôles & permissions (RBAC)',
    description: 'Matrice des droits d’accès par rôle et par module : voir, éditer, annuler. Renommage et archivage des rôles.',
    regle: '<strong>RG-13</strong> — l’accès aux données médicales est réservé au personnel soignant habilité ; '
      + 'l’accès aux données financières et RH aux profils comptables et RH. '
      + '<strong>RG-14</strong> — un rôle ne se supprime pas, il s’archive : ses comptes cessent alors d’ouvrir '
      + 'une session et chaque tentative est journalisée.',
    actions: function () {
      if (!K.droits('M14').editer) return [];
      return [K.btn('Nouveau rôle', {
        variant: 'primary', icon: 'user-plus',
        onclick: function () { if (creerRoleRef.fn) creerRoleRef.fn(); },
      })];
    },
    render: function (root) {
      var host = el('div.space-y-4');
      var modules = tousModules();
      var vue = el('div.space-y-4');

      root.appendChild(host);
      host.appendChild(vue);
      /* E590 — l’affectation vivait APRÈS le return (code mort) : le bouton « Nouveau rôle » ne faisait rien. Elle se pose avant le premier rendu. */
      creerRoleRef.fn = creerRole;
      afficher();
      return null;

      function roles() { return Object.keys(N.ROLES); }
      function actifs() { return roles().filter(function (r) { return !N.roleArchive(r); }); }
      function archives() { return roles().filter(function (r) { return N.roleArchive(r); }); }

      function afficher() {
        C.clear(vue);
        var tentativesNonTraitees = colTentatives().active().filter(function (t) { return !t.traitee; });

        /* --- Barre de notification des tentatives refusées --------------- */
        if (tentativesNonTraitees.length) {
          vue.appendChild(alerteTentatives(tentativesNonTraitees));
        }

        vue.appendChild(U.kpiGrid([
          { label: 'Rôles actifs', value: C.num(actifs().length), icon: 'shield', tone: 'navy' },
          {
            label: 'Rôles archivés', value: C.num(archives().length), icon: 'archive',
            tone: archives().length ? 'warning' : 'neutral',
            hint: archives().length ? 'Leurs comptes ne peuvent plus se connecter' : 'Aucun rôle retiré',
          },
          { label: 'Modules protégés', value: C.num(modules.length), icon: 'lock', tone: 'info' },
          {
            label: 'Tentatives refusées', value: C.num(tentativesNonTraitees.length), icon: 'shield-alert',
            tone: tentativesNonTraitees.length ? 'danger' : 'success',
            hint: tentativesNonTraitees.length ? 'À examiner' : 'Aucune tentative en attente',
          },
        ]));


        vue.appendChild(U.tabs([
          { id: 'matrice', label: 'Matrice des droits', badge: actifs().length, render: ongletMatrice },
          { id: 'detail', label: 'Détail par rôle', render: ongletDetail },
          { id: 'metier', label: 'Habilitations métier', render: ongletMetier },
          {
            id: 'tentatives', label: 'Tentatives refusées',
            badge: colTentatives().active().length, render: ongletTentatives,
          },
          { id: 'archives', label: 'Rôles archivés', badge: archives().length, render: ongletArchives },
        ]));
        U.icons(vue);
      }

      /* --------------------------------------------------------------------
       * Barre de notification — l'administrateur est prévenu.
       * ------------------------------------------------------------------ */
      function alerteTentatives(liste) {
        var d = el('div.flex.flex-wrap.items-start.gap-3.rounded-lg.border.border-danger-200.bg-danger-50.px-4.py-3');
        d.appendChild(el('span.shrink-0.text-danger-600', null, C.icon('shield-alert', 'h-5 w-5')));
        var txt = el('div.min-w-0.flex-1');
        txt.appendChild(el('p.text-sm.font-semibold.text-danger-900', {
          text: C.num(liste.length) + ' tentative(s) de connexion refusée(s)',
        }));
        txt.appendChild(el('p.mt-0\.5.text-xs.text-danger-800', {
          text: 'Comptes rattachés à un rôle archivé. Dernière : ' + (liste[0].nom || liste[0].identifiant)
            + ' — ' + C.dateHeure(new Date(liste[0].horodatage)),
        }));
        d.appendChild(txt);
        d.appendChild(K.btn('Examiner', {
          size: 'sm', variant: 'danger', icon: 'eye',
          onclick: function () { global.SIGH.app.go('m14-roles', { onglet: 'tentatives' }); },
        }));
        return d;
      }

      /* --------------------------------------------------------------------
       * Onglet 1 — la matrice, une ligne par rôle, une colonne par module.
       * ------------------------------------------------------------------ */
      function ongletMatrice() {
        var wrap = el('div.space-y-3');
        var matrice = el('div.overflow-x-auto');
        var t = el('table.tbl.min-w-\[72rem\]');
        var thead = el('thead'), htr = el('tr');
        htr.appendChild(el('th', { text: 'Rôle' }));
        modules.forEach(function (m) {
          htr.appendChild(el('th.text-center', { class: 'font-mono', title: m.label, text: m.code }));
        });
        htr.appendChild(el('th.text-right', { text: 'Actions' }));
        thead.appendChild(htr); t.appendChild(thead);

        var tb = el('tbody');
        actifs().forEach(function (r) {
          var tr = el('tr');
          var comptes = utilisateurs().active().filter(function (u) { return u.role === r; }).length;
          tr.appendChild(el('td', null, el('div.min-w-0', null, [
            el('p.truncate.text-sm.font-medium.text-slate-800', { text: N.ROLES[r].label }),
            el('p.text-xs.text-slate-400', {
              text: C.num(comptes) + ' compte(s)'
                + (N.ROLES[r].labelOrigine !== N.ROLES[r].label ? ' · ex-' + N.ROLES[r].labelOrigine : ''),
            }),
          ])));
          modules.forEach(function (m) {
            var d = N.droits(r, m.code);
            tr.appendChild(el('td.text-center', null, pastilleDroit(d)));
          });
          tr.appendChild(el('td.text-right.whitespace-nowrap', null, [
            K.iconBtn('sliders-horizontal', 'Modifier les droits de ce rôle', function () { editerRole(r); }),
            K.iconBtn('list-tree', 'Régler écran par écran', function () { editerEcrans(r); }),
            K.iconBtn('file-up', 'Régler les importations de ce rôle', function () { editerImports(r); }),
            K.iconBtn('stamp', 'Régler les gestes réservés de ce rôle', function () { editerGestes(r); }),
            K.iconBtn('pencil', 'Renommer ce rôle', function () { renommerRole(r); }),
            K.iconBtn('archive', 'Archiver ce rôle', function () { archiverRole(r); }, 'ghost'),
          ]));
          tb.appendChild(tr);
        });
        t.appendChild(tb);
        /* Lot EXP : la matrice se coche et s'exporte (garde-tableaux : consultation). */
        matrice.appendChild(U.equiperTableau(t, { nom: 'matrice-roles', titre: 'Matrice des rôles et des modules' }));
        matrice.appendChild(t);

        wrap.appendChild(K.note('Chaque case résume les trois droits du rôle sur le module : '
          + '<strong>vert</strong> plein accès, <strong>bleu</strong> lecture seule, '
          + '<strong>gris</strong> module fermé. Le détail se règle case par case avec le bouton '
          + '« Modifier les droits ».', { tone: 'info' }));
        wrap.appendChild(U.card('Matrice des droits d’accès', matrice, [
          K.btn('Imprimer la matrice', { size: 'sm', icon: 'printer', onclick: imprimerMatrice }),
        ]));
        return wrap;
      }

      function pastilleDroit(d) {
        if (!d.voir) {
          return el('span.inline-grid.h-5.w-5.place-items-center.rounded.bg-slate-100.text-slate-300',
            { title: 'Module fermé' }, C.icon('x', 'h-3 w-3'));
        }
        if (d.lectureSeule) {
          return el('span.inline-grid.h-5.w-5.place-items-center.rounded.bg-info-100.text-info-700',
            { title: 'Lecture seule' }, C.icon('eye', 'h-3 w-3'));
        }
        if (!d.editer || !d.annuler) {
          return el('span.inline-grid.h-5.w-5.place-items-center.rounded.bg-warning-100.text-warning-700',
            { title: (d.editer ? 'Édition' : '') + (d.annuler ? ' Annulation' : '') }, C.icon('pencil', 'h-3 w-3'));
        }
        return el('span.inline-grid.h-5.w-5.place-items-center.rounded.bg-success-100.text-success-700',
          { title: 'Voir, éditer, annuler' }, C.icon('check', 'h-3 w-3'));
      }

      /* --------------------------------------------------------------------
       * Onglet 2 — le détail lisible par rôle.
       * ------------------------------------------------------------------ */
      function ongletDetail() {
        var grille = el('div.grid.gap-3.md\:grid-cols-2.lg\:grid-cols-3');
        actifs().forEach(function (r) {
          var carte = el('div.card');
          var b = el('div.card-body');
          b.appendChild(el('div.mb-2.flex.items-center.justify-between.gap-2', null, [
            el('span.text-sm.font-semibold.text-slate-800', { text: N.ROLES[r].label }),
            U.badge(C.num(utilisateurs().active().filter(function (u) { return u.role === r; }).length), 'navy'),
          ]));
          var ouverts = modules.filter(function (m) { return N.droits(r, m.code).voir; });
          var lecture = ouverts.filter(function (m) { return N.droits(r, m.code).lectureSeule; });
          b.appendChild(el('div.flex.flex-wrap.gap-1', null, ouverts.map(function (m) {
            var d = N.droits(r, m.code);
            return U.badge(m.code, d.lectureSeule ? 'info' : (d.origine ? 'neutral' : 'success'));
          })));
          b.appendChild(el('p.mt-2.text-xs.text-slate-500', {
            text: C.num(ouverts.length) + ' module(s) ouvert(s)'
              + (lecture.length ? ' — dont ' + C.num(lecture.length) + ' en lecture seule' : ''),
          }));
          b.appendChild(el('div.mt-2.flex.gap-1', null, [
            K.btn('Droits', { size: 'sm', icon: 'sliders-horizontal', onclick: function () { editerRole(r); } }),
            K.btn('Renommer', { size: 'sm', icon: 'pencil', onclick: function () { renommerRole(r); } }),
          ]));
          carte.appendChild(b);
          grille.appendChild(carte);
        });
        return U.card('Niveaux d’accès par rôle', grille);
      }

      /* --------------------------------------------------------------------
       * Onglet 3 — habilitations métier (fonction et secteur), inchangées.
       * ------------------------------------------------------------------ */
      function ongletMetier() {
        var lignesCap = Object.keys(D.CAPACITES).map(function (f) {
          var c = D.CAPACITES[f];
          return {
            fonction: f, label: c.label,
            resultats: c.voirResultats, echographie: c.voirEchographie,
            prescrire: (c.prescrire || []).length,
            natures: (c.prescrire || []).map(function (n) {
              var x = D.NATURES_PRESCRIPTION.filter(function (y) { return y.id === n; })[0];
              return x ? x.label : n;
            }).join(', '),
            soins: c.executerSoins, remise: c.remettreResultats, note: c.note || '',
          };
        });

        return el('div.space-y-3', null, [
          U.dataTable({
            title: 'Habilitations métier par fonction',
            rows: lignesCap, exportName: 'habilitations-metier', pageSize: 20, searchable: true,
            columns: [
              { key: 'label', label: 'Fonction', render: function (r) { return el('span.font-medium.text-slate-800', { text: r.label }); } },
              {
                key: 'resultats', label: 'Résultats d’analyses',
                render: function (r) {
                  var m = {
                    tous: ['Tous', 'success'], secteur: ['Son secteur', 'info'],
                    produits: ['Ceux qu’il produit', 'info'], aucun: ['Aucun', 'neutral'],
                  };
                  var x = m[r.resultats] || m.aucun;
                  return U.badge(x[0], x[1]);
                },
              },
              {
                key: 'echographie', label: 'Échographies',
                render: function (r) {
                  var m = { tous: ['Toutes', 'success'], secteur: ['Son secteur', 'info'], aucun: ['Aucune', 'neutral'] };
                  var x = m[r.echographie] || m.aucun;
                  return U.badge(x[0], x[1]);
                },
              },
              {
                key: 'prescrire', label: 'Peut prescrire',
                text: function (r) { return r.natures; },
                render: function (r) {
                  return r.prescrire
                    ? el('span.text-xs.text-slate-600', { text: r.natures })
                    : el('span.text-xs.text-slate-300', { text: 'non' });
                },
              },
              {
                key: 'soins', label: 'Exécute les soins',
                text: function (r) { return r.soins ? 'oui' : 'non'; },
                render: function (r) { return r.soins ? U.badge('Oui', 'success') : U.badge('Non', 'neutral'); },
              },
              {
                key: 'note', label: 'Règle appliquée',
                render: function (r) { return el('span.text-xs.text-slate-500', { text: r.note }); },
              },
            ],
          }),
          K.note('Le <strong>rôle</strong> ouvre les écrans, la <strong>fonction</strong> décide des données, '
            + 'le <strong>secteur</strong> en fixe le périmètre. Ces habilitations-ci s’appliquent aux données, '
            + 'indépendamment de l’écran ouvert.', { tone: 'info', icon: 'quote' }),
        ]);
      }

      /* --------------------------------------------------------------------
       * Onglet 4 — les tentatives refusées.
       * ------------------------------------------------------------------ */
      function ongletTentatives() {
        var rows = colTentatives().active().map(function (t) {
          return Object.assign({}, t, {
            quand: t.horodatage ? C.dateHeure(new Date(t.horodatage)) : '—',
            roleLabel: N.ROLES[t.role] ? N.ROLES[t.role].label : t.role,
          });
        }).sort(function (a, b) { return String(b.horodatage).localeCompare(String(a.horodatage)); });

        if (!rows.length) {
          return U.card('Tentatives de connexion refusées',
            U.empty('Aucune tentative refusée.', {
              icon: 'shield-check',
              hint: 'Les comptes rattachés à un rôle archivé apparaîtraient ici, avec leur horodatage.',
            }));
        }

        return U.dataTable({
          title: 'Tentatives de connexion refusées',
          rows: rows, exportName: 'tentatives-refusees', pageSize: 15, searchable: true,
          filters: [{
            name: 'traitee', label: 'Suivi',
            options: [{ value: 'non', label: 'À examiner' }, { value: 'oui', label: 'Examinée' }],
            match: function (r, v) { return v === 'oui' ? !!r.traitee : !r.traitee; },
          }],
          columns: [
            { key: 'quand', label: 'Date et heure', nowrap: true },
            {
              key: 'nom', label: 'Compte',
              render: function (r) {
                return el('div.min-w-0', null, [
                  el('p.truncate.text-sm.font-medium.text-slate-800', { text: r.nom || r.identifiant }),
                  el('p.text-xs.text-slate-400', { text: r.identifiant }),
                ]);
              },
            },
            { key: 'roleLabel', label: 'Rôle' },
            { key: 'motif', label: 'Motif du refus', render: function (r) { return el('span.text-xs.text-danger-700', { text: r.motif }); } },
            {
              key: 'traitee', label: 'Suivi', align: 'right',
              text: function (r) { return r.traitee ? 'examinée' : 'à examiner'; },
              render: function (r) {
                return r.traitee ? U.badge('Examinée', 'success') : U.badge('À examiner', 'danger');
              },
            },
          ],
          rowActions: function (r) {
            if (r.traitee) return [];
            return [K.iconBtn('check', 'Marquer comme examinée', function () {
              colTentatives().update(r.id, { traitee: true, examineePar: S.currentUser(), examineeLe: C.iso(AUJ) });
              afficher();
              U.toast('Tentative marquée comme examinée.', { type: 'success' });
            })];
          },
        });
      }

      /* --------------------------------------------------------------------
       * Onglet 5 — les rôles archivés, restaurables (RG-14).
       * ------------------------------------------------------------------ */
      function ongletArchives() {
        var liste = archives();
        if (!liste.length) {
          return U.card('Rôles archivés', U.empty('Aucun rôle archivé.', {
            icon: 'shield-check',
            hint: 'Un rôle archivé reste dans le manifeste — il cesse simplement d’ouvrir une session.',
          }));
        }
        var rows = liste.map(function (r) {
          var f = ficheRole(r) || {};
          return {
            role: r, label: N.ROLES[r].label,
            comptes: utilisateurs().active().filter(function (u) { return u.role === r; }).length,
            archiveLe: f.archiveLe ? C.dateFR(new Date(f.archiveLe)) : '—',
            motif: f.motifArchivage || '—',
          };
        });
        return el('div.space-y-3', null, [
          K.note('<strong>RG-14</strong> — l’archivage est logique : le rôle n’est pas supprimé, ses habilitations '
            + 'sont conservées et la restauration rend immédiatement l’accès à ses comptes.', { tone: 'warning' }),
          U.dataTable({
            title: 'Rôles archivés', rows: rows, exportName: 'roles-archives', pageSize: 10,
            columns: [
              { key: 'label', label: 'Rôle', render: function (r) { return el('span.font-medium.text-slate-800', { text: r.label }); } },
              {
                key: 'comptes', label: 'Comptes bloqués', align: 'right',
                render: function (r) { return r.comptes ? U.badge(C.num(r.comptes), 'danger') : el('span.text-xs.text-slate-300', { text: '—' }); },
              },
              { key: 'archiveLe', label: 'Archivé le', nowrap: true },
              { key: 'motif', label: 'Motif' },
            ],
            rowActions: function (r) {
              return [K.iconBtn('archive-restore', 'Restaurer ce rôle', function () { restaurerRole(r.role); })];
            },
          }),
        ]);
      }

      /* --------------------------------------------------------------------
       * Enregistrement d'une fiche de rôle — création ou mise à jour.
       * ------------------------------------------------------------------ */
      function enregistrer(roleId, valeurs, journal) {
        var f = ficheRole(roleId);
        if (f) colRbac().update(f.id, valeurs);
        else colRbac().insert(Object.assign({ role: roleId, libelleOrigine: N.ROLES[roleId].labelOrigine }, valeurs));
        N.invaliderRbac();
        S.log(journal || 'Modification RBAC', 'M14', 'Rôle', roleId, null, valeurs);
        afficher();
      }

      /* --------------------------------------------------------------------
       * La sous-matrice : trois cases par module, la lecture seule déduite.
       * ------------------------------------------------------------------ */
      function editerRole(roleId) {
        var f = ficheRole(roleId);
        var etat = {};
        modules.forEach(function (m) {
          var d = N.droits(roleId, m.code);
          etat[m.code] = { voir: d.voir, editer: d.editer, annuler: d.annuler };
        });

        var corps = el('div.space-y-3');
        corps.appendChild(K.note('<strong>RG-13</strong> — le médical reste réservé au soignant habilité, le financier '
          + 'et le RH aux profils comptables et RH. Fermer un module le retire du méga-menu, de la recherche globale '
          + '<em>et</em> de ses adresses : l’écran devient inatteignable, pas seulement invisible.',
        { tone: 'warning', icon: 'shield-alert' }));

        var tableau = el('div.max-h-\[26rem\].overflow-auto.rounded-lg.border.border-slate-200');
        var t = el('table.tbl');
        var thead = el('thead');
        thead.appendChild(el('tr', null, [
          el('th', { text: 'Module' }),
          el('th.text-center', { text: 'Voir' }),
          el('th.text-center', { text: 'Éditer' }),
          el('th.text-center', { text: 'Annuler' }),
          el('th.text-center', { text: 'Lecture seule' }),
        ]));
        t.appendChild(thead);
        var tb = el('tbody');

        modules.forEach(function (m) {
          var tr = el('tr');
          tr.appendChild(el('td', null, el('div.min-w-0', null, [
            el('p.text-sm.font-medium.text-slate-800', { text: m.label }),
            el('p.text-xs.text-slate-400', { text: m.domaine + ' · ' + m.code }),
          ])));

          var cases = {};
          ['voir', 'editer', 'annuler'].forEach(function (k) {
            var c = el('input.checkbox', { type: 'checkbox' });
            c.checked = !!etat[m.code][k];
            cases[k] = c;
            tr.appendChild(el('td.text-center', null, c));
          });
          var lecture = el('input.checkbox', { type: 'checkbox' });
          lecture.checked = etat[m.code].voir && !etat[m.code].editer && !etat[m.code].annuler;
          tr.appendChild(el('td.text-center', null, lecture));

          /* La lecture seule n'est pas un quatrième droit indépendant : c'est
             la combinaison « voir sans agir ». Les quatre cases restent donc
             cohérentes entre elles, quel que soit l'ordre des clics. */
          function synchroniser() {
            if (!cases.voir.checked) { cases.editer.checked = false; cases.annuler.checked = false; }
            lecture.checked = cases.voir.checked && !cases.editer.checked && !cases.annuler.checked;
            etat[m.code] = { voir: cases.voir.checked, editer: cases.editer.checked, annuler: cases.annuler.checked };
          }
          ['voir', 'editer', 'annuler'].forEach(function (k) {
            cases[k].addEventListener('change', function () {
              if (k !== 'voir' && cases[k].checked) cases.voir.checked = true;
              synchroniser();
            });
          });
          lecture.addEventListener('change', function () {
            if (lecture.checked) { cases.voir.checked = true; cases.editer.checked = false; cases.annuler.checked = false; }
            synchroniser();
          });

          tb.appendChild(tr);
        });
        t.appendChild(tb);
        tableau.appendChild(t);
        corps.appendChild(tableau);

        /* Deux commandes globales : la Direction ne veut pas cocher trente fois. */
        corps.appendChild(el('div.flex.flex-wrap.gap-2', null, [
          K.btn('Tout ouvrir', {
            size: 'sm', icon: 'check-check',
            onclick: function () { basculerTout(true); },
          }),
          K.btn('Tout en lecture seule', {
            size: 'sm', icon: 'eye',
            onclick: function () { basculerTout('lecture'); },
          }),
          K.btn('Tout fermer', { size: 'sm', icon: 'x', onclick: function () { basculerTout(false); } }),
        ]));

        function basculerTout(mode) {
          var cases = tableau.querySelectorAll('input[type=checkbox]');
          modules.forEach(function (m, i) {
            var base = i * 4;
            var voir = cases[base], editer = cases[base + 1], annuler = cases[base + 2], lecture = cases[base + 3];
            if (mode === true) { voir.checked = true; editer.checked = true; annuler.checked = true; lecture.checked = false; }
            else if (mode === 'lecture') { voir.checked = true; editer.checked = false; annuler.checked = false; lecture.checked = true; }
            else { voir.checked = false; editer.checked = false; annuler.checked = false; lecture.checked = false; }
            etat[m.code] = { voir: voir.checked, editer: editer.checked, annuler: annuler.checked };
          });
        }

        var m = U.modal({
          title: 'Droits du rôle « ' + N.ROLES[roleId].label + ' »',
          subtitle: 'Trois droits par module ; la lecture seule est la combinaison « voir sans agir ».',
          size: 'xl', body: corps,
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Enregistrer les droits', {
              variant: 'primary', icon: 'save',
              onclick: function () {
                var droitsSaisis = {};
                modules.forEach(function (x) { droitsSaisis[x.code] = etat[x.code]; });
                var ouverts = modules.filter(function (x) { return etat[x.code].voir; });
                var figes = ouverts.filter(function (x) { return !etat[x.code].editer && !etat[x.code].annuler; });
                enregistrer(roleId, {
                  droits: droitsSaisis, statut: 'actif',
                  definiLe: C.iso(AUJ), definiPar: S.currentUser(),
                }, 'Modification des droits RBAC');
                m.close();
                U.toast('Droits du rôle « ' + N.ROLES[roleId].label + ' » enregistrés.', {
                  type: 'success',
                  detail: C.num(ouverts.length) + ' module(s) ouvert(s), dont ' + C.num(figes.length) + ' en lecture seule.',
                });
              },
            }),
          ],
        });
        U.icons(corps);
      }

      /* --------------------------------------------------------------------
       * RÉGLAGE ÉCRAN PAR ÉCRAN
       * --------------------------------------------------------------------
       * La matrice par module ne suffisait pas : la Direction demande que le
       * laborantin consulte le répertoire des patients SANS accéder au
       * dossier médical, aux antécédents ni aux documents. Un même module,
       * deux traitements — d'où ce second niveau.
       *
       * Un écran non réglé suit son module : il ne faut pas avoir à déclarer
       * cent quatre-vingts écrans pour en fermer quatre.
       * ------------------------------------------------------------------ */
      function editerEcrans(roleId) {
        var f = ficheRole(roleId);
        var ecransParModule = {};
        N.NAV.forEach(function (dom) {
          dom.modules.forEach(function (m) {
            m.items.forEach(function (it) {
              (ecransParModule[m.code] = ecransParModule[m.code] || {
                label: m.label, domaine: dom.domain, items: [],
              }).items.push(it);
            });
          });
        });

        var etat = {};
        var corps = el('div.space-y-3');
        corps.appendChild(K.note('Un écran <strong>non réglé suit son module</strong> — il ne faut pas déclarer '
          + 'cent quatre-vingts écrans pour en fermer quatre. Une case décochée ici <strong>l’emporte sur le '
          + 'module</strong> : c’est ce qui permet d’ouvrir M1 en lecture tout en fermant le dossier médical.',
        { tone: 'info', icon: 'list-tree' }));

        var selModule = el('select.select');
        Object.keys(ecransParModule).forEach(function (code) {
          selModule.appendChild(el('option', { value: code },
            code + ' — ' + ecransParModule[code].label));
        });
        corps.appendChild(el('div', null, [el('label.label', { text: 'Module' }), selModule]));

        var zone = el('div.max-h-\[22rem\].overflow-auto.rounded-lg.border.border-slate-200');
        corps.appendChild(zone);

        function dessinerModule() {
          var code = selModule.value;
          var mod = ecransParModule[code];
          C.clear(zone);
          var t = el('table.tbl');
          t.appendChild(el('thead', null, el('tr', null, [
            el('th', { text: 'Écran' }),
            el('th.text-center', { text: 'Voir' }),
            el('th.text-center', { text: 'Éditer' }),
            el('th.text-center', { text: 'Annuler' }),
            el('th.text-right', { text: 'Origine' }),
          ])));
          var tb = el('tbody');
          mod.items.forEach(function (it) {
            var courant = etat[it.id] || N.droitsEcran(roleId, it.id, code);
            var surcharge = !!(f && f.droitsEcrans && f.droitsEcrans[it.id]);
            var tr = el('tr');
            tr.appendChild(el('td', null, el('div.min-w-0', null, [
              el('p.truncate.text-sm.text-slate-800', { text: it.label }),
              el('p.font-mono.text-xs.text-slate-400', { text: it.id }),
            ])));
            var cases = {};
            ['voir', 'editer', 'annuler'].forEach(function (k) {
              var cb = el('input.checkbox', { type: 'checkbox' });
              cb.checked = !!courant[k];
              cases[k] = cb;
              cb.addEventListener('change', function () {
                if (k !== 'voir' && cb.checked) cases.voir.checked = true;
                if (!cases.voir.checked) { cases.editer.checked = false; cases.annuler.checked = false; }
                etat[it.id] = {
                  voir: cases.voir.checked, editer: cases.editer.checked, annuler: cases.annuler.checked,
                };
              });
              tr.appendChild(el('td.text-center', null, cb));
            });
            tr.appendChild(el('td.text-right', null,
              surcharge ? U.badge('Réglé', 'navy') : el('span.text-xs.text-slate-400', { text: 'suit le module' })));
            tb.appendChild(tr);
          });
          t.appendChild(tb);
          zone.appendChild(t);
        }
        selModule.addEventListener('change', dessinerModule);
        dessinerModule();

        var m = U.modal({
          title: 'Droits par écran — « ' + N.ROLES[roleId].label + ' »',
          subtitle: 'Un écran l’emporte sur son module', size: 'xl', body: corps,
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Retirer tous les réglages d’écran', {
              icon: 'rotate-ccw',
              onclick: function () {
                enregistrer(roleId, { droitsEcrans: {} }, 'Retrait des réglages d’écran');
                m.close();
                U.toast('Réglages d’écran retirés.', {
                  type: 'success', detail: 'Tous les écrans suivent de nouveau leur module.',
                });
              },
            }),
            K.btn('Enregistrer', {
              variant: 'primary', icon: 'save',
              onclick: function () {
                var existants = (f && f.droitsEcrans) ? Object.assign({}, f.droitsEcrans) : {};
                Object.keys(etat).forEach(function (id) { existants[id] = etat[id]; });
                enregistrer(roleId, { droitsEcrans: existants, statut: 'actif' },
                  'Réglage des droits par écran');
                m.close();
                var fermes = Object.keys(existants).filter(function (id) { return !existants[id].voir; });
                U.toast('Droits par écran enregistrés.', {
                  type: 'success',
                  detail: C.num(Object.keys(existants).length) + ' écran(s) réglé(s), dont '
                    + C.num(fermes.length) + ' fermé(s).',
                });
              },
            }),
          ],
        });
        U.icons(corps);
      }

      /* --------------------------------------------------------------------
       * IMPORTATION : UN DROIT PAR JEU (lot IMP-A, 11/11/2026)
       * --------------------------------------------------------------------
       * Trois cases par jeu d'import (voir, importer, annuler), à côté des trois cases par module et par écran, SANS les modifier. Ce droit n'est pas celui d'éditer l'écran
       * qui héberge le bouton : le gestionnaire qui édite « Référentiel produits » n'importe pas pour autant un jeu qu'il ne détient pas. La Direction a demandé qu'on puisse
       * ouvrir l'import à l'assistant comptable PLUS TARD, sans code : c'est cette fenêtre. Les jeux refusés (clinique, paie nominative, pièces émises, sécurité) n'existent
       * pas ici : il n'y a rien à leur accorder. Une case cochée l'emporte sur le défaut du manifeste, dans les deux sens.
       * ------------------------------------------------------------------ */
      function editerImports(roleId) {
        var f = ficheRole(roleId);
        var etat = {};
        var corps = el('div.space-y-3');
        corps.appendChild(K.note('Le droit d’importer est <strong>propre à chaque jeu</strong> : <strong>voir</strong> (le modèle, l’historique de ses lots, la rangée « Importation de données » du ruban), '
          + '<strong>importer</strong> (vérifier un fichier et confirmer) et <strong>annuler</strong> (défaire un lot). Il n’est <strong>ni déduit ni emporté</strong> par le droit d’éditer un écran. '
          + 'Une case cochée ici l’emporte sur le défaut du manifeste ; un rôle créé part de zéro. Les importations cliniques, de paie nominative, de pièces émises et de sécurité n’existent pas : aucun jeu à accorder.',
          { tone: 'info', icon: 'file-up' }));
        var zone = el('div.max-h-\[22rem\].overflow-auto.rounded-lg.border.border-slate-200');
        var t = el('table.tbl');
        t.appendChild(el('thead', null, el('tr', null, [
          el('th', { text: 'Jeu d’import' }), el('th.text-center', { text: 'Voir' }), el('th.text-center', { text: 'Importer' }),
          el('th.text-center', { text: 'Annuler' }), el('th.text-right', { text: 'Origine' }),
        ])));
        var tb = el('tbody');
        N.IMPORTS.forEach(function (j) {
          var courant = N.droitImport(roleId, j.id);
          var regle = !!(f && f.droitsImport && f.droitsImport[j.id]);
          var tr = el('tr', { 'data-jeu': j.id });
          tr.appendChild(el('td', null, el('div.min-w-0', null, [
            el('p.truncate.text-sm.text-slate-800', { text: j.libelle }),
            el('p.text-xs.text-slate-400', { text: j.id + ' · ' + (j.sensibilite === 'restreinte' ? 'restreint (valeurs jamais recopiées)' : 'courant') + ' · doublon : ' + j.doublon }),
          ])));
          var cases = {};
          ['voir', 'importer', 'annuler'].forEach(function (k) {
            var cb = el('input.checkbox', { type: 'checkbox', 'data-droit': k });
            cb.checked = !!courant[k];
            cases[k] = cb;
            cb.addEventListener('change', function () {
              if (k !== 'voir' && cb.checked) cases.voir.checked = true;
              if (!cases.voir.checked) { cases.importer.checked = false; cases.annuler.checked = false; }
              etat[j.id] = { voir: cases.voir.checked, importer: cases.importer.checked, annuler: cases.annuler.checked };
            });
            tr.appendChild(el('td.text-center', null, cb));
          });
          tr.appendChild(el('td.text-right', null, regle ? U.badge('Réglé', 'navy') : el('span.text-xs.text-slate-400', { text: 'défaut du manifeste' })));
          tb.appendChild(tr);
        });
        t.appendChild(tb);
        zone.appendChild(t);
        corps.appendChild(zone);
        var m = U.modal({
          title: 'Importations du rôle « ' + N.ROLES[roleId].label + ' »',
          subtitle: 'Un droit par jeu d’import', size: 'xl', body: corps,
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Retirer les réglages d’importation', {
              icon: 'rotate-ccw',
              onclick: function () {
                enregistrer(roleId, { droitsImport: {} }, 'Retrait des réglages d’importation');
                m.close();
                U.toast('Réglages d’importation retirés.', { type: 'success', detail: 'Chaque jeu suit de nouveau le défaut du manifeste.' });
              },
            }),
            K.btn('Enregistrer', {
              variant: 'primary', icon: 'save',
              onclick: function () {
                var existants = (f && f.droitsImport) ? Object.assign({}, f.droitsImport) : {};
                Object.keys(etat).forEach(function (id) { existants[id] = etat[id]; });
                enregistrer(roleId, { droitsImport: existants, statut: 'actif' }, 'Réglage des droits d’importation');
                m.close();
                var ouverts = Object.keys(existants).filter(function (id) { return existants[id].importer; });
                U.toast('Droits d’importation enregistrés.', { type: 'success', detail: C.num(Object.keys(existants).length) + ' jeu(x) réglé(s), dont ' + C.num(ouverts.length) + ' à importer.' });
              },
            }),
          ],
        });
        U.icons(corps);
      }

      /* --------------------------------------------------------------------
       * GESTES RÉSERVÉS : UN DROIT PAR GESTE (lot B, 13/11/2026)
       * --------------------------------------------------------------------
       * Une case par geste que le manifeste réserve (aujourd'hui : valider un seuil de variation brutale du laboratoire). Le droit s'accorde au RÔLE, jamais à un agent. Une case
       * cochée ou décochée ici l'emporte sur l'origine du manifeste, dans les deux sens ; « Retirer les réglages » rend chaque geste à son origine. Ce droit n'ouvre pas l'écran
       * du geste : l'écran se règle par « Régler écran par écran ».
       * ------------------------------------------------------------------ */
      function editerGestes(roleId) {
        var f = ficheRole(roleId);
        var etat = {};
        var corps = el('div.space-y-3');
        corps.appendChild(K.note('Un <strong>geste réservé</strong> engage un professionnel nommé : il ne se déduit d’aucun droit d’écran. Une case cochée ici l’emporte sur l’origine du manifeste, '
          + 'dans les deux sens. Le droit s’accorde au <strong>rôle</strong>, jamais à un agent ; il n’ouvre <strong>pas</strong> l’écran du geste (à régler écran par écran).',
        { tone: 'info', icon: 'stamp' }));
        var zone = el('div.rounded-lg.border.border-slate-200');
        var t = el('table.tbl');
        t.appendChild(el('thead', null, el('tr', null, [
          el('th', { text: 'Geste' }), el('th.text-center', { text: 'Accordé' }), el('th.text-right', { text: 'Origine' }),
        ])));
        var tb = el('tbody');
        N.GESTES.forEach(function (g) {
          var regle = !!(f && f.droitsGestes && (f.droitsGestes[g.id] === true || f.droitsGestes[g.id] === false));
          var tr = el('tr', { 'data-geste': g.id });
          tr.appendChild(el('td', null, el('div.min-w-0', null, [
            el('p.text-sm.text-slate-800', { text: g.libelle }),
            el('p.text-xs.text-slate-400', { text: g.id + ' · écran du geste : ' + g.ecran }),
          ])));
          var cb = el('input.checkbox', { type: 'checkbox', 'data-geste-case': g.id });
          cb.checked = N.droitGeste(roleId, g.id);
          cb.addEventListener('change', function () { etat[g.id] = cb.checked; });
          tr.appendChild(el('td.text-center', null, cb));
          tr.appendChild(el('td.text-right', null, regle ? U.badge('Réglé', 'navy') : el('span.text-xs.text-slate-400', { text: 'origine du manifeste' })));
          tb.appendChild(tr);
        });
        t.appendChild(tb);
        zone.appendChild(t);
        corps.appendChild(zone);
        var m = U.modal({
          title: 'Gestes réservés du rôle « ' + N.ROLES[roleId].label + ' »',
          subtitle: 'Un droit par geste', size: 'lg', body: corps,
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Retirer les réglages', {
              icon: 'rotate-ccw',
              onclick: function () {
                enregistrer(roleId, { droitsGestes: {} }, 'Retrait des réglages de gestes réservés');
                m.close();
                U.toast('Réglages de gestes retirés.', { type: 'success', detail: 'Chaque geste suit de nouveau l’origine du manifeste.' });
              },
            }),
            K.btn('Enregistrer', {
              variant: 'primary', icon: 'save',
              onclick: function () {
                var existants = (f && f.droitsGestes) ? Object.assign({}, f.droitsGestes) : {};
                Object.keys(etat).forEach(function (id) { existants[id] = etat[id]; });
                enregistrer(roleId, { droitsGestes: existants, statut: 'actif' }, 'Réglage des gestes réservés');
                m.close();
                U.toast('Gestes réservés enregistrés.', { type: 'success' });
              },
            }),
          ],
        });
        U.icons(corps);
      }

      /* --------------------------------------------------------------------
       * CRÉATION D'UN RÔLE
       * --------------------------------------------------------------------
       * Un rôle créé part de ZÉRO : il n'apparaît dans aucune liste du
       * manifeste, donc il n'ouvre rien tant que l'administrateur ne lui a
       * rien ouvert. C'est le comportement sûr — l'inverse donnerait tous les
       * droits à un rôle qu'on vient d'inventer.
       * ------------------------------------------------------------------ */
      function creerRole() {
        var f = U.form([
          { name: 'libelle', label: 'Intitulé du rôle', type: 'text', required: true, col: 'full' },
          { name: 'libelleCourt', label: 'Intitulé abrégé', type: 'text',
            hint: 'Affiché au bandeau, quand la place manque.' },
          {
            name: 'id', label: 'Identifiant technique', type: 'text', required: true,
            hint: 'Sans espace ni accent — il sert de clé dans les habilitations.',
          },
          {
            name: 'couleur', label: 'Couleur', type: 'select',
            options: [{ value: 'navy', label: 'Bleu institutionnel' }, { value: 'info', label: 'Bleu clair' },
              { value: 'success', label: 'Vert' }, { value: 'warning', label: 'Orange' },
              { value: 'danger', label: 'Rouge' }, { value: 'neutral', label: 'Gris' }],
          },
          {
            name: 'accueil', label: 'Écran d’accueil', type: 'select', required: true,
            options: N.ids().filter(function (id) { return /^dash-/.test(id); })
              .map(function (id) { var e = N.get(id); return { value: id, label: e ? e.label : id }; }),
          },
          { name: 'motif', label: 'Raison d’être de ce rôle', type: 'textarea', rows: 2, col: 'full' },
        ], { couleur: 'neutral', accueil: 'dash-admin' });

        var m = U.modal({
          title: 'Nouveau rôle', size: 'lg',
          body: el('div.space-y-3', null, [
            K.note('Le rôle est créé <strong>tous modules fermés</strong>. C’est délibéré : certains modules '
              + 'sont ouverts « à tous les rôles » au manifeste, ce qui a été écrit pour les rôles existants '
              + 'et non pour ceux qu’on inventera ensuite. Ouvrez-lui explicitement ce qu’il doit voir — '
              + 'module par module, puis écran par écran pour les exceptions.',
            { tone: 'warning', icon: 'shield-alert' }),
            f,
          ]),
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Créer le rôle', {
              variant: 'primary', icon: 'user-plus',
              onclick: function () {
                var v = f.collect();
                if (!v) return;
                var id = String(v.id).toLowerCase()
                  .normalize('NFD').replace(/[\u0300-\u036f]/g, '')
                  .replace(/[^a-z0-9]/g, '');
                if (!id) { U.toast('Identifiant technique invalide.', { type: 'error' }); return; }
                if (N.ROLES[id]) {
                  U.toast('Ce rôle existe déjà.', {
                    type: 'error', detail: N.ROLES[id].label + ' porte déjà l’identifiant « ' + id + ' ».',
                  });
                  return;
                }
                /* Chaque module est FERMÉ explicitement. Sans cela, les
                   modules portant « tous les rôles » au manifeste — M1, les
                   rapports — s'ouvriraient d'eux-mêmes à un rôle qu'on vient
                   d'inventer. « Tous » a été écrit pour les rôles existants,
                   pas pour ceux à venir. */
                var ferme = {};
                tousModules().forEach(function (x) {
                  ferme[x.code] = { voir: false, editer: false, annuler: false };
                });
                /* Un écran UNIVERSEL ne cède que devant une surcharge d'ÉCRAN (nav.js, 29/10/2026) : fermer les
                   modules ne suffit plus à garder un rôle neuf à zéro écran. On les ferme donc nommément — l'administrateur
                   rouvre ensuite, un par un, ce qu'il veut. */
                /* Et AUCUN jeu d'import : un rôle neuf part de zéro, nommément (lot IMP-A). */
                var fermesImport = {};
                N.IMPORTS.forEach(function (j) { fermesImport[j.id] = { voir: false, importer: false, annuler: false }; });
                /* Et AUCUN geste réservé (lot B) : un rôle neuf part de zéro, nommément. */
                var fermesGestes = {};
                N.GESTES.forEach(function (g) { fermesGestes[g.id] = false; });
                var fermesEcrans = {};
                N.ids().forEach(function (idEcran) {
                  var e = N.get(idEcran);
                  if (e && e.universel) fermesEcrans[idEcran] = { voir: false, editer: false, annuler: false };
                });
                /* Upsert : si une fiche existe déjà pour cet identifiant —
                   un rôle archivé qu'on recrée, par exemple — on la reprend
                   plutôt que d'en poser une seconde. */
                var dejaLa = ficheRole(id);
                if (dejaLa) {
                  colRbac().update(dejaLa.id, {
                    nouveau: true, statut: 'actif', libelle: v.libelle,
                    libelleCourt: v.libelleCourt || v.libelle, libelleOrigine: v.libelle,
                    couleur: v.couleur, accueil: v.accueil, motif: v.motif,
                    droits: ferme, droitsEcrans: fermesEcrans, droitsImport: fermesImport, droitsGestes: fermesGestes,
                  });
                  N.invaliderRbac();
                  m.close(); afficher();
                  U.toast('Rôle « ' + v.libelle + ' » rétabli.', { type: 'success' });
                  return;
                }
                colRbac().insert({
                  role: id, nouveau: true, statut: 'actif',
                  libelle: v.libelle, libelleCourt: v.libelleCourt || v.libelle,
                  libelleOrigine: v.libelle,
                  couleur: v.couleur, accueil: v.accueil, motif: v.motif,
                  droits: ferme, droitsEcrans: fermesEcrans, droitsImport: fermesImport, droitsGestes: fermesGestes,
                  definiLe: C.iso(AUJ), definiPar: S.currentUser(),
                });
                N.invaliderRbac();
                S.log('Création d’un rôle', 'M14', 'Rôle', id, null, { libelle: v.libelle });
                m.close();
                afficher();
                U.toast('Rôle « ' + v.libelle + ' » créé.', {
                  type: 'success', duration: 9000,
                  detail: 'Les ' + C.num(tousModules().length) + ' modules sont fermés : le rôle n’ouvre aucun '
                    + 'écran. Lui régler ses droits avec « Modifier les droits », puis « Régler écran par écran » '
                    + 'pour les exceptions.',
                });
              },
            }),
          ],
        });
      }

      /* --------------------------------------------------------------------
       * Renommage — le libellé se propage à tout le prototype.
       * ------------------------------------------------------------------ */
      function renommerRole(roleId) {
        var f = U.form([
          {
            name: 'libelle', label: 'Intitulé du rôle', type: 'text', required: true,
            hint: 'Intitulé d’origine : ' + N.ROLES[roleId].labelOrigine,
          },
        ], { libelle: N.ROLES[roleId].label });

        var m = U.modal({
          title: 'Renommer le rôle', subtitle: N.ROLES[roleId].labelOrigine, size: 'md',
          body: el('div.space-y-3', null, [
            K.note('Le nouvel intitulé s’applique <strong>partout</strong> — méga-menu, bandeau de session, '
              + 'états imprimés, journal d’audit. Les habilitations ne changent pas : renommer n’est pas '
              + 'redéfinir.', { tone: 'info' }),
            f,
          ]),
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Renommer', {
              variant: 'primary', icon: 'save',
              onclick: function () {
                var v = f.collect();
                if (!v) return;
                var ancien = N.ROLES[roleId].label;
                enregistrer(roleId, { libelle: v.libelle, statut: 'actif' }, 'Renommage de rôle');
                m.close();
                U.toast('Rôle renommé.', {
                  type: 'success', detail: ancien + ' → ' + v.libelle,
                  undo: function () {
                    enregistrer(roleId, { libelle: N.ROLES[roleId].labelOrigine === ancien ? null : ancien });
                  },
                });
              },
            }),
          ],
        });
      }

      /* --------------------------------------------------------------------
       * Archivage — jamais de suppression (RG-14).
       * ------------------------------------------------------------------ */
      function archiverRole(roleId) {
        var comptes = utilisateurs().active().filter(function (u) { return u.role === roleId; });
        var session = S.session() || {};
        if (session.role === roleId) {
          U.toast('Impossible d’archiver le rôle de la session en cours.', {
            type: 'error', detail: 'Se connecter avec un autre profil pour procéder.',
          });
          return;
        }
        U.confirm({
          title: 'Archiver le rôle « ' + N.ROLES[roleId].label + ' » ?',
          message: comptes.length
            ? '<strong>' + C.num(comptes.length) + ' compte(s)</strong> sont rattachés à ce rôle. '
              + 'Ils ne pourront plus ouvrir de session : la connexion sera refusée par une modale d’échec '
              + 'et chaque tentative vous sera signalée sur cet écran.<br><br>'
              + 'Conformément à <strong>RG-14</strong>, le rôle n’est pas supprimé — il reste restaurable, '
              + 'avec ses habilitations.'
            : 'Aucun compte n’est rattaché à ce rôle. L’archivage reste logique (RG-14) et se défait.',
          confirmLabel: 'Archiver le rôle', danger: true, requireMotif: true,
        }).then(function (rep) {
          if (!rep) return;
          enregistrer(roleId, {
            statut: 'archive', archiveLe: C.iso(AUJ), archivePar: S.currentUser(),
            motifArchivage: rep.motif,
          }, 'Archivage de rôle');
          U.toast('Rôle archivé.', {
            type: 'success',
            detail: comptes.length ? C.num(comptes.length) + ' compte(s) désormais bloqué(s).' : null,
            undo: function () { enregistrer(roleId, { statut: 'actif' }, 'Restauration de rôle'); },
            undoMessage: 'Archivage annulé — le rôle est de nouveau actif.',
          });
        });
      }

      function restaurerRole(roleId) {
        enregistrer(roleId, { statut: 'actif', restaureLe: C.iso(AUJ), restaurePar: S.currentUser() },
          'Restauration de rôle');
        U.toast('Rôle « ' + N.ROLES[roleId].label + ' » restauré.', {
          type: 'success', detail: 'Ses comptes peuvent de nouveau se connecter.',
        });
      }

      /* --------------------------------------------------------------------
       * Impression de la matrice.
       * ------------------------------------------------------------------ */
      function imprimerMatrice() {
        var lignes = actifs().map(function (r) {
          var ouverts = modules.filter(function (m) { return N.droits(r, m.code).voir; });
          var figes = ouverts.filter(function (m) { return N.droits(r, m.code).lectureSeule; });
          return {
            role: N.ROLES[r].label,
            comptes: C.num(utilisateurs().active().filter(function (u) { return u.role === r; }).length),
            modules: ouverts.map(function (m) { return m.code; }).join(', ') || '—',
            lecture: figes.map(function (m) { return m.code; }).join(', ') || '—',
          };
        });
        P.etat({
          titre: 'Matrice des droits d’accès (RBAC)',
          sousTitre: 'Politique de sécurité — situation au ' + C.dateFR(AUJ),
          cartouche: [['Rôles actifs', C.num(actifs().length)],
            ['Rôles archivés', C.num(archives().length)],
            ['Modules protégés', C.num(modules.length)],
            ['Comptes utilisateurs', C.num(utilisateurs().active().length)],
            ['Date d’édition', C.dateFR(AUJ)]],
          contenu: el('div.space-y-3', null, [
            P.tableau([
              { label: 'Rôle', key: 'role' },
              { label: 'Comptes', align: 'right', key: 'comptes' },
              { label: 'Modules accessibles', key: 'modules' },
              { label: 'Dont lecture seule', key: 'lecture' },
            ], lignes),
            el('p.mt-3.text-\[10px\].italic', {
              text: 'Conformément à la règle RG-13, l’accès aux données médicales est réservé au personnel soignant '
                + 'habilité, et l’accès aux données financières et de ressources humaines aux profils comptables '
                + 'et RH habilités. Conformément à RG-14, un rôle retiré est archivé et non supprimé. '
                + 'Toute dérogation doit être motivée et tracée.',
            }),
          ]),
          signatures: [{ role: 'L’Administrateur système' },
            { role: 'La Directrice Administrative', nom: 'TAKI Alimatou' },
            { role: 'Le Directeur Médical', nom: 'BASSONGUI Chabi Séko' }],
        });
      }
    },
  });

  /* ==========================================================================
   * SESSIONS DE POSTE
   * --------------------------------------------------------------------------
   * Le registre `sessionsUtilisateur` tient UNE FICHE PAR SESSION : active,
   * suspendue (verrou d'inactivité) ou clôturée. « Clôturer » change le STATUT
   * de la fiche (date, heure et auteur écrits, RG-12) ; le poste visé retombe sur
   * la connexion à son prochain geste. Une session clôturée ne se rouvre pas et
   * ne se supprime pas (RG-14) : elle reste au registre, filtrable.
   *
   * Les douze premières fiches sont le jeu de DÉMONSTRATION (tirage à graine
   * 3413, comptes actifs) : amorcées par l'écran, marquées `source:
   * 'demonstration'`. Les sessions réelles de ce poste s'ajoutent à la
   * connexion (`SIGH.sessions.assurer`). L'inactivité n'est relevée que pour le
   * jeu de démonstration : le poste ne mesure pas l'activité de ses propres
   * sessions, il pose seulement le verrou.
   * ======================================================================== */
  function amorcerSessions() {
    var col = S.collection('sessionsUtilisateur', { module: 'M14', entite: 'session', prefix: 'SES' });
    if (!S.amorcable('sessionsUtilisateur')) return col;
    var db = S.raw();
    if ((db.sessionsUtilisateur || []).some(function (f) { return f.source === 'demonstration'; })) return col;
    var rnd = C.seeded(3413);
    utilisateurs().active().filter(function (u) { return u.actif; }).slice(0, 12).forEach(function (u, i) {
      var debut = new Date(AUJ.getTime());
      debut.setHours(C.between(rnd, 7, 15), C.between(rnd, 0, 59), 0, 0);
      var inactivite = C.between(rnd, 0, 25);
      var poste = 'POSTE-' + C.pick(rnd, ['ACCUEIL', 'CAISSE', 'PHARMA', 'LABO', 'COMPTA', 'DIR', 'SOINS']);
      var ip = '192.168.1.' + C.between(rnd, 10, 60);
      db.sessionsUtilisateur.push({
        id: 'SES-D' + C.pad(i + 1, 2), statut: 'actif', source: 'demonstration', utilisateurId: u.id,
        identifiant: u.identifiant, nomComplet: u.nomComplet, role: u.role, poste: poste, adresseIp: ip,
        debut: debut.toISOString(), derniereActivite: debut.toISOString(), inactivite: inactivite,
        etat: inactivite >= 15 ? 'suspendue' : 'active',
        _creePar: 'Système', _creeLe: debut.toISOString(),
      });
    });
    S.save();
    return col;
  }

  global.SIGH.screen('m14-sessions', {
    title: 'Sessions actives',
    regle: 'Le registre tient une fiche par session : <strong>active</strong>, <strong>suspendue</strong> ou <strong>clôturée</strong>. '
      + 'Une session ne se crée ni ne se modifie ici : elle se <strong>clôture</strong> (statut, date, heure et auteur écrits, RG-12). '
      + 'Une session clôturée ne se rouvre pas et ne s’efface pas (RG-14) ; le poste retombe sur la connexion à son prochain geste.',
    description: 'Connexions en cours, postes de travail et délai d’inactivité avant verrouillage.',
    render: function (root) {
      amorcerSessions();
      var M = global.SIGH.sessions;
      var host = el('div.space-y-4');
      root.appendChild(host);

      function lignes() {
        var cle = function (f) { return f.debut || ''; };
        return C.sortBy(M.collection().all().filter(function (f) { return f.statut !== 'archive'; }), cle, 'desc').map(function (f) {
          return {
            id: f.id, identifiant: f.identifiant, nomComplet: f.nomComplet, role: f.role, poste: f.poste,
            adresseIp: f.adresseIp || null, debut: f.debut, etat: f.etat || 'active',
            inactivite: f.source === 'demonstration' ? f.inactivite : null,
            clotureLe: f.clotureLe || null, cloturePar: f.cloturePar || null,
          };
        });
      }

      function demander(r) {
        var propre = (S.session() || {}).sessionId === r.id;
        U.confirm({
          title: propre ? 'Clôturer VOTRE session ?' : 'Clôturer la session de ' + r.nomComplet + ' ?',
          message: propre
            ? 'Il s’agit de votre propre session : vous serez déconnecté immédiatement de ce poste et ramené à la connexion. L’opération est journalisée.'
            : 'L’utilisateur sera déconnecté du poste ' + r.poste + ' à son prochain geste. L’opération est journalisée. Une session clôturée ne se rouvre pas.',
          confirmLabel: propre ? 'Clôturer ma session' : 'Clôturer la session', danger: true,
        }).then(function (ok) {
          if (!ok) return;
          var res = M.cloturer(r.id, { confirmePropre: propre });
          if (!res.ok) {
            U.toast(res.motif, { type: 'error', detail: res.geste });
            afficher();
            return;
          }
          U.toast('Session clôturée.', { type: 'success', detail: r.nomComplet + ' (' + r.poste + ')' });
          if (res.propre) { global.SIGH.app.controlerCloture(); return; }
          afficher();
        });
      }

      /* LE VERROU D'UN POSTE DE SECOURS (P3, 11/11/2026) : délai en base (5 minutes, À VALIDER), poste désigné au poste lui-même. La commande est ABSENTE
         pour qui ne règle pas (administrateur et Directrice Administrative seuls) ; le moteur refait le contrôle. */
      function carteSecours() {
        var VS = global.SIGH.verrouSecours;
        var secours = VS.posteDeSecours();
        var corps = el('div.space-y-3');
        corps.appendChild(K.note('Un poste partagé de secours, où un agent sans téléphone ouvre sa propre session, se verrouille plus vite qu’un poste ordinaire. '
          + 'Le délai de secours est une <strong>valeur d’attente proposée par l’équipe, à valider par la Direction</strong> : aucun document ne la fixe. '
          + 'Le délai ordinaire (CDCT 12.2) ne change pas.', { tone: 'info', icon: 'timer' }));
        corps.appendChild(el('dl', { class: 'grid gap-2 text-sm sm:grid-cols-3' }, [
          el('div', null, [el('dt.text-xs.text-slate-500', { text: 'Poste ordinaire' }), el('dd.font-semibold.text-slate-800', { text: VS.delaiOrdinaire() + ' min', 'data-secours': 'ordinaire' })]),
          el('div', null, [el('dt.text-xs.text-slate-500', { text: 'Poste de secours' }), el('dd.flex.items-center.gap-2.font-semibold.text-slate-800', null, [
            el('span', { text: VS.delaiSecours() + ' min', 'data-secours': 'secours' }), U.badge('À valider', 'warning')])]),
          el('div', null, [el('dt.text-xs.text-slate-500', { text: 'Ce poste' }), el('dd.font-semibold.text-slate-800', { 'data-secours': 'ce-poste',
            text: (secours ? 'Poste de secours' : 'Poste ordinaire') + ' : verrou à ' + VS.delaiPoste() + ' min' })]),
        ]));
        var actions = [];
        if (VS.peutRegler() && K.droits('M14').editer) {
          actions.push(K.btn('Régler le délai de secours', { size: 'sm', icon: 'sliders-horizontal', onclick: function () {
            var f = U.form([
              { name: 'minutes', label: 'Délai de verrou d’un poste de secours (minutes)', type: 'number', required: true, min: VS.BORNES[0], max: VS.BORNES[1], col: 'full',
                help: 'Entier de ' + VS.BORNES[0] + ' à ' + VS.BORNES[1] + '. Valeur d’attente de ' + VS.DEFAUT_MIN + ' minutes, à valider par la Direction.' },
              { name: 'motif', label: 'Motif (facultatif)', col: 'full' },
            ], { minutes: VS.delaiSecours() });
            var m = U.modal({ title: 'Délai de verrou d’un poste de secours', size: 'md', body: f, footer: [
              K.btn('Annuler', { onclick: function () { m.close(); } }),
              K.btn('Enregistrer', { variant: 'primary', icon: 'save', onclick: function () {
                var v = f.collect(); if (!v) return;
                var r = VS.definirDelai({ minutes: v.minutes, motif: v.motif });
                if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
                m.close(); U.toast('Délai de secours réglé à ' + r.minutes + ' min.', { type: 'success' }); afficher();
              } }),
            ] });
          } }));
          actions.push(K.btn(secours ? 'Retirer la désignation de ce poste' : 'Désigner ce poste comme poste de secours', { size: 'sm', icon: 'monitor', onclick: function () {
            var r = VS.definirPoste(!secours);
            if (!r.ok) { U.toast(r.motif, { type: 'error', detail: r.geste }); return; }
            U.toast(r.secours ? 'Ce poste est un poste de secours : verrou à ' + r.delaiMinutes + ' min.' : 'Ce poste est un poste ordinaire : verrou à ' + r.delaiMinutes + ' min.', { type: 'success' });
            afficher();
          } }));
        }
        return U.card('Verrou d’un poste de secours', corps, actions);
      }

      function afficher() {
        C.clear(host);
        var rows = lignes();
        var ouvertes = rows.filter(function (r) { return r.etat !== 'cloturee'; });
        host.appendChild(U.kpiGrid([
          { label: 'Sessions ouvertes', value: C.num(ouvertes.length), icon: 'monitor', tone: 'navy' },
          { label: 'Postes distincts', value: C.num(Object.keys(C.groupBy(ouvertes, 'poste')).length), icon: 'network', tone: 'info' },
          { label: 'Verrouillées pour inactivité', value: C.num(rows.filter(function (r) { return r.etat === 'suspendue'; }).length), icon: 'lock', tone: 'warning' },
          { label: 'Clôturées', value: C.num(rows.filter(function (r) { return r.etat === 'cloturee'; }).length), icon: 'log-out', tone: 'neutral', hint: 'Conservées au registre' },
          { label: 'Délai de verrouillage', value: '15 min', icon: 'timer', tone: 'neutral', hint: 'Postes partagés' },
        ]));

        host.appendChild(K.note('Sur les postes partagés (accueil et caisse), un délai d’inactivité de 15 minutes entraîne le <strong>verrouillage automatique de l’écran</strong>. '
          + 'Clôturer une session va plus loin : elle est <strong>fermée</strong>, et l’agent doit se reconnecter.', { tone: 'info', icon: 'lock' }));
        host.appendChild(carteSecours());

        var libEtat = function (e) { return M.ETATS[e] || e; };
        host.appendChild(U.dataTable({
          title: 'Sessions', rows: rows, exportName: 'sessions', pageSize: 15,
          filters: [{ name: 'etat', label: 'État', options: [
            { value: 'active', label: 'Actives' }, { value: 'suspendue', label: 'Suspendues' }, { value: 'cloturee', label: 'Clôturées' },
            { value: 'ouverte', label: 'Ouvertes (actives et suspendues)' },
          ], match: function (r, v) { return v === 'ouverte' ? r.etat !== 'cloturee' : r.etat === v; } }],
          columns: [
            { key: 'identifiant', label: 'Identifiant', nowrap: true, render: function (r) { return el('span.font-mono.text-xs.font-semibold', { text: r.identifiant }); } },
            { key: 'nomComplet', label: 'Utilisateur' },
            { key: 'role', label: 'Rôle', text: function (r) { return roleLabel(r.role); }, render: function (r) { return U.badge(roleLabel(r.role), 'navy'); } },
            { key: 'poste', label: 'Poste', nowrap: true, render: function (r) { return el('span.font-mono.text-xs', { text: r.poste }); } },
            { key: 'adresseIp', label: 'Adresse réseau', nowrap: true, text: function (r) { return r.adresseIp || '—'; }, render: function (r) { return el('span.font-mono.text-xs.text-slate-500', { text: r.adresseIp || '—' }); } },
            {
              key: 'debut', label: 'Ouverture', nowrap: true,
              text: function (r) { return C.heure(r.debut); },
              render: function (r) { return C.heure(r.debut); },
            },
            {
              key: 'inactivite', label: 'Inactivité', align: 'right',
              text: function (r) { return r.inactivite == null ? '—' : r.inactivite + ' min'; },
              render: function (r) {
                if (r.inactivite == null) return el('span.text-slate-400', { text: '—' });
                return el('span.num', { class: r.inactivite >= 15 ? 'font-semibold text-warning-600' : 'text-slate-600', text: r.inactivite + ' min' });
              },
            },
            {
              key: 'etat', label: 'État',
              text: function (r) { return libEtat(r.etat); },
              render: function (r) {
                return U.badge(libEtat(r.etat), r.etat === 'cloturee' ? 'neutral' : r.etat === 'suspendue' ? 'warning' : 'success');
              },
            },
            {
              key: 'clotureLe', label: 'Clôture', nowrap: true,
              text: function (r) { return r.clotureLe ? C.dateHeure(r.clotureLe) + ' ' + (r.cloturePar || '') : '—'; },
              render: function (r) {
                if (!r.clotureLe) return el('span.text-slate-400', { text: '—' });
                return el('div', null, [
                  el('p.text-xs.text-slate-700', { text: C.dateHeure(r.clotureLe) }),
                  el('p.text-xs.text-slate-400', { text: 'par ' + (r.cloturePar || '') }),
                ]);
              },
            },
          ],
          rowActions: function (r) {
            if (r.etat === 'cloturee') return [];
            return [K.commande('Clôturer', {
              moduleCode: 'M14', size: 'sm', variant: 'danger', icon: 'log-out',
              onclick: function () { demander(r); },
            })];
          },
        }));
      }
      afficher();
      return null;
    },
  });

  /* ==========================================================================
   * SECURITÉ DES UTILISATEURS (01/11/2026)
   * --------------------------------------------------------------------------
   * Retour de la Direction : « l'écran Sécurité des utilisateurs n'est pas
   * implémenté ». Aucun écran ne portait ce nom : la sécurité des comptes était
   * éparpillée entre `m14-utilisateurs` (création, double facteur), `m14-roles`
   * (tentatives refusées) et `m14-sessions`. Cet écran RASSEMBLE, il ne
   * duplique pas : la politique est ici (une fiche, `politiqueSecurite`), les
   * comptes restent ceux de `m14-utilisateurs`, les tentatives celles de
   * `tentativesConnexion`, les sessions celles du registre de `m14-sessions`.
   *
   * SOURCES ET HONNÊTETÉ. Chaque paramètre dit d'où il vient. Ce qu'aucun
   * document ne fixe est marqué « proposition à valider » : la profondeur de
   * l'historique des mots de passe n'a aucune source. Et chaque paramètre dit
   * s'il est APPLIQUÉ par la maquette : seul le délai d'inactivité l'est
   * (verrou de session) ; le verrou après échecs est appliqué par le serveur (5 échecs en
   * 15 minutes) et par le poste (A5).
   *
   * Un mot de passe ne passe jamais ici : « imposer la réinitialisation »
   * oblige l'agent à en choisir un nouveau à sa prochaine connexion, rien de
   * plus. Droits : administrateur seul.
   * ======================================================================== */
  var POLITIQUE_DEFAUT = {
    longueurMin: 8, expirationJours: 90, historique: 5, echecsMax: 0, blocageMin: 15, inactiviteMin: 15,
  };
  var PARAMETRES_POLITIQUE = [
    { cle: 'longueurMin', libelle: 'Longueur minimale du mot de passe', unite: 'caractères', min: 8, max: 64,
      source: 'Politique affichée par l’écran de réinitialisation (écart E1107)',
      application: 'Appliquée : 8 caractères minimum à la création et au changement (serveur)' },
    { cle: 'expirationJours', libelle: 'Durée de validité du mot de passe', unite: 'jours', min: 0, max: 365,
      source: 'Renouvellement à 90 jours affiché par la maquette (écart E1107)',
      application: 'Calculée par cet écran (mots de passe à renouveler)' },
    { cle: 'historique', libelle: 'Historique des mots de passe interdits', unite: 'derniers', min: 0, max: 24,
      source: 'Proposition à valider : aucun document ne fixe cette profondeur',
      application: 'Non appliquée par la maquette' },
    { cle: 'echecsMax', libelle: 'Échecs de connexion avant blocage', unite: 'échecs', min: 0, max: 10,
      source: 'CDCT §12.2 (verrouillage après échecs successifs) ; levé par la Direction le 27/11/2026 (0 = aucun verrou)',
      application: 'Levée du 27/11/2026 (Direction) : 0 = aucun verrou, un mot de passe mal saisi se ressaisit aussitôt, chaque tentative reste journalisée. La Direction peut remettre un seuil par une nouvelle version datée. Serveur de la maquette : aucun verrou' },
    { cle: 'blocageMin', libelle: 'Durée du verrou après échecs', unite: 'minutes', min: 1, max: 1440,
      source: 'Quinze minutes retenues au poste (A5)',
      application: 'Sans effet tant que le seuil est à 0 (aucun verrou) ; sert quand la Direction remet un seuil par une nouvelle version datée' },
    { cle: 'inactiviteMin', libelle: 'Inactivité avant verrouillage de l’écran', unite: 'minutes', min: 1, max: 120,
      source: 'CDCT §12.2 (déconnexion automatique sur poste partagé : 15 minutes)',
      application: 'Appliquée : verrou de session de ce poste' },
  ];
  var ROLES_DOUBLE_FACTEUR = ['dm', 'da', 'direction', 'admin'];

  function colPolitique() {
    return S.collection('politiqueSecurite', { module: 'M14', entite: 'politique de sécurité', prefix: 'POL' });
  }
  /** La politique en vigueur : la fiche du magasin, amorcée avec les valeurs de référence (sans écriture au journal). */
  function politique() {
    var col = colPolitique();
    var db = S.raw();
    if (!(db.politiqueSecurite || []).length && S.amorcable('politiqueSecurite')) {
      db.politiqueSecurite.push(Object.assign({ id: 'POL-001', statut: 'actif', _creePar: 'Système', _creeLe: C.iso(AUJ) }, POLITIQUE_DEFAUT));
      S.save();
    }
    var f = col.all()[0];
    return Object.assign({}, POLITIQUE_DEFAUT, f || {});
  }
  function enregistrerPolitique(valeurs) {
    for (var i = 0; i < PARAMETRES_POLITIQUE.length; i++) {
      var p = PARAMETRES_POLITIQUE[i], v = valeurs[p.cle];
      if (v == null || !isFinite(v) || Math.floor(v) !== v || v < p.min || v > p.max) {
        return { ok: false, code: 'VALEUR_HORS_BORNES', motif: p.libelle + ' : une valeur entière entre ' + p.min + ' et ' + p.max + ' est attendue.',
          geste: 'Corriger la valeur de « ' + p.libelle + ' ».' };
      }
    }
    politique();
    var col = colPolitique(), f = col.all()[0];
    var patch = {};
    PARAMETRES_POLITIQUE.forEach(function (p) { patch[p.cle] = valeurs[p.cle]; });
    patch.modifieeLe = new Date().toISOString();
    var r = f ? col.update(f.id, patch) : col.insert(Object.assign({ id: 'POL-001' }, patch));
    return r ? { ok: true, politique: politique() } : { ok: false, code: 'ECRITURE_REFUSEE', motif: 'Le magasin a refusé l’écriture.', geste: 'Réessayer.' };
  }

  function refusSecurite(code, motif, geste) { return { ok: false, code: code, motif: motif, geste: geste }; }
  function compteDe(id) { return S.collection('utilisateurs').get(id); }
  function estBloque(u, pol) { var max = (pol || politique()).echecsMax; return !!u.bloque || (max > 0 && (u.echecs || 0) >= max); }
  function jourDe(x) { var d = new Date(x); return isNaN(d.getTime()) ? null : d; }
  /** Jours restants avant expiration du mot de passe ; null si la date de définition n'est pas relevée ou s'il n'expire pas. */
  function joursAvantExpiration(u, pol) {
    var p = pol || politique();
    var d = u.motDePasseDefiniLe ? jourDe(u.motDePasseDefiniLe) : null;
    if (!d || !p.expirationJours) return null;
    return p.expirationJours - Math.floor((AUJ.getTime() - d.getTime()) / 86400000);
  }
  function aReinitialiser(u, pol) {
    if (u.doitChangerMotDePasse === true) return true;
    var j = joursAvantExpiration(u, pol);
    return j != null && j < 0;
  }
  function sessionsOuvertesDe(u) {
    return global.SIGH.sessions.collection().all().filter(function (f) {
      return f.identifiant === u.identifiant && f.etat !== 'cloturee' && f.statut !== 'archive';
    });
  }

  function bloquerCompte(id, motif) {
    var u = compteDe(id), s = S.session() || {};
    if (!u) return refusSecurite('COMPTE_INCONNU', 'Ce compte n’existe pas.', 'Actualiser la liste.');
    if (!String(motif || '').trim() || String(motif).trim().length < 3) {
      return refusSecurite('MOTIF_OBLIGATOIRE', 'Un motif est obligatoire pour bloquer un compte.', 'Saisir le motif du blocage.');
    }
    if (u.identifiant === s.identifiant) {
      return refusSecurite('COMPTE_PROPRE', 'Vous ne pouvez pas bloquer votre propre compte.', 'Demander à un autre administrateur de le faire.');
    }
    if (estBloque(u)) return refusSecurite('DEJA_BLOQUE', 'Ce compte est déjà bloqué.', 'Le débloquer si l’accès doit être rendu.');
    var r = S.collection('utilisateurs').update(id, {
      bloque: true, bloqueLe: new Date().toISOString(), bloquePar: S.currentUser(), bloqueMotif: String(motif).trim(),
    });
    return r ? { ok: true, compte: r.record } : refusSecurite('ECRITURE_REFUSEE', 'Le magasin a refusé l’écriture.', 'Réessayer.');
  }
  function debloquerCompte(id) {
    var u = compteDe(id);
    if (!u) return refusSecurite('COMPTE_INCONNU', 'Ce compte n’existe pas.', 'Actualiser la liste.');
    if (!estBloque(u)) return refusSecurite('NON_BLOQUE', 'Ce compte n’est pas bloqué.', 'Aucun déblocage à faire.');
    var r = S.collection('utilisateurs').update(id, {
      bloque: false, echecs: 0, debloqueLe: new Date().toISOString(), debloquePar: S.currentUser(),
    });
    /* Lève aussi le verrou d'échecs du serveur (5 échecs en 15 minutes), sans attendre le temps. */
    if (r) appelAuth({ action: 'deverrouiller', identifiant: u.identifiant });
    return r ? { ok: true, compte: r.record } : refusSecurite('ECRITURE_REFUSEE', 'Le magasin a refusé l’écriture.', 'Réessayer.');
  }
  function imposerReinitialisation(id) {
    var u = compteDe(id);
    if (!u) return refusSecurite('COMPTE_INCONNU', 'Ce compte n’existe pas.', 'Actualiser la liste.');
    if (u.doitChangerMotDePasse === true) {
      return refusSecurite('DEJA_IMPOSEE', 'La réinitialisation est déjà imposée à ce compte : l’agent doit choisir un nouveau mot de passe à sa prochaine connexion.', 'Rien à faire.');
    }
    var r = S.collection('utilisateurs').update(id, {
      doitChangerMotDePasse: true, reinitialisationImposeeLe: new Date().toISOString(), reinitialisationImposeePar: S.currentUser(),
    });
    return r ? { ok: true, compte: r.record } : refusSecurite('ECRITURE_REFUSEE', 'Le magasin a refusé l’écriture.', 'Réessayer.');
  }
  function cloturerSessionsDe(id) {
    var u = compteDe(id);
    if (!u) return refusSecurite('COMPTE_INCONNU', 'Ce compte n’existe pas.', 'Actualiser la liste.');
    var ouvertes = sessionsOuvertesDe(u);
    if (!ouvertes.length) return refusSecurite('AUCUNE_SESSION', 'Ce compte n’a aucune session ouverte.', 'Rien à clôturer.');
    var propre = (S.session() || {}).sessionId;
    if (ouvertes.some(function (f) { return f.id === propre; })) {
      return refusSecurite('SESSION_PROPRE', 'L’une de ces sessions est la vôtre.', 'Clôturez-la depuis « Sessions actives », avec sa confirmation explicite.');
    }
    var n = 0;
    for (var i = 0; i < ouvertes.length; i++) {
      var r = global.SIGH.sessions.cloturer(ouvertes[i].id, { motif: 'Clôture depuis Sécurité des utilisateurs' });
      if (!r.ok) return r;
      n++;
    }
    return { ok: true, sessions: n };
  }

  global.SIGH.securiteUtilisateurs = {
    politique: politique, enregistrerPolitique: enregistrerPolitique, PARAMETRES: PARAMETRES_POLITIQUE,
    bloquer: bloquerCompte, debloquer: debloquerCompte, imposerReinitialisation: imposerReinitialisation,
    cloturerSessions: cloturerSessionsDe, estBloque: estBloque, aReinitialiser: aReinitialiser,
    joursAvantExpiration: joursAvantExpiration, ROLES_DOUBLE_FACTEUR: ROLES_DOUBLE_FACTEUR,
  };

  global.SIGH.screen('m14-securite-utilisateurs', {
    title: 'Sécurité des utilisateurs',
    description: 'Politique de mot de passe, verrouillage, double facteur, comptes bloqués et tentatives de connexion.',
    regle: 'Écran réservé à l’<strong>administrateur système</strong>. La politique est une fiche unique ; chaque paramètre dit sa <strong>source</strong> '
      + 'et s’il est <strong>appliqué</strong> par la maquette. Un mot de passe ne s’affiche ni ne se conserve ici : on <strong>marque</strong> '
      + 'la réinitialisation comme imposée (le serveur la lit à la connexion suivante et impose le changement avant toute session). Bloquer, débloquer et clôturer sont journalisés (RG-12) ; rien n’est supprimé (RG-14).',
    render: function (root) {
      utilisateurs();
      amorcerSessions();
      var SEC = global.SIGH.securiteUtilisateurs;
      var host = el('div.space-y-4');
      root.appendChild(host);
      var ongletCourant = null;

      function toastRefus(res) { U.toast(res.motif, { type: 'error', detail: res.geste }); }

      function lignesComptes() {
        var pol = politique();
        return C.sortBy(S.collection('utilisateurs').active(), 'nomComplet').map(function (u) {
          var j = joursAvantExpiration(u, pol);
          return {
            id: u.id, identifiant: u.identifiant, nomComplet: u.nomComplet, role: u.role, actif: !!u.actif,
            bloque: estBloque(u, pol), bloqueMotif: u.bloqueMotif || null, echecs: u.echecs || 0,
            mfa: !!u.mfa, mfaExige: ROLES_DOUBLE_FACTEUR.indexOf(u.role) !== -1,
            definiLe: u.motDePasseDefiniLe || null, jours: j, reinit: aReinitialiser(u, pol), imposee: u.doitChangerMotDePasse === true,
            sessions: sessionsOuvertesDe(u).length,
          };
        });
      }

      function demanderBlocage(r) {
        var zone = el('textarea.input', { rows: 3, id: 'motif-blocage', placeholder: 'Motif du blocage (obligatoire)' });
        var m = U.modal({
          title: 'Bloquer le compte de ' + r.nomComplet, size: 'md',
          body: el('div.space-y-3', null, [
            K.note('Un compte bloqué ne peut plus ouvrir de session tant qu’un administrateur ne l’a pas débloqué. Les sessions déjà ouvertes ne sont pas fermées : utiliser « Clôturer les sessions ».', { tone: 'warning', icon: 'shield-alert' }),
            el('label.label', { for: 'motif-blocage', text: 'Motif *' }), zone,
          ]),
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Bloquer le compte', {
              variant: 'danger', icon: 'lock',
              onclick: function () {
                var res = bloquerCompte(r.id, zone.value);
                if (!res.ok) { toastRefus(res); return; }
                m.close();
                U.toast('Compte bloqué.', { type: 'success', detail: r.nomComplet });
                afficher();
              },
            }),
          ],
        });
      }

      function agir(libelle, fn, r, texteOk) {
        U.confirm({ title: libelle + ' : ' + r.nomComplet + ' ?', message: texteOk, confirmLabel: libelle, danger: false }).then(function (ok) {
          if (!ok) return;
          var res = fn(r.id);
          if (!res.ok) { toastRefus(res); return; }
          U.toast(libelle + ' effectué.', { type: 'success', detail: r.nomComplet });
          afficher();
        });
      }

      function ongletPolitique() {
        var pol = politique();
        var rows = PARAMETRES_POLITIQUE.map(function (p) {
          return { cle: p.cle, libelle: p.libelle, valeur: pol[p.cle] + ' ' + p.unite, source: p.source, application: p.application };
        });
        rows.push({ cle: 'complexite', libelle: 'Composition du mot de passe', valeur: 'Majuscule, minuscule, chiffre et caractère spécial',
          source: 'Politique affichée par l’écran de réinitialisation (écart E1107)', application: 'Affichée, non appliquée par la maquette' });
        rows.push({ cle: 'mfa', libelle: 'Double facteur obligatoire pour les rôles',
          valeur: ROLES_DOUBLE_FACTEUR.map(function (r) { return roleLabel(r); }).join(', '),
          source: 'CDCT §12.2 nomme l’Administrateur et la Direction ; la création de compte l’impose aussi à la DAF et au Directeur Médical',
          application: 'Marqué à la création d’un compte ; la connexion le transmet mais le serveur de la maquette ne vérifie pas encore de second facteur' });
        var corps = el('div.space-y-4');
        corps.appendChild(K.note('Les valeurs de cette liste sont celles que la maquette <strong>affiche</strong> ou que le poste <strong>applique</strong>. '
          + 'La profondeur de l’historique des mots de passe est une <strong>proposition à valider</strong> : aucun document ne la fixe.', { tone: 'info', icon: 'info' }));
        corps.appendChild(U.dataTable({
          title: 'Politique de sécurité des comptes', rows: rows, exportName: 'politique-securite', pageSize: 20, searchable: false,
          columns: [
            { key: 'libelle', label: 'Paramètre' },
            { key: 'valeur', label: 'Valeur', nowrap: true, render: function (r) { return el('span.font-semibold.text-slate-800', { text: r.valeur }); } },
            { key: 'source', label: 'Source', render: function (r) { return el('span.text-xs.text-slate-600', { text: r.source }); } },
            { key: 'application', label: 'Application', render: function (r) { return el('span.text-xs.text-slate-600', { text: r.application }); } },
          ],
          actions: [K.commande('Modifier la politique', { moduleCode: 'M14', icon: 'sliders-horizontal', variant: 'primary', onclick: modifierPolitique })],
        }));
        return corps;
      }

      function modifierPolitique() {
        var pol = politique();
        var f = U.form(PARAMETRES_POLITIQUE.map(function (p) {
          return { name: p.cle, label: p.libelle + ' (' + p.unite + ')', type: 'number', required: true, value: pol[p.cle] };
        }), pol);
        var m = U.modal({
          title: 'Modifier la politique de sécurité', size: 'lg',
          body: el('div.space-y-3', null, [
            K.note('Chaque valeur est bornée. Le délai d’inactivité s’applique aussitôt au verrou de session de ce poste ; les autres valeurs sont celles que le poste applique et que cet écran calcule.', { tone: 'info' }),
            f,
          ]),
          footer: [
            K.btn('Annuler', { onclick: function () { m.close(); } }),
            K.btn('Enregistrer', {
              variant: 'primary', icon: 'save',
              onclick: function () {
                var v = f.collect();
                if (!v) return;
                var res = enregistrerPolitique(v);
                if (!res.ok) { toastRefus(res); return; }
                m.close();
                U.toast('Politique de sécurité enregistrée.', { type: 'success' });
                afficher();
              },
            }),
          ],
        });
      }

      function ongletComptes() {
        var rows = lignesComptes();
        return U.dataTable({
          title: 'Comptes et situation de sécurité', rows: rows, exportName: 'securite-comptes', pageSize: 15,
          filters: [{ name: 'situation', label: 'Situation', options: [
            { value: 'bloques', label: 'Comptes bloqués' }, { value: 'reinit', label: 'À réinitialiser' },
            { value: 'sessions', label: 'Avec session ouverte' }, { value: 'sansmfa', label: 'Double facteur manquant' },
          ], match: function (r, v) {
            if (v === 'bloques') return r.bloque;
            if (v === 'reinit') return r.reinit;
            if (v === 'sessions') return r.sessions > 0;
            return r.mfaExige && !r.mfa;
          } }],
          columns: [
            { key: 'identifiant', label: 'Identifiant', nowrap: true, render: function (r) { return el('span.font-mono.text-xs.font-semibold', { text: r.identifiant }); } },
            { key: 'nomComplet', label: 'Utilisateur' },
            { key: 'role', label: 'Rôle', text: function (r) { return roleLabel(r.role); }, render: function (r) { return U.badge(roleLabel(r.role), 'navy'); } },
            { key: 'bloque', label: 'Accès', text: function (r) { return r.bloque ? 'Bloqué' : (r.actif ? 'Ouvert' : 'Désactivé'); },
              render: function (r) { return r.bloque ? U.badge('Bloqué', 'danger') : (r.actif ? U.badge('Ouvert', 'success') : U.badge('Désactivé', 'neutral')); } },
            { key: 'echecs', label: 'Échecs', align: 'right', text: function (r) { return String(r.echecs); },
              render: function (r) { return r.echecs ? el('span.font-semibold.text-warning-600', { text: String(r.echecs) }) : '—'; } },
            { key: 'mfa', label: 'Double facteur',
              text: function (r) { return r.mfa ? 'Activé' : (r.mfaExige ? 'Manquant' : 'Non requis'); },
              render: function (r) { return r.mfa ? U.badge('Activé', 'info') : (r.mfaExige ? U.badge('Manquant', 'danger') : el('span.text-xs.text-slate-400', { text: 'Non requis' })); } },
            { key: 'reinit', label: 'Mot de passe',
              text: function (r) { return r.imposee ? 'Réinitialisation imposée' : (r.reinit ? 'À renouveler' : (r.jours == null ? 'Date non relevée' : 'Valide')); },
              render: function (r) {
                if (r.imposee) return U.badge('Réinitialisation imposée', 'warning');
                if (r.reinit) return U.badge('À renouveler', 'warning');
                if (r.jours == null) return el('span.text-xs.text-slate-400', { text: 'Date non relevée' });
                return el('span.text-xs.text-slate-600', { text: 'Valide, ' + r.jours + ' j restants' });
              } },
            { key: 'sessions', label: 'Sessions', align: 'right', render: function (r) { return String(r.sessions); } },
          ],
          rowActions: function (r) {
            return [
              r.bloque
                ? K.commande('Débloquer', { moduleCode: 'M14', size: 'sm', icon: 'lock-open', onclick: function () {
                  agir('Débloquer', debloquerCompte, r, 'Le compte retrouve l’accès et son compteur d’échecs repart de zéro. L’opération est journalisée.'); } })
                : (r.actif ? K.commande('Bloquer', { moduleCode: 'M14', size: 'sm', variant: 'danger', icon: 'lock', onclick: function () { demanderBlocage(r); } }) : null),
              r.imposee ? null : K.commande('Imposer la réinitialisation', { moduleCode: 'M14', size: 'sm', icon: 'key-round', onclick: function () {
                agir('Imposer la réinitialisation', imposerReinitialisation, r, 'Le compte est marqué « réinitialisation imposée » et l’opération est journalisée. À sa prochaine connexion, l’agent doit choisir un nouveau mot de passe avant d’ouvrir la session. Aucun mot de passe n’est affiché ni conservé ici.'); } }),
              r.sessions ? K.commande('Clôturer les sessions', { moduleCode: 'M14', size: 'sm', variant: 'danger', icon: 'log-out', onclick: function () {
                agir('Clôturer les sessions', cloturerSessionsDe, r, 'Les ' + r.sessions + ' session(s) ouverte(s) de ce compte seront clôturées ; le poste retombe sur la connexion à son prochain geste.'); } }) : null,
            ].filter(Boolean);
          },
        });
      }

      function ongletTentatives() {
        var rows = colTentatives().active().map(function (t) {
          return Object.assign({}, t, { quand: t.horodatage ? C.dateHeure(new Date(t.horodatage)) : '—', roleLabel: roleLabel(t.role) });
        }).sort(function (a, b) { return String(b.horodatage).localeCompare(String(a.horodatage)); });
        if (!rows.length) {
          return U.card('Tentatives de connexion refusées', U.empty('Aucune tentative refusée.', { icon: 'shield-check', hint: 'Les refus de connexion apparaissent ici avec leur motif.' }));
        }
        return U.dataTable({
          title: 'Tentatives de connexion refusées', rows: rows, exportName: 'securite-tentatives', pageSize: 15,
          columns: [
            { key: 'quand', label: 'Date et heure', nowrap: true },
            { key: 'identifiant', label: 'Identifiant', render: function (r) { return el('span.font-mono.text-xs', { text: r.identifiant || '—' }); } },
            { key: 'nom', label: 'Compte' },
            { key: 'roleLabel', label: 'Rôle' },
            { key: 'motif', label: 'Motif du refus', render: function (r) { return el('span.text-xs.text-danger-700', { text: r.motif }); } },
          ],
        });
      }

      function ongletSessions() {
        var ouvertes = global.SIGH.sessions.collection().all().filter(function (f) { return f.etat !== 'cloturee' && f.statut !== 'archive'; });
        var corps = el('div.space-y-4');
        corps.appendChild(K.note('Le détail des sessions, leur clôture et leur historique sont à l’écran <strong>Sessions actives</strong>.', { tone: 'info', icon: 'monitor' }));
        corps.appendChild(U.dataTable({
          title: 'Sessions ouvertes', rows: ouvertes.map(function (f) { return { id: f.id, identifiant: f.identifiant, nomComplet: f.nomComplet, poste: f.poste, etat: f.etat }; }),
          exportName: 'securite-sessions', pageSize: 10,
          columns: [
            { key: 'identifiant', label: 'Identifiant', nowrap: true },
            { key: 'nomComplet', label: 'Utilisateur' },
            { key: 'poste', label: 'Poste', nowrap: true },
            { key: 'etat', label: 'État', text: function (r) { return global.SIGH.sessions.ETATS[r.etat] || r.etat; },
              render: function (r) { return r.etat === 'suspendue' ? U.badge('Suspendue', 'warning') : U.badge('Active', 'success'); } },
          ],
          actions: [K.btn('Ouvrir les sessions actives', { icon: 'monitor', onclick: function () { global.SIGH.app.go('m14-sessions'); } })],
        }));
        return corps;
      }

      function afficher() {
        C.clear(host);
        var voulu = ongletCourant;
        var pol = politique();
        var comptes = lignesComptes();
        var actifs = comptes.filter(function (r) { return r.actif; });
        var tentatives = colTentatives().active().length;
        var ouvertes = global.SIGH.sessions.collection().all().filter(function (f) { return f.etat !== 'cloturee' && f.statut !== 'archive'; });
        host.appendChild(U.kpiGrid([
          { label: 'Comptes actifs', value: C.num(actifs.length), icon: 'user-check', tone: 'navy' },
          { label: 'Comptes bloqués', value: C.num(comptes.filter(function (r) { return r.bloque; }).length), icon: 'lock', tone: comptes.some(function (r) { return r.bloque; }) ? 'danger' : 'success' },
          { label: 'Mots de passe à renouveler', value: C.num(comptes.filter(function (r) { return r.reinit; }).length), icon: 'key-round', tone: 'warning' },
          { label: 'Double facteur manquant', value: C.num(actifs.filter(function (r) { return r.mfaExige && !r.mfa; }).length), icon: 'shield-alert', tone: 'warning' },
          { label: 'Tentatives refusées', value: C.num(tentatives), icon: 'shield-x', tone: tentatives ? 'danger' : 'neutral' },
          { label: 'Sessions ouvertes', value: C.num(ouvertes.length), icon: 'monitor', tone: 'info', hint: 'Verrou à ' + pol.inactiviteMin + ' min' },
        ]));
        var onglets = U.tabs([
          { id: 'politique', label: 'Politique', render: ongletPolitique },
          { id: 'comptes', label: 'Comptes', badge: comptes.filter(function (r) { return r.bloque || r.reinit; }).length || undefined, render: ongletComptes },
          { id: 'tentatives', label: 'Tentatives de connexion', badge: tentatives || undefined, render: ongletTentatives },
          { id: 'sessions', label: 'Sessions', badge: ouvertes.length, render: ongletSessions },
        ], { onChange: function (id) { ongletCourant = id; } });
        host.appendChild(onglets);
        if (voulu && voulu !== 'politique') setTimeout(function () { onglets.selectTab(voulu); }, 5);
        U.icons(host);
      }
      afficher();
      return null;
    },
  });

  /* ==========================================================================
   * JOURNAL D'AUDIT
   * ======================================================================== */
  global.SIGH.screen('m14-audit', {
    title: 'Journal d’audit',
    description: 'Traçabilité intégrale : création, modification, validation, archivage et connexions.',
    regle: '<strong>RG-12</strong> — toute action de création, modification, validation ou suppression est journalisée '
      + 'avec l’identité de l’utilisateur, la date, l’heure et l’entité concernée. <strong>Aucune action anonyme n’est permise.</strong>',
    render: function (root) {
      var rows = S.raw().audit || [];
      var host = el('div.space-y-4');
      var echecs = rows.filter(function (a) { return a.succes === false; });

      host.appendChild(U.kpiGrid([
        { label: 'Actions journalisées', value: C.num(rows.length), icon: 'scroll-text', tone: 'navy' },
        { label: 'Utilisateurs tracés', value: C.num(Object.keys(C.groupBy(rows, 'utilisateur')).length), icon: 'users', tone: 'info' },
        { label: 'Modules concernés', value: C.num(Object.keys(C.groupBy(rows, 'module')).length), icon: 'layers', tone: 'success' },
        { label: 'Tentatives infructueuses', value: C.num(echecs.length), icon: 'shield-alert', tone: echecs.length ? 'danger' : 'neutral' },
      ]));

      if (echecs.length) {
        host.appendChild(K.note('<strong>' + echecs.length + ' tentative(s) d’accès infructueuse(s)</strong> enregistrée(s). '
          + 'Ces événements doivent faire l’objet d’une revue périodique par l’Administrateur et la Direction.', { tone: 'warning', icon: 'shield-alert' }));
      }

      host.appendChild(U.dataTable({
        title: 'Journal d’audit', rows: rows, exportName: 'journal-audit', pageSize: 25,
        defaultSort: 'dateHeure', defaultDir: 'desc',
        filters: [
          { name: 'action', label: 'Action', options: Object.keys(C.groupBy(rows, 'action')).sort() },
          { name: 'module', label: 'Module', options: Object.keys(C.groupBy(rows, 'module')).sort() },
          { name: 'utilisateur', label: 'Utilisateur', options: Object.keys(C.groupBy(rows, 'utilisateur')).sort() },
          { name: 'succes', label: 'Résultat', options: [{ value: 'ok', label: 'Réussies' }, { value: 'ko', label: 'Échouées' }], match: function (a, v) { return v === 'ok' ? a.succes !== false : a.succes === false; } },
        ],
        columns: [
          {
            key: 'dateHeure', label: 'Horodatage', nowrap: true,
            text: function (a) { return C.dateHeure(a.dateHeure); },
            render: function (a) {
              return el('div', null, [
                el('p.text-sm.text-slate-700', { text: C.dateHeure(a.dateHeure) }),
                el('p.text-xs.text-slate-400', { text: C.ilYA(a.dateHeure) }),
              ]);
            },
            sortValue: function (a) { return C.toDate(a.dateHeure).getTime(); },
          },
          { key: 'utilisateur', label: 'Utilisateur' },
          {
            key: 'action', label: 'Action',
            render: function (a) {
              var tone = a.succes === false ? 'danger'
                : ({ 'Création': 'success', 'Modification': 'info', 'Archivage': 'warning', 'Restauration': 'success', 'Validation': 'navy', 'Impression': 'neutral', 'Connexion': 'navy' }[a.action] || 'neutral');
              return U.badge(a.action, tone);
            },
          },
          { key: 'module', label: 'Module', render: function (a) { return U.badge(a.module, 'neutral'); } },
          { key: 'entite', label: 'Entité concernée' },
          { key: 'reference', label: 'Référence', nowrap: true, render: function (a) { return el('span.font-mono.text-xs.text-slate-500', { text: a.reference || '—' }); } },
          { key: 'poste', label: 'Poste', nowrap: true, render: function (a) { return el('span.font-mono.text-xs.text-slate-500', { text: a.poste || '—' }); } },
          {
            key: 'succes', label: 'Résultat',
            text: function (a) { return a.succes === false ? 'Échec' : 'Succès'; },
            render: function (a) { return a.succes === false ? U.badge('Échec', 'danger') : U.badge('Succès', 'success'); },
          },
        ],
        onRowClick: function (a) {
          /* Le journal conserve la valeur telle qu'écrite (RG-12) : on la
             présente indentée pour qu'elle se lise, sans jamais la réécrire. */
          function jsonLisible(x) {
            try { return JSON.stringify(JSON.parse(x), null, 2); } catch (e) { return String(x); }
          }
          U.drawer({
            title: a.action + ' — ' + a.entite, subtitle: C.dateHeure(a.dateHeure),
            body: el('div.space-y-4', null, [
              U.descList([
                ['Horodatage', C.dateHeure(a.dateHeure)],
                ['Utilisateur', a.utilisateur],
                ['Action', U.badge(a.action, 'navy')],
                ['Module', a.module],
                ['Entité concernée', a.entite],
                ['Référence', a.reference || '—'],
                ['Poste de travail', a.poste || '—'],
                ['Résultat', a.succes === false ? U.badge('Échec', 'danger') : U.badge('Succès', 'success')],
              ]),
              (a.ancienneValeur || a.nouvelleValeur)
                ? U.card('Valeurs', el('div.space-y-3', null, [
                  a.ancienneValeur ? el('div', null, [
                    el('p.text-xs.font-medium.text-slate-500', { text: 'Ancienne valeur' }),
                    el('pre.mt-1.overflow-x-auto.rounded.bg-slate-50.p-2.text-\\[11px\\].text-slate-700', { text: jsonLisible(a.ancienneValeur) }),
                  ]) : null,
                  a.nouvelleValeur ? el('div', null, [
                    el('p.text-xs.font-medium.text-slate-500', { text: 'Nouvelle valeur' }),
                    el('pre.mt-1.overflow-x-auto.rounded.bg-slate-50.p-2.text-\\[11px\\].text-slate-700', { text: jsonLisible(a.nouvelleValeur) }),
                  ]) : null,
                ].filter(Boolean)))
                : U.empty('Aucune valeur détaillée conservée pour cette action.', { icon: 'file' }),
            ]),
          });
        },
        actions: [K.btn('Imprimer le journal', {
          size: 'sm', icon: 'printer',
          onclick: function () {
            P.etat({
              titre: 'Journal d’audit',
              sousTitre: 'Traçabilité des actions — situation au ' + C.dateFR(AUJ),
              cartouche: [['Actions journalisées', C.num(rows.length)],
                ['Utilisateurs tracés', C.num(Object.keys(C.groupBy(rows, 'utilisateur')).length)],
                ['Tentatives infructueuses', C.num(echecs.length)],
                ['Date d’édition', C.dateFR(AUJ)]],
              contenu: P.tableau([
                { label: 'Horodatage', value: function (a) { return C.dateHeure(a.dateHeure); } },
                { label: 'Utilisateur', key: 'utilisateur' },
                { label: 'Action', key: 'action' },
                { label: 'Module', key: 'module' },
                { label: 'Entité', key: 'entite' },
                { label: 'Référence', key: 'reference' },
                { label: 'Poste', key: 'poste' },
                { label: 'Résultat', value: function (a) { return a.succes === false ? 'Échec' : 'Succès'; } },
              ], rows.slice(0, 100)),
              signatures: [{ role: 'L’Administrateur système' },
                { role: 'La Direction', nom: 'BASSONGUI Chabi Séko' }],
            });
          },
        })],
      }));

      host.appendChild(K.charts([
        {
          title: 'Actions par module',
          render: function () {
            var g = C.groupBy(rows, 'module');
            var keys = Object.keys(g);
            return G.barres(keys, [{ label: 'Actions', data: keys.map(function (k) { return g[k].length; }) }]);
          },
        },
        {
          title: 'Répartition par type d’action',
          render: function () {
            var g = C.groupBy(rows, 'action');
            var keys = Object.keys(g);
            return G.anneau(keys, keys.map(function (k) { return g[k].length; }), { legend: 'right' });
          },
        },
      ]));

      host.appendChild(K.note('La durée de conservation du journal d’audit est fixée contractuellement à <strong>cinq ans minimum</strong> pour les données financières et médicales.', { tone: 'info', icon: 'archive' }));

      root.appendChild(host);
      return null;
    },
  });

  /* ==========================================================================
   * METTRE À JOUR LE LOGICIEL (lot MAJ, 17/11/2026)
   * La mise à jour sans perte de données est un mécanisme du POSTE (dossier de données chiffré, version du format des fichiers, migration, export portable SGX2,
   * clé de clinique) : la maquette range ses données dans PostgreSQL, elle n'a ni dossier de données, ni version de format de fichier, ni migration à jouer. L'écran
   * de la maquette est donc le PARCOURS écrit (étapes, refus nommés, droit), sans geste simulé ; l'écran réel et ses gestes vivent au poste (mère et fileul).
   * ======================================================================== */
  global.SIGH.screen('m14-mise-a-jour', {
    title: 'Mettre à jour le logiciel',
    description: 'Préparer la mise à jour, essai à blanc, migrer, annuler, exporter et importer la base : sans perdre une donnée.',
    regle: 'Aucune mise à jour sans <strong>copie vérifiée</strong> de moins de 24 h ; la <strong>mère</strong> est mise à jour avant les fileuls ; rien n’est supprimé, tout refus est <strong>nommé</strong>. '
      + 'Réservé au droit <strong>lancer_mise_a_jour</strong> de la fiche RBAC (administrateur et Directrice Administrative par défaut).',
    render: function (root) {
      var host = el('div.space-y-4');
      host.appendChild(K.note('<strong>Écran propre au poste.</strong> La maquette range ses données dans PostgreSQL : elle n’a ni dossier de données chiffré, ni version de format de fichier, ni migration. '
        + 'Les gestes ci-dessous se jouent au poste (mère et fileul) ; cette page en donne le parcours.', { tone: 'info', icon: 'info' }));
      var etapes = [
        ['1', 'Préparer la mise à jour', 'Copie chiffrée, restauration vérifiée dans un dossier neuf, comptes et empreintes consignés au journal d’audit', 'MAJ_SANS_SAUVEGARDE'],
        ['2', 'Essai à blanc', 'Dit ce qui changerait, sans rien écrire', ''],
        ['3', 'Migrer les données', 'Contrôle des comptes avant et après : « N fiches avant, N après », toute différence nommée', 'DONNEES_PLUS_RECENTES'],
        ['4', 'Annuler la mise à jour', 'Dernière copie vérifiée, liste des saisies postérieures, rien écrasé en silence', 'RETOUR_SANS_COPIE_VERIFIEE'],
        ['5', 'Exporter la base', 'Un fichier chiffré unique (base, fichiers numérisés, manifeste signé, version du format)', ''],
        ['6', 'Importer une base', 'Sur la mère ET sur un fileul ; la clé de clinique est exigée', 'IMPORT_SANS_CLE, IMPORT_AUTRE_CLINIQUE, IMPORT_ALTERE, IMPORT_SANS_COPIE_PREALABLE'],
      ];
      var liste = el('ol.list-decimal.space-y-2.pl-5.text-sm');
      etapes.forEach(function (e) {
        liste.appendChild(el('li', {}, [el('strong', {}, e[1]), ' : ' + e[2] + (e[3] ? ' (refus nommés : ' + e[3] + ')' : '')]));
      });
      host.appendChild(U.card('Parcours en six étapes', liste));
      host.appendChild(K.note('Un fileul de format trop ancien reçoit <strong>426 schema_incompatible</strong> : il n’envoie rien et garde ses saisies hors ligne. '
        + 'Un fileul qui importe une base plus ancienne que sa dernière synchronisation est averti (<strong>IMPORT_PLUS_ANCIEN_QUE_SYNC</strong>, non bloquant).', { tone: 'warning', icon: 'alert-triangle' }));
      root.appendChild(host);
      return null;
    },
  });

  /* ==========================================================================
   * SAUVEGARDES & RESTAURATION
   * ======================================================================== */
  global.SIGH.screen('m14-sauvegardes', {
    title: 'Sauvegardes & restauration',
    description: 'Sauvegardes quotidiennes locales, sauvegardes hebdomadaires externalisées et procédure de restauration.',
    regle: 'Politique appliquée : sauvegarde <strong>quotidienne</strong> sur disque local dédié, sauvegarde <strong>hebdomadaire externalisée</strong>, '
      + 'historique glissant de 30 jours et journalisation de chaque opération avec alerte en cas d’échec.',
    render: function (root) {
      var rnd = C.seeded(3517);
      var rows = [];
      for (var i = 0; i < 34; i++) {
        var d = C.addDays(AUJ, -i);
        var hebdo = d.getDay() === 0;
        var succes = rnd() > 0.06;
        rows.push({
          id: 'SVG' + i,
          reference: 'BK-' + C.iso(d).replace(/-/g, ''),
          date: C.iso(d), heure: hebdo ? '01:00' : '02:00',
          type: hebdo ? 'Hebdomadaire externalisée' : 'Quotidienne locale',
          support: hebdo ? 'Disque externe / cloud sécurisé' : 'Disque local dédié',
          taille: C.between(rnd, 180, 620),
          duree: C.between(rnd, 3, 18),
          succes: succes,
          message: succes ? 'Sauvegarde complète vérifiée' : 'Échec — support inaccessible',
        });
      }

      var host = el('div.space-y-4');
      var echecs = rows.filter(function (r) { return !r.succes; });

      host.appendChild(U.kpiGrid([
        { label: 'Sauvegardes conservées', value: C.num(rows.length), icon: 'database-backup', tone: 'navy', hint: 'Historique glissant 30 jours' },
        { label: 'Dernière sauvegarde', value: C.dateFR(rows[0].date), icon: 'calendar-check', tone: rows[0].succes ? 'success' : 'danger', hint: rows[0].heure },
        { label: 'Échecs constatés', value: C.num(echecs.length), icon: 'alert-triangle', tone: echecs.length ? 'danger' : 'success' },
        { label: 'Volume moyen', value: Math.round(C.sum(rows, 'taille') / rows.length) + ' Mo', icon: 'hard-drive', tone: 'neutral' },
      ]));

      if (echecs.length) {
        host.appendChild(K.note('<strong>' + echecs.length + ' sauvegarde(s) en échec</strong>. Une alerte est adressée à l’Administrateur système à chaque échec ; '
          + 'la procédure de restauration doit être testée périodiquement.', { tone: 'danger', icon: 'alert-triangle' }));
      }

      /* --------------------------------------------------------------------
       * Fichiers de sauvegarde exportables
       * --------------------------------------------------------------------
       * La demande de la Direction : une table Fichier · Date · Table · Action,
       * un bouton pour engendrer une sauvegarde, et la possibilité d'exporter
       * une sauvegarde déjà constituée. L'export descend un fichier JSON, seule
       * forme lisible sans dépendance et rechargeable telle quelle.
       * ------------------------------------------------------------------ */
      var colFichiers = S.collection('fichiersSauvegarde', { module: 'M14', entite: 'fichier de sauvegarde' });

      function collectionsBase() {
        var db = S.raw();
        return Object.keys(db).filter(function (k) { return k.charAt(0) !== '_' && Array.isArray(db[k]); });
      }

      function poidsFichier(o) {
        return o > 1024 * 1024 ? (o / 1024 / 1024).toFixed(1) + ' Mo' : Math.round(o / 1024) + ' Ko';
      }

      if (!colFichiers.all().length && S.amorcable('fichiersSauvegarde')) {
        var rndB = C.seeded(88);
        for (var fb = 0; fb < 6; fb++) {
          var dB = C.addDays(AUJ, -fb * 7);
          colFichiers.all().push({
            id: 'BKP' + C.pad(fb + 1, 3), statut: 'actif',
            fichier: 'sigh-cnt-' + C.iso(dB).replace(/-/g, '') + '.json',
            date: C.iso(dB), heure: '01:00',
            portee: 'Base complète', tables: collectionsBase().length,
            taille: C.between(rndB, 400, 1800) * 1024,
            genereePar: 'Sauvegarde hebdomadaire automatique',
          });
        }
        S.save();
      }

      function telecharger(nom, contenu) {
        try {
          var blob = new Blob([contenu], { type: 'application/json' });
          var url = URL.createObjectURL(blob);
          var a = el('a', { href: url, download: nom });
          document.body.appendChild(a); a.click(); a.remove();
          setTimeout(function () { URL.revokeObjectURL(url); }, 1000);
          return true;
        } catch (e) { return false; }
      }

      var tableFichiers = U.dataTable({
        title: 'Fichiers de sauvegarde disponibles',
        rows: function () { return colFichiers.active(); },
        exportName: 'fichiers-sauvegarde', pageSize: 10,
        defaultSort: 'date', defaultDir: 'desc',
        emptyMessage: 'Aucun fichier de sauvegarde.',
        columns: [
          { key: 'fichier', label: 'Fichier', render: function (r) { return el('span.font-mono.text-xs', { text: r.fichier }); } },
          {
            key: 'date', label: 'Date', nowrap: true,
            text: function (r) { return C.dateFR(r.date); },
            render: function (r) {
              return el('div', null, [
                el('p.text-sm.text-slate-700', { text: C.dateFR(r.date) }),
                el('p.text-xs.text-slate-400', { text: r.heure + ' — ' + poidsFichier(r.taille) }),
              ]);
            },
          },
          {
            key: 'tables', label: 'Tables', align: 'right',
            render: function (r) { return el('span', { text: C.num(r.tables) + ' table(s)' }); },
          },
          { key: 'portee', label: 'Portée', render: function (r) { return U.badge(r.portee, 'navy'); } },
        ],
        rowActions: function (r) {
          return [K.iconBtn('download', 'Télécharger', function () {
            /* La maquette ne conserve pas le contenu d'une sauvegarde datée (5 Mo par fiche dépasseraient le quota) :
               sans contenu porté par la fiche, le fichier servi est l'ÉTAT COURANT, et le toast le dit. */
            var contenu = r.contenu || JSON.stringify(S.raw(), null, 2);
            var ok = telecharger(r.fichier, contenu);
            U.toast(ok ? (r.contenu ? 'Sauvegarde téléchargée.' : 'État courant du magasin téléchargé.') : 'Téléchargement impossible depuis ce poste.', {
              type: ok ? (r.contenu ? 'success' : 'warning') : 'error',
              detail: ok && !r.contenu ? 'La maquette ne conserve pas le contenu de la sauvegarde datée ' + r.fichier + ' : le fichier remis est l’état d’aujourd’hui.' : r.fichier,
            });
          })];
        },
        actions: [
          K.btn('Générer une sauvegarde', {
            variant: 'primary', size: 'sm', icon: 'database-backup',
            onclick: function () {
              var cols = collectionsBase();
              var nom = 'sigh-cnt-' + C.iso(AUJ).replace(/-/g, '') + '-' + C.pad(colFichiers.all().length + 1, 2) + '.json';
              var contenu = JSON.stringify(S.raw(), null, 2);
              /* Le fichier est remis AU MOMENT de la génération : c'est le seul exemplaire, la fiche n'en garde que les métadonnées. */
              var remis = telecharger(nom, contenu);
              if (!remis) { U.toast('Téléchargement impossible depuis ce poste : aucune sauvegarde n’a été générée.', { type: 'error' }); return; }
              var res = colFichiers.insert({
                fichier: nom, date: C.iso(AUJ), heure: C.heure(new Date().toISOString()),
                portee: 'Base complète', tables: cols.length,
                taille: contenu.length, genereePar: S.currentUser(),
              });
              tableFichiers.refresh();
              U.toast('Sauvegarde ' + nom + ' générée et téléchargée.', {
                type: 'success',
                detail: cols.length + ' tables, ' + poidsFichier(contenu.length) + '. Conservez ce fichier : la maquette n’en garde pas le contenu.',
                undo: function () { res.undo(); tableFichiers.refresh(); },
              });
            },
          }),
          K.btn('Importer par module', {
            size: 'sm', icon: 'upload',
            onclick: function () { importer(); },
          }),
        ],
      });
      host.appendChild(tableFichiers);

      host.appendChild(K.note('La sauvegarde <strong>hebdomadaire est automatique</strong> ; l’utilisateur est '
        + 'invité à en télécharger une copie sur un support externe. Une sauvegarde qui reste sur le poste '
        + 'ne protège de rien. La sauvegarde serveur se lance depuis « Tâches planifiées » ; '
        + 'le test de restauration relève de api/restaurer.php (simulation par défaut), hors de cet écran.', { tone: 'info', icon: 'database-backup' }));

      host.appendChild(el('div.flex.flex-wrap.gap-2', null, [
        K.btn('Exporter le journal des sauvegardes', {
          icon: 'printer',
          onclick: function () {
            P.etat({
              titre: 'Journal des sauvegardes',
              sousTitre: 'Historique glissant — situation au ' + C.dateFR(AUJ),
              cartouche: [['Sauvegardes conservées', C.num(rows.length)],
                ['Dernière sauvegarde', C.dateFR(rows[0].date) + ' à ' + rows[0].heure],
                ['Échecs', C.num(echecs.length)],
                ['Volume moyen', Math.round(C.sum(rows, 'taille') / rows.length) + ' Mo']],
              contenu: P.tableau([
                { label: 'Référence', key: 'reference' },
                { label: 'Date', value: function (r) { return C.dateFR(r.date); } },
                { label: 'Heure', key: 'heure' },
                { label: 'Type', key: 'type' },
                { label: 'Support', key: 'support' },
                { label: 'Volume', value: function (r) { return r.taille + ' Mo'; }, align: 'right' },
                { label: 'Durée', value: function (r) { return r.duree + ' s'; }, align: 'right' },
                { label: 'Résultat', value: function (r) { return r.succes ? 'Succès' : 'Échec'; } },
              ], rows),
              signatures: [{ role: 'L’Administrateur système' },
                { role: 'La Directrice Administrative', nom: 'TAKI Alimatou' }],
            });
          },
        }),
      ]));

      host.appendChild(U.dataTable({
        title: 'Historique des sauvegardes', rows: rows, exportName: 'sauvegardes', pageSize: 15,
        defaultSort: 'date', defaultDir: 'desc',
        filters: [
          { name: 'type', label: 'Type', options: ['Quotidienne locale', 'Hebdomadaire externalisée'] },
          { name: 'succes', label: 'Résultat', options: [{ value: 'ok', label: 'Succès' }, { value: 'ko', label: 'Échec' }], match: function (r, v) { return v === 'ok' ? r.succes : !r.succes; } },
        ],
        columns: [
          { key: 'reference', label: 'Référence', nowrap: true, render: function (r) { return el('span.font-mono.text-xs', { text: r.reference }); } },
          { key: 'date', label: 'Date', nowrap: true, text: function (r) { return C.dateFR(r.date); }, render: function (r) { return C.dateFR(r.date); } },
          { key: 'heure', label: 'Heure', nowrap: true },
          { key: 'type', label: 'Type', render: function (r) { return U.badge(r.type, r.type.indexOf('Hebdo') === 0 ? 'navy' : 'neutral'); } },
          { key: 'support', label: 'Support' },
          { key: 'taille', label: 'Volume', align: 'right', render: function (r) { return r.taille + ' Mo'; } },
          { key: 'duree', label: 'Durée', align: 'right', render: function (r) { return r.duree + ' s'; } },
          {
            key: 'succes', label: 'Résultat',
            text: function (r) { return r.succes ? 'Succès' : 'Échec'; },
            render: function (r) { return r.succes ? U.badge('Succès', 'success') : U.badge('Échec', 'danger'); },
          },
          { key: 'message', label: 'Message' },
        ],
        rowActions: function (r) {
          if (!r.succes) return [];
          return [K.btn('Restaurer', {
            size: 'sm', icon: 'rotate-ccw',
            onclick: function () {
              U.confirm({
                title: 'Restaurer la sauvegarde du ' + C.dateFR(r.date) + ' ?',
                message: 'Cette opération remplacera les données actuelles par celles de la sauvegarde sélectionnée. '
                  + 'Elle doit être réalisée sous le contrôle de l’Administrateur système et est journalisée.',
                confirmLabel: 'Restaurer', danger: true, requireMotif: true,
              }).then(function (res) {
                if (!res) return;
                S.log('Restauration', 'M14', 'Sauvegarde', r.reference, null, { motif: res.motif });
                U.toast('Restauration simulée avec succès.', {
                  type: 'success',
                  detail: 'Dans le prototype, aucune donnée n’est effectivement remplacée.',
                });
              });
            },
          })];
        },
      }));
      root.appendChild(host);
      return null;

      /* Import par module : reprendre une base entière ou seulement quelques
         tables. Remplacer sans prévenir serait irréversible — on le dit. */
      function importer() {
        var input = el('input.input', { type: 'file', accept: '.json,application/json' });
        var choix = U.form([
          {
            name: 'modules', label: 'Tables à importer', type: 'multiselect', col: 'full',
            options: collectionsBase(),
            help: 'Laisser vide pour importer la base entière. Sélectionner pour n’en reprendre qu’une partie.',
          },
        ], {});
        var mi = U.modal({
          title: 'Importer une sauvegarde', size: 'lg',
          body: el('div.space-y-3', null, [
            K.note('L’import <strong>remplace</strong> les tables reprises. Générer une sauvegarde '
              + 'avant d’importer reste la précaution élémentaire.', { tone: 'warning', icon: 'alert-triangle' }),
            el('div', null, [el('label.label', { text: 'Fichier de sauvegarde (JSON)' }), input]),
            choix,
          ]),
          footer: [
            K.btn('Annuler', { onclick: function () { mi.close(); } }),
            K.btn('Importer', {
              variant: 'danger', icon: 'upload',
              onclick: function () {
                var file = input.files && input.files[0];
                if (!file) { U.toast('Choisir un fichier de sauvegarde.', { type: 'warning' }); return; }
                var v = choix.collect() || {};
                var lecteur = new FileReader();
                lecteur.onload = function () {
                  var data;
                  try { data = JSON.parse(lecteur.result); }
                  catch (e) { U.toast('Fichier illisible : ' + e.message, { type: 'error' }); return; }
                  var db = S.raw();
                  var cibles = (v.modules && v.modules.length) ? v.modules : Object.keys(data);
                  var reprises = 0;
                  cibles.forEach(function (k) {
                    if (k.charAt(0) === '_' || !Array.isArray(data[k])) return;
                    db[k] = data[k];
                    reprises++;
                  });
                  S.save();
                  S.log('Import de sauvegarde', 'M14', 'Base', file.name, null, { tables: reprises });
                  mi.close();
                  U.toast(reprises + ' table(s) importée(s).', {
                    type: 'success', detail: 'Rechargement en cours…',
                  });
                  setTimeout(function () { global.location.reload(); }, 1200);
                };
                lecteur.readAsText(file);
              },
            }),
          ],
        });
      }

      return null;
    },
  });

  /* ==========================================================================
   * PRESCRIPTEURS ET EXÉCUTANTS DE SOINS
   * --------------------------------------------------------------------------
   * La Direction a demandé expressément que l'administrateur puisse ajouter et
   * modifier les soignants et les prescripteurs. C'est cet écran.
   *
   * LES FICHES SONT DÉRIVÉES DU PERSONNEL, jamais ressaisies : une seconde
   * liste de noms divergerait du dossier RH au premier recrutement — c'est la
   * même règle que pour l'assurance du personnel. La fiche ne porte donc que
   * ce que le dossier RH ne dit pas : qui prescrit, qui exécute, où.
   *
   * DEUX DROITS DISTINCTS SUR UNE MÊME FICHE, parce que la sage-femme les
   * cumule — elle prescrit ET elle exécute. Deux listes séparées auraient
   * obligé à l'inscrire deux fois, avec le risque de n'en corriger qu'une.
   * ======================================================================== */
  global.SIGH.screen('m14-soignants', {
    title: 'Prescripteurs & exécutants de soins',
    description: 'Qui prescrit, qui exécute les soins, et dans quels secteurs.',
    regle: 'Seuls <strong>médecins et sages-femmes</strong> prescrivent ; seuls <strong>infirmiers et '
      + 'sages-femmes</strong> exécutent les soins. La sage-femme cumule les deux. Le contrôle est appliqué '
      + 'par le <strong>moteur de parcours</strong> et non par l’écran : une prescription venue d’ailleurs '
      + 'serait refusée de la même façon.',
    render: function (root) {
      var vue = el('div.space-y-4');
      root.appendChild(vue);
      afficher();
      return null;

      function col5() {
        return S.collection('soignants', { module: 'M14', entite: 'soignant', prefix: 'SOI' });
      }
      function qualite(code) {
        return (D.QUALITES_SOIGNANT || []).filter(function (q) { return q.code === code; })[0] || null;
      }

      function champs() {
        return [
          { name: 'personnelId', label: 'Agent', type: 'select', required: true,
            options: S.collection('personnel').active().map(function (a) {
              return { value: a.id, label: a.nomComplet + ' — ' + (a.poste || a.fonction) };
            }),
            hint: 'La fiche est dérivée du dossier RH : le nom ne se ressaisit pas ici.' },
          { name: 'qualite', label: 'Qualité', type: 'select', required: true,
            options: (D.QUALITES_SOIGNANT || []).map(function (q) {
              return { value: q.code, label: q.label, detail: q.note };
            }) },
          { name: 'prescrit', label: 'Habilité à prescrire', type: 'checkbox' },
          { name: 'execute', label: 'Habilité à exécuter les soins', type: 'checkbox' },
          { name: 'supervise', label: 'Supervise les soins sans les exécuter', type: 'checkbox',
            hint: 'C’est le rôle de l’Infirmier Général, tel que sa description de poste le définit.' },
          { name: 'secteurs', label: 'Secteurs d’exercice', type: 'multiselect', required: true,
            options: (D.SECTEURS_SOINS || []).map(function (x) { return { value: x.code, label: x.label }; }) },
        ];
      }

      function afficher() {
        var rows = col5().active();
        var presc = rows.filter(function (x) { return x.prescrit; });
        var exec = rows.filter(function (x) { return x.execute; });
        var deux = rows.filter(function (x) { return x.prescrit && x.execute; });

        C.clear(vue);
        vue.appendChild(U.kpiGrid([
          { label: 'Soignants', value: C.num(rows.length), icon: 'users-round', tone: 'navy' },
          { label: 'Prescripteurs', value: C.num(presc.length), icon: 'clipboard-plus', tone: 'info',
            hint: 'médecins et sages-femmes' },
          { label: 'Exécutants de soins', value: C.num(exec.length), icon: 'syringe', tone: 'success',
            hint: 'infirmiers et sages-femmes' },
          { label: 'Cumulent les deux', value: C.num(deux.length), icon: 'shuffle', tone: 'neutral',
            hint: 'les sages-femmes' },
        ]));

        vue.appendChild(K.note('Les effectifs énoncés par la Direction — <strong>3 médecins, 3 sages-femmes, '
          + '7 infirmiers</strong> — se retrouvent exactement dès lors qu’on met à part les deux agents qui ne '
          + 'sont ni prescripteurs ni exécutants : l’<strong>Infirmier — Surveillant Général</strong>, qui '
          + 'supervise les soins (c’est l’IG de la description de poste du 26/10/2023), et '
          + 'l’<strong>Échographiste</strong>, qui réalise des examens sans prescrire.',
        { tone: 'info', icon: 'users' }));

        vue.appendChild(U.tabs([
          { id: 'tous', label: 'Tous', badge: rows.length, render: function () { return tableau(rows); } },
          { id: 'prescripteurs', label: 'Prescripteurs', badge: presc.length, render: function () { return tableau(presc); } },
          { id: 'executants', label: 'Exécutants', badge: exec.length, render: function () { return tableau(exec); } },
        ]));
        U.icons(vue);
      }

      function tableau(rows) {
        return U.dataTable({
          rows: C.sortBy(rows, 'nomComplet'),
          empty: 'Aucun soignant enregistré.',
          actions: [K.creer(col5(), champs(), {
            module: 'M14', label: 'Nouveau soignant', titre: 'Habiliter un soignant',
            entite: 'Soignant', apres: afficher,
            transform: function (v) {
              var a = S.collection('personnel').active().filter(function (x) {
                return x.id === v.personnelId;
              })[0];
              return Object.assign({}, v, {
                nomComplet: a ? a.nomComplet : '—', poste: a ? a.poste : '',
                source: 'Habilitation saisie par l’administrateur',
              });
            },
          })].filter(Boolean),
          columns: [
            { key: 'nomComplet', label: 'Agent' },
            { key: 'poste', label: 'Poste' },
            { key: 'qualite', label: 'Qualité',
              render: function (r) { var q = qualite(r.qualite); return q ? q.label : r.qualite; } },
            { key: 'prescrit', label: 'Prescrit', align: 'center',
              render: function (r) { return r.prescrit ? U.badge('Oui', 'success') : U.badge('Non', 'neutral'); } },
            { key: 'execute', label: 'Exécute', align: 'center',
              render: function (r) { return r.execute ? U.badge('Oui', 'success') : U.badge('Non', 'neutral'); } },
            { key: 'secteurs', label: 'Secteurs',
              render: function (r) {
                return (r.secteurs || []).map(function (c) {
                  var x = (D.SECTEURS_SOINS || []).filter(function (y) { return y.code === c; })[0];
                  return x ? x.label : c;
                }).join(' · ') || '—';
              } },
          ],
          rowActions: K.actionsLigne(col5(), champs(), {
            module: 'M14', refresh: afficher,
            titre: function (r) { return r.nomComplet; },
            detail: function (r) {
              var q = qualite(r.qualite);
              return el('div.space-y-4', null,
                K.grid([
                  ['Agent', r.nomComplet], ['Poste', r.poste || '—'],
                  ['Qualité', q ? q.label : r.qualite],
                  ['Prescrit', r.prescrit ? 'Oui' : 'Non'],
                  ['Exécute les soins', r.execute ? 'Oui' : 'Non'],
                  ['Supervise', r.supervise ? 'Oui' : 'Non'],
                  ['Réalise l’imagerie', r.realiseImagerie ? 'Oui' : 'Non'],
                  ['Origine de la fiche', r.source || '—'],
                ]),
                q ? K.note(q.note, { tone: 'info', icon: q.icone }) : null);
            },
          }),
        });
      }
    },
  });


  /* ==========================================================================
   * TÂCHES PLANIFIÉES (vague 69)
   * --------------------------------------------------------------------------
   * L'écran ne calcule rien : il LIT le registre que tient le planificateur du
   * serveur (api/cron.php) et rend visible ce qui, sans lui, tournerait dans
   * le noir — quand la dernière exécution a eu lieu, si elle a réussi, combien
   * d'alertes elle a produites. Une tâche qui n'a pas tourné depuis longtemps
   * se DIT en rouge : un planificateur arrêté ne prévient personne de lui-même.
   * ======================================================================== */
  global.SIGH.screen('m14-taches', {
    title: 'Tâches planifiées',
    description: 'Ce que le serveur évalue à heure fixe : échéances, péremptions, seuils de stock, rendez-vous du lendemain, créances âgées, sauvegarde du magasin et des fichiers numérisés, contrôle d’intégrité des fichiers, et ce qu’il a trouvé.',
    regle: 'Le planificateur (<code>api/cron.php</code>) tourne <strong>sans écran ouvert</strong>. Il lit les registres, n’en écrit aucun, '
      + 'et applique les seuils que la clinique a fixés. Une alerte <strong>disparaît quand sa cause cesse</strong> ; elle n’est jamais supprimée (RG-14). '
      + 'Installer la tâche du système toutes les 5 minutes ; à défaut, le serveur se déclenche lui-même quand un poste est ouvert. '
      + 'Les sauvegardes vont à la <strong>destination réglée par la clinique</strong> (par défaut le dossier <code>api/sauvegardes</code>, sur le <strong>même disque</strong> que les données : '
      + 'une copie sur le même disque ne protège pas d’une panne de disque).',
    render: function (root) {
      var host = el('div.space-y-4');
      root.appendChild(host);
      var droits = K.droits('M14');
      function jeton() { return S.jetonServeur ? S.jetonServeur() : null; }
      function racine() { return (document.documentElement.getAttribute('data-root')) || ''; }
      function appeler(opts) {
        return global.fetch(racine() + 'api/notifications.php' + (opts.query || ''), {
          method: opts.method || 'GET',
          headers: { 'Content-Type': 'application/json', 'X-Sigh-Jeton': jeton() || '' },
          body: opts.corps ? JSON.stringify(opts.corps) : undefined,
        }).then(function (r) { return r.json().then(function (o) { if (!r.ok) throw new Error(o.detail || o.erreur || String(r.status)); return o; }); });
      }
      /* LA DESTINATION DES SAUVEGARDES (lot SAUV-F) : réglage en base, défaut dit, vérifiée par le SERVEUR (le navigateur ne voit pas son disque) avant d'être
         enregistrée ; la tâche la revérifie à chaque passage. Réservé à l'administrateur et à la DAF ET au droit d'écrire de l'écran : une commande de réglage se garde
         par le rôle ET par le droit. Le mot « même disque » vient du serveur, jamais d'une supposition de l'écran. */
      var ROLES_DESTINATION = ['admin', 'da'];
      function peutRegler() { var se = S.session() || {}; return ROLES_DESTINATION.indexOf(se.role) >= 0; }
      function attendreEnvoi(apres) {
        var debut = Date.now();
        if (S.pousserMaintenant) S.pousserMaintenant();
        (function boucle() {
          if (!S.fileEnAttente || S.fileEnAttente() === 0 || Date.now() - debut > 8000) { apres(); return; }
          setTimeout(boucle, 100);
        })();
      }
      function ouvrirDestination(sv) {
        var champ = el('input.input', { type: 'text', 'aria-label': 'Dossier de sauvegarde', placeholder: '/mnt/sauvegarde ou D:\\Sauvegardes', spellcheck: 'false' });
        champ.value = sv && !sv.defaut ? sv.destination : '';
        var motif = el('textarea.textarea', { rows: 2, placeholder: 'Motif du réglage', 'aria-label': 'Motif' });
        var msg = el('p.text-xs.text-danger-700', { role: 'alert', 'data-sauv-refus': '' });
        var modal;
        function enregistrer(chemin) {
          msg.textContent = '';
          msg.removeAttribute('data-code');
          if (!String(motif.value || '').trim()) { msg.textContent = 'MOTIF_REQUIS : un réglage de destination se motive. Saisir le motif du réglage.'; return; }
          appeler({ method: 'POST', corps: { action: 'sauvegarde_verifier', chemin: chemin } }).then(function (r) {
            if (!r.ok) { msg.setAttribute('data-code', r.code || ''); msg.textContent = (r.code || 'REFUSE') + ' : ' + r.motif + ' ' + r.geste; return; }
            S.log('Destination de la sauvegarde', 'M14', 'reglage', 'sauvegardeFichiers', { destination: sv && !sv.defaut ? sv.destination : 'défaut' },
              { destination: chemin || 'défaut', motif: String(motif.value).slice(0, 60) });
            S.setReglage('sauvegardeFichiers', chemin ? { destination: chemin, regleLe: new Date().toISOString(), reglePar: S.currentUser() } : null);
            modal.close();
            U.toast(chemin ? 'Destination de la sauvegarde réglée.' : 'Destination ramenée au défaut.', { type: 'success', detail: r.mot || '' });
            attendreEnvoi(peindre);
          }, function (e) { msg.textContent = 'La vérification par le serveur a échoué : ' + e.message; });
        }
        var corps = el('div.space-y-3', null, [
          K.note('Dossier où le serveur copie le magasin (7 derniers jours) et les fichiers numérisés (copie incrémentale, conservation <strong>illimitée</strong>). '
            + 'Le serveur vérifie que le dossier existe, qu’il est inscriptible et qu’il ne recouvre pas les fichiers ; il n’est <strong>jamais créé</strong> pour vous. '
            + 'Laissé vide, la copie va au défaut <code>api/sauvegardes</code>, sur le même disque que les données.', { tone: 'info' }),
          el('div', null, [el('label.label', { text: 'Dossier de sauvegarde (chemin complet)' }), champ]),
          el('div', null, [el('label.label', { text: 'Motif (consigné dans le journal)' }), motif]),
          msg,
        ]);
        modal = U.modal({ title: 'Destination de la sauvegarde', size: 'md', body: corps, footer: [
          K.btn('Annuler', { onclick: function () { modal.close(); } }),
          K.btn('Revenir au défaut', { onclick: function () { enregistrer(''); } }),
          K.btn('Enregistrer', { variant: 'primary', icon: 'check', onclick: function () {
            if (!String(champ.value).trim()) { msg.textContent = 'DESTINATION_VIDE : aucun chemin n’est indiqué. Saisir le chemin complet, ou utiliser « Revenir au défaut ».'; return; }
            enregistrer(String(champ.value).trim());
          } }),
        ] });
      }
      function carteSauvegarde(sv) {
        if (!sv) return null;
        var lignes = [
          el('p.text-sm', null, [el('strong', { text: 'Destination : ' }), el('code', { text: sv.destination, 'data-sauv-destination': '' }),
            el('span.text-slate-500', { text: sv.defaut ? ' (par défaut : le dossier api/sauvegardes)' : ' (réglée par la clinique)' })]),
        ];
        if (sv.ok === false) {
          lignes.push(K.note('<strong>Destination inatteignable.</strong> ' + sv.code + ' : ' + sv.motif + ' ' + sv.geste + ' Aucune sauvegarde n’est écrite tant que ce n’est pas réglé.', { tone: 'danger', icon: 'alert-triangle' }));
        } else if (sv.memeDisque === false) {
          lignes.push(K.note(sv.mot, { tone: 'success', icon: 'hard-drive' }));
        } else {
          lignes.push(K.note('<strong>' + (sv.memeDisque === true ? 'Même disque que les données. ' : 'Disque indéterminé. ') + '</strong>' + sv.mot.replace(/^Même disque que les données : /, ''), { tone: 'warning', icon: 'hard-drive' }));
        }
        lignes.push(el('p.text-xs.text-slate-500', { text: 'Dossier des fichiers numérisés : ' + sv.dossierFichiers + (sv.dossierPresent ? '' : ' (pas encore créé : aucun scan déposé)') + '. Les fichiers ne sont jamais supprimés de la sauvegarde.' }));
        var bouton = peutRegler() ? K.commande('Destination de la sauvegarde', { icon: 'hard-drive', size: 'sm', onclick: function () { ouvrirDestination(sv); }, droit: 'editer' }) : null;
        return U.card('Sauvegarde du magasin et des fichiers numérisés', el('div.space-y-2', { 'data-carte-sauvegarde': '' }, lignes.concat(bouton ? [bouton] : [])));
      }
      function peindre() {
        C.clear(host);
        host.appendChild(U.loading ? U.loading(3) : el('p.text-sm.text-slate-500', { text: 'Lecture du registre…' }));
        appeler({ query: '?action=taches' }).then(function (o) {
          C.clear(host);
          var taches = o.taches || [];
          var vieilles = taches.filter(function (t) {
            return !t.derniere_le || (Date.now() - new Date(String(t.derniere_le).replace(' ', 'T') + 'Z').getTime()) > (Number(t.frequence_min) * 3 * 60000);
          });
          var enErreur = taches.filter(function (t) { return t.dernier_statut === 'erreur'; });
          host.appendChild(U.kpiGrid([
            { label: 'Tâches actives', value: C.num(taches.length), icon: 'timer', tone: 'navy' },
            { label: 'En erreur', value: C.num(enErreur.length), icon: 'alert-triangle', tone: enErreur.length ? 'danger' : 'success' },
            { label: 'En retard sur leur fréquence', value: C.num(vieilles.length), icon: 'clock-alert', tone: vieilles.length ? 'warning' : 'success', hint: 'Plus de trois périodes sans exécution' },
            { label: 'Alertes ouvertes (dernière passe)', value: C.num(C.sum(taches, 'alertes')), icon: 'bell-ring', tone: 'neutral' },
          ]));
          if (vieilles.length) {
            host.appendChild(K.note('<strong>' + vieilles.length + ' tâche(s) n’ont pas tourné à leur fréquence.</strong> Vérifier que la tâche du système '
              + '(cron Linux ou Planificateur de tâches Windows) est installée et active.', { tone: 'warning', icon: 'clock-alert' }));
          }
          var carte = carteSauvegarde(o.sauvegarde);
          if (carte) host.appendChild(carte);
          var lignes = taches.map(function (t) {
            return [
              t.libelle, 'toutes les ' + t.frequence_min + ' min',
              t.derniere_le ? C.dateFR(String(t.derniere_le).slice(0, 10)) + ' ' + String(t.derniere_le).slice(11, 16) + ' UTC' : 'jamais',
              t.dernier_statut === 'erreur' ? 'Erreur — ' + (t.dernier_message || '')
                : (t.dernier_statut ? 'Réussie' + (t.dernier_message ? ' : ' + t.dernier_message : '') : '—'),
              t.duree_ms != null ? t.duree_ms + ' ms' : '—', C.num(t.alertes || 0),
              K.commande('Exécuter', { type: 'button', onclick: function () {
                appeler({ method: 'POST', corps: { action: 'executer', code: t.code } }).then(function () {
                  U.toast('Tâche exécutée : ' + t.libelle, { type: 'success' }); peindre();
                }, function (e) { U.toast('Exécution refusée : ' + e.message, { type: 'error' }); });
              }, droit: 'editer' }),
            ];
          });
          host.appendChild(U.card('Registre des tâches', K.miniTable(['Tâche', 'Fréquence', 'Dernière exécution', 'Résultat', 'Durée', 'Alertes', ''], lignes)));
          var histo = (o.executions || []).map(function (e) {
            return [String(e.debut).slice(0, 16).replace('T', ' '), e.code, e.statut === 'ok' ? 'Réussie' : 'Erreur', e.origine || '—', String(e.duree_ms) + ' ms', C.num(e.alertes)];
          });
          host.appendChild(U.card('Dernières exécutions', histo.length
            ? K.miniTable(['Début (UTC)', 'Tâche', 'Résultat', 'Déclenchée par', 'Durée', 'Alertes'], histo)
            : U.empty('Aucune exécution enregistrée.', { icon: 'timer' })));
        }, function (e) {
          C.clear(host);
          host.appendChild(U.errorState('Le registre du planificateur est inaccessible : ' + e.message + '. Sans serveur (ouverture locale), aucune tâche planifiée ne tourne.', peindre));
        });
      }
      peindre();
      return null;
    },
  });

})(window);