/* =============================================================================
 * SIGH-CNT — Référentiels
 * -----------------------------------------------------------------------------
 * PRINCIPE (draf1 §1-2, §22) : « ne pas inventer la clinique ».
 * Chaque référentiel porte sa `source` — le document de cadrage dont il provient.
 * Les règles métier (NS 131, NS 132) sont VERSIONNÉES avec date d'effet, afin
 * qu'une note de service ultérieure n'écrase pas l'historique (draf1 §5-6, §23).
 *
 * Légende `source` :
 *   DOC   = transcrit d'un document réel fourni par la clinique
 *   CDCT  = Cahier des Charges Technique
 *   DEMO  = jeu de démonstration (à remplacer par la reprise de données, CDCT §24)
 * ========================================================================== */
(function (global) {
  'use strict';
  var C = global.SIGH.core;

  /* ==========================================================================
   * 1. ORGANIGRAMME — source : docs/organigramme_nassiera_too.jpeg
   * Pilote la structure organisationnelle ET le RBAC (draf1 §4).
   * ======================================================================== */
  /* LA SEMENCE DE L'ORGANIGRAMME SUIT LA PHOTO DE L'ORGANIGRAMME PAPIER (11/11/2026, décisions O1 à O5 de la Direction).
     Intitulés alignés sur la photo (« Directrice Administrative (DA) », « Echographiste », « Aide-Soignante », « Agents de Sécurités »,
     « Agents d’Entretiens », « Assistant comptable »), titulaire de la Directrice Administrative gardé tel quel (« épse BASSONGUI »), et le
     surveillant général est un INFIRMIER : le titre « SG » est porté par l'AGENT (champ `titreOrganigramme` du personnel), plus par le poste
     (`chef` ne vaut donc plus pour les Infirmiers). Aucune étoile : la photo en trace une sur cinq boîtes, la Direction a tranché qu'elle ne veut
     rien dire (O5), aucun champ `etoile` n'existe.
     Chaque poste porte un IDENTIFIANT STABLE (`id`) : c'est ce qui permet à une reprise de reconnaître la fiche qu'elle doit réécrire sans toucher à
     celles que la clinique a modifiées (voir `ORGANIGRAMME_PRECEDENT`).
     HIÉRARCHIE : lue sur les connecteurs de la photo (feuille tournée de 90 degrés, traits qui se croisent), voir ECARTS-MAQUETTE.md E2352.
     Lisible : le Directeur Médical porte la Directrice Administrative, les Laborantins, l'Echographiste, les Médecins, les Secrétaires Médicaux,
     les Infirmiers et les Agents d'Entretiens ; la Directrice Administrative porte le Comptable ; le Comptable porte l'Assistant comptable, qui porte le
     Gestionnaire de Stock ; les Infirmiers portent les Sages-Femmes et l'Aide-Soignante ; les Secrétaires Médicaux portent le Chauffeur Coursier.
     Non lisible : les Dispensatrices et les Agents de Sécurités n'ont aucun connecteur sur la photo : ils restent sous la Directrice Administrative,
     comme dans la collection d'avant. L'organigramme n'est pas figé : le CRUD de « Organisation & organigramme » réaffecte, renomme, archive. */
  var ORGANIGRAMME = {
    source: 'DOC — Organigramme de la Clinique NASSIERA TOO',
    effectifTotal: 44,
    racine: {
      id: 'PST001', poste: 'Directeur Médical', effectif: 1, titulaire: 'BASSONGUI Chabi Séko', role: 'dm',
      enfants: [
        {
          id: 'PST002', poste: 'Directrice Administrative (DA)', effectif: 1, titulaire: 'TAKI Alimatou épse BASSONGUI', role: 'da',
          enfants: [
            { id: 'PST003', poste: 'Comptable', effectif: 1, titulaire: 'KASSA Augustin', role: 'comptable',
              enfants: [{ id: 'PST004', poste: 'Assistant comptable', effectif: 1, titulaire: 'GBEDJI Hervé', role: 'comptable',
                enfants: [{ id: 'PST005', poste: 'Gestionnaire de Stock', effectif: 1, titulaire: 'MAMAN Zoukanéri', role: 'stock' }] }] },
            { id: 'PST007', poste: 'Dispensatrices', effectif: 4, titulaire: 'DIEYABIDI Aïssatou', chef: true, role: 'pharmacien' },
            { id: 'PST008', poste: 'Agents de Sécurités', effectif: 3, titulaire: 'OURTCHA TEREYAMA', chef: true, role: 'agentadmin' },
          ],
        },
        {
          id: 'PST014', poste: 'Infirmiers', effectif: 8, titulaire: 'GARBA Yahouza', role: 'infirmier',
          enfants: [
            { id: 'PST015', poste: 'Sages-Femmes', effectif: 3, role: 'infirmier' },
            { id: 'PST016', poste: 'Aide-Soignante', effectif: 8, titulaire: 'TEPA Séraphine', chef: true, role: 'aide_soignant' },
          ],
        },
        { id: 'PST013', poste: 'Laborantins', effectif: 2, titulaire: 'KINNOU Addoul Ganiou', chef: true, role: 'laborantin' },
        { id: 'PST012', poste: 'Echographiste', effectif: 1, titulaire: 'AHOHOU Rodrigue', role: 'medecin' },
        { id: 'PST011', poste: 'Médecins Généralistes', effectif: 2, titulaire: 'YENI M’PO Florent', role: 'medecin' },
        { id: 'PST006', poste: 'Secrétaires Médicaux', effectif: 4, titulaire: 'OROU YO Edmond', chef: true, role: 'reception',
          enfants: [{ id: 'PST010', poste: 'Chauffeur Coursier', effectif: 1, titulaire: 'TCHANE Nourou', role: 'ambulancier' }] },
        { id: 'PST009', poste: 'Agents d’Entretiens', effectif: 3, titulaire: 'ISSA Rabiatou', chef: true, role: 'agentadmin' },
      ],
    },
  };

  /* La semence D'AVANT le 11/11/2026 : l'organigramme à trois niveaux tiré de la collection. Elle ne sert qu'à RECONNAÎTRE une fiche que la clinique n'a
     pas touchée : la reprise (`S.migrerOrganigramme`) ne réécrit un poste que s'il est encore identique à cette ligne ET ne porte aucune trace de
     modification (`_modifieLe`, `_archiveLe`). Un poste qui diffère d'un seul champ, ou qui a été modifié par l'écran, n'est jamais réécrit. */
  var ORGANIGRAMME_PRECEDENT = [
    ['PST001', null, 'Directeur Médical', 1, 'BASSONGUI Chabi Séko', false, 'dm'],
    ['PST002', 'PST001', 'Directrice Administrative', 1, 'TAKI Alimatou épse BASSONGUI', false, 'da'],
    ['PST003', 'PST002', 'Comptable', 1, 'KASSA Augustin', false, 'comptable'],
    ['PST004', 'PST003', 'Assistant Comptable', 1, 'GBEDJI Hervé', false, 'comptable'],
    ['PST005', 'PST002', 'Gestionnaire de Stock', 1, 'MAMAN Zoukanéri', false, 'stock'],
    ['PST006', 'PST002', 'Secrétaires Médicaux', 4, 'OROU YO Edmond', true, 'reception'],
    ['PST007', 'PST002', 'Dispensatrices', 4, 'DIEYABIDI Aïssatou', true, 'pharmacien'],
    ['PST008', 'PST002', 'Agents de Sécurité', 3, 'OURTCHA TEREYAMA', true, 'agentadmin'],
    ['PST009', 'PST002', 'Agents d’Entretien', 3, 'ISSA Rabiatou', true, 'agentadmin'],
    ['PST010', 'PST002', 'Chauffeur Coursier', 1, 'TCHANE Nourou', false, 'ambulancier'],
    ['PST011', 'PST001', 'Médecins Généralistes', 2, 'YENI M’PO Florent', false, 'medecin'],
    ['PST012', 'PST001', 'Échographiste', 1, 'AHOHOU Rodrigue', false, 'medecin'],
    ['PST013', 'PST001', 'Laborantins', 2, 'KINNOU Addoul Ganiou', true, 'laborantin'],
    ['PST014', 'PST001', 'Infirmiers', 8, 'GARBA Yahouza', true, 'infirmier'],
    ['PST015', 'PST001', 'Sages-Femmes', 3, null, false, 'infirmier'],
    ['PST016', 'PST001', 'Aide-Soignantes', 8, 'TEPA Séraphine', true, 'aide_soignant'],
  ].map(function (l) { return { id: l[0], parentId: l[1], poste: l[2], effectif: l[3], titulaire: l[4], chef: l[5], role: l[6] }; });

  /** L'arbre de la semence aplati en fiches de la collection `postes` (ordre du parcours en profondeur, identifiants portés par les nœuds). */
  function postesDeLaSemence() {
    var out = [];
    (function aplatir(noeud, parentId) {
      var fiche = {
        id: noeud.id, statut: 'actif', parentId: parentId,
        poste: noeud.poste, effectif: noeud.effectif || 0,
        titulaire: noeud.titulaire || null, chef: !!noeud.chef, role: noeud.role,
        source: 'Organigramme de la Clinique NASSIERA TOO', semence: 2,
      };
      out.push(fiche);
      (noeud.enfants || []).forEach(function (e) { aplatir(e, noeud.id); });
    })(ORGANIGRAMME.racine, null);
    return out;
  }

  /* Fonctions = colonnes de la grille des primes NS 132 */
  var FONCTIONS = [
    { id: 'aide_soignant', label: 'Aide-soignant(e)', categorie: 'Paramédical' },
    { id: 'caissiere', label: 'Caissière', categorie: 'Administratif' },
    { id: 'accueil', label: 'Accueil / Secrétaire médical', categorie: 'Administratif' },
    { id: 'infirmier', label: 'Infirmier(ère)', categorie: 'Paramédical' },
    { id: 'sage_femme', label: 'Sage-femme', categorie: 'Paramédical' },
    { id: 'tsl', label: 'TSL (Technicien Supérieur de Laboratoire)', categorie: 'Technique' },
    /* Ajoutée le 25/08/2026 : la Direction a nommé un Ingénieur Biomédical,
       qui entretient les automates sans rendre de résultats. Le confondre avec
       un technicien de laboratoire lui ouvrirait la validation biologique. */
    { id: 'biomedical', label: 'Ingénieur biomédical', categorie: 'Technique' },
    { id: 'medecin', label: 'Médecin', categorie: 'Médical' },
    { id: 'direction', label: 'Direction', categorie: 'Direction' },
    { id: 'comptable', label: 'Comptable', categorie: 'Administratif' },
    { id: 'stock', label: 'Gestionnaire de stock', categorie: 'Logistique' },
    { id: 'dispensatrice', label: 'Dispensatrice', categorie: 'Pharmacie' },
    { id: 'securite', label: 'Agent de sécurité', categorie: 'Support' },
    { id: 'entretien', label: 'Agent d’entretien', categorie: 'Support' },
    { id: 'chauffeur', label: 'Chauffeur coursier', categorie: 'Support' },
  ];

  /* ==========================================================================
   * 2. NS 132/07/DM/DA/CNT/2026 — GRILLE DES PRIMES DIVERSES
   * source : docs/notes_de_services.jpeg — signée le 13/07/2026
   * Moteur des primes (draf1 §6). Montants en FCFA.
   * `mode` : 'occurrence' = varie selon le nombre d'actes/gardes
   *          'fixe'       = montant mensuel forfaitaire
   * ======================================================================== */
  var NS132 = {
    reference: 'NS n° 132/07/DM/DA/CNT/2026',
    objet: 'Primes diverses',
    version: 1,
    dateSignature: '2026-07-13',
    dateEffet: '2026-07-13',
    statut: 'ACTIVE',
    signataire: 'BASSONGUI Chabi Séko, Directeur Médical',
    recuPar: 'KASSA A. B. Augustin — reçu le 13/07/2026',
    source: 'DOC — Note de service NS 132/07/DM/DA/CNT/2026',
    mention: 'Abroge toute disposition antérieure contraire.',
    primes: [
      { id: 'permanence', label: 'Permanence', mode: 'occurrence',
        montants: { aide_soignant: 600, caissiere: 600, accueil: 700, infirmier: 800, sage_femme: 800, tsl: 800 } },
      { id: 'garde', label: 'Garde', mode: 'occurrence',
        montants: { aide_soignant: 900, caissiere: 900, accueil: 900, infirmier: 1500, sage_femme: 1500, tsl: 1500 } },
      { id: 'aide_bloc', label: 'Aide bloc', mode: 'occurrence',
        montants: { aide_soignant: 500, caissiere: 500, accueil: 500, infirmier: 500, sage_femme: 500 } },
      { id: 'bloc_fixe', label: 'Prime de bloc fixe', mode: 'fixe',
        montants: { aide_soignant: 10000, infirmier: 10000 } },
      { id: 'hydrotubation', label: 'Hydrotubation', mode: 'occurrence',
        montants: { infirmier: 1300 } },
      { id: 'accouchement', label: 'Accouchement', mode: 'occurrence',
        montants: { sage_femme: 1000 } },
      { id: 'caisse', label: 'Caisse', mode: 'fixe',
        montants: { caissiere: 10000 } },
      { id: 'urgence', label: 'Urgence', mode: 'occurrence',
        montants: { tsl: 2500 } },
      { id: 'incineration', label: 'Incinération', mode: 'fixe',
        montants: { aide_soignant: 5000 } },
      { id: 'accueil', label: 'Accueil', mode: 'fixe',
        montants: { accueil: 7000 } },
      { id: 'circoncision', label: 'Circoncision', mode: 'occurrence',
        montants: { sage_femme: 1000 } },
    ],
    /**
     * Montant applicable à une fonction pour une prime donnée, à une DATE.
     *
     * La grille vit désormais dans le magasin (collection `grillePrimes`) :
     * la Direction peut la modifier sans toucher au code. Le tableau statique
     * ci-dessus reste le barème d'origine, et sert de repli tant que le
     * magasin n'est pas chargé — c'est le cas au tout premier amorçage.
     *
     * Le troisième argument est ce qui distingue ce moteur d'une simple table :
     * une prime modifiée le 20 août ne doit pas changer la prime de juillet,
     * déjà calculée et souvent déjà payée. Les versions antérieures sont
     * conservées dans `historiquePrimes` et retrouvées par leur date d'effet.
     */
    montant: function (primeId, fonctionId, date) {
      var st = global.SIGH && global.SIGH.store;
      if (!st) return NS132.montantOrigine(primeId, fonctionId);
      var courant;
      try {
        courant = st.collection('grillePrimes').active()
          .filter(function (x) { return x.primeId === primeId; })[0];
      } catch (e) { return NS132.montantOrigine(primeId, fonctionId); }
      if (!courant) {
        /* Aucune fiche en vigueur : la prime est soit inconnue du magasin
           (barème d'origine), soit RETIRÉE (E651). Une prime retirée reçoit une
           date de fin : jusqu'à elle, la version sortante s'applique ; après,
           ou sans date, la paie ne la lit plus. */
        var traces = [];
        try {
          traces = st.collection('historiquePrimes').active()
            .filter(function (x) { return x.primeId === primeId; });
        } catch (e) { traces = []; }
        if (!traces.length) return NS132.montantOrigine(primeId, fonctionId);
        var couvrante = date ? traces.filter(function (v) {
          return (!v.dateEffet || String(date) >= String(v.dateEffet))
            && (!v.dateFin || String(date) <= String(v.dateFin));
        }).sort(function (x, y) { return String(y.dateEffet).localeCompare(String(x.dateEffet)); })[0] : null;
        if (couvrante) return (couvrante.montants || {})[fonctionId] || 0;
        var retiree = traces.some(function (v) { return v.retiree; });
        if (retiree) {
          var debut = traces.map(function (v) { return String(v.dateEffet || ''); }).sort()[0];
          if (!date || String(date) >= debut) return 0;
        }
        return NS132.montantOrigine(primeId, fonctionId);
      }

      /* Sans date, ou si la version courante était déjà en vigueur : la grille
         du jour s'applique. */
      if (!date || !courant.dateEffet || String(date) >= String(courant.dateEffet)) {
        return (courant.montants || {})[fonctionId] || 0;
      }

      /* Sinon on remonte l'historique jusqu'à la version en vigueur ce jour-là. */
      var versions = [];
      try {
        versions = st.collection('historiquePrimes').active()
          .filter(function (x) { return x.primeId === primeId; });
      } catch (e) { versions = []; }
      var enVigueur = versions
        .filter(function (v) {
          return (!v.dateEffet || String(date) >= String(v.dateEffet))
            && (!v.dateFin || String(date) <= String(v.dateFin));
        })
        .sort(function (a, b) { return String(b.dateEffet).localeCompare(String(a.dateEffet)); })[0];
      if (enVigueur) return (enVigueur.montants || {})[fonctionId] || 0;
      return NS132.montantOrigine(primeId, fonctionId);
    },

    /**
     * LES PRIMES À UNE DATE (E651) : le barème d'origine PLUS les primes créées
     * à l'écran. Une prime créée dans l'application entre ainsi dans les primes
     * fixes du mois ; la liste statique `primes` ne la connaît pas.
     */
    primesALaDate: function () {
      var st = global.SIGH && global.SIGH.store;
      var out = NS132.primes.map(function (p) { return { id: p.id, label: p.label, mode: p.mode }; });
      if (!st) return out;
      var ids = {};
      out.forEach(function (p) { ids[p.id] = p; });
      var actives = [], hist = [];
      try { actives = st.collection('grillePrimes').active(); } catch (e) { actives = []; }
      try { hist = st.collection('historiquePrimes').active(); } catch (e) { hist = []; }
      actives.concat(hist).forEach(function (x) {
        if (!x.primeId || ids[x.primeId]) return;
        var p = { id: x.primeId, label: x.label, mode: x.mode };
        ids[x.primeId] = p; out.push(p);
      });
      return out;
    },

    /**
     * LES BÉNÉFICIAIRES D'UNE PRIME FIXE (E654). Un forfait se DÉSIGNE : une liste
     * datée d'agents (`beneficiairesPrimes` : primeId, agentId, debut, fin).
     * Tant qu'une prime fixe n'a AUCUNE désignation, la règle d'attente demeure
     * (tous les agents de la fonction) et l'écran le dit ; dès la première,
     * seuls les agents désignés à la date la perçoivent.
     * Renvoie null (aucune désignation) ou le tableau des identifiants.
     */
    beneficiaires: function (primeId, date) {
      var st = global.SIGH && global.SIGH.store;
      if (!st) return null;
      var l = [];
      try { l = st.collection('beneficiairesPrimes').active().filter(function (x) { return x.primeId === primeId; }); } catch (e) { return null; }
      if (!l.length) return null;
      return l.filter(function (x) {
        return (!date || !x.debut || String(date) >= String(x.debut)) && (!date || !x.fin || String(date) <= String(x.fin));
      }).map(function (x) { return x.agentId; });
    },

    /** Montant d'une prime pour UN agent à une date : désignation comprise pour les forfaits. */
    montantAgent: function (primeId, agent, date) {
      var m = NS132.montant(primeId, agent.fonction, date);
      if (!m) return 0;
      var def = NS132.primesALaDate().filter(function (p) { return p.id === primeId; })[0];
      if (def && def.mode === 'fixe') {
        var liste = NS132.beneficiaires(primeId, date);
        if (liste && liste.indexOf(agent.id) < 0) return 0;
      }
      return m;
    },

    /** Le barème d'origine de la note, indépendant du magasin. */
    montantOrigine: function (primeId, fonctionId) {
      var p = null;
      for (var i = 0; i < NS132.primes.length; i++) if (NS132.primes[i].id === primeId) p = NS132.primes[i];
      return (p && p.montants[fonctionId]) || 0;
    },
  };

  /* ==========================================================================
   * 2 bis. FRAIS DE PARTICIPATION AUX ÉVÉNEMENTS DU PERSONNEL
   * --------------------------------------------------------------------------
   * Quand un événement touche un agent — mariage, naissance, décès dans sa
   * famille — le personnel se cotise. La contribution est de 1 000 FCFA par
   * agent, montant STANDARD et non figé : la Direction peut le porter plus
   * haut pour un événement particulier, et le montant retenu reste attaché à
   * l'événement, jamais au paramètre global. Changer le standard demain ne
   * doit pas réécrire ce que chacun a versé hier.
   *
   * Deux modes de règlement, au choix de l'agent :
   *   — IMPUTATION SUR SALAIRE : la contribution figure au bulletin du mois
   *     de retenue, comme une retenue ordinaire ;
   *   — PAIEMENT AU COMPTANT : l'agent verse à la caisse, et l'historique du
   *     versement est conservé (date, reçu, encaisseur).
   *
   * Ces sommes ne sont ni une recette de la clinique ni une charge : elles
   * transitent. La clinique collecte pour le compte du collectif.
   * ======================================================================== */
  var PARAM_EVENEMENTS = {
    montantStandard: 1000,
    source: 'Usage de la clinique — participation du personnel aux événements',
    natures: [
      { id: 'mariage', label: 'Mariage', icon: 'heart', tone: 'success' },
      { id: 'naissance', label: 'Naissance', icon: 'baby', tone: 'info' },
      { id: 'deces', label: 'Décès', icon: 'flower', tone: 'neutral' },
      { id: 'bapteme', label: 'Baptême', icon: 'church', tone: 'info' },
      { id: 'retraite', label: 'Départ à la retraite', icon: 'party-popper', tone: 'warning' },
      { id: 'maladie', label: 'Soutien maladie', icon: 'heart-pulse', tone: 'danger' },
      { id: 'autre', label: 'Autre événement', icon: 'calendar-heart', tone: 'navy' },
    ],
    modes: [
      { id: 'salaire', label: 'Imputation sur salaire', hint: 'Retenue portée au bulletin du mois choisi' },
      { id: 'comptant', label: 'Paiement au comptant', hint: 'Versement à la caisse, avec reçu' },
    ],
    /** Le libellé d'une nature, ou son identifiant à défaut. */
    nature: function (id) {
      var n = PARAM_EVENEMENTS.natures.filter(function (x) { return x.id === id; })[0];
      return n ? n.label : id;
    },
  };

  /* ==========================================================================
   * 2 quater. LES ÉTATS D'UN RÉSULTAT D'ANALYSE
   * --------------------------------------------------------------------------
   * Deux verrous, demandés par le biologiste. Ce qui les sépare n'est pas une
   * formalité : entre les deux, le résultat existe mais le prescripteur ne le
   * voit pas. C'est la fenêtre pendant laquelle le laboratoire relit.
   * ======================================================================== */
  var ETATS_RESULTAT = [
    { id: 'en_attente', label: 'En attente', tone: 'neutral', ordre: 1,
      aide: 'Demande enregistrée, prélèvement non effectué.' },
    { id: 'attente_prelevement', label: 'Réglé — à prélever', tone: 'warning', ordre: 2,
      aide: 'La caisse a encaissé : le prélèvement peut avoir lieu.' },
    { id: 'preleve', label: 'Prélevé', tone: 'info', ordre: 3,
      aide: 'Échantillon prélevé, à acheminer au laboratoire.' },
    { id: 'en_cours', label: 'Au laboratoire', tone: 'info', ordre: 4,
      aide: 'Échantillon reçu, analyse en cours.' },
    { id: 'saisi', label: 'Saisi, non validé', tone: 'warning', ordre: 5,
      aide: 'Résultat porté mais non validé : ni le laboratoire ni le prescripteur ne s’y fient encore.' },
    { id: 'valide_technique', label: 'Validation technique', tone: 'navy', ordre: 6,
      aide: 'Le technicien a validé sa saisie. Le prescripteur NE VOIT PAS ENCORE le résultat : '
        + 'c’est la fenêtre pendant laquelle le laboratoire relit.' },
    { id: 'valide', label: 'Validé biologiquement', tone: 'success', ordre: 7,
      aide: 'Validation biologique portée : le résultat est visible du prescripteur et fait foi.' },
    { id: 'rectifie', label: 'Rectifié', tone: 'danger', ordre: 8,
      aide: 'Une version rectificative a été émise après validation biologique. '
        + 'Le prescripteur est notifié que ce qu’il a lu a changé.' },
  ];

  /** L'état par son identifiant. */
  function etatResultat(id) {
    return ETATS_RESULTAT.filter(function (x) { return x.id === id; })[0]
      || { id: id, label: id || '—', tone: 'neutral', ordre: 0 };
  }

  /** Un résultat est-il opposable au prescripteur ? */
  function resultatRendu(etat) {
    return etat === 'valide' || etat === 'rectifie';
  }

  /* ==========================================================================
   * 2 ter. PATHOLOGIES — référentiel de morbidité
   * --------------------------------------------------------------------------
   * Le diagnostic est une PHRASE que le médecin rédige ; la pathologie est un
   * CODE que la clinique compte. Les confondre rend toute statistique de
   * morbidité impossible — « paludisme simple », « accès palustre » et « palu »
   * ne se regroupent pas d'eux-mêmes.
   *
   * Les deux coexistent donc sur la consultation : la pathologie pour compter,
   * le diagnostic rédigé pour dire ce que ce cas-là avait de particulier.
   *
   * Le classement suit les grands chapitres de la CIM-10 sans en reprendre la
   * codification : la clinique ne code pas en CIM, et lui imposer une
   * nomenclature qu'elle n'emploie pas ferait saisir n'importe quoi. La liste
   * est ADMINISTRABLE — c'est le tableau de morbidité de la clinique qui doit
   * la faire évoluer, pas une mise à jour du logiciel.
   * ======================================================================== */
  var CHAPITRES_PATHOLOGIE = [
    { id: 'infectieuses', label: 'Maladies infectieuses et parasitaires', tone: 'danger' },
    { id: 'respiratoire', label: 'Appareil respiratoire', tone: 'info' },
    { id: 'digestif', label: 'Appareil digestif', tone: 'warning' },
    { id: 'cardiovasculaire', label: 'Appareil circulatoire', tone: 'danger' },
    { id: 'genito', label: 'Appareil génito-urinaire', tone: 'navy' },
    { id: 'grossesse', label: 'Grossesse, accouchement et puerpéralité', tone: 'success' },
    { id: 'metabolique', label: 'Endocrinien, nutritionnel et métabolique', tone: 'warning' },
    { id: 'sang', label: 'Sang et organes hématopoïétiques', tone: 'danger' },
    { id: 'peau', label: 'Peau et tissu cellulaire sous-cutané', tone: 'neutral' },
    { id: 'osteo', label: 'Système ostéo-articulaire', tone: 'neutral' },
    { id: 'traumatismes', label: 'Traumatismes et empoisonnements', tone: 'danger' },
    { id: 'autres', label: 'Autres motifs de recours', tone: 'neutral' },
  ];

  var PATHOLOGIES = [
    /* [code, libellé, chapitre, notifiable] */
    ['PAL-S', 'Paludisme simple', 'infectieuses', true],
    ['PAL-G', 'Paludisme grave', 'infectieuses', true],
    ['TYPH', 'Fièvre typhoïde', 'infectieuses', true],
    ['MENI', 'Méningite', 'infectieuses', true],
    ['TUBE', 'Tuberculose', 'infectieuses', true],
    ['VIH', 'Infection à VIH', 'infectieuses', true],
    ['HEPB', 'Hépatite virale B', 'infectieuses', true],
    ['HEPC', 'Hépatite virale C', 'infectieuses', true],
    ['ROUG', 'Rougeole', 'infectieuses', true],
    ['CHOL', 'Choléra', 'infectieuses', true],
    ['SCHI', 'Bilharziose', 'infectieuses', false],
    ['AMIB', 'Amibiase', 'infectieuses', false],
    ['HELM', 'Helminthiase intestinale', 'infectieuses', false],

    ['IRA', 'Infection respiratoire aiguë', 'respiratoire', false],
    ['BRON', 'Bronchite aiguë', 'respiratoire', false],
    ['PNEU', 'Pneumopathie', 'respiratoire', false],
    ['ASTH', 'Asthme', 'respiratoire', false],
    ['ANGI', 'Angine', 'respiratoire', false],

    ['GEA', 'Gastro-entérite aiguë', 'digestif', false],
    ['UGD', 'Ulcère gastro-duodénal', 'digestif', false],
    ['APPE', 'Appendicite', 'digestif', false],
    ['HERN', 'Hernie', 'digestif', false],
    ['HEMO', 'Hémorroïdes', 'digestif', false],

    ['HTA', 'Hypertension artérielle essentielle', 'cardiovasculaire', false],
    ['INSC', 'Insuffisance cardiaque', 'cardiovasculaire', false],
    ['AVC', 'Accident vasculaire cérébral', 'cardiovasculaire', false],

    ['IUB', 'Infection urinaire basse', 'genito', false],
    ['PYEL', 'Pyélonéphrite', 'genito', false],
    ['IST', 'Infection sexuellement transmissible', 'genito', true],
    ['PROS', 'Pathologie prostatique', 'genito', false],
    ['FIBR', 'Fibrome utérin', 'genito', false],

    ['GROS', 'Grossesse évolutive', 'grossesse', false],
    ['HTAG', 'Hypertension gravidique', 'grossesse', false],
    ['ECLA', 'Pré-éclampsie et éclampsie', 'grossesse', true],
    ['MAP', 'Menace d’accouchement prématuré', 'grossesse', false],
    ['AVOR', 'Avortement', 'grossesse', false],
    ['HPP', 'Hémorragie du post-partum', 'grossesse', true],

    ['DIA2', 'Diabète de type 2', 'metabolique', false],
    ['DIA1', 'Diabète de type 1', 'metabolique', false],
    ['MALN', 'Malnutrition', 'metabolique', true],
    ['DYSL', 'Dyslipidémie', 'metabolique', false],

    ['ANEM', 'Anémie ferriprive', 'sang', false],
    ['DREP', 'Drépanocytose', 'sang', false],

    ['DERM', 'Dermatose infectieuse', 'peau', false],
    ['PLAI', 'Plaie et abcès', 'peau', false],

    ['LOMB', 'Lombalgie', 'osteo', false],
    ['ARTH', 'Arthrose', 'osteo', false],

    ['AVP', 'Accident de la voie publique', 'traumatismes', false],
    ['FRAC', 'Fracture', 'traumatismes', false],
    ['BRUL', 'Brûlure', 'traumatismes', false],
    ['INTO', 'Intoxication', 'traumatismes', true],

    ['CONS', 'Consultation de contrôle', 'autres', false],
    ['CPN', 'Consultation prénatale', 'autres', false],
    ['VACC', 'Vaccination', 'autres', false],
    ['CERT', 'Certificat médical', 'autres', false],
  ].map(function (x, i) {
    return {
      id: 'PATH' + (i + 1 < 10 ? '0' : '') + (i + 1),
      code: x[0], libelle: x[1], chapitre: x[2],
      /* Une pathologie « notifiable » relève de la déclaration obligatoire aux
         autorités sanitaires. Le marquer permet à la clinique de repérer les
         cas à déclarer sans relire tout le registre. */
      notifiable: !!x[3],
      statut: 'actif',
      aValider: true,
      source: 'Liste de morbidité proposée — à arrêter par le Directeur Médical',
    };
  });

  /* ==========================================================================
   * 3. NS 131/07/DM/DA/CNT/2026 — BARÈME D'ÉVALUATION & SANCTIONS
   * source : docs/fiche_crtitere_evaluation_advanced.jpeg — signée le 13/07/2026
   * Moteur d'évaluation + sanctions (draf1 §5). Retenues en % du SALAIRE BRUT.
   * ======================================================================== */
  var NS131 = {
    reference: 'NS 131/07/DM/DA/CNT/2026',
    objet: 'Modification de l’évaluation du rendement entrant dans le compte de la rémunération salariale',
    version: 1,
    dateSignature: '2026-07-13',
    dateEffet: '2026-07-13',
    statut: 'ACTIVE',
    signataire: 'BASSONGUI C. Séko Y., Directeur Médical',
    ampliation: 'Intéressés 41 — Archive 01',
    source: 'DOC — Note de service NS 131/07/DM/DA/CNT/2026',
    mention: 'Abroge toute disposition antérieure contraire.',
    niveaux: [
      { id: 'bonne', label: 'Bonne', aide: 'Aucune sanction' },
      { id: 'moyenne', label: 'Moyenne', aide: '1er niveau de faute — 1 à 2 manquements' },
      { id: 'faible', label: 'Faible à mauvaise', aide: '2e niveau de faute — 3 manquements et plus' },
    ],
    criteres: [
      {
        num: '01', id: 'ponctualite', label: 'Ponctualité et assiduité',
        criteres: ['Retard', 'Sortie non autorisée', 'Absence au poste',
          'Assemblée de bavardage', 'Dormir aux heures de travail', 'Usage de portable'],
        sanctions: { bonne: 0, moyenne: 6, faible: 10 },
      },
      {
        num: '02', id: 'execution', label: 'Exécution des tâches',
        criteres: ['Tâches non exécutées', 'Tâches mal exécutées'],
        sanctions: { bonne: 0, moyenne: 10, faible: 15 },
      },
      {
        num: '03', id: 'attitude', label: 'Attitude envers les patients',
        criteres: ['Parler mal au malade', 'Dispute avec malade',
          'Insulter ou critiquer le malade', 'Renvoi de malade'],
        sanctions: { bonne: 0, moyenne: 6, faible: 10 },
      },
      {
        num: '04', id: 'hierarchie', label: 'Respect de la hiérarchie',
        criteres: ['Manque de courtoisie', 'Indiscrétion', 'Manque d’intégrité'],
        sanctions: { bonne: 0, moyenne: 6, faible: 10 },
      },
    ],
    /** Total du prélèvement (% du brut) pour une évaluation {critereId: niveauId}. */
    prelevement: function (evaluation) {
      return NS131.criteres.reduce(function (total, c) {
        return total + (c.sanctions[evaluation[c.id]] || 0);
      }, 0);
    },
  };

  /* ==========================================================================
   * 4. COMPAGNIES D'ASSURANCE PARTENAIRES (13)
   * source : docs/liste_assurances_partenaires.jpeg
   * ======================================================================== */
  var ASSUREURS = [
    { n: 1, code: 'AFR', nom: 'AFRICAINE DES ASSURANCES', tel: ['0195262340', '0195965236'], email: 'directiongenerale@african-assur.com' },
    { n: 2, code: 'NSIA', nom: 'NSIA ASSURANCE', tel: ['0153212091', '0196043695', '0196929656'], email: 'nsiabenin@groupensia.com' },
    { n: 3, code: 'OLEA', nom: 'OLEA ASSURANCE', tel: ['0169406666'], email: 'jb.allyn@olea.africa' },
    { n: 4, code: 'SANLAM', nom: 'SANLAM ASSURANCE', tel: ['0197511275', '0197059564'], email: 'prestation.sante@bj.sanlamallianz.com' },
    { n: 5, code: 'TRANSVIE', nom: 'TRANSVIE ASSURANCE', tel: ['0160225555', '0197804140'], email: 'a.kponou@trasvie.bj' },
    { n: 6, code: 'SUNU', nom: 'SUNU ASSURANCE', tel: ['0152197878'], email: 'benin.iard@sunu-group.com' },
    { n: 7, code: 'DAYO', nom: 'DAYO ASSURANCE', tel: ['0161115844', '0169083881', '0152529898'], email: 'administration@dayo.africa' },
    { n: 8, code: 'SOS', nom: 'SOS ASSURANCE', tel: ['0196265551', '0161392410'], email: 'infos@sos-benin.org' },
    { n: 9, code: 'GAB', nom: 'GAB ASSURANCE', tel: ['0196100720', '0169550000'], email: 'info@gabassurance.com' },
    { n: 10, code: 'BECOTRA', nom: 'BECOTRA ASSURANCE', tel: ['0159112138'], email: 'contact@becotrac.com' },
    { n: 11, code: 'NOBILA', nom: 'NOBILA ASSURANCE', tel: ['0161655800', '0164218181'], email: 'contact@nobilaassurances.com' },
    { n: 12, code: 'ASCOMA', nom: 'ASCOMA ASSURANCE', tel: ['0197084698', '0160647171'], email: 'benin@ascoma.com' },
    { n: 13, code: 'ASK', nom: 'ASK ASSURANCE BENIN', tel: ['0197331477', '0121303130', '0137449149'], email: 'sariatou.adedjouma@bj.askgs.africa' },
  ];
  ASSUREURS.source = 'DOC — Liste et contact des assurances partenaires';

  /* ==========================================================================
   * BARÈME DE PRISE EN CHARGE — modèle de grille
   * --------------------------------------------------------------------------
   * source : « Conditions d'utilisation de la prise en charge (barème de
   * remboursement) », établi à Cotonou le 18/06/2026.
   *
   * ATTENTION — ce barème est celui d'UN régime employeur, pas celui de la
   * clinique ni d'une compagnie en particulier. Il donne la STRUCTURE exacte
   * qu'attend le cahier de charge du 30/12/2024 : « le taux varie d'une
   * assurance à l'autre et, pour un même assuré, selon la nature de l'article
   * — soins et analyses 90 %, vitamines 60 %, consultations 100 % ».
   *
   * Il sert donc de MODÈLE proposé à la saisie d'une nouvelle convention, et
   * non de grille appliquée d'office : les barèmes des treize compagnies
   * restent à collecter (question Q2 du backlog).
   * ======================================================================== */
  var BAREME_REFERENCE = {
    reference: 'Conditions d’utilisation de la prise en charge — barème de remboursement',
    lieu: 'Cotonou', date: '2026-06-18',
    contact: 'Chef Service Santé au Travail',
    source: 'DOC — Conditions d’utilisation de la prise en charge (18/06/2026)',
    /* [code, garantie, catégorie de prestation, taux Bénin, plafond, unité de plafond] */
    garanties: [
      ['G01', 'Consultation généraliste', 'consultation', 80, 5000, 'acte'],
      ['G02', 'Consultation spécialiste ou professeur', 'consultation', 80, 10000, 'acte'],
      ['G03', 'Hospitalisation — frais de chambre', 'hospitalisation', 80, 15000, 'jour'],
      ['G04', 'Frais pharmaceutiques', 'medicament', 80, null, null],
      ['G05', 'Vitamines et fortifiants', 'vitamine', 60, null, null],
      ['G06', 'Honoraires chirurgicaux', 'chirurgie', 80, null, null],
      ['G07', 'Séjour de la mère accompagnant un enfant de moins de 5 ans', 'hospitalisation', 80, 7500, 'jour'],
      ['G08', 'Analyses et travaux de laboratoire', 'analyse', 80, null, null],
      ['G09', 'Radiographie, échographie, scanner, IRM', 'imagerie', 80, null, null],
      ['G10', 'Ambulance', 'ambulance', 80, 20000, 'acte'],
      ['G11', 'Kinésithérapie', 'kinesitherapie', 80, 50000, 'an'],
      ['G12', 'Dentaire', 'dentaire', 80, null, null],
      ['G13', 'Prothèse dentaire (enfant de moins de 15 ans)', 'dentaire', 65, 70000, 'personne_an'],
      ['G14', 'Optique', 'optique', 80, 120000, 'personne_2ans'],
      ['G15', 'Vaccins (DT, fièvre jaune, coqueluche, polio, ROUVAX)', 'vaccin', 55, 50000, 'personne_an'],
      ['G16', 'Consultation pré et post-natale', 'maternite', 80, null, null],
      ['G17', 'Accouchement normal', 'maternite', 80, 150000, 'acte'],
      ['G18', 'Accouchement par voie chirurgicale', 'maternite', 80, 250000, 'acte'],
      ['G19', 'Accouchement gémellaire', 'maternite', 80, 300000, 'acte'],
      ['G20', 'Accouchement hors clinique privée', 'maternite', 80, 175000, 'acte'],
    ].map(function (g) {
      return {
        code: g[0], libelle: g[1], categorie: g[2],
        taux: g[3], plafond: g[4], unitePlafond: g[5],
        /* Le document donne trois zones ; la clinique n'exerçant qu'au Bénin,
           seule celle-ci est retenue tant que la Direction n'a pas tranché. */
        zone: 'Bénin',
      };
    }),
    actesExclus: [
      'Visites prénuptiales', 'Avortements et fausses couches chez les enfants',
      'Soins et analyses de reproduction', 'Soins esthétiques et de confort',
      'Soins traditionnels', 'Traitement des malformations',
      'Check-up et bilan de santé', 'Pédicure et manucure', 'Massages',
      'Rééducation hors accident', 'Kinésithérapie sans accord préalable',
      'Examens non prescrits', 'Prothèses dentaires', 'Détartrages',
    ],
    produitsExclus: [
      'Médicaments non prescrits', 'Contraceptifs et hormones sauf prescription',
      'Laxatifs', 'Coton', 'Compresses', 'Bandes', 'Sparadraps', 'Antiseptiques',
      'Dentifrices', 'Savons', 'Vaccins', 'Compléments alimentaires',
      'Appareils d’orthopédie', 'Produits d’esthétique', 'Aphrodisiaques',
      'Thermomètre', 'Seringue', 'Vessie de glace', 'Bassin de lit',
      'Irrigateur', 'Sonde', 'Ventouse', 'Gants',
    ],
    accordPrealable: [
      'Scanner', 'Laser', 'IRM', 'Fibroscopie', 'MAPA', 'Échocardiaque',
      'Échodoppler', 'Aérosolthérapie', 'Optique', 'Coloscopie',
      'Hystérosalpingographie', 'EEG', 'EMG',
      'Traitement de plus de 45 jours', 'Traitements antiviraux',
    ],
  };

  /** Catégories de prestation sur lesquelles se règlent les taux de couverture. */
  var CATEGORIES_GARANTIE = [
    { id: 'consultation', label: 'Consultations' },
    { id: 'analyse', label: 'Analyses de laboratoire' },
    { id: 'medicament', label: 'Médicaments et frais pharmaceutiques' },
    { id: 'vitamine', label: 'Vitamines et fortifiants' },
    { id: 'soin', label: 'Soins et actes infirmiers' },
    { id: 'chirurgie', label: 'Chirurgie' },
    { id: 'maternite', label: 'Maternité et accouchements' },
    { id: 'hospitalisation', label: 'Hospitalisation' },
    { id: 'imagerie', label: 'Imagerie et échographie' },
    { id: 'ambulance', label: 'Ambulance' },
    { id: 'dentaire', label: 'Dentaire' },
    { id: 'optique', label: 'Optique' },
    { id: 'vaccin', label: 'Vaccins' },
    { id: 'kinesitherapie', label: 'Kinésithérapie' },
    { id: 'certificat', label: 'Certificats médicaux' },
    { id: 'autre', label: 'Autres prestations' },
  ];

  /** Unités de plafond rencontrées dans le barème. */
  var UNITES_PLAFOND = [
    { id: 'acte', label: 'par acte' },
    { id: 'jour', label: 'par jour' },
    { id: 'an', label: 'par an' },
    { id: 'personne_an', label: 'par personne et par an' },
    { id: 'personne_2ans', label: 'par personne, tous les deux ans' },
  ];

  /* ==========================================================================
   * LISTES DE SAISIE LUES DES DEUX CÔTÉS (écran et importation, lot IMP-B2)
   * --------------------------------------------------------------------------
   * Un référentiel de choix écrit dans un écran ET attendu par un jeu d'import finit par diverger : l'écran propose sept catégories de biens, le fichier en accepte six. Ces
   * listes vivent ICI, une seule fois ; l'écran les propose, le jeu d'import les contrôle.
   * ======================================================================== */
  var CATEGORIES_IMMOBILISATION = ['Matériel médical', 'Matériel de laboratoire', 'Matériel technique', 'Matériel de transport', 'Mobilier médical', 'Matériel informatique', 'Installations'];
  var SPECIALITES_PRESTATAIRE = ['Circoncision', 'Hydrotubation', 'Accouchement', 'Analyses spécialisées', 'Chirurgie', 'Échographie', 'Anesthésie', 'Autre'];
  var DOMAINES_UNITES_LABO = ['Hématologie', 'Biochimie', 'Hormonologie', 'Bactériologie', 'Parasitologie', 'Hémostase', 'Andrologie', 'Général'];
  var NATURES_BUDGET = ['Charges de fonctionnement', 'Investissements', 'Charges de personnel', 'Achats de marchandises'];
  var COURRIERS = {
    NATURES: ['Lettre', 'Courriel', 'Note', 'Facture', 'Convocation', 'Rapport'],
    SERVICES: ['Direction Médicale', 'Direction Administrative', 'Comptabilité', 'Ressources humaines', 'Gestion des stocks', 'Laboratoire', 'Pharmacie'],
    SENS: [{ value: 'arrivee', label: 'Arrivée' }, { value: 'depart', label: 'Départ' }],
  };
  /* ==========================================================================
   * DOCUMENTS NUMÉRISÉS (lot DOCS-1 : courriers M13 et dossier patient M1)
   * --------------------------------------------------------------------------
   * Ce que les DEUX écrans et le serveur (`api/regles-fichiers.json`, engendré par `build/gen-regles-fichiers.js` depuis CE fichier) lisent d'un seul endroit : formats admis,
   * taille par défaut, types de document du patient et leur ZONE. La taille maximale est un RÉGLAGE en base (`documentsBornes`) ; la valeur ci-dessous ne sert que tant que la
   * clinique n'a rien réglé, et reste « à valider » (réponse Q1 de la Direction du 11/11/2026 : 10 Mo, réglable).
   * ZONES : 1 = administratif (identité, couverture d'assurance), lisible par tout profil qui ouvre l'écran ; 2 = médical, lisible par les seuls profils cliniques (RG-13). Aucun
   * document de cadrage ne classe les types : la zone des dix types est une PROPOSITION À VALIDER (le PRD ne cite que la pièce d'identité et la carte d'assurance pour l'accueil, et la
   * facture est rangée en zone 2 par prudence : elle liste des actes). Les profils de la zone 2 suivent la matrice : administrateur, directeur médical, médecin, infirmier, chirurgien,
   * anesthésiste.
   * ======================================================================== */
  var DOCUMENTS = {
    FORMATS: [
      { id: 'pdf', libelle: 'PDF', mime: 'application/pdf', ext: ['pdf'], familles: ['courrier', 'patient'] },
      { id: 'jpeg', libelle: 'JPEG', mime: 'image/jpeg', ext: ['jpg', 'jpeg'], familles: ['courrier', 'patient'] },
      { id: 'png', libelle: 'PNG', mime: 'image/png', ext: ['png'], familles: ['courrier', 'patient'] },
      { id: 'webp', libelle: 'WEBP', mime: 'image/webp', ext: ['webp'], familles: ['patient'] },
    ],
    TAILLE_DEFAUT: 10 * 1024 * 1024,
    TAILLE_PLANCHER: 100 * 1024,
    TAILLE_PLAFOND: 64 * 1024 * 1024,
    TYPES_PATIENT: [
      { libelle: 'Ordonnance', zone: 2 }, { libelle: 'Résultat de laboratoire', zone: 2 }, { libelle: 'Compte rendu médical', zone: 2 },
      { libelle: 'Consentement éclairé', zone: 2 }, { libelle: 'Imagerie / Échographie', zone: 2 }, { libelle: 'Bulletin d’hospitalisation', zone: 2 },
      { libelle: 'Facture', zone: 2 }, { libelle: 'Pièce d’identité', zone: 1 }, { libelle: 'Carte d’assurance', zone: 1 }, { libelle: 'Certificat médical', zone: 2 },
    ],
    ROLES_ZONE_2: ['admin', 'dm', 'medecin', 'infirmier', 'chirurgien', 'anesthesiste'],
    FAMILLES: {
      courrier: { libelle: 'Courriers', ecran: 'm13-courriers' },
      patient: { libelle: 'Documents du dossier patient', ecran: 'm1-documents' },
    },
  };
  /** Le format admis d'un nom de fichier et d'un type MIME déclarés, pour une famille ; null s'il n'est pas admis. */
  DOCUMENTS.formatDe = function (nom, mime, famille) {
    var ext = (String(nom || '').toLowerCase().match(/\.([a-z0-9]+)$/) || [])[1] || '';
    var m = String(mime || '').toLowerCase();
    for (var i = 0; i < DOCUMENTS.FORMATS.length; i++) {
      var f = DOCUMENTS.FORMATS[i];
      if (f.familles.indexOf(famille) < 0) continue;
      if (f.ext.indexOf(ext) >= 0 || (!ext && f.mime === m)) return f;
    }
    return null;
  };
  DOCUMENTS.zoneDe = function (typeLibelle) {
    for (var i = 0; i < DOCUMENTS.TYPES_PATIENT.length; i++) if (DOCUMENTS.TYPES_PATIENT[i].libelle === typeLibelle) return DOCUMENTS.TYPES_PATIENT[i].zone;
    return 2;   /* un type inconnu se range à la zone la plus stricte */
  };
  /** Une chaîne sans accent ni espace, pour un nom de fichier : lettres minuscules, chiffres et tirets. */
  DOCUMENTS.slug = function (t) {
    return String(t == null ? '' : t).normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '');
  };
  /** Le NOM DE TÉLÉCHARGEMENT d'une pièce (EF-DOC-4). La RÉFÉRENCE de la fiche ne change jamais (E530, E538) : ce nom se recalcule, il ne se saisit pas.
   *  Courrier : AAAA-MM-JJ_ARR_NNNN.ext (date de la fiche, rang de la référence ARR-AAAA-NNNN) ; patient : AAAA-MM-JJ_CODE_type_NNN.ext (NNN = numéro de la référence GED-NNNNN). */
  DOCUMENTS.nomNormalise = function (famille, fiche, ext) {
    var date = String((fiche && fiche.date) || '').slice(0, 10) || '0000-00-00';
    ext = String(ext || 'pdf').toLowerCase().replace(/^\./, '');
    if (famille === 'courrier') {
      var m = /^(ARR|DEP)-\d{4}-(\d+)$/.exec(String((fiche && fiche.reference) || ''));
      var sens = m ? m[1] : (fiche && fiche.sens === 'depart' ? 'DEP' : 'ARR');
      return date + '_' + sens + '_' + (m ? m[2] : '0000') + '.' + ext;
    }
    var n = /(\d+)$/.exec(String((fiche && fiche.reference) || ''));
    var rang = n ? String(parseInt(n[1], 10)) : '0';
    while (rang.length < 3) rang = '0' + rang;
    var code = String((fiche && fiche.code) || 'SANS-DOSSIER').replace(/[^A-Za-z0-9]+/g, '-').replace(/^-+|-+$/g, '');
    return date + '_' + code + '_' + (DOCUMENTS.slug(fiche && fiche.type) || 'document') + '_' + rang + '.' + ext;
  };
  /** Empreinte abrégée (huit caractères) imprimée sur la fiche (PRD, section 8). */
  DOCUMENTS.abrege = function (sha) { return String(sha || '').slice(0, 8); };
  /** Les motifs d'un changement de couverture : la liste fermée de l'écran « Assurés & cartes », reprise telle quelle par l'importation. */
  var MOTIFS_COUVERTURE = ['Changement d’employeur', 'Changement de compagnie par l’assuré', 'Convention non reconduite', 'Renouvellement de carte', 'Changement de police',
    'Fin de couverture — patient redevenu non assuré', 'Correction d’une saisie erronée'];

  /* ==========================================================================
   * 5. CATALOGUE DES ANALYSES DE LABORATOIRE (48)
   * source : docs/liste_des_analyses_de_labo.jpeg (+ suite)
   * NB : le document fourni ne porte QUE les désignations ; la colonne tarif est
   * vierge. Les prix ci-dessous sont des valeurs d'attente à confirmer par la
   * clinique avant recette (cf. cfg-tarifs, référentiel tarifaire versionné).
   * ======================================================================== */
  var ANALYSES = [
    ['AKOP', 'Parasitologie', 2000, 'Selles', '24 h'],
    ['ASLO', 'Sérologie', 4000, 'Sang', '24 h'],
    ['AZOTEMIE (UREMIE)', 'Biochimie', 2500, 'Sang', '4 h'],
    ['BILIRUBINE TOTALE ET CONJUGUEE (DIRECTE)', 'Biochimie', 3500, 'Sang', '4 h'],
    ['BU', 'Biochimie', 1000, 'Urine', '1 h'],
    ['CALCEMIE', 'Biochimie', 3000, 'Sang', '4 h'],
    ['CHOLESTEROL TOTAL', 'Biochimie', 3000, 'Sang', '4 h'],
    ['CHOLESTEROL HDL', 'Biochimie', 3000, 'Sang', '4 h'],
    ['CREATININE', 'Biochimie', 2500, 'Sang', '4 h'],
    ['CRP', 'Immunologie', 4000, 'Sang', '4 h'],
    ['D-DIMERE', 'Hémostase', 12000, 'Sang', '24 h'],
    ['ECBU', 'Bactériologie', 5000, 'Urine', '48 h'],
    ['ELECTROPHORESE DE L’HEMOGLOBINE', 'Hématologie', 8000, 'Sang', '72 h'],
    ['GLYCEMIE', 'Biochimie', 1500, 'Sang', '2 h'],
    ['GLYCEMIE CAPILLAIRE', 'Biochimie', 1000, 'Capillaire', 'Immédiat'],
    ['GE-DP / FROTTIS SANGUIN', 'Parasitologie', 1500, 'Sang', '2 h'],
    ['GROUPE SANGUIN-RHESUS', 'Immuno-hématologie', 2000, 'Sang', '2 h'],
    ['HEMOGLOBINE CAPILLAIRE', 'Hématologie', 1000, 'Capillaire', 'Immédiat'],
    ['HEPATITE B', 'Sérologie', 3500, 'Sang', '4 h'],
    ['HEPATITE C', 'Sérologie', 4500, 'Sang', '4 h'],
    ['HIV', 'Sérologie', 2500, 'Sang', '4 h'],
    ['IONOGRAMME SANGUIN', 'Biochimie', 8000, 'Sang', '6 h'],
    ['MAGNESEMIE', 'Biochimie', 3500, 'Sang', '4 h'],
    ['NFS COMPLETE (HEMOGRAMME)', 'Hématologie', 4000, 'Sang', '4 h'],
    ['PRELEVEMENT URETRAL (PU)', 'Bactériologie', 5000, 'Prélèvement', '48 h'],
    ['PRELEVEMENT VAGINAL (PV)', 'Bactériologie', 5000, 'Prélèvement', '48 h'],
    ['PROLACTINE', 'Hormonologie', 10000, 'Sang', '72 h'],
    ['PROTIDEMIE', 'Biochimie', 2500, 'Sang', '4 h'],
    ['PSA TOTAL', 'Hormonologie', 12000, 'Sang', '72 h'],
    ['PSA LIBRE', 'Hormonologie', 12000, 'Sang', '72 h'],
    ['SERODIAGNOSTIC WIDAL (SDW)', 'Sérologie', 3000, 'Sang', '24 h'],
    ['SPERMOGRAMME', 'Andrologie', 8000, 'Sperme', '24 h'],
    ['SPERMOGRAMME SOS', 'Andrologie', 10000, 'Sperme', '24 h'],
    ['SPERMOGRAMME GRAS SAVOY / ECBK', 'Andrologie', 12000, 'Sperme', '48 h'],
    ['TBG SERIQUE (SANGUIN)', 'Hormonologie', 12000, 'Sang', '72 h'],
    ['TEMPS DE COAGULATION (TC)', 'Hémostase', 1500, 'Sang', '2 h'],
    ['TEMPS DE CEPHALINE ACTIVEE OU KAOLIN (TCA ou TCK)', 'Hémostase', 5000, 'Sang', '6 h'],
    ['TEST D’EMMEL', 'Hématologie', 2000, 'Sang', '4 h'],
    ['TP + INR', 'Hémostase', 5000, 'Sang', '6 h'],
    ['TPHA', 'Sérologie', 3000, 'Sang', '24 h'],
    ['TRANSAMINASE TGO / ASAT', 'Biochimie', 3000, 'Sang', '4 h'],
    ['TRANSAMINASE TGP / ALAT', 'Biochimie', 3000, 'Sang', '4 h'],
    ['TRANSAMINASE GGT', 'Biochimie', 3000, 'Sang', '4 h'],
    ['TRIGLYCERIDE', 'Biochimie', 3000, 'Sang', '4 h'],
    ['TEMPS DE SAIGNEMENT', 'Hémostase', 1500, 'Sang', '2 h'],
    ['URICEMIE (ACIDE URIQUE)', 'Biochimie', 3000, 'Sang', '4 h'],
    ['VITESSE DE SEDIMENTATION (VS)', 'Hématologie', 2000, 'Sang', '4 h'],
    ['VDRL', 'Sérologie', 2500, 'Sang', '24 h'],
  ].map(function (a, i) {
    return {
      id: 'ANA' + C.pad(i + 1), n: i + 1, code: 'L' + C.pad(i + 1),
      designation: a[0], categorie: a[1], prix: a[2], echantillon: a[3], delai: a[4],
      statut: 'Actif', tarifProvisoire: true,
    };
  });
  ANALYSES.source = 'DOC — Tarifs des analyses de laboratoire (48 désignations)';

  /* ==========================================================================
   * 6. CATÉGORIES DE PRODUITS — CDCT §10.1 (gestion différenciée)
   * ======================================================================== */
  var CATEGORIES_PRODUIT = [
    { id: 'medicament', label: 'Médicaments', cump: false, marge: false },
    { id: 'reactif', label: 'Réactifs de laboratoire', cump: true, marge: false },
    { id: 'conso_labo', label: 'Consommables de laboratoire', cump: true, marge: false },
    { id: 'conso_medical', label: 'Consommables médicaux', cump: true, marge: false },
    { id: 'fourniture', label: 'Fournitures administratives', cump: false, marge: false },
    { id: 'entretien', label: 'Produits d’entretien', cump: false, marge: false },
    { id: 'petit_materiel', label: 'Petit matériel médical', cump: false, marge: false },
    { id: 'immobilisation', label: 'Immobilisations', cump: false, marge: false },
  ];

  var TYPES_STOCK = [
    { id: 'gros', label: 'Stock gros (magasin central)' },
    { id: 'detail', label: 'Stock détail (pharmacie d’urgence)' },
    { id: 'labo', label: 'Stock laboratoire' },
  ];

  var TYPES_MOUVEMENT = [
    { id: 'entree', label: 'Entrée', sens: 1, badge: 'success' },
    { id: 'sortie', label: 'Sortie', sens: -1, badge: 'navy' },
    { id: 'transfert', label: 'Transfert', sens: 0, badge: 'info' },
    { id: 'perte', label: 'Perte', sens: -1, badge: 'danger' },
    { id: 'casse', label: 'Casse / bris', sens: -1, badge: 'danger' },
    { id: 'peremption', label: 'Péremption', sens: -1, badge: 'warning' },
    { id: 'inventaire', label: 'Régularisation inventaire', sens: 0, badge: 'neutral' },
  ];

  /* ==========================================================================
   * 7. FOURNISSEURS — source : facture SoBAPS, CDCT §10.1 (retours CAME/SoBAPS)
   * ======================================================================== */
  /* --------------------------------------------------------------------------
   * Paramètres fiscaux relevés sur la facture normalisée SoBAPS n° 26FNA00026
   * du 10/07/2026, certifiée MECeF.
   * ----------------------------------------------------------------------- */
  var PARAM_FISCAL = {
    source: 'DOC — Facture de vente SoBAPS n° 26FNA00026 (certifiée MECeF)',
    /* Sur la facture de référence, la TVA est portée à 0 : les produits de
       santé y sont exonérés, et le TTC vaut le HT augmenté du seul AIB.
       Le régime est donc paramétrable et signalé comme à confirmer, plutôt que
       d'appliquer 18 % par défaut à des opérations qui en sont exemptées. */
    tva: { taux: 18, libelle: 'TVA 18 %' },
    regimeTva: 'exonere',
    regimesTva: [
      { id: 'exonere', label: 'Exonéré — produits et actes de santé', taux: 0 },
      { id: 'normal', label: 'Taux normal 18 %', taux: 18 },
    ],
    tvaAConfirmer: true,
    mentionExoneration: 'Opérations exonérées de TVA — produits et actes de santé.',
    /* Acompte sur Impôt assis sur les Bénéfices, prélevé à la source. */
    aib: { taux: 1, libelle: 'AIB 1 %', code: 'AIB2', mention: 'Acompte sur impôt assis sur les bénéfices' },
    mentionMontant: 'Arrêté la présente facture à la somme de',
    /* Format du code de certification relevé : six groupes de quatre caractères. */
    formatCodeMecef: 'XXXX-XXXX-XXXX-XXXX-XXXX-XXXX',
    exemple: {
      facture: '26FNA00026',
      proforma: '26BNA00031',
      bonLivraison: '26LNA00026',
      codeMecef: 'GT32-Z4DN-SBSS-JXSP-ULDC-5URR',
      totalHT: 182725,
      aib: 1827,
      totalTTC: 184552,
    },
    /* Convention de numérotation observée : [AA][type][agence][séquence].
       B = bon / pro-forma, L = bordereau de livraison, F = facture. */
    numerotation: {
      modele: '[AA][B|L|F][agence][séquence 5 chiffres]',
      types: { B: 'Bon de commande / pro-forma', L: 'Bordereau de livraison', F: 'Facture de vente' },
    },
  };

  /* --------------------------------------------------------------------------
   * SEMENCE DU BARÈME DE L'AIB (09/11/2026, lot A1). Ce n'est QU'une semence : le moteur (`PR.tauxAibALaDate`) lit les collections
   * `situationsAib` et `baremeAib` du magasin, jamais ces constantes ; on ajoute une situation, on change un taux à une date future ou on
   * retire une version à l'écran `cfg-bareme-aib`, sans toucher au code. TOUTES les valeurs sont des PROPOSITIONS À VALIDER : aucun texte
   * réglementaire n'est au dépôt (PRD M12, recherche du 09/11/2026). `declencheur` dit comment la fenêtre MECeF choisit la situation
   * d'office (ifu_absent, ifu_renseigne) ou la laisse au caissier (choix).
   * ----------------------------------------------------------------------- */
  var SRC_COMMUNIQUE_DGI = 'Communiqué de la DGI (3 ou 4 septembre 2026) rapporté par la presse béninoise (La Nouvelle Tribune, BeninWebTV) : '
    + 'proposition à valider, texte réglementaire à produire';
  var SRC_REGIME_REFERENCE = 'Régime de la facture certifiée de référence (AIB 1 %, paramètre fiscal de la maquette) et modalités de 2022 rapportées par la presse : '
    + 'proposition à valider, texte réglementaire à produire';
  var SRC_PRESTATION = 'Modalités de 2022 rapportées par la presse (prestations de services : 3 %, retenue par l’organisme payeur) : '
    + 'proposition à valider, texte réglementaire à produire';
  var SITUATIONS_AIB = [
    { code: 'ifu_actif', libelle: 'Acheteur avec IFU actif', declencheur: 'ifu_renseigne', ordre: 1,
      description: 'L’acheteur présente un IFU de 13 chiffres. L’activité de l’IFU n’est pas vérifiée auprès de la DGI (la maquette ne peut pas l’interroger) : elle est présumée.' },
    { code: 'ifu_inactif_ou_absent', libelle: 'Acheteur sans IFU actif', declencheur: 'ifu_absent', ordre: 2,
      description: 'Aucun IFU renseigné (particulier) ou IFU désactivé : contribuable non conforme ou non immatriculé.' },
    { code: 'prestation_service', libelle: 'Prestation de service retenue par le payeur', declencheur: 'choix', ordre: 3,
      description: 'Prestation de service dont l’organisme payeur retient l’AIB sur le prix hors taxe. Choisie par le caissier, jamais d’office.' },
    /* Lot FISC-2 (Direction, 16/11/2026, section AQ points 8 et 23) : SECOND barème, la RETENUE sur la facture d'un tiers (prescripteur, prestataire, fournisseur, assureur), par QUALITÉ du
       tiers. Deux barèmes datés en base, jamais un taux dans un moteur. La famille `retenue_tiers` n'est jamais proposée à la caisse (la facture d'un patient ne porte aucun AIB). Le
       comptable choisit la ligne à chaque opération (onglet « Imputations »). */
    { code: 'personne_physique', libelle: 'Tiers, personne physique (retenue sur sa facture)', declencheur: 'choix', ordre: 4, famille: 'retenue_tiers',
      description: 'Tiers personne physique dont la facture normalisée a été ajoutée : la clinique retient l’AIB sur sa facture. Proposée au comptable, jamais appliquée d’office.' },
    { code: 'personne_morale', libelle: 'Tiers, personne morale (retenue sur sa facture)', declencheur: 'choix', ordre: 5, famille: 'retenue_tiers',
      description: 'Tiers personne morale dont la facture normalisée a été ajoutée : la clinique retient l’AIB sur sa facture. Proposée au comptable, jamais appliquée d’office.' },
  ];
  var SRC_RETENUE_TIERS = 'Direction, 16/11/2026 (section AQ point 8) : 3 % personne physique, 5 % personne morale, selon la Direction. Articles 132 d) et 135 du CGI et mesure DGI du 07/09/2026 '
    + 'cités par la Direction, jamais lus au texte officiel (absent du dépôt) : proposition à valider, hypothèse à confirmer.';
  var BAREME_AIB = [
    { situation: 'ifu_inactif_ou_absent', taux: 1, dateEffet: '2026-01-01', dateFin: '2026-09-06', source: SRC_REGIME_REFERENCE,
      motif: 'Taux appliqué avant le communiqué de septembre 2026 : défaut historique de la maquette (date d’effet d’attente : début de l’exercice 2026).' },
    { situation: 'ifu_inactif_ou_absent', taux: 5, dateEffet: '2026-09-07', dateFin: null, source: SRC_COMMUNIQUE_DGI,
      motif: 'Généralisation du prélèvement de 5 % à l’émission des factures normalisées, à compter du 07/09/2026.' },
    { situation: 'ifu_actif', taux: 1, dateEffet: '2026-01-01', dateFin: null, source: SRC_REGIME_REFERENCE,
      motif: 'Défaut de la fenêtre MECeF quand l’acheteur a un IFU actif (date d’effet d’attente : début de l’exercice 2026).' },
    { situation: 'prestation_service', taux: 3, dateEffet: '2026-01-01', dateFin: null, source: SRC_PRESTATION,
      motif: 'Prestation de service retenue par le payeur (date d’effet d’attente : début de l’exercice 2026).' },
    { situation: 'personne_physique', taux: 3, dateEffet: '2026-01-01', dateFin: null, source: SRC_RETENUE_TIERS,
      motif: 'Retenue sur la facture d’un tiers personne physique (date d’effet d’attente : début de l’exercice 2026).' },
    { situation: 'personne_morale', taux: 5, dateEffet: '2026-01-01', dateFin: null, source: SRC_RETENUE_TIERS,
      motif: 'Retenue sur la facture d’un tiers personne morale (date d’effet d’attente : début de l’exercice 2026).' },
  ];

  /* --------------------------------------------------------------------------
   * LES RÉGLAGES DE L'AIB (09/11/2026, lot L2) : quatre réglages DATÉS, versionnés comme le barème, lus dans la collection `reglagesAib`.
   * Ce tableau ne dit que QUELLES clés existent et QUELLES valeurs elles admettent (une définition, comme au registre des paramètres du poste) ;
   * la valeur en vigueur se lit à la base, jamais ici. Les défauts viennent de la Direction (Q5 : branchement désactivé ; Q7 : la clinique supporte
   * le prélèvement). Aucun compte n'est présélectionné : le comptable choisit (un numéro inventé fausserait la balance). Tous les défauts naissent
   * « à valider » : aucun texte réglementaire n'est au dépôt.
   * ----------------------------------------------------------------------- */
  var REGLAGES_AIB = [
    { cle: 'chargePrelevement', type: 'choix', libelle: 'Qui supporte le prélèvement de 5 %',
      valeurs: [{ value: 'clinique', label: 'La clinique' }, { value: 'acheteur', label: 'L’acheteur' }], defaut: 'clinique',
      aide: 'Texte officiel manquant : réglage non arrêté. Aucun effet comptable n’en découle, la valeur est portée par chaque vente et listée aux achats.' },
    { cle: 'branchementAchats', type: 'choix', libelle: 'Brancher l’AIB sur les écritures d’achat',
      valeurs: [{ value: 'desactive', label: 'Désactivé (le moteur liste, n’écrit rien)' }, { value: 'actif', label: 'Activé (écrit ce qui est listé)' }], defaut: 'desactive',
      aide: 'Désactivé par défaut. L’activation exige le compte d’acompte, le compte de contrepartie et le réglage de la charge arrêtés.' },
    { cle: 'compteAcompte', type: 'compte', libelle: 'Compte d’acompte (débit)', defaut: null,
      aide: 'Choisi par le comptable dans le plan comptable : aucun numéro n’est proposé d’office.' },
    { cle: 'compteContrepartie', type: 'compte', libelle: 'Compte de contrepartie (crédit)', defaut: null,
      aide: 'Choisi par le comptable dans le plan comptable : une écriture s’équilibre sur deux comptes que la clinique désigne.' },
  ];
  var REGLAGES_AIB_SEMENCE = [
    { cle: 'chargePrelevement', valeur: 'clinique', libelle: 'Qui supporte le prélèvement de 5 % : la clinique', dateEffet: '2026-01-01', source: 'Décision de la Direction du 09/11/2026 (Q7) : la clinique supporte le prélèvement, réglage à arrêter avec le texte officiel',
      motif: 'Défaut de la Direction (date d’effet d’attente : début de l’exercice 2026).' },
    { cle: 'branchementAchats', valeur: 'desactive', libelle: 'Brancher l’AIB sur les écritures d’achat : désactivé', dateEffet: '2026-01-01', source: 'Décision de la Direction du 09/11/2026 (Q5) : branchement différé',
      motif: 'Défaut de la Direction : le moteur liste, il n’écrit rien (date d’effet d’attente : début de l’exercice 2026).' },
  ];

  /* LES JOURNAUX RÉSERVÉS (lot CLO C4, EF-CLO-6) : aucune saisie manuelle n'alimente le journal de clôture CL ni le journal des à-nouveaux AN ; ce qui les alimente est dit au refus. */
  var JOURNAUX_RESERVES = [
    { code: 'CL', libelle: 'Journal de clôture', alimente: 'la clôture de l’exercice' },
    { code: 'AN', libelle: 'Journal des à-nouveaux', alimente: 'la clôture de l’exercice, le report des à-nouveaux et l’import des soldes d’ouverture' },
  ];

  /* --------------------------------------------------------------------------
   * LE CIRCUIT DE CLÔTURE ANNUELLE (Direction, 11/11/2026, réponses Q1 et Q2 ; lot CLO C1, 14/11/2026) : qui démarre, qui passe les écritures d'inventaire en clôture, qui
   * clôture définitivement, qui rouvre, et à partir de quel mois l'exercice suivant s'ouvre. Ce tableau ne DÉFINIT que les clés ; la valeur en vigueur se lit dans la collection
   * `reglagesCloture` (une fiche par version datée, jamais réécrite). AUCUN nom de rôle n'est écrit dans un moteur ni dans un écran : les défauts ci-dessous sont SEMÉS
   * (ils égalent les listes qui étaient en dur, sauf la clôture définitive, élargie au comptable par la Direction : la séparation « jamais la personne qui a démarré la
   * clôture » reste). Un réglage de BRANCHE : posé à la mère, il voyage aux fileuls, jamais aux mobiles.
   * ----------------------------------------------------------------------- */
  var REGLAGES_CLOTURE = [
    { cle: 'rolesDemarrer', type: 'roles', libelle: 'Qui démarre la clôture (ou reprend la saisie)', aide: 'Les rôles qui font passer un exercice de « ouvert » à « en clôture », ou le reprennent tant que rien n’est clôturé. Le droit d’écrire sur l’écran de la clôture reste exigé en plus.' },
    { cle: 'rolesInventaire', type: 'roles', libelle: 'Qui passe les écritures d’inventaire en clôture', aide: 'Les rôles dont la saisie manuelle est acceptée dans un exercice en clôture ; les modules, eux, n’y écrivent plus.' },
    { cle: 'rolesCloturer', type: 'roles', libelle: 'Qui clôture définitivement', aide: 'Les rôles qui prononcent la clôture définitive. Jamais la personne qui a démarré la clôture : signer n’est pas saisir.' },
    { cle: 'rolesRouvrir', type: 'roles', libelle: 'Qui rouvre un exercice clôturé', aide: 'Les rôles qui rouvrent un exercice clôturé, avec un motif d’au moins dix caractères (contre-passation des pièces de clôture).' },
    { cle: 'moisOuvertureSuivant', type: 'mois', libelle: 'Mois à partir duquel l’exercice suivant s’ouvre', aide: 'À partir de ce mois (1 à 12), la tâche quotidienne ouvre aussi l’exercice de l’année suivante. Aucune pièce n’est écrite.' },
  ];
  var REGLAGES_CLOTURE_SEMENCE = [
    { cle: 'rolesDemarrer', valeur: ['comptable', 'da', 'admin'], dateEffet: '2026-01-01', source: 'Valeur d’avant le lot CLO (liste écrite dans le moteur), reprise telle quelle',
      motif: 'Défaut semé : les trois rôles qui démarraient la clôture avant le réglage.' },
    { cle: 'rolesInventaire', valeur: ['comptable', 'admin'], dateEffet: '2026-01-01', source: 'Valeur d’avant le lot CLO (liste écrite dans le moteur), reprise telle quelle',
      motif: 'Défaut semé : le comptable et l’administrateur passaient déjà leurs écritures d’inventaire.' },
    { cle: 'rolesCloturer', valeur: ['da', 'direction', 'admin', 'comptable'], dateEffet: '2026-01-01', source: 'Réponse de la Direction du 11/11/2026 (Q2) : la Directrice Administrative, la Direction, l’administrateur ou le comptable',
      motif: 'Défaut semé : les quatre rôles nommés par la Direction.' },
    { cle: 'rolesRouvrir', valeur: ['comptable', 'admin'], dateEffet: '2026-01-01', source: 'Valeur d’avant le lot CLO (liste écrite dans le moteur), reprise telle quelle',
      motif: 'Défaut semé : le comptable (et l’administrateur) rouvrent, comme avant le réglage.' },
    { cle: 'moisOuvertureSuivant', valeur: 12, dateEffet: '2026-01-01', source: 'Texte de spécification de la Direction du 11/11/2026 : l’exercice N+1 s’ouvre en décembre',
      motif: 'Défaut semé : décembre.' },
  ];

  var FOURNISSEURS = [
    {
      id: 'F001', code: 'SOBAPS', nom: 'SoBAPS SA — Société Béninoise pour l’Approvisionnement en Produits de Santé',
      type: 'Grossiste pharmaceutique', ville: 'Parakou', habilite: true,
      tel: '(229) 01 91 48 42 42 / 01 99 43 04 04', delai: 5,
      adresse: 'BP 201 Parakou — Agence Régionale Parakou',
      ifu: '3202112446712',
      banque: 'BANK OF AFRICA', compte: '007393360019', guichet: '01030', codeBanque: 'B5061', cleRib: '94',
      codeClient: '1106035',
      certification: 'ISO 9001:2015 · ISO 14001:2015 · ISO 45001:2018',
      source: 'DOC — Facture de vente n° 26FNA00026',
    },
    { id: 'F002', code: 'CAME', nom: 'CAME — Centrale d’Achat des Médicaments Essentiels', type: 'Centrale d’achat', ville: 'Cotonou', habilite: true, tel: '21 33 00 00', delai: 7 },
    { id: 'F003', code: 'UBIPHARM', nom: 'UBIPHARM Bénin', type: 'Grossiste pharmaceutique', ville: 'Cotonou', habilite: false, tel: '21 31 00 00', delai: 6 },
    { id: 'F004', code: 'LABOTECH', nom: 'LABOTECH Réactifs', type: 'Réactifs & consommables labo', ville: 'Cotonou', habilite: false, tel: '21 35 00 00', delai: 10 },
    { id: 'F005', code: 'MEDIPLUS', nom: 'MEDIPLUS Équipements', type: 'Matériel médical', ville: 'Parakou', habilite: false, tel: '23 61 00 00', delai: 14 },
    { id: 'F006', code: 'NATIFOURN', nom: 'NATI Fournitures', type: 'Fournitures & entretien', ville: 'Natitingou', habilite: false, tel: '23 82 00 00', delai: 2 },
  ];

  /* ==========================================================================
   * 8. PLAN COMPTABLE SYSCOHADA
   * source : classeur comptable SYSCOHADA — comptes cités dans draf1 §13
   * ======================================================================== */
  /* Le plan comptable réellement tenu par la clinique est repris tel quel
     depuis son classeur (cf. data-compta.js). Les comptes ci-dessous ne sont
     que les COMPLÉMENTS indispensables au bouclage des schémas d'écriture du
     SIGH — notamment les comptes de produits (classe 7), absents du classeur
     où le chiffre d'affaires est suivi globalement. */
  var PLAN_COMPLEMENTS = [
    { num: '601100', libelle: 'Achats de marchandises — Médicaments', classe: 6, journal: 'ACH', source: 'DOC' },
    { num: '604200', libelle: 'Achats de fournitures de laboratoire', classe: 6, journal: 'ACH', source: 'DOC' },
    { num: '604300', libelle: 'Achats de consommables médicaux', classe: 6, journal: 'ACH', source: 'DOC' },
    { num: '604700', libelle: 'Achats de fournitures de bureau', classe: 6, journal: 'ACH', source: 'DOC' },
    { num: '605200', libelle: 'Eau', classe: 6, journal: 'ACH', source: 'DOC' },
    { num: '605600', libelle: 'Électricité', classe: 6, journal: 'ACH', source: 'DOC' },
    { num: '616000', libelle: 'Transports de plis et marchandises', classe: 6, journal: 'ACH', source: 'DOC' },
    { num: '625000', libelle: 'Primes d’assurance', classe: 6, journal: 'ACH', source: 'DOC' },
    { num: '628810', libelle: 'Frais de télécommunication', classe: 6, journal: 'ACH', source: 'DOC' },
    { num: '631810', libelle: 'Frais bancaires', classe: 6, journal: 'OD', source: 'DOC' },
    { num: '631820', libelle: 'Commissions bancaires', classe: 6, journal: 'OD', source: 'DOC' },
    { num: '631830', libelle: 'Autres frais financiers', classe: 6, journal: 'OD', source: 'DOC' },
    { num: '637100', libelle: 'Publicité et relations publiques', classe: 6, journal: 'ACH', source: 'DOC' },
    { num: '641200', libelle: 'Charges sociales — Part patronale CNSS', classe: 6, journal: 'SAL', source: 'DOC' },
    { num: '641300', libelle: 'Charges sociales — VPS', classe: 6, journal: 'SAL', source: 'DOC' },
    { num: '651100', libelle: 'Pertes sur créances clients', classe: 6, journal: 'OD', source: 'DOC' },
    { num: '661100', libelle: 'Rémunérations du personnel', classe: 6, journal: 'SAL', source: 'DOC' },
    { num: '664120', libelle: 'Charges sociales diverses', classe: 6, journal: 'SAL', source: 'DOC' },
    { num: '671200', libelle: 'Intérêts des emprunts', classe: 6, journal: 'OD', source: 'DOC' },
    /* Comptes complémentaires nécessaires au bouclage des schémas d'écriture */
    { num: '211000', libelle: 'Frais de développement', classe: 2, journal: 'IMM', source: 'CDCT' },
    { num: '241000', libelle: 'Matériel et outillage médical', classe: 2, journal: 'IMM', source: 'CDCT' },
    { num: '245000', libelle: 'Matériel de transport', classe: 2, journal: 'IMM', source: 'CDCT' },
    { num: '281000', libelle: 'Amortissements des immobilisations', classe: 2, journal: 'IMM', source: 'CDCT' },
    { num: '311000', libelle: 'Stock de médicaments', classe: 3, journal: 'OD', source: 'CDCT' },
    { num: '312000', libelle: 'Stock de consommables et réactifs', classe: 3, journal: 'OD', source: 'CDCT' },
    { num: '401000', libelle: 'Fournisseurs', classe: 4, journal: 'ACH', source: 'CDCT' },
    { num: '411000', libelle: 'Clients — Patients', classe: 4, journal: 'VTE', source: 'CDCT' },
    { num: '411200', libelle: 'Clients — Compagnies d’assurance', classe: 4, journal: 'VTE', source: 'CDCT' },
    { num: '422000', libelle: 'Personnel — Rémunérations dues', classe: 4, journal: 'SAL', source: 'CDCT' },
    { num: '423000', libelle: 'Personnel — Avances et acomptes', classe: 4, journal: 'SAL', source: 'CDCT' },
    { num: '431000', libelle: 'Sécurité sociale — CNSS', classe: 4, journal: 'SAL', source: 'CDCT' },
    { num: '447000', libelle: 'État — Impôts retenus à la source (ITS)', classe: 4, journal: 'SAL', source: 'CDCT' },
    { num: '443000', libelle: 'État — TVA facturée', classe: 4, journal: 'VTE', source: 'CDCT' },
    { num: '521000', libelle: 'Banque', classe: 5, journal: 'BQ', source: 'CDCT' },
    { num: '571000', libelle: 'Caisse', classe: 5, journal: 'CAI', source: 'CDCT' },
    { num: '706000', libelle: 'Prestations de services — Consultations', classe: 7, journal: 'VTE', source: 'CDCT' },
    { num: '706100', libelle: 'Prestations — Actes et hospitalisation', classe: 7, journal: 'VTE', source: 'CDCT' },
    { num: '706200', libelle: 'Prestations — Analyses de laboratoire', classe: 7, journal: 'VTE', source: 'CDCT' },
    { num: '701000', libelle: 'Ventes de marchandises — Médicaments', classe: 7, journal: 'VTE', source: 'CDCT' },
  ];

  /* --------------------------------------------------------------------------
   * Plan comptable effectif = comptes réels de la clinique + compléments.
   * Le journal usuel et la classe sont déduits du numéro de compte SYSCOHADA.
   * ----------------------------------------------------------------------- */
  function journalDeCompte(num) {
    var p = String(num);
    if (/^60|^61|^62|^63(?!18)|^64|^65|^66/.test(p)) return 'ACH';
    if (/^6318/.test(p)) return 'BQ';
    if (/^67/.test(p)) return 'OD';
    if (/^70|^71/.test(p)) return 'VTE';
    if (/^40/.test(p)) return 'ACH';
    if (/^41/.test(p)) return 'VTE';
    if (/^42|^43/.test(p)) return 'SAL';
    if (/^44/.test(p)) return 'OD';
    if (/^52/.test(p)) return 'BQ';
    if (/^57/.test(p)) return 'CAI';
    if (/^2/.test(p)) return 'IMM';
    return 'OD';
  }

  var PLAN_COMPTABLE = (function () {
    var reels = ((global.SIGH.compta && global.SIGH.compta.PLAN_COMPTABLE_CNT) || []).map(function (c) {
      return {
        num: c.num,
        libelle: c.libelle,
        classe: Number(String(c.num)[0]) || 6,
        journal: journalDeCompte(c.num),
        source: 'DOC',
      };
    });
    /* On n'ajoute un complément que si le numéro n'est pas déjà tenu. */
    var tenus = {};
    reels.forEach(function (c) { tenus[c.num] = true; });
    var complements = PLAN_COMPLEMENTS.filter(function (c) { return !tenus[c.num]; })
      .map(function (c) { return Object.assign({}, c, { source: 'CDCT' }); });
    return reels.concat(complements);
  })();

  var JOURNAUX = [
    { code: 'ACH', libelle: 'Journal des achats', contrepartie: '401000' },
    { code: 'VTE', libelle: 'Journal des ventes', contrepartie: '411000' },
    { code: 'CAI', libelle: 'Journal de caisse-dépenses', contrepartie: '571000' },
    { code: 'BQ', libelle: 'Journal de banque', contrepartie: '521000' },
    /* E719 : une dépense réglée par banque s'écrit au journal BQE ; le code
       manquait au référentiel et la pièce n'apparaissait dans aucun journal. */
    { code: 'BQE', libelle: 'Journal de banque, dépenses', contrepartie: '521000' },
    { code: 'SAL', libelle: 'Journal des salaires', contrepartie: '422000' },
    { code: 'IMM', libelle: 'Journal des immobilisations', contrepartie: '241000' },
    { code: 'OD', libelle: 'Journal des opérations diverses', contrepartie: null },
    /* LE JOURNAL DES À-NOUVEAUX. Sans lui, un exercice s'ouvrait sur un
       journal vide : les soldes de bilan de l'année close ne se reportaient
       nulle part, et le bilan d'ouverture n'existait pas. C'est le journal
       où l'on écrit, au 1er janvier, ce que l'exercice précédent laisse —
       les classes 1 à 5 seulement : un compte de charge ou de produit ne se
       reporte JAMAIS, il est soldé par le résultat. */
    { code: 'AN', libelle: 'Journal des à-nouveaux', contrepartie: null, ouverture: true },
  ];

  /** Centres de coûts — comptabilité analytique (CDCT §10.11). */
  /* ==========================================================================
   * CENTRES DE COÛTS — LES SIX SECTEURS PRODUCTIFS, PLUS LA DIRECTION
   * --------------------------------------------------------------------------
   * Arrêtés par la Direction le 06/09/2026, et volontairement ALIGNÉS sur les
   * groupes de prestation : un centre de coûts qui ne se rapproche d'aucun
   * groupe de recette ne se compare à rien, et c'est précisément la
   * comparaison que la Direction demande. La DIRECTION reste à part : elle
   * porte des charges TRANSVERSES, que rien ne permet de ventiler.
   * ======================================================================== */
  var CENTRES_COUT = [
    { id: 'laboratoire', label: 'Laboratoire', type: 'exploitation' },
    { id: 'pharmacie', label: 'Pharmacie', type: 'exploitation' },
    { id: 'consultation', label: 'Consultation', type: 'exploitation' },
    { id: 'imagerie', label: 'Imagerie médicale', type: 'exploitation' },
    { id: 'maternite', label: 'Maternité', type: 'exploitation' },
    { id: 'hospitalisation', label: 'Hospitalisation et soins', type: 'exploitation' },
    /* Un seul centre de coût. Les deux libellés désignaient le même service ;
       la ventilation analytique en sortait scindée sans raison. */
    { id: 'direction', label: 'Direction', type: 'support' },
  ];

  /* ==========================================================================
   * 9. PAIE — cotisations sociales et fiscales (CDCT §10.10)
   * ======================================================================== */
  var PARAM_PAIE = {
    cnss: { patronale: 16.4, ouvriere: 3.6, plafond: null, source: 'CDCT §10.10' },
    vps: { taux: 4, base: 'Salaire brut', source: 'CDCT §10.10' },
    its: {
      bareme: [
        { de: 0, a: 60000, taux: 0 },
        { de: 60001, a: 150000, taux: 10 },
        { de: 150001, a: 250000, taux: 15 },
        { de: 250001, a: 500000, taux: 19 },
        { de: 500001, a: null, taux: 30 },
      ],
      source: 'Barème ITS Bénin — à confirmer par le service comptable',
    },
    /* Redevance ORTB — règle précisée par la Direction le 20/08/2026.
       DEUX REDEVANCES DISTINCTES, qui se CUMULENT — et non deux tranches
       exclusives d'un même barème :
         ORTB Radio : 1 000 F, TOUS LES SALARIÉS SANS EXCEPTION, en MARS ;
         ORTB Télé  : 3 000 F, salaire brut SUPÉRIEUR à 60 000 F, en JUIN.
       Un agent au-dessus du seuil acquitte donc 4 000 F sur l'exercice
       (1 000 radio + 3 000 télé) ; en dessous, 1 000 F au titre de la radio.
       Les traiter comme des tranches exclusives dispenserait à tort de la
       radio les salaires élevés — c'est l'erreur que cette note prévient.
       Prélèvement ANNUEL, pas mensuel. */
    ortb: {
      libelle: 'Redevance ORTB',
      source: 'Direction — précision du 20/08/2026',
      seuilTele: 60000,
      redevances: [
        {
          id: 'radio', code: 'ORTB-RADIO', categorie: 'Radio',
          libelle: 'Redevance ORTB / Radio',
          montant: 1000, mois: 2, moisLabel: 'mars',
          seuilMin: null, seuilMax: null,
          assiette: 'Tous les salariés, sans exception',
        },
        {
          id: 'tele', code: 'ORTB-TELE', categorie: 'Télé',
          libelle: 'Redevance ORTB / Télé',
          montant: 3000, mois: 5, moisLabel: 'juin',
          seuilMin: 60001, seuilMax: null,
          assiette: 'Salaire brut supérieur à 60 000 FCFA',
        },
      ],
      cumulMaximum: 4000,
    },
  };

  /* ==========================================================================
   * 10. HOSPITALISATION — chambres et lits (CDCT §10.4, nomenclature A1 LIT1)
   * ======================================================================== */
  var TYPES_CHAMBRE = [
    { id: 'standard', label: 'Standard', tarif: 5000 },
    { id: 'vip', label: 'VIP', tarif: 15000 },
    { id: 'vvip', label: 'VVIP', tarif: 25000 },
  ];

  var CHAMBRES = (function () {
    var out = [], plan = [
      { code: 'A1', type: 'standard', lits: 2, aile: 'Aile A — Médecine' },
      { code: 'A2', type: 'standard', lits: 2, aile: 'Aile A — Médecine' },
      { code: 'A3', type: 'standard', lits: 2, aile: 'Aile A — Médecine' },
      { code: 'A4', type: 'standard', lits: 2, aile: 'Aile A — Médecine' },
      { code: 'B1', type: 'standard', lits: 2, aile: 'Aile B — Maternité' },
      { code: 'B2', type: 'standard', lits: 2, aile: 'Aile B — Maternité' },
      { code: 'B3', type: 'standard', lits: 2, aile: 'Aile B — Maternité' },
      { code: 'C1', type: 'vip', lits: 1, aile: 'Aile C — VIP' },
      { code: 'C2', type: 'vip', lits: 1, aile: 'Aile C — VIP' },
      { code: 'C3', type: 'vip', lits: 1, aile: 'Aile C — VIP' },
      { code: 'D1', type: 'vvip', lits: 1, aile: 'Aile D — VVIP' },
      { code: 'D2', type: 'vvip', lits: 1, aile: 'Aile D — VVIP' },
    ];
    plan.forEach(function (ch) {
      var lits = [];
      for (var i = 1; i <= ch.lits; i++) lits.push({ code: ch.code + '_LIT' + i, label: ch.code + ' LIT' + i, statut: 'libre' });
      out.push({ id: ch.code, code: ch.code, type: ch.type, aile: ch.aile, lits: lits });
    });
    return out;
  })();

  /* ==========================================================================
   * 11. DIVERS — modes de paiement, motifs, planning
   * ======================================================================== */
  var MODES_PAIEMENT = [
    { id: 'especes', label: 'Espèces', icon: 'banknote', compte: '571000' },
    { id: 'tpe', label: 'TPE (carte bancaire)', icon: 'credit-card', compte: '521000' },
    { id: 'mtn', label: 'MTN Mobile Money', icon: 'smartphone', compte: '521000' },
    { id: 'moov', label: 'Moov Money', icon: 'smartphone', compte: '521000' },
    { id: 'assurance', label: 'Prise en charge assurance', icon: 'shield-check', compte: '411200' },
    /* Lot PAIE-V : le mode PORTÉ PAR LA PIÈCE quand elle a été réglée en plusieurs versements (`mixte`) ou par un opérateur de mobile money autre que MTN et Moov. */
    { id: 'mobile_money', label: 'Mobile money (autre opérateur)', icon: 'smartphone', compte: '521000' },
    { id: 'mixte', label: 'Plusieurs modes de règlement', icon: 'layers', compte: null },
  ];

  /* --------------------------------------------------------------------------
   * Types de vacation — transcrits des plannings réels de la clinique
   * (médecins, infirmiers, sages-femmes, aides-soignants, secrétaires,
   * agents d'entretien et agents de sécurité).
   * ----------------------------------------------------------------------- */
  var TYPES_PLANNING = [
    { id: 'garde', label: 'Garde 24h', court: 'G', debut: '08:00', fin: '08:00', couleur: 'danger', duree: 24 },
    { id: 'garde_hospi', label: 'Garde hospitalisation', court: 'GH', debut: '08:00', fin: '08:00', couleur: 'danger', duree: 24 },
    { id: 'garde_soins', label: 'Garde soins', court: 'GS', debut: '08:00', fin: '18:30', couleur: 'warning', duree: 10.5 },
    { id: 'permanence', label: 'Permanence', court: 'P', debut: '08:00', fin: '18:00', couleur: 'info', duree: 10 },
    { id: 'soiree', label: 'Soirée', court: 'S', debut: '18:00', fin: '08:00', couleur: 'navy', duree: 14 },
    { id: 'entretien_general', label: 'Entretien général de la journée', court: 'EGJ', debut: '08:00', fin: '18:00', couleur: 'info', duree: 10 },
    { id: 'repos24', label: 'Repos 24h', court: 'R', couleur: 'neutral', duree: 0 },
    { id: 'repos48', label: 'Repos 48h', court: 'R48', couleur: 'neutral', duree: 0 },
    { id: 'conge', label: 'Congé', court: 'C', couleur: 'success', duree: 0 },
    { id: 'absence', label: 'Absence', court: 'A', couleur: 'warning', duree: 0 },
    { id: 'remplacement', label: 'Remplacement', court: 'Rp', couleur: 'navy', duree: 0 },
    { id: 'incineration', label: 'Incinération des déchets', court: 'INC', debut: '16:00', fin: '18:00', couleur: 'warning', duree: 2 },
  ];

  /* --------------------------------------------------------------------------
   * Régime de travail par catégorie de personnel, relevé sur les plannings.
   * `cycle` décrit la rotation observée ; `repos` la durée de repos appliquée.
   * ----------------------------------------------------------------------- */
  var REGLES_PLANNING = [
    {
      fonctions: ['medecin'], libelle: 'Médecins',
      vacations: ['garde'], repos: 'repos48', cycle: 2,
      source: 'Planning de travail des médecins',
      mention: 'Garde de 24 h (08h→08h), suivie d’un repos de 48 h.',
    },
    {
      fonctions: ['infirmier'], libelle: 'Infirmiers',
      vacations: ['garde_soins', 'garde_hospi'], repos: 'repos48', cycle: 3,
      joursTravaillesMois: 20,
      source: 'Planning de travail des infirmiers',
      mention: 'Deux postes distincts : garde soins de 08h à 18h30 et garde hospitalisation de 08h à 08h. '
        + 'Vingt jours travaillés par mois et par agent.',
    },
    {
      fonctions: ['sage_femme'], libelle: 'Sages-femmes',
      vacations: ['garde'], repos: 'repos24', cycle: 2,
      source: 'Planning de travail des sages-femmes',
      mention: 'Garde de 24 h en alternance quotidienne, suivie d’un repos de 24 h.',
    },
    {
      fonctions: ['aide_soignant'], libelle: 'Aides-soignants',
      vacations: ['garde'], repos: 'repos48', cycle: 3,
      source: 'Planning de travail des aides-soignants',
      mention: 'Rotation à trois : un agent de garde, deux au repos.',
    },
    {
      fonctions: ['accueil', 'caissiere'], libelle: 'Secrétaires médicaux et caisse',
      vacations: ['garde', 'permanence'], repos: 'repos24', cycle: 3,
      source: 'Planning de travail des secrétaires',
      mention: 'Garde de 24 h et permanence de 08h à 18h ; pas de permanence le dimanche.',
    },
    {
      fonctions: ['entretien'], libelle: 'Agents d’entretien',
      vacations: ['permanence', 'entretien_general'], repos: null, cycle: 3,
      source: 'Planning des agents d’entretien',
      mention: 'Rotation « P » (permanence) et « EGJ » (entretien général de la journée).',
    },
    {
      fonctions: ['securite'], libelle: 'Agents de sécurité',
      vacations: ['garde', 'soiree'], repos: 'repos24', cycle: 3,
      source: 'Planning des agents de sécurité',
      mention: 'Rotation « G » (garde 24 h), « S » (soirée de 18h à 8h) et « R » (repos).',
    },
    {
      /* L'incinération des déchets hospitaliers est un poste à part : elle ne
         relève pas d'une garde mais d'une intervention rémunérée au forfait
         mensuel, dont le montant vient de la NS 132. Le rattacher au régime
         des aides-soignants aurait dissous l'honoraire dans la garde. */
      fonctions: ['aide_soignant', 'entretien'], libelle: 'Incinération des déchets de l’hôpital',
      vacations: ['incineration'], repos: null, cycle: 7,
      honoraire: 5000, honoraireMode: 'fixe', honorairePeriodicite: 'mensuelle',
      source: 'NS n° 132/07/DM/DA/CNT/2026 — prime d’incinération',
      mention: 'Incinération des déchets hospitaliers, poste hebdomadaire rémunéré '
        + '5 000 FCFA par mois au titre de la prime d’incinération (NS 132).',
    },
  ];

  function regleDe(fonction) {
    for (var i = 0; i < REGLES_PLANNING.length; i++) {
      if (REGLES_PLANNING[i].fonctions.indexOf(fonction) !== -1) return REGLES_PLANNING[i];
    }
    return null;
  }

  /* Un seul intitulé pour le service : « Direction ». Le porter en double —
     Administration ici, Direction là — coupait l'effectif en deux dans les
     graphiques et donnait deux barres pour un seul service. */
  var SERVICES = [
    'Médecine générale', 'Maternité', 'Chirurgie', 'Laboratoire', 'Pharmacie',
    'Imagerie / Échographie', 'Soins infirmiers', 'Accueil', 'Direction', 'Comptabilité',
  ];

  var GROUPES_SANGUINS = ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'];

  /* --- Référentiels cliniques du dossier patient ---------------------------
   * Listes proposées à la saisie des antécédents et des allergies. Elles sont
   * administrables : la clinique arrêtera sa propre nomenclature.
   * ---------------------------------------------------------------------- */
  var ANTECEDENTS = [
    'Hypertension artérielle', 'Diabète de type 2', 'Asthme', 'Drépanocytose',
    'Ulcère gastrique', 'Épilepsie', 'Césarienne antérieure', 'Tuberculose traitée',
    'Insuffisance rénale', 'Hépatite B', 'Aucun antécédent notable',
  ];
  var ANTECEDENTS_RISQUE = ['Drépanocytose', 'Insuffisance rénale', 'Épilepsie', 'Tuberculose traitée', 'Hépatite B'];
  var ALLERGIES = [
    'Pénicilline', 'Sulfamides', 'Aspirine', 'Arachide', 'Iode',
    'Anti-inflammatoires non stéroïdiens', 'Aucune allergie connue',
  ];
  var ACTES_SOINS = [
    'Injection intraveineuse', 'Injection intramusculaire', 'Pose de perfusion',
    'Réfection de pansement', 'Sondage urinaire', 'Prise de constantes', 'Aérosol',
    'Soins de nursing', 'Transfusion sanguine',
    /* Demandée par la Direction : elle manquait à la liste des rubriques. */
    'Mise en observation',
  ];

  /** Unités d'observation — surveillance de courte durée, distincte de l'hospitalisation. */
  var UNITES_OBSERVATION = [
    { id: 'urgences', label: 'Salle d’observation — urgences', places: 4 },
    { id: 'medecine', label: 'Salle d’observation — médecine générale', places: 3 },
    { id: 'maternite', label: 'Salle d’observation — maternité', places: 2 },
    { id: 'pediatrie', label: 'Salle d’observation — pédiatrie', places: 2 },
  ];

  /** Orientation prise à l'issue de l'observation (décision informatisée). */
  var ORIENTATIONS_OBSERVATION = [
    { id: 'domicile', label: 'Sortie définitive — retour à domicile', tone: 'success' },
    { id: 'hospitalisation', label: 'Hospitalisation complète', tone: 'warning' },
    { id: 'transfert', label: 'Transfert vers un autre établissement', tone: 'danger' },
    { id: 'bloc', label: 'Passage au bloc opératoire', tone: 'danger' },
  ];

  /** Durée de référence : 24 h en médecine générale (au-delà, alerte). */
  var DUREE_OBSERVATION_REFERENCE = 24;

  /* ==========================================================================
   * NS 145/08/DA/CNT/2026 — RÉPARTITION DES SECTEURS ET RESPONSABLES
   * --------------------------------------------------------------------------
   * Note de service de la Directrice Administrative, signée le 06/08/2026,
   * effet au 07/08/2026 : « la nouvelle répartition des différents secteurs de
   * la Clinique ainsi que la désignation des responsables respectifs ».
   *
   * C'est la maille réelle des habilitations — plus fine que les rôles — et la
   * base de l'évaluation de l'activité de chaque service.
   * ======================================================================== */
  var NS145 = {
    reference: 'NS 145/08/DA/CNT/2026',
    objet: 'Répartition des secteurs de la clinique et désignation des responsables',
    version: 1,
    dateSignature: '2026-08-06',
    dateEffet: '2026-08-07',
    statut: 'ACTIVE',
    signataire: 'TAKI Alimatou épse BASSONGUI, Directrice Administrative',
    source: 'DOC — Note de service NS 145/08/DA/CNT/2026',
    secteurs: [
      ['ACC', 'ACCUEIL', 'OROU YO S. Edmond', 'YARADJINNIN Hafissou', 'Secrétaire médical', 'reception'],
      ['ADM', 'ADMINISTRATION', 'TAKI Alimatou', 'KASSA Augustin', 'Comptable', 'da'],
      ['MGE', 'MÉDECINE GÉNÉRALE', 'YENI M’PO Florent', 'ODEITO Mathieu', 'Médecin généraliste', 'medecin'],
      ['CHI', 'CHIRURGIE', 'Dr BASSONGUI Chabi Seko Y.', null, 'Chirurgien généraliste', 'medecin'],
      ['MAT', 'MATERNITÉ', 'BADO BANI A. B. Zoulehath', 'YERRO SANNI Lamatou', 'Sage-femme', 'infirmier'],
      ['ECH', 'ÉCHOGRAPHIE', 'AHOHOU Rodrigue', 'AHOHOU Rodrigue', 'Échographiste', 'medecin'],
      ['LAB', 'LABORATOIRE', 'KINNOU A. Ganiou', 'IMOROU Choucouratou', 'ABM', 'laborantin'],
      ['HOS', 'HOSPI', 'BAGRI Elvyre', 'MAMAM Safarath', 'Infirmière', 'infirmier'],
      ['SOI', 'SALLE DE SOINS', 'ANIKI Baba Tounde', 'TAKPARA Adiabath', 'Infirmière', 'infirmier'],
      ['BLO', 'BLOC OPÉRATOIRE', 'N’KOUEI B. Jean', 'ADRIEN B. Modeste', 'Infirmier', 'infirmier'],
      ['SUR', 'SURVEILLANCE', 'GARBA Yahouza', null, 'Infirmier général', 'infirmier'],
      ['CPH', 'CAISSE / PHARMACIE', 'DIEYABIDI Aïchatou', 'TCHANDO S. Lucresse', 'Dispensatrice', 'pharmacien'],
      ['SEC', 'SÉCURITÉ', 'OURTCHA Tereyama', 'TEOU B. Albert', 'Gardien', 'agentadmin'],
      ['ENT', 'ENTRETIEN', 'ISSA Rabiatou', 'YARIGO B. Petronie', 'Ménagère', 'agentadmin'],
    ].map(function (s, i) {
      return {
        id: 'SEC' + C.pad(i + 1, 2), statut: 'actif', ordre: i + 1,
        code: s[0], libelle: s[1], responsable: s[2], adjoint: s[3],
        qualification: s[4], role: s[5],
        source: 'NS 145/08/DA/CNT/2026 du 06/08/2026',
      };
    }),
  };

  /* ==========================================================================
   * CAPACITÉS MÉTIER — le RBAC que la Direction a dicté
   * --------------------------------------------------------------------------
   * Le rôle décide des ÉCRANS ; la fonction et le secteur décident des DONNÉES.
   * Les règles ci-dessous sont la transcription littérale de la réunion :
   *
   *   « les médecins doivent avoir accès à tous les résultats des analyses,
   *     tous » ;
   *   « les sages-femmes […] il faut qu'elles aient accès aux résultats de la
   *     maternité. Mais est-ce qu'elles doivent avoir accès aux analyses
   *     prescrites pour le compte de la chirurgie ? Non » ;
   *   « ce sont les infirmiers qui font les soins. Ce n'est pas les
   *     aides-soignants » ;
   *   « pour les infirmiers, non. Pour les aides-soignants, non. Pour les
   *     agents de l'accueil, non » (résultats d'échographie) ;
   *   « ceux qui viennent de l'extérieur, le laboratoire doit pouvoir leur
   *     donner leur résultat ».
   *
   * `voirResultats` : 'tous' | 'secteur' | 'produits' | 'aucun'
   *   — 'secteur'  : uniquement ce qui a été demandé par son propre secteur ;
   *   — 'produits' : ce que l'agent produit lui-même (laboratoire).
   * ======================================================================== */
  var CAPACITES = {
    medecin: {
      label: 'Médecin', voirResultats: 'tous', voirEchographie: 'tous',
      prescrire: ['analyse', 'medicament', 'acte', 'hospitalisation', 'echographie'],
      executerSoins: false, remettreResultats: false,
      note: 'Accès à tous les résultats, quel que soit le prescripteur.',
    },
    sage_femme: {
      label: 'Sage-femme', voirResultats: 'secteur', voirEchographie: 'secteur',
      prescrire: ['analyse', 'medicament', 'acte', 'echographie'],
      executerSoins: true, remettreResultats: false,
      secteurs: ['MATERNITE'],
      note: 'Résultats de la maternité seulement — pas ceux demandés par la chirurgie.',
    },
    infirmier: {
      label: 'Infirmier(ère)', voirResultats: 'aucun', voirEchographie: 'aucun',
      prescrire: [], executerSoins: true, remettreResultats: false,
      note: 'Exécute les soins prescrits ; ne consulte pas les résultats d’analyses.',
    },
    aide_soignant: {
      label: 'Aide-soignant(e)', voirResultats: 'aucun', voirEchographie: 'aucun',
      prescrire: [], executerSoins: false, remettreResultats: false,
      note: 'N’exécute pas les soins prescrits et ne consulte aucun résultat.',
    },
    tsl: {
      label: 'Technicien de laboratoire', voirResultats: 'produits', voirEchographie: 'aucun',
      prescrire: [], executerSoins: false, remettreResultats: true,
      /* Le TSL saisit et valide TECHNIQUEMENT. Il peut porter la validation
         biologique en l'absence du biologiste, mais l'intérim est tracé sur
         la pièce — une clinique de trente agents ne peut pas suspendre ses
         rendus pendant un congé, et masquer l'intérim reviendrait à faire
         signer quelqu'un d'autre. */
      validerTechnique: true, validerBiologique: 'interim',
      note: 'Produit les résultats, les valide techniquement et les remet aux patients externes. '
        + 'Peut porter la validation biologique par intérim, qui est alors tracée comme telle.',
    },
    /* DEUX BIOLOGISTES MÉDICAUX — décision de la Direction du 26/08/2026.
       Ce sont les deux agents que l'organigramme appelle « laborantins » : le
       terme est renommé, la fonction ne change pas. KINNOU A. Ganiou reste au
       laboratoire, chef de service.

       RÈGLE DE PREUVE ATTACHÉE : celui qui a fait le prélèvement est celui qui
       valide. Un prélèvement fait par l'un et validé par l'autre romprait la
       chaîne — le validateur attesterait d'un échantillon qu'il n'a pas vu
       arriver. La validation porte donc le nom du biologiste CONNECTÉ, et le
       journal d'audit trace son compte. */
    biologiste: {
      label: 'Biologiste médical', voirResultats: 'tous', voirEchographie: 'aucun',
      effectif: 2,
      continuitePrelevement: true,
      prescrire: ['analyse'], executerSoins: false, remettreResultats: true,
      validerTechnique: true, validerBiologique: true,
      note: 'Détient la validation biologique : c’est elle qui rend le résultat visible du prescripteur.',
    },
    accueil: {
      label: 'Accueil / Secrétaire médical', voirResultats: 'aucun', voirEchographie: 'aucun',
      prescrire: [], executerSoins: false, remettreResultats: false,
      note: 'Aucun accès aux résultats ni aux prescriptions.',
    },
    caissiere: {
      label: 'Caissière', voirResultats: 'aucun', voirEchographie: 'aucun',
      prescrire: [], executerSoins: false, remettreResultats: false,
      note: 'Voit la liste des prestations à encaisser, jamais leur contenu clinique.',
    },
    dispensatrice: {
      label: 'Dispensatrice', voirResultats: 'aucun', voirEchographie: 'aucun',
      prescrire: [], executerSoins: false, remettreResultats: false,
      note: 'Voit les médicaments prescrits, non les résultats d’analyses.',
    },
    direction: {
      label: 'Direction', voirResultats: 'tous', voirEchographie: 'tous',
      prescrire: [], executerSoins: false, remettreResultats: false,
      note: 'Accès de supervision, sans droit de prescription.',
    },
    stock: { label: 'Gestionnaire de stock', voirResultats: 'aucun', voirEchographie: 'aucun', prescrire: [], executerSoins: false, remettreResultats: false },
    comptable: { label: 'Comptable', voirResultats: 'aucun', voirEchographie: 'aucun', prescrire: [], executerSoins: false, remettreResultats: false },
    securite: { label: 'Agent de sécurité', voirResultats: 'aucun', voirEchographie: 'aucun', prescrire: [], executerSoins: false, remettreResultats: false },
    entretien: { label: 'Agent d’entretien', voirResultats: 'aucun', voirEchographie: 'aucun', prescrire: [], executerSoins: false, remettreResultats: false },
    chauffeur: { label: 'Chauffeur coursier', voirResultats: 'aucun', voirEchographie: 'aucun', prescrire: [], executerSoins: false, remettreResultats: false },
  };

  /** Ce qui se prescrit, et depuis quel écran. */
  var NATURES_PRESCRIPTION = [
    { id: 'analyse', label: 'Analyses de laboratoire' },
    { id: 'medicament', label: 'Médicaments' },
    { id: 'acte', label: 'Actes et soins' },
    { id: 'echographie', label: 'Échographies' },
    { id: 'hospitalisation', label: 'Catégories d’hospitalisation' },
  ];

  /* ==========================================================================
   * CATALOGUE DES ACTES PAR SECTEUR
   * --------------------------------------------------------------------------
   * Source : « RÉPARTITION DES ACTIVITÉS PERMETTANT L'ÉVALUATION DES DIFFÉRENTS
   * SECTEURS DE LA CLINIQUE » (document CNT, deux pages) — il donne, secteur par
   * secteur, ce que chaque service exécute réellement. C'est ce catalogue que le
   * médecin parcourt pour prescrire, et sur lequel s'évalue l'efficacité de
   * chaque service.
   *
   * `prix: null` n'est pas un oubli : les grilles tarifaires des documents de
   * cadrage ont leurs colonnes de prix vierges. Seuls les tarifs lus sur des
   * pièces réellement émises sont renseignés — les autres restent à valider par
   * la Direction et sont signalés comme tels dans l'application.
   * ======================================================================== */
  /* Tarifs d'attente, à valider — voir le commentaire de ACTES ci-dessous. */
  var TARIFS_ATTENTE = {
  MG02: 8000,
  MG03: 10000,
  MG04: 25000,
  MG05: 15000,
  MG06: 2000,
  CH02: 15000,
  CH03: 150000,
  CH04: 5000,
  CH05: 25000,
  CH06: 25000,
  CH07: 60000,
  CH08: 20000,
  CH09: 20000,
  CH10: 12000,
  CH11: 15000,
  CH12: 15000,
  MA01: 3000,
  MA02: 35000,
  MA03: 12000,
  MA04: 3000,
  MA05: 5000,
  MA06: 5000,
  MA07: 3000,
  MA08: 3000,
  MA09: 3000,
  MA10: 25000,
  MA11: 20000,
  MA12: 15000,
  MA13: 20000,
  MA14: 10000,
  MA15: 5000,
  MA16: 8000,
  MA17: 10000,
  MA18: 1000,
  IM01: 8000,
  IM02: 8000,
  IM03: 8000,
  IM04: 10000,
  IM05: 10000,
  IM06: 8000,
  SO03: 800,
  SO04: 800,
  SO06: 3000,
  SO07: 3000,
  SO08: 5000,
  SO09: 2000,
  SO10: 15000,
  SO11: 5000,
  SO12: 5000,
  SO13: 2500,
  SO14: 8000,
  SO15: 5000,
  SO16: 10000,
  SO17: 3000,
  SO18: 2000,
  SO19: 10000,
  SO20: 8000,
  SO21: 5000,
  SO22: 10000,
  SO23: 1000,
  SO24: 1000,
  SO25: 10000,
  SO26: 5000,
  SO27: 5000
};

  var ACTES = [
    /* --- Médecine générale ------------------------------------------------ */
    ['MG01', 'Consultation généraliste', 'Médecine générale', 5000, 'Relevé des prestations, juillet 2026'],
    ['MG02', 'Consultation généraliste à domicile', 'Médecine générale', null, null],
    ['MG03', 'Électrocardiogramme (ECG)', 'Médecine générale', null, null],
    ['MG04', 'MAPA — mesure ambulatoire de la pression artérielle', 'Médecine générale', null, null],
    ['MG05', 'Ponction lombaire', 'Médecine générale', null, null],
    ['MG06', 'Certificat médical', 'Médecine générale', null, null],
    /* --- Chirurgie -------------------------------------------------------- */
    ['CH01', 'Consultation spécialiste', 'Chirurgie', 10000, 'Relevé des prestations, juillet 2026'],
    ['CH02', 'Consultation spécialiste à domicile', 'Chirurgie', null, null],
    ['CH03', 'Opération', 'Chirurgie', null, null],
    ['CH04', 'Pansement chirurgical', 'Chirurgie', null, null],
    ['CH05', 'Petite chirurgie', 'Chirurgie', null, null],
    ['CH06', 'Hydrotubation', 'Chirurgie', null, null],
    ['CH07', 'Cystostomie', 'Chirurgie', null, null],
    ['CH08', 'Ponction pleurale', 'Chirurgie', null, null],
    ['CH09', 'Plâtre', 'Chirurgie', null, null],
    ['CH10', 'Attelle plâtrée', 'Chirurgie', null, null],
    ['CH11', 'Infiltration de kyste synovial', 'Chirurgie', null, null],
    ['CH12', 'Infiltration de genou', 'Chirurgie', null, null],
    /* --- Maternité -------------------------------------------------------- */
    ['MA01', 'Consultation prénatale', 'Maternité', null, null],
    ['MA02', 'Accouchement', 'Maternité', null, null],
    ['MA03', 'Protocole ACE-MISO', 'Maternité', null, null],
    ['MA04', 'Pose de planning familial — Sayana Press', 'Maternité', null, null],
    ['MA05', 'Pose de planning familial — Implanon ou Jadelle', 'Maternité', null, null],
    ['MA06', 'Pose de planning familial — DIU', 'Maternité', null, null],
    ['MA07', 'Pose de planning familial — Noristérat', 'Maternité', null, null],
    ['MA08', 'Retrait de planning familial — Implanon ou Jadelle', 'Maternité', null, null],
    ['MA09', 'Retrait de planning familial — DIU', 'Maternité', null, null],
    ['MA10', 'AMIU — aspiration manuelle intra-utérine', 'Maternité', null, null],
    ['MA11', 'Révision utérine', 'Maternité', null, null],
    ['MA12', 'Expulsion de fœtus', 'Maternité', null, null],
    ['MA13', 'Délivrance artificielle', 'Maternité', null, null],
    ['MA14', 'Épisiotomie', 'Maternité', null, null],
    ['MA15', 'Surveillance de travail d’accouchement', 'Maternité', null, null],
    ['MA16', 'Suture de déchirure', 'Maternité', null, null],
    ['MA17', 'Surveillance de tocolyse', 'Maternité', null, null],
    ['MA18', 'BU — bandelette urinaire', 'Maternité', null, null],
    /* --- Imagerie médicale ------------------------------------------------ */
    ['IM01', 'Échographie pelvienne', 'Imagerie médicale', null, null],
    ['IM02', 'Échographie obstétricale', 'Imagerie médicale', null, null],
    ['IM03', 'Échographie abdominale', 'Imagerie médicale', null, null],
    ['IM04', 'Échographie abdomino-pelvienne', 'Imagerie médicale', null, null],
    ['IM05', 'Échographie prostatique', 'Imagerie médicale', null, null],
    ['IM06', 'Autre échographie', 'Imagerie médicale', null, null],
    /* --- Soins, pansement et hospitalisation ------------------------------ */
    ['SO01', 'Prise de voie veineuse (PVV)', 'Soins et observation', 1200, 'Facture normalisée 21034'],
    ['SO02', 'Soins intraveineux (SIV)', 'Soins et observation', 1000, 'Facture normalisée 21034 — 800 F sur la facture 19727, écart à trancher'],
    ['SO03', 'Soins intramusculaires (SIM)', 'Soins et observation', null, null],
    ['SO04', 'Soins sous-cutanés (SC)', 'Soins et observation', null, null],
    ['SO05', 'Pose et surveillance de perfusion (PSP)', 'Soins et observation', 1500, 'Facture normalisée 21034'],
    ['SO06', 'Sondage naso-gastrique', 'Soins et observation', null, null],
    ['SO07', 'Sondage vésical', 'Soins et observation', null, null],
    ['SO08', 'Suture', 'Soins et observation', null, null],
    ['SO09', 'Pansement', 'Soins et observation', null, null],
    ['SO10', 'Ponction drainage d’ascite', 'Soins et observation', null, null],
    ['SO11', 'Ablation de frein de langue', 'Soins et observation', null, null],
    ['SO12', 'Oxygénothérapie', 'Soins et observation', null, null],
    ['SO13', 'Aérosolthérapie', 'Soins et observation', null, null],
    ['SO14', 'Hospitalisation', 'Soins et observation', null, null],
    ['SO15', 'Mise en observation', 'Soins et observation', null, null],
    ['SO16', 'Mise à plat d’abcès', 'Soins et observation', null, null],
    ['SO17', 'Lavage vésical', 'Soins et observation', null, null],
    ['SO18', 'Lavage d’oreille', 'Soins et observation', null, null],
    ['SO19', 'Ponction sus-pubienne', 'Soins et observation', null, null],
    ['SO20', 'Panaris', 'Soins et observation', null, null],
    ['SO21', 'Extraction de corps étranger', 'Soins et observation', null, null],
    ['SO22', 'Infiltration chéloïde', 'Soins et observation', null, null],
    ['SO23', 'Glycémie rapide', 'Soins et observation', null, null],
    ['SO24', 'Taux d’hémoglobine rapide', 'Soins et observation', null, null],
    ['SO25', 'Soins à domicile', 'Soins et observation', null, null],
    ['SO26', 'Surveillance de prématuré', 'Soins et observation', null, null],
    ['SO27', 'Pousse-seringue', 'Soins et observation', null, null],
  ].map(function (a) {
    /* Décision de la Direction (20/08/2026) : renseigner un tarif d'attente sur
       tout acte que les documents ne tarifent pas, afin que la facturation soit
       exerçable en démonstration. Ces valeurs restent explicitement PROVISOIRES —
       elles se corrigent depuis le référentiel tarifaire, écran par écran. */
    var attente = TARIFS_ATTENTE[a[0]] || null;
    return {
      code: a[0], libelle: a[1], secteur: a[2],
      prix: a[3] != null ? a[3] : attente,
      tarifProvisoire: a[3] == null && attente != null,
      source: a[4] || (attente != null ? 'Valeur d'+String.fromCharCode(8217)+'attente — à valider par la Direction' : null),
      statut: 'actif',
    };
  });

  /* ==========================================================================
   * NATURES DE FACTURE ET CENTRES DE COÛTS
   * --------------------------------------------------------------------------
   * Deux listes que l'écran de facturation et la saisie comptable portaient en
   * dur — la première ignorait la Maternité et la Mise en observation, pourtant
   * facturées tous les jours. Elles deviennent des référentiels amorcés par le
   * magasin, donc disponibles depuis n'importe quel écran, et administrables.
   * ======================================================================== */
  var NATURES_FACTURE = [
    ['CONS', 'Consultation généraliste', 'Médecine générale'],
    ['CSPE', 'Consultation spécialiste', 'Chirurgie'],
    ['CCPN', 'Consultation prénatale (CPN)', 'Maternité'],
    ['MATE', 'Maternité', 'Maternité'],
    ['OBSE', 'Mise en observation', 'Soins et observation'],
    ['HOSP', 'Hospitalisation', 'Soins et observation'],
    ['LABO', 'Laboratoire', 'Laboratoire'],
    ['PHAR', 'Pharmacie', 'Pharmacie'],
    ['SOIN', 'Soins', 'Soins et observation'],
    ['ECHO', 'Échographie', 'Imagerie médicale'],
    ['CHIR', 'Chirurgie', 'Chirurgie'],
    ['DOMI', 'Soins à domicile', 'Soins et observation'],
    ['CERT', 'Certificat médical', 'Médecine générale'],
    ['AMBU', 'Ambulance', 'Accueil'],
  ].map(function (n, i) {
    return {
      id: 'NAT' + C.pad(i + 1, 2), statut: 'actif', ordre: i + 1,
      code: n[0], libelle: n[1], secteur: n[2],
      source: 'Émission de facture — demande de la Direction du 19/08/2026',
    };
  });

  /** Les huit secteurs porteurs d'activité facturable (le document en liste 8). */
  var SECTEURS_ACTIVITE = ['Médecine générale', 'Chirurgie', 'Maternité', 'Imagerie médicale',
    'Laboratoire', 'Accueil', 'Soins et observation', 'Pharmacie'];


  /* --------------------------------------------------------------------------
   * LA COLLECTION DES CENTRES DE COÛTS EST DÉRIVÉE DE `CENTRES_COUT`.
   * --------------------------------------------------------------------------
   * DEUX RÉFÉRENTIELS COEXISTAIENT, et ils ne se parlaient pas : la collection
   * portait des codes `CC01…CC92` tirés des secteurs NS 145, pendant que les
   * écritures portaient des identifiants `consultation`, `laboratoire`… Le
   * formulaire de saisie proposait les premiers, la ventilation analytique
   * comparait aux seconds : une écriture imputée à la main n'apparaissait
   * dans AUCUN centre, et le libellé s'affichait sous son code technique.
   * C'est le défaut « deux vérités » du prototype, ici sur l'axe analytique.
   *
   * Le `code` de la collection EST l'identifiant porté par les écritures :
   * il n'y a plus qu'une seule façon de nommer un centre.
   * ------------------------------------------------------------------------ */
  var CENTRES_COUTS = CENTRES_COUT.map(function (c, i) {
    return {
      id: 'CC' + C.pad(i + 1, 2), statut: 'actif', code: c.id,
      libelle: c.label, type: c.type, responsable: null,
      source: 'Axes analytiques arrêtés par la Direction le 06/09/2026 — '
        + 'les six secteurs porteurs de recette (NS 145) plus la Direction, transverse.',
    };
  });


  /* ==========================================================================
   * CALENDRIER FISCAL ET SOCIAL
   * --------------------------------------------------------------------------
   * Transcription des précisions données par le comptable en réunion. Les dates
   * sont des ÉCHÉANCES LÉGALES : quand elles tombent un week-end, le jour
   * ouvrable suivant fait foi.
   *
   * L'impôt sur les sociétés se paie par anticipation : quatre acomptes assis
   * sur l'impôt de l'année précédente, divisé en quatre. Le solde se liquide au
   * 30 avril de l'année suivante, en même temps que le dépôt des états
   * financiers.
   * ======================================================================== */
  /* [code, libellé, périodicité, jour, mois (0-11), part %, déclaration préalable, note] */
  var CALENDRIER_FISCAL = [
    ['ITS', 'Impôt sur les traitements salariaux', 'mensuelle', 10, null, 100,
      'Déclaration mensuelle avant paiement',
      'Pour le mois d’exercice précédent. Reportée au jour ouvrable suivant si l’échéance tombe un week-end.'],
    ['AIB', 'Acompte sur impôt assis sur les bénéfices', 'mensuelle', 10, null, 100,
      'Déclaration mensuelle avant paiement',
      'Chaque mois, après la déclaration préalable.'],
    ['VPS', 'Versement patronal sur salaires', 'mensuelle', 10, null, 100,
      'Déclaration mensuelle avant paiement',
      'Pour le mois d’exercice précédent.'],
    ['CNSS', 'Cotisations sociales CNSS', 'mensuelle', 10, null, 100,
      'Déclaration mensuelle avant paiement',
      'Pour le mois précédent. Part patronale ' + PARAM_PAIE.cnss.patronale + ' %, part ouvrière ' + PARAM_PAIE.cnss.ouvriere + ' %.'],

    ['IS-1', 'Impôt sur les sociétés — 1er acompte', 'annuelle', 10, 2, 25, null,
      'Premier des quatre acomptes trimestriels, assis sur l’impôt de l’exercice précédent divisé par quatre. '
      + 'Calendrier arrêté.'],
    ['IS-2', 'Impôt sur les sociétés — 2e acompte', 'annuelle', 10, 5, 25, null, 'Deuxième acompte trimestriel.'],
    ['IS-3', 'Impôt sur les sociétés — 3e acompte', 'annuelle', 10, 8, 25, null, 'Troisième acompte trimestriel.'],
    ['IS-4', 'Impôt sur les sociétés — 4e acompte', 'annuelle', 10, 11, 25, null, 'Quatrième acompte trimestriel.'],
    ['IS-SOLDE', 'Liquidation du solde de l’impôt sur les sociétés', 'annuelle', 30, 3, null, null,
      'PRÉALABLEMENT au dépôt des états financiers. Ajuste à la hausse ou à la '
      + 'baisse les acomptes versés l’exercice précédent, calendrier arrêté.'],
    ['ETATS-FIN', 'Dépôt des états financiers', 'annuelle', 30, 3, null, null,
      'Pour l’exercice clos, après la liquidation du solde.'],

    ['PATENTE-DECL', 'Patente — déclaration prévisionnelle', 'annuelle', 31, 0, null, null,
      'Date limite de la déclaration prévisionnelle de la patente.'],
    ['PATENTE-1', 'Patente — 1er acompte', 'annuelle', 10, 1, 50, 'Déclaration prévisionnelle de la patente',
      'Première moitié. La patente se paie une fois par an, avec possibilité de régler en deux tranches.'],
    ['PATENTE-2', 'Patente — solde', 'annuelle', 30, 3, 50, null, 'Seconde moitié.'],

    ['CCIB-DECL', 'CCIB — déclaration prévisionnelle', 'annuelle', 28, 1, null, null,
      'La déclaration prévisionnelle précède le premier acompte. Calendrier arrêté.'],
    ['CCIB-1', 'CCIB — 1re tranche', 'annuelle', 10, 2, 50, 'Déclaration prévisionnelle de la CCIB',
      'Contribution annuelle réglée en deux tranches égales ; son montant est un paramètre du calendrier. '
      + 'Premier acompte (50 %), calendrier arrêté.'],
    ['CCIB-2', 'CCIB — 2e tranche', 'annuelle', 10, 5, 50, null, 'Seconde tranche (50 %), calendrier arrêté.'],

    ['TVM', 'Taxe sur véhicules à moteur', 'annuelle', 30, 3, 100, null,
      'Une fois par an, au plus tard à l’échéance.'],

    ['ORTB-RADIO', 'Redevance ORTB / Radio', 'annuelle', 30, 2, 100, null,
      'Prélevée sur TOUS les salariés sans exception ; le montant et le mois de prélèvement sont les paramètres ORTB.'],
    ['ORTB-TELE', 'Redevance ORTB / Télé', 'annuelle', 30, 5, 100, null,
      'Prélevée en SUS de la radio au-delà du seuil de salaire brut ; le seuil, le montant et le mois sont les paramètres ORTB.'],

    /* DÉCISION DE LA DIRECTION DU 09/11/2026 (Q6) : le VERSEMENT des cotisations CNSS est une obligation DISTINCTE de la déclaration
       (qui reste au jour porté par CNSS, arrêté le 25/08/2026). Son jour et sa nature NE SONT PAS ARRÊTÉS : la source est la page CNSS
       « Déclaration et paiement » (versement dans les quinze jours ; employeur de plus de vingt salariés : mensuel), à confirmer par la
       CNSS. Elle est dans la semence comme les autres, donc modifiable aux paramètres (jour, part, date d'effet, motif), versionnée.
       Dernier élément de la liste : les identifiants des obligations déjà posées ne se décalent pas. */
    ['CNSS-VERSEMENT', 'Cotisations sociales CNSS, versement', 'mensuelle', 15, null, 100, null,
      'Versement des cotisations, distinct de la déclaration CNSS. À confirmer par la CNSS, non arrêtée.',
      'Page CNSS « Déclaration et paiement » : versement dans les quinze jours, employeur de plus de vingt salariés : mensuel. À confirmer par la CNSS, non arrêtée.'],
  ].map(function (e, i) {
    return {
      id: 'FIS' + C.pad(i + 1, 2), code: e[0], libelle: e[1],
      periodicite: e[2], jour: e[3], mois: e[4],
      part: e[5], declaration: e[6], note: e[7],
      famille: e[0].split('-')[0],
      statut: 'actif',
      /* Une obligation dont la source n'est pas le comptable le dit (e[8]) et se marque « à confirmer ». */
      aConfirmer: e[8] ? true : false,
      source: e[8] || 'Précisions du comptable — réunion du 19/08/2026',
    };
  });

  /** Montants connus, à confirmer par le cabinet comptable. */
  var MONTANTS_FISCAUX = {
    ccib: { total: 300000, tranches: 2, note: 'Deux tranches de 150 000 F' },
    ortbRadio: 1000, ortbTele: 3000, ortbCumul: 4000,
  };

  /* ==========================================================================
   * LES OBLIGATIONS FISCALES VIVENT AU MAGASIN, DATÉES (Direction, 06/11/2026)
   * --------------------------------------------------------------------------
   * `CALENDRIER_FISCAL` et `PARAM_PAIE.ortb` restent les SEMENCES : la
   * collection `obligationsFiscales` porte la version en vigueur de chaque
   * obligation (type 'obligation') et une fiche de paramètres ORTB (type
   * 'parametres', code 'ORTB-PARAMETRES') ; `historiqueObligations` garde les
   * versions antérieures, retrouvées par leur date d'effet. C'est le modèle de
   * la grille des primes (grillePrimes / historiquePrimes) : une échéance
   * engendrée sous l'ancienne version ne bouge pas quand la Direction change
   * la suivante.
   *
   * `obligationsALaDate(date)` et `ortbALaDate(date)` lisent le magasin À
   * L'APPEL et retombent sur la semence tant qu'il n'est pas chargé (premier
   * amorçage, page ouverte sans serveur). Elles ne CRÉENT jamais la collection :
   * un `collection()` posé pendant le semis ferait semer en boucle.
   * ======================================================================== */
  var SOURCE_OBLIGATIONS = 'Précisions du comptable (réunion du 19/08/2026) ; calendrier arrêté';

  function semenceObligations() {
    var out = CALENDRIER_FISCAL.map(function (o) {
      return {
        id: o.id, statut: 'actif', type: 'obligation',
        code: o.code, libelle: o.libelle, famille: o.famille,
        periodicite: o.periodicite, jour: o.jour, mois: o.mois, part: o.part,
        declaration: o.declaration, note: o.note,
        aConfirmer: !!o.aConfirmer,
        source: o.aConfirmer ? o.source : SOURCE_OBLIGATIONS,
        dateEffet: null, modifieLe: null, modifiePar: null, motif: null,
        valideLe: null, validePar: null,
      };
    });
    out.push(semenceOrtbParametres());
    return out;
  }
  function semenceOrtbParametres() {
    var o = PARAM_PAIE.ortb;
    return {
      id: 'ORTB-PARAMETRES', statut: 'actif', type: 'parametres',
      code: 'ORTB-PARAMETRES', libelle: o.libelle, famille: 'ORTB',
      seuilTele: o.seuilTele,
      redevances: o.redevances.map(function (r) { return Object.assign({}, r); }),
      cumulMaximum: o.cumulMaximum,
      source: o.source,
      dateEffet: null, modifieLe: null, modifiePar: null, motif: null,
      valideLe: null, validePar: null,
    };
  }

  /** Le magasin est-il chargé et lisible sans déclencher un semis ? */
  function magasinPret() {
    var st = global.SIGH && global.SIGH.store;
    if (!st || typeof st.etatServeur !== 'function') return false;
    try { return !!st.etatServeur().magasinCharge && (!st.faitAutorite || st.faitAutorite() || !st.surServeur()); } catch (e) { return false; }
  }
  function lireCollection(nom) {
    try { return global.SIGH.store.collection(nom).active(); } catch (e) { return []; }
  }
  function dateIso(date) {
    if (!date) return C.iso(C.aujourdhui());
    if (typeof date === 'string') return date.slice(0, 10);
    return C.iso(date);
  }
  /** Le jour d'une obligation, en toutes lettres, DÉRIVÉ de la fiche (jamais écrit à la main dans un texte) : « le 10 du mois suivant », « le 30 avril ». */
  function libelleEcheance(o) {
    if (!o) return '';
    return o.periodicite === 'mensuelle' ? 'le ' + o.jour + ' du mois suivant' : 'le ' + o.jour + ' ' + C.MOIS[o.mois];
  }
  /** La version d'une fiche (courante ou historique) en vigueur à `d` (ISO). */
  function versionEnVigueur(courante, historique, d) {
    if (courante && (!courante.dateEffet || d >= String(courante.dateEffet))) return courante;
    var couvrante = historique.filter(function (h) {
      /* Une version « remplacée le même jour » n'a jamais été en force : elle ne couvre aucune date. */
      return !h.memeDate && (!h.dateEffet || d >= String(h.dateEffet)) && (!h.dateFin || d <= String(h.dateFin));
    }).sort(function (a, b) { return String(b.dateEffet || '').localeCompare(String(a.dateEffet || '')); })[0];
    return couvrante || null;
  }

  /**
   * Les obligations fiscales en vigueur à une date : une fiche par code.
   * Un code sans version couvrante à cette date est ABSENT (obligation créée
   * plus tard, ou retirée avant). Sans magasin : la semence.
   */
  function obligationsALaDate(date) {
    var d = dateIso(date);
    if (!magasinPret()) return semenceObligations().filter(function (o) { return o.type === 'obligation'; });
    var actives = lireCollection('obligationsFiscales').filter(function (o) { return o.type !== 'parametres'; });
    var hist = lireCollection('historiqueObligations').filter(function (o) { return o.type !== 'parametres'; });
    if (!actives.length && !hist.length) return semenceObligations().filter(function (o) { return o.type === 'obligation'; });
    var codes = [], vus = {};
    actives.concat(hist).forEach(function (o) { if (o.code && !vus[o.code]) { vus[o.code] = true; codes.push(o.code); } });
    var out = [];
    codes.forEach(function (code) {
      var courante = actives.filter(function (o) { return o.code === code; })[0] || null;
      var v = versionEnVigueur(courante, hist.filter(function (h) { return h.code === code; }), d);
      if (v) out.push(v);
    });
    return out;
  }

  /** Les paramètres ORTB (seuil, redevances, cumul) en vigueur à une date ; repli PARAM_PAIE.ortb. */
  function ortbALaDate(date) {
    var d = dateIso(date);
    if (!magasinPret()) return PARAM_PAIE.ortb;
    var courante = lireCollection('obligationsFiscales').filter(function (o) { return o.type === 'parametres' && o.code === 'ORTB-PARAMETRES'; })[0] || null;
    var hist = lireCollection('historiqueObligations').filter(function (o) { return o.type === 'parametres' && o.code === 'ORTB-PARAMETRES'; });
    var v = versionEnVigueur(courante, hist, d);
    return v || PARAM_PAIE.ortb;
  }

  /* ==========================================================================
   * LES PARAMÈTRES DU CALENDRIER FISCAL, DATÉS (lot A3b, Direction, 09/11/2026)
   * --------------------------------------------------------------------------
   * Trois valeurs vivaient dans le code : les seuils d'état du suivi (10 et 30
   * jours, dupliqués dans cfg-fiscalite), le seuil d'alerte du planificateur
   * (7 jours, une troisième définition de « proche ») et le montant de la CCIB.
   * Elles sont une collection, `parametresFiscaux` : UNE FICHE PAR VERSION, la
   * version en vigueur à une date est celle de la plus grande date d'effet qui ne
   * la dépasse pas (la même règle que les obligations, sans seconde collection :
   * une version à venir est une fiche dont la date d'effet n'est pas atteinte, et
   * l'annuler l'archive). `DELAIS_FISCAUX_ATTENTE` et `MONTANTS_FISCAUX.ccib` ne
   * sont plus que la SEMENCE, marquée à valider.
   *
   * UNE SEULE DÉFINITION DE « PROCHE » pour l'écran de suivi, la vue mensuelle,
   * cfg-fiscalite, la cloche et le planificateur (api/cron.php) : `delaiAPayer`
   * (jours avant l'échéance où le paiement est « à payer » et alerté) et
   * `delaiDeclaration` (jours avant l'échéance où la déclaration est attendue).
   * ======================================================================== */
  var DELAIS_FISCAUX_ATTENTE = { delaiAPayer: 10, delaiDeclaration: 30 };
  var SOURCE_PARAMETRES_FISCAUX = 'Valeurs d’attente de la maquette (suivi des échéances, jusqu’ici écrites dans le code) : à confirmer par la Direction';
  function semenceParametresFiscaux() {
    return [
      { id: 'PFI-DELAIS', statut: 'actif', code: 'DELAIS-ALERTE', libelle: 'Délais d’alerte du calendrier fiscal',
        delaiAPayer: DELAIS_FISCAUX_ATTENTE.delaiAPayer, delaiDeclaration: DELAIS_FISCAUX_ATTENTE.delaiDeclaration,
        source: SOURCE_PARAMETRES_FISCAUX, aValider: true, dateEffet: null, motif: null, modifieLe: null, modifiePar: null },
      { id: 'PFI-CCIB', statut: 'actif', code: 'CCIB-MONTANT', libelle: 'Montant annuel de la CCIB',
        montantTotal: MONTANTS_FISCAUX.ccib.total, tranches: MONTANTS_FISCAUX.ccib.tranches,
        source: 'Montant à confirmer par le cabinet comptable', aValider: true, dateEffet: null, motif: null, modifieLe: null, modifiePar: null },
    ];
  }
  /** Les versions d'un paramètre, de la plus ancienne à la plus récente (les archivées n'y sont pas). */
  function versionsParametreFiscal(code) {
    var rows = magasinPret() ? lireCollection('parametresFiscaux').filter(function (p) { return p.code === code; }) : [];
    if (!rows.length) rows = semenceParametresFiscaux().filter(function (p) { return p.code === code; });
    return rows.slice().sort(function (a, b) { return String(a.dateEffet || '').localeCompare(String(b.dateEffet || '')); });
  }
  /** La version d'un paramètre en vigueur à une date (null : paramètre inconnu). */
  function parametreFiscalALaDate(code, date) {
    var d = dateIso(date), v = null;
    versionsParametreFiscal(code).forEach(function (p) { if (!p.dateEffet || String(p.dateEffet).slice(0, 10) <= d) v = p; });
    return v;
  }
  /** Les délais d'alerte en vigueur : { delaiAPayer, delaiDeclaration } (la semence si la collection manque). */
  function delaisFiscauxALaDate(date) {
    var v = parametreFiscalALaDate('DELAIS-ALERTE', date) || semenceParametresFiscaux()[0];
    return { delaiAPayer: Number(v.delaiAPayer), delaiDeclaration: Number(v.delaiDeclaration), version: v };
  }
  /** Le montant de la CCIB en vigueur : { total, tranches, tranche }. */
  function montantCcibALaDate(date) {
    var v = parametreFiscalALaDate('CCIB-MONTANT', date) || semenceParametresFiscaux()[1];
    var n = Number(v.tranches) || 2;
    return { total: Number(v.montantTotal), tranches: n, tranche: Number(v.montantTotal) / n, version: v };
  }


  /* ==========================================================================
   * LES PARAMÈTRES DE CLINIQUE, DATÉS (lot PARAM-CLINIQUE, décisions 10 et 14 de la Direction du 15/11/2026)
   * --------------------------------------------------------------------------
   * Deux valeurs vivaient dans le code : le préavis de péremption des lots (90 jours, RG-05 : `SEUIL_PEREMPTION` de l'écran
   * du stock, son double dans la semence des lots) et les deux bornes des tranches de la balance âgée des créances (30 et 90
   * jours, écrites dans l'écran des créances et dans le filtre des compagnies). Elles sont une collection, `parametresClinique` :
   * UNE FICHE PAR VERSION, jamais réécrite ; la valeur en vigueur à une date est celle de la plus grande date d'effet qui ne la
   * dépasse pas (`null` : depuis toujours, le défaut semé) ; une version à venir s'annule en l'archivant (RG-14). Ce tableau ne
   * DÉFINIT que les clés, leurs bornes et leur défaut SEMÉ ; aucun écran ne relit une constante. Réglage de BRANCHE : posé à la
   * mère, il voyage aux fileuls, jamais aux téléphones. Régler est un geste réservé de la fiche RBAC (`regler_parametres_clinique`).
   * Les BORNES sont une proposition à valider (aucun document ne les fixe) : un préavis d'un jour à deux ans, une tranche courte
   * d'un jour à un an, une tranche longue plus grande que la courte et au plus deux ans.
   * ======================================================================== */
  var SOURCE_PARAMETRES_CLINIQUE = 'Valeur d’avant (constante du code), semée telle quelle : décisions 10 et 14 de la Direction du 15/11/2026 (DECISIONS-A-VALIDER, section AH)';
  var PARAMETRES_CLINIQUE = [
    { cle: 'stock.delaiPeremptionJours', libelle: 'Préavis de péremption des lots (jours)', unite: 'jours', defaut: 90, min: 1, max: 730, module: 'M6',
      aide: 'Un lot dont la date de péremption tombe dans ce délai est « péremption proche » : alerte, tableau de bord, ordre FEFO (RG-05). Entier de 1 à 730.' },
    { cle: 'creances.trancheCourteJours', libelle: 'Balance âgée : fin de la première tranche (jours)', unite: 'jours', defaut: 30, min: 1, max: 365, module: 'M9',
      aide: 'Une créance de ce nombre de jours ou moins est dans la première tranche. Entier de 1 à 365, plus petit que la fin de la deuxième tranche.' },
    { cle: 'creances.trancheLongueJours', libelle: 'Balance âgée : fin de la deuxième tranche (jours)', unite: 'jours', defaut: 90, min: 2, max: 730, module: 'M9',
      aide: 'Au-delà de ce nombre de jours, la créance est dans la dernière tranche (relance impérative). Entier de 2 à 730, plus grand que la fin de la première tranche.' },
    /* Lot PTA (16/11/2026) : la tolérance avant l'alerte de retard d'une action du plan annuel. Défaut 0 : l'alerte part le lendemain de la fin du trimestre. Bornes : proposition à valider. */
    { cle: 'plan.graceRetardJours', libelle: 'Plan annuel : jours de tolérance après la fin du trimestre avant l’alerte de retard', unite: 'jours', defaut: 0, min: 0, max: 90, module: 'M13',
      aide: 'Une action non réalisée alerte quand son trimestre de fin est passé de plus de ce nombre de jours. Entier de 0 à 90 (0 : dès le lendemain).' },
    /* Lot MAJ (17/11/2026) : les trois réglages de la mise à jour du logiciel (PRD-MISE-A-JOUR). Valeurs d'attente et bornes : PROPOSITIONS à valider (section BG). Lus au poste, jamais vers un téléphone. */
    { cle: 'maj.ageMaxCopieHeures', libelle: 'Mise à jour : ancienneté maximale de la copie vérifiée (heures)', unite: 'heures', defaut: 24, min: 1, max: 168, module: 'M14',
      aide: 'Sans copie vérifiée de moins de ce nombre d’heures, une migration ou un import refuse (MAJ_SANS_SAUVEGARDE). Entier de 1 à 168.' },
    { cle: 'maj.retourArriereMinutes', libelle: 'Mise à jour : durée visée du retour arrière (minutes)', unite: 'minutes', defaut: 30, min: 5, max: 480, module: 'M14',
      aide: 'Durée à laquelle la Direction s’attend pour revenir à la dernière copie vérifiée (objectif affiché, jamais un blocage). Entier de 5 à 480.' },
    { cle: 'maj.ecartVersionTolere', libelle: 'Mise à jour : écart de version de format toléré entre la mère et un fileul', unite: 'version(s)', defaut: 1, min: 0, max: 5, module: 'M14',
      aide: 'Au-delà de cet écart, la mère répond 426 schema_incompatible et le fileul garde ses saisies hors ligne. Entier de 0 à 5.' },
    /* Lot R80 (25/11/2026) : le délai de réponse du relais, relu par le poste au DÉMARRAGE de son moteur, jamais vers un téléphone. Défaut 1500 (valeur d'avant) et bornes 500 à 30000 : PROPOSITIONS à valider, valeur réelle à mesurer sur le relais cPanel de la clinique. */
    { cle: 'relais.delaiReponseMs', libelle: 'Relais : délai de réponse attendu (millisecondes)', unite: 'ms', defaut: 1500, min: 500, max: 30000, module: 'M14',
      aide: 'Au-delà de ce délai sans réponse du relais, l’appel échoue et reprendra au tour suivant. Lu au démarrage du poste : un changement s’applique au prochain démarrage du poste. Entier de 500 à 30000. Le mobile garde sa valeur propre.' },
    /* Lot R80-PAIR (25/11/2026) : le délai de réponse du relais pour le moteur PAIR (ADR-0006), relu au DÉMARRAGE de ce moteur, jamais vers un téléphone. Défaut 3000 (valeur d'avant, `delaiReponsePairDefautMs`) et bornes 500 à 30000 : PROPOSITIONS à valider. */
    { cle: 'relais.delaiReponsePairMs', libelle: 'Relais : délai de réponse attendu en mode pair (millisecondes)', unite: 'ms', defaut: 3000, min: 500, max: 30000, module: 'M14',
      aide: 'Mode pair seulement (échange entre postes par le relais) : au-delà de ce délai sans réponse du relais, l’appel échoue et reprendra au tour suivant. Lu au démarrage du moteur pair : un changement s’applique au prochain démarrage du poste. Entier de 500 à 30000. Distinct du délai du mode fileul.' },
  ];
  function semenceParametresClinique() {
    return PARAMETRES_CLINIQUE.map(function (d, i) {
      return { id: 'PCL-' + C.pad(i + 1, 3), statut: 'actif', cle: d.cle, valeur: d.defaut, dateEffet: null, source: SOURCE_PARAMETRES_CLINIQUE,
        motif: 'Défaut semé', creeLe: '2026-11-16', creePar: 'Semence du socle' };
    });
  }
  function definitionParametreClinique(cle) { return PARAMETRES_CLINIQUE.filter(function (d) { return d.cle === cle; })[0] || null; }
  /** Les versions d'un paramètre de clinique, de la plus ancienne à la plus récente (date d'effet, puis ordre de création ; les archivées n'y sont pas). */
  function versionsParametreClinique(cle) {
    var rows = magasinPret() ? lireCollection('parametresClinique').filter(function (p) { return p.cle === cle; }) : [];
    if (!rows.length) rows = semenceParametresClinique().filter(function (p) { return p.cle === cle; });
    return rows.slice().sort(function (a, b) {
      return String(a.dateEffet || '').localeCompare(String(b.dateEffet || '')) || String(a.creeLe || '').localeCompare(String(b.creeLe || '')) || String(a.id).localeCompare(String(b.id));
    });
  }
  /** La version en vigueur à une date : { valeur, dateEffet, version (fiche) } ; le défaut de la définition si aucune version ne la couvre (jamais une valeur inventée). */
  function parametreCliniqueALaDate(cle, date) {
    var d = dateIso(date), v = null;
    versionsParametreClinique(cle).forEach(function (p) { if (!p.dateEffet || String(p.dateEffet).slice(0, 10) <= d) v = p; });
    var def = definitionParametreClinique(cle);
    if (!v) return { valeur: def ? def.defaut : null, dateEffet: null, version: null, origine: 'defaut' };
    return { valeur: Number(v.valeur), dateEffet: v.dateEffet || null, version: v, origine: 'version' };
  }
  /** RG-05 : le préavis de péremption en vigueur à la date (jours). */
  function delaiPeremptionALaDate(date) { return parametreCliniqueALaDate('stock.delaiPeremptionJours', date).valeur; }
  /** Les deux bornes de la balance âgée en vigueur à la date : { courte, longue } (jours). */
  function tranchesCreancesALaDate(date) {
    return { courte: parametreCliniqueALaDate('creances.trancheCourteJours', date).valeur, longue: parametreCliniqueALaDate('creances.trancheLongueJours', date).valeur };
  }
  /** La tranche d'une créance de `jours` jours, selon les bornes LUES : 'moins30' (première), '30a90' (deuxième), 'plus90' (dernière). Les identifiants restent ceux des écrans. */
  function trancheCreance(jours, t) { return jours <= t.courte ? 'moins30' : (jours <= t.longue ? '30a90' : 'plus90'); }
  /** Les trois libellés des tranches, tirés des bornes lues (jamais « 30 » ou « 90 » écrits dans un écran). */
  function libellesTranches(t) {
    return { moins30: t.courte + ' jours ou moins', '30a90': 'De ' + (t.courte + 1) + ' à ' + t.longue + ' jours', plus90: 'Au-delà de ' + t.longue + ' jours',
      courts: { moins30: '≤ ' + t.courte + ' j', '30a90': (t.courte + 1) + ' à ' + t.longue + ' j', plus90: '> ' + t.longue + ' j' } };
  }
  /** Le statut d'un lot À LA DATE, selon le préavis lu à cette date : 'perime', 'alerte' (péremption proche) ou 'actif'. Sans date de péremption : le statut écrit. */
  function statutLotALaDate(l, date) {
    if (!l || !l.datePeremption) return l ? l.statut : null;
    var d = dateIso(date);
    var j = Math.round((Date.parse(String(l.datePeremption).slice(0, 10) + 'T00:00:00Z') - Date.parse(d + 'T00:00:00Z')) / 86400000);
    return j < 0 ? 'perime' : (j <= delaiPeremptionALaDate(d) ? 'alerte' : 'actif');
  }

  /* ==========================================================================
   * LES MODALITÉS DE VERSEMENT, DATÉES (lot PAIE-V, Direction, 20/11/2026)
   * --------------------------------------------------------------------------
   * Un patient règle sa part en plusieurs versements, de modes différents. Les TYPES de versement, les MODALITÉS (espèces, mobile money, TPE) et les OPÉRATEURS de mobile money
   * sont des paramètres de clinique en base, jamais des constantes : une collection, `modalitesVersement`, UNE FICHE PAR VERSION (jamais réécrite), qui porte sa `famille` (`type`,
   * `modalite`, `operateur`), son `code`, son `libelle`, `actif` (vrai ou faux) et sa `dateEffet` (`null` : depuis toujours, le défaut semé). La version en vigueur à une date est celle
   * de la plus grande date d'effet qui ne la dépasse pas. ARCHIVER un code pose une version `actif: false` à une date : il n'est plus proposé à la saisie, il reste lisible sur les pièces
   * passées (RG-14, rien ne se supprime). Une modalité porte son compte comptable (`compte`) et ce qu'elle exige (`exigeReference`, `exigeOperateur`). Réglage de BRANCHE : posé à la mère,
   * il voyage aux fileuls, jamais aux téléphones. Régler est un geste réservé de la fiche RBAC (`regler_modalites_versement`). Défauts : PROPOSITION À VALIDER par la Direction.
   * ======================================================================== */
  var SOURCE_MODALITES_VERSEMENT = 'Proposition à valider : réponses de la Direction du 20/11/2026 (DECISIONS-A-VALIDER, section BI)';
  var FAMILLES_VERSEMENT = ['type', 'modalite', 'operateur'];
  var MODALITES_VERSEMENT_SEMENCE = [
    { famille: 'type', code: 'acompte', libelle: 'Acompte' },
    { famille: 'type', code: 'solde', libelle: 'Solde' },
    { famille: 'modalite', code: 'especes', libelle: 'Espèces', compte: '571000', compteLibelle: 'Caisse', exigeReference: false, exigeOperateur: false },
    { famille: 'modalite', code: 'mobile_money', libelle: 'Mobile money', compte: '521000', compteLibelle: 'Banques et mobile money', exigeReference: true, exigeOperateur: true },
    { famille: 'modalite', code: 'tpe', libelle: 'TPE (carte bancaire)', compte: '521000', compteLibelle: 'Banques et mobile money', exigeReference: false, exigeOperateur: false },
    { famille: 'operateur', code: 'mtn', libelle: 'MTN Mobile Money' },
    { famille: 'operateur', code: 'moov', libelle: 'Moov Money' },
    { famille: 'operateur', code: 'celtiis', libelle: 'Celtiis Cash' },
  ];
  function semenceModalitesVersement() {
    return MODALITES_VERSEMENT_SEMENCE.map(function (d, i) {
      return Object.assign({ id: 'MVS-' + C.pad(i + 1, 3), statut: 'actif', actif: true, dateEffet: null, source: SOURCE_MODALITES_VERSEMENT, motif: 'Défaut semé',
        creeLe: '2026-11-20', creePar: 'Semence du socle' }, d);
    });
  }
  /** Les fiches (toutes versions) d'une famille, de la plus ancienne à la plus récente ; les archivées de la collection (annulation d'une version à venir) n'y sont pas. */
  function versionsModalitesVersement(famille) {
    var rows = magasinPret() ? lireCollection('modalitesVersement') : [];
    if (!rows.length) rows = semenceModalitesVersement();
    return rows.filter(function (r) { return r.statut !== 'archive' && (!famille || r.famille === famille); }).sort(function (a, b) {
      return String(a.dateEffet || '').localeCompare(String(b.dateEffet || '')) || String(a.creeLe || '').localeCompare(String(b.creeLe || '')) || String(a.id).localeCompare(String(b.id));
    });
  }
  /** La version d'un code EN VIGUEUR à une date (même archivée : `actif` dit si elle est proposée) ; null si le code n'a aucune version à cette date. */
  function modaliteVersementALaDate(famille, code, date) {
    var d = dateIso(date), v = null;
    versionsModalitesVersement(famille).forEach(function (r) { if (r.code === code && (!r.dateEffet || String(r.dateEffet).slice(0, 10) <= d)) v = r; });
    return v;
  }
  /** Les codes PROPOSÉS à la saisie à une date (version en vigueur `actif`), dans l'ordre de la semence puis de création. */
  function modalitesVersementActives(famille, date) {
    var vus = {}, out = [];
    versionsModalitesVersement(famille).forEach(function (r) { if (!vus[r.code]) { vus[r.code] = true; var v = modaliteVersementALaDate(famille, r.code, date); if (v && v.actif !== false) out.push(v); } });
    return out;
  }
  /** Le libellé d'un code À LA DATE de la pièce (une pièce passée lit sa modalité même archivée depuis) ; le code lui-même si le code est inconnu. */
  function libelleModaliteVersement(famille, code, date) {
    var v = modaliteVersementALaDate(famille, code, date) || versionsModalitesVersement(famille).filter(function (r) { return r.code === code; })[0];
    return v ? v.libelle : (code || '');
  }

  /* ==========================================================================
   * LE PLAN ANNUEL DE TRAVAIL (lot PTA, 16/11/2026 ; Direction : « rien ne doit rester en dur »)
   * --------------------------------------------------------------------------
   * Les axes et les états d'avancement sont des RÉFÉRENTIELS EN BASE (`referentielsPlan`, défauts semés). Un état porte une NATURE (`planifiee`, `en_cours`, `realisee`) : c'est
   * ce que les règles lisent (« une action réalisée n'alerte pas »), jamais un libellé. Les règles pures (trimestres de l'exercice, bornes du pourcentage, indicateur, totaux,
   * retard) vivent ici ; le moteur qui écrit et refuse (adoption, version datée, reconduction) est dans `parcours.js` (`SIGH.planAnnuel`). Vecteurs : `build/vecteurs-plan-annuel.js`.
   * ======================================================================== */
  var PLAN_ETATS_SEMENCE = [
    { code: 'planifiee', libelle: 'Planifiée', nature: 'planifiee', ton: 'warning' },
    { code: 'en_cours', libelle: 'En cours', nature: 'en_cours', ton: 'info' },
    { code: 'realisee', libelle: 'Réalisée', nature: 'realisee', ton: 'success' },
  ];
  var PLAN_AXES_SEMENCE = [
    ['digitalisation', 'Digitalisation'], ['formation', 'Formation'], ['logistique', 'Logistique'], ['partenariats', 'Partenariats'], ['sante_publique', 'Santé publique'],
    ['investissement', 'Investissement'], ['qualite', 'Qualité'], ['ressources_humaines', 'Ressources humaines'], ['finance', 'Finance'],
  ];
  function semenceReferentielsPlan() {
    var n = 0, out = [];
    PLAN_AXES_SEMENCE.forEach(function (a, i) {
      out.push({ id: 'RFP-' + C.pad(++n, 3), statut: 'actif', type: 'axe', code: a[0], libelle: a[1], ordre: i + 1, creeLe: '2026-11-16', creePar: 'Semence du socle' });
    });
    PLAN_ETATS_SEMENCE.forEach(function (e, i) {
      out.push({ id: 'RFP-' + C.pad(++n, 3), statut: 'actif', type: 'etat', code: e.code, libelle: e.libelle, nature: e.nature, ton: e.ton, ordre: i + 1, creeLe: '2026-11-16', creePar: 'Semence du socle' });
    });
    return out;
  }
  /** Les fiches d'un référentiel du plan (`axe` ou `etat`), triées par ordre ; la semence si le magasin n'est pas prêt ou n'en porte aucune. */
  function planReferentiel(type) {
    var rows = magasinPret() ? lireCollection('referentielsPlan').filter(function (r) { return r.type === type && r.statut !== 'archive'; }) : [];
    if (!rows.length) rows = semenceReferentielsPlan().filter(function (r) { return r.type === type; });
    return rows.slice().sort(function (a, b) { return (Number(a.ordre) || 0) - (Number(b.ordre) || 0) || String(a.code).localeCompare(String(b.code)); });
  }
  function planEtat(code) { return planReferentiel('etat').filter(function (e) { return e.code === code; })[0] || null; }
  function planAxe(code) { return planReferentiel('axe').filter(function (e) { return e.code === code; })[0] || null; }
  /** La NATURE d'un état d'avancement (`planifiee`, `en_cours`, `realisee`) ; `null` si l'état est inconnu (jamais « réalisée » par défaut). */
  function planNature(codeEtat) { var e = planEtat(codeEtat); return e ? e.nature : null; }
  /** Le dernier jour du trimestre `q` (1 à 4) d'un exercice qui commence le `debutIso` (AAAA-MM-JJ) : trois mois par trimestre, le premier jour de l'exercice faisant foi. `null` si illisible. */
  function planFinTrimestre(debutIso, q) {
    var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(debutIso || ''));
    q = Number(q);
    if (!m || !(q >= 1 && q <= 4)) return null;
    var fin = new Date(Date.UTC(Number(m[1]), Number(m[2]) - 1 + 3 * q, Number(m[3])) - 86400000);
    return fin.toISOString().slice(0, 10);
  }
  /** Le pourcentage d'avancement : un NOMBRE de 0 à 100 ; `{ ok, valeur }` (valeur `null` si non renseigné, jamais 0 par défaut) ou `{ ok: false, code }`. */
  function planPourcentage(v) {
    if (v === undefined || v === null || v === '') return { ok: true, valeur: null };
    var n = Number(v);
    if (!isFinite(n) || n < 0 || n > 100) return { ok: false, code: 'POURCENTAGE_HORS_BORNES' };
    return { ok: true, valeur: n };
  }
  /** Le nombre d'un champ budgétaire ou d'indicateur : `null` si non renseigné ; `undefined` si invalide (négatif ou non numérique). */
  function planNombre(v) {
    if (v === undefined || v === null || v === '') return null;
    var n = Number(v);
    return isFinite(n) && n >= 0 ? n : undefined;
  }
  /** L'atteinte d'un indicateur de résultat : valeur atteinte / cible, en pour cent (non borné : une cible dépassée se voit). « Non calculable » (cible absente ou nulle, valeur absente) n'est PAS zéro. */
  function planAtteinteIndicateur(a) {
    var cible = planNombre(a && a.cible), val = planNombre(a && a.valeurAtteinte);
    if (cible === null || cible === undefined || cible === 0) return { calculable: false, motif: 'cible non définie' };
    if (val === null || val === undefined) return { calculable: false, motif: 'valeur atteinte non renseignée' };
    return { calculable: true, pct: Math.round(val / cible * 1000) / 10 };
  }
  /** Les totaux CALCULÉS d'une liste d'actions (jamais fournis) : budget prévu et réalisé sur les actions qui les portent, écart seulement si les deux sommes existent, pourcentage moyen des actions qui en portent un. */
  function planTotaux(actions) {
    var t = { nb: actions.length, prevu: null, realise: null, nbSansPrevu: 0, nbSansRealise: 0, ecart: null, tauxMoyen: null, nbSansTaux: 0, parNature: { planifiee: 0, en_cours: 0, realisee: 0, inconnue: 0 } };
    var somTaux = 0, nTaux = 0;
    actions.forEach(function (a) {
      var p = planNombre(a.budgetPrevu), r = planNombre(a.budgetRealise);
      if (p === null || p === undefined) t.nbSansPrevu++; else t.prevu = (t.prevu || 0) + p;
      if (r === null || r === undefined) t.nbSansRealise++; else t.realise = (t.realise || 0) + r;
      var tx = planPourcentage(a.tauxAvancement);
      if (tx.ok && tx.valeur !== null) { somTaux += tx.valeur; nTaux++; } else t.nbSansTaux++;
      var nat = planNature(a.avancement) || 'inconnue';
      t.parNature[nat] = (t.parNature[nat] || 0) + 1;
    });
    if (t.prevu !== null && t.realise !== null) t.ecart = t.prevu - t.realise;
    if (nTaux) t.tauxMoyen = Math.round(somTaux / nTaux * 10) / 10;
    return t;
  }
  /** L'alerte de retard d'UNE action à une date : non réalisée, et le dernier jour de son trimestre de fin (plus la tolérance lue en base) est passé. Dérivée : elle retombe quand l'état devient réalisé ou que la fin est replanifiée. */
  function planRetard(a, debutExercice, auj, graceJours) {
    var nature = planNature(a && a.avancement);
    if (!a || nature === null || nature === 'realisee') return { enRetard: false, motif: nature === 'realisee' ? 'realisee' : 'etat_inconnu' };
    var fin = planFinTrimestre(debutExercice, a.trimestreFin);
    if (!fin) return { enRetard: false, motif: 'trimestre_illisible' };
    var limite = new Date(Date.parse(fin + 'T00:00:00Z') + (Number(graceJours) || 0) * 86400000).toISOString().slice(0, 10);
    var jour = dateIso(auj);
    if (jour <= limite) return { enRetard: false, motif: 'dans_les_delais', finTrimestre: fin, limite: limite };
    return { enRetard: true, finTrimestre: fin, limite: limite, jours: Math.round((Date.parse(jour + 'T00:00:00Z') - Date.parse(fin + 'T00:00:00Z')) / 86400000) };
  }

  /* ==========================================================================
   * VALORISATION DES SORTIES DE STOCK
   * --------------------------------------------------------------------------
   * Annotation manuscrite de la réunion du 30/12/2024 : « Paramétrer pour que
   * les produits sortent au Prix de Vente et non au CUMP ». Le mot compte —
   * la Direction demande un PARAMÈTRE, pas une règle figée.
   *
   * Ce que cela change aujourd'hui : rien, ou presque. RG-02 impose que les
   * médicaments soient facturés au prix d'achat, sans marge ; le prix de vente
   * égale donc le prix d'achat, lui-même arrondi du CUMP. Sur les 184 articles
   * de l'inventaire initial, l'écart entre les deux valorisations est de
   * 1 015 FCFA au total — un effet d'arrondi, pas une différence de méthode.
   *
   * Ce que cela changera : le jour où une marge sera appliquée à un article
   * hors médicament — le cahier de charge le permet, sur validation tracée de
   * la Direction — les deux valorisations divergeront réellement. Le paramètre
   * décide alors si la marge est reconnue à la sortie de stock (prix de vente)
   * ou seulement à la facturation (CUMP).
   * ======================================================================== */
  var PARAM_STOCK = {
    valorisationSortie: 'prixVente',
    options: [
      {
        id: 'prixVente', label: 'Prix de vente',
        note: 'Valeur de sortie = prix de vente de l’article. Demandé par la Direction ; '
          + 'la marge éventuelle est reconnue dès la sortie de stock.',
      },
      {
        id: 'cump', label: 'Coût unitaire moyen pondéré (CUMP)',
        note: 'Valeur de sortie = coût moyen d’acquisition. Méthode comptable classique ; '
          + 'la marge n’apparaît qu’à la facturation.',
      },
    ],
    source: 'Annotation manuscrite — réunion du 30/12/2024',
    ecartConstate: 1015,
    note: 'Tant que RG-02 s’applique (médicaments au prix d’achat, sans marge), les deux méthodes '
      + 'donnent le même résultat à l’arrondi près.',
  };

  /* ==========================================================================
   * GROUPES ET FAMILLES D'ARTICLES
   * --------------------------------------------------------------------------
   * Les FAMILLES existent dans le document source : l'inventaire initial « Grand
   * Stock » classe ses 184 articles en sept catégories. Les GROUPES, eux, ne
   * figurent dans aucun document — ils sont ici une lecture à deux niveaux de
   * cette classification, proposée à la Direction et non déduite d'une source.
   * D'où le drapeau aConfirmer, que les écrans affichent.
   * ======================================================================== */
  var FAMILLES_ARTICLES = [
    { id: 'medicament', label: 'Médicaments', groupe: 'pharmacie' },
    { id: 'conso_medical', label: 'Consommables médicaux', groupe: 'pharmacie' },
    { id: 'reactif', label: 'Réactifs de laboratoire', groupe: 'laboratoire' },
    { id: 'conso_labo', label: 'Consommables de laboratoire', groupe: 'laboratoire' },
    { id: 'petit_materiel', label: 'Petit matériel médical', groupe: 'equipement' },
    { id: 'entretien', label: 'Produits d’entretien', groupe: 'logistique' },
    { id: 'fourniture', label: 'Fournitures de bureau', groupe: 'logistique' },
  ];

  /* --------------------------------------------------------------------------
   * GROUPES DE PRESTATION — pour les points de vente
   * --------------------------------------------------------------------------
   * « Le point pour un groupe d'articles choisis : groupe de soins, groupe
   * d'analyse. » Les lignes de facture portent leur categorie ; le groupe les
   * coiffe. « Soins » n'est pas une catégorie, c'est une famille de catégories
   * — la consultation et l'acte s'y rangent ensemble parce que c'est ainsi que
   * la clinique compte son activité de soins.
   *
   * L'hospitalisation reste à part : c'est une durée facturée, pas un acte, et
   * la fondre dans les soins rendrait le prix de journée incomparable d'un mois
   * à l'autre.
   * ----------------------------------------------------------------------- */
  /* --------------------------------------------------------------------------
   * CATÉGORIES DE DÉPENSES — la lecture de GESTION
   * --------------------------------------------------------------------------
   * À ne pas confondre avec le compte de charge SYSCOHADA, qui est la lecture
   * COMPTABLE. Le même achat de gants est « 604100 Matières consommables »
   * pour le comptable et « Consommables médicaux » pour la Directrice. Fondre
   * les deux obligerait l'un à lire la langue de l'autre.
   *
   * Les comptes proposés par défaut viennent du plan comptable réel de la
   * clinique : ce sont les comptes qu'elle mouvemente déjà.
   * ----------------------------------------------------------------------- */
  /* --------------------------------------------------------------------------
   * SOLDES INTERMÉDIAIRES DE GESTION — la cascade SYSCOHADA
   * --------------------------------------------------------------------------
   * Le compte de résultat ne s'écrit pas d'un bloc : il se construit par
   * soldes successifs, chacun répondant à une question et retranchant au
   * précédent. C'est cette cascade qui dit D'OÙ vient le résultat, et pas
   * seulement combien il vaut.
   *
   * Le rattachement se fait par PRÉFIXE DE COMPTE : c'est la seule règle
   * stable, et elle survit à l'ajout d'un compte au plan.
   * ----------------------------------------------------------------------- */
  var RUBRIQUES_RESULTAT = [
    { id: 'ventes_march', label: 'Ventes de marchandises', sens: 'produit',
      prefixes: ['701'], sig: 'marge',
      note: 'Médicaments et consommables revendus. RG-02 les facture au prix d’achat : '
        + 'la marge commerciale doit être nulle ou quasi nulle.' },
    { id: 'achats_march', label: 'Achats de marchandises', sens: 'charge',
      prefixes: ['601', '6032'], sig: 'marge' },
    { id: 'production', label: 'Prestations de services', sens: 'produit',
      prefixes: ['706', '702', '704', '707'], sig: 'valeurAjoutee',
      note: 'Consultations, analyses, actes, hospitalisation : le cœur de l’activité.' },
    { id: 'consommations', label: 'Consommations intermédiaires', sens: 'charge',
      prefixes: ['602', '604', '605', '608', '61', '62', '63'], sig: 'valeurAjoutee',
      note: 'Réactifs, eau, électricité, entretien, honoraires, frais bancaires — '
        + 'tout ce que la clinique achète pour travailler.' },
    { id: 'impots', label: 'Impôts et taxes', sens: 'charge',
      prefixes: ['64'], sig: 'ebe' },
    { id: 'personnel', label: 'Charges de personnel', sens: 'charge',
      prefixes: ['66'], sig: 'ebe',
      note: 'Salaires bruts et charges sociales patronales.' },
    { id: 'dotations', label: 'Dotations aux amortissements', sens: 'charge',
      prefixes: ['68'], sig: 'exploitation' },
    { id: 'autres_charges', label: 'Autres charges d’exploitation', sens: 'charge',
      prefixes: ['65'], sig: 'exploitation' },
    { id: 'produits_fin', label: 'Produits financiers', sens: 'produit',
      prefixes: ['77'], sig: 'financier' },
    { id: 'charges_fin', label: 'Charges financières', sens: 'charge',
      prefixes: ['67'], sig: 'financier',
      note: 'Intérêts d’emprunt. Ils sont ICI et non dans l’exploitation : les y mettre '
        + 'ferait juger l’activité sur des choix de financement.' },
    { id: 'impot_societes', label: 'Impôt sur le résultat', sens: 'charge',
      prefixes: ['89'], sig: 'net' },
  ];

  /* --------------------------------------------------------------------------
   * NATURE FIXE OU VARIABLE — un JUGEMENT, pas une donnée
   * --------------------------------------------------------------------------
   * Aucun plan comptable ne porte cette distinction : elle relève de l'analyse
   * de gestion. La proposition ci-dessous est celle qu'un comptable ferait
   * pour une clinique, et l'écran la présente COMME UNE PROPOSITION, modifiable
   * compte par compte. La cacher donnerait un seuil de rentabilité qui a l'air
   * d'un fait alors qu'il dépend d'un choix.
   * ----------------------------------------------------------------------- */
  var NATURE_CHARGE = {
    /* Variables : elles suivent l'activité. Une consultation de plus, c'est
       des gants de plus. */
    '601': 'variable', '602': 'variable', '603': 'variable', '604': 'variable',
    '608': 'variable', '612': 'variable',
    /* Fixes : elles tombent qu'on travaille ou non. */
    '605': 'fixe', '616': 'fixe', '618': 'fixe', '622': 'fixe', '624': 'fixe',
    '625': 'fixe', '627': 'fixe', '628': 'fixe', '631': 'fixe', '632': 'fixe',
    '634': 'fixe', '635': 'fixe', '637': 'fixe', '638': 'fixe',
    '64': 'fixe', '65': 'fixe', '66': 'fixe', '67': 'fixe', '68': 'fixe',
  };
  NATURE_CHARGE.aValider = true;
  NATURE_CHARGE.note = 'Répartition PROPOSÉE par défaut. Elle relève de l’analyse de gestion, '
    + 'non du plan comptable, et se corrige compte par compte.';

  /** La rubrique d'un compte, par préfixe — la seule règle qui survive à
      l'ajout d'un compte au plan. */
  function rubriqueDuCompte(num) {
    var n = String(num || '');
    var trouvee = null, longueur = -1;
    RUBRIQUES_RESULTAT.forEach(function (r) {
      r.prefixes.forEach(function (p) {
        if (n.indexOf(p) === 0 && p.length > longueur) { trouvee = r; longueur = p.length; }
      });
    });
    return trouvee;
  }

  /** Fixe ou variable — le préfixe le plus long l'emporte. */
  function natureCharge(num) {
    var n = String(num || '');
    var val = null, longueur = -1;
    Object.keys(NATURE_CHARGE).forEach(function (p) {
      if (typeof NATURE_CHARGE[p] !== 'string') return;
      if (n.indexOf(p) === 0 && p.length > longueur) { val = NATURE_CHARGE[p]; longueur = p.length; }
    });
    return val || 'fixe';
  }

  var CATEGORIES_DEPENSE = [
    { id: 'medical', label: 'Consommables et produits médicaux', icone: 'pill',
      comptes: ['601100', '604100', '605600'] },
    { id: 'fonctionnement', label: 'Fonctionnement courant', icone: 'building-2',
      comptes: ['604300', '604700', '605100', '605200', '605400'] },
    { id: 'logistique', label: 'Logistique et transport', icone: 'truck',
      comptes: ['604200', '612000', '616000', '618100', '618300'] },
    { id: 'entretien', label: 'Entretien, réparations et maintenance', icone: 'wrench',
      comptes: ['604410', '604420', '604430', '624100', '624200', '624300'] },
    { id: 'personnel', label: 'Personnel et prestations externes', icone: 'users-round',
      comptes: ['637100', '632400', '632700', '638400'] },
    { id: 'fiscal', label: 'Impôts, taxes et frais bancaires', icone: 'landmark',
      comptes: ['631810', '631820', '631830', '641200', '646200', '646800'] },
    { id: 'divers', label: 'Charges diverses', icone: 'circle-ellipsis',
      comptes: ['638300', '638900', '658200', '658800'] },
  ];

  /** Catégories documentaires de la GED (CDCT §10.12). Vivent ici et non dans
      ged.js : le peuplement du socle et l'écran GED lisent la même liste. */
  var GED_CATEGORIES = [
    { id: 'ordonnance', label: 'Ordonnances', rattachement: 'Patient', icon: 'file-text' },
    { id: 'resultat', label: 'Résultats de laboratoire', rattachement: 'Patient', icon: 'flask-conical' },
    { id: 'rapport', label: 'Rapports médicaux', rattachement: 'Patient', icon: 'stethoscope' },
    { id: 'facture_patient', label: 'Factures patients', rattachement: 'Patient', icon: 'receipt' },
    { id: 'bon_commande', label: 'Bons de commande', rattachement: 'Fournisseur', icon: 'truck' },
    { id: 'bon_livraison', label: 'Bons de livraison', rattachement: 'Fournisseur', icon: 'package-check' },
    { id: 'facture_fournisseur', label: 'Factures fournisseurs', rattachement: 'Fournisseur', icon: 'file-text' },
    { id: 'contrat', label: 'Contrats RH', rattachement: 'Employé', icon: 'file-signature' },
    { id: 'bulletin', label: 'Bulletins de paie', rattachement: 'Employé', icon: 'banknote' },
    { id: 'courrier', label: 'Courriers administratifs', rattachement: 'Administration', icon: 'mail' },
    { id: 'cloture_exercice', label: 'Clôtures d’exercice', rattachement: 'Administration', icon: 'lock' },
  ];

  /* ==========================================================================
   * GROUPES DE PRESTATION — LES SIX SECTEURS QUI PRODUISENT LA RECETTE
   * --------------------------------------------------------------------------
   * Arrêtés par la Direction le 06/09/2026 : Laboratoire, Pharmacie,
   * Consultation, Échographie, Maternité, Hospitalisation et soins. Ce sont
   * les secteurs porteurs d'activité de la NS 145, et c'est ainsi que la
   * clinique compte : « combien la maternité a-t-elle rapporté ce mois-ci ? »
   * ne se répond pas si l'accouchement est noyé dans « soins et consultations ».
   *
   * Les quatre groupes précédents mêlaient consultation et acte d'un côté,
   * confondaient l'imagerie avec les soins et n'isolaient pas la maternité :
   * trois secteurs sur six étaient invisibles. AUCUN SECTEUR NE MANQUE ici.
   *
   * `secteurs` est le raffinement qui rend la maternité comptable : la
   * catégorie de LIGNE ne la distingue pas (un accouchement est un « acte »
   * comme un pansement), c'est le SECTEUR de l'acte au catalogue qui tranche.
   * ======================================================================== */
  /* --------------------------------------------------------------------------
   * OBJECTIFS ET SEUILS DU PILOTAGE (BFR_TABLEAU.txt, 22/09/2026)
   * --------------------------------------------------------------------------
   * La grille « Objectif fixé / Réel atteint » du document suppose des
   * objectifs. AUCUN DOCUMENT DE CADRAGE N'EN FIXE : ni le cahier des charges,
   * ni le rapport de cadrage, ni la liasse déposée ne portent de cible de DSO,
   * de taux d'occupation ou de rotation des stocks. Les valeurs ci-dessous
   * sont donc des PROPOSITIONS — les deux seules que le document lui-même
   * cite en exemple (DSO > 45 jours, créance assureur > 60 jours) sont
   * marquées comme telles, le reste est déduit de l'exercice 2025.
   *
   * Elles partent `aValider: true` et vivent dans la collection
   * `objectifsPilotage`, où la Direction les corrige. Les afficher comme des
   * cibles arrêtées ferait juger un poste sur un chiffre que personne n'a
   * décidé — et c'est un objectif chiffré, donc quelque chose qui se retrouve
   * dans une évaluation.
   *
   * `sens` dit de quel côté se trouve la réussite : un DSO se veut BAS, un
   * taux d'occupation HAUT. Sans lui, un tableau colorerait en rouge un
   * indicateur excellent.
   * ------------------------------------------------------------------------ */
  var OBJECTIFS_PILOTAGE = [
    { id: 'dso', axe: 'tresorerie', label: 'DSO — délai moyen de règlement client / assureur',
      unite: 'jours', cible: 45, alerte: 60, sens: 'bas', aValider: true,
      source: 'BFR_TABLEAU.txt — « seuil d’alerte en cas de dépassement (ex : > 45 jours) »',
      aide: 'Créances rapportées au chiffre d’affaires de la période, ramenées en jours.' },
    { id: 'creance_agee', axe: 'tresorerie', label: 'Ancienneté maximale d’une créance assureur',
      unite: 'jours', cible: 60, alerte: 90, sens: 'bas', aValider: true,
      source: 'BFR_TABLEAU.txt — « facture d’assurance impayée > 60 jours »',
      aide: 'Au-delà, la compagnie est relancée et la Direction alertée.' },
    { id: 'bfr_jours', axe: 'tresorerie', label: 'BFR exprimé en jours de chiffre d’affaires',
      unite: 'jours', cible: 60, alerte: 90, sens: 'bas', aValider: true,
      source: 'Proposition — aucun document ne fixe de cible de BFR',
      aide: 'Le besoin de financement du cycle d’exploitation, ramené en jours d’activité.' },
    { id: 'occupation_lits', axe: 'activite', label: 'Taux d’occupation des lits',
      unite: '%', cible: 70, alerte: 40, sens: 'haut', aValider: true,
      source: 'Proposition — à arbitrer par la Direction médicale',
      aide: 'Admissions en cours rapportées au nombre de lits installés.' },
    { id: 'rotation_stock', axe: 'logistique', label: 'Rotation annuelle du stock',
      unite: 'tours', cible: 6, alerte: 3, sens: 'haut', aValider: true,
      source: 'Proposition — déduite des sorties de l’exercice',
      aide: 'Sorties valorisées de la période, rapportées au stock détenu.' },
    { id: 'couverture_stock', axe: 'logistique', label: 'Couverture du stock',
      unite: 'jours', cible: 60, alerte: 120, sens: 'bas', aValider: true,
      source: 'Proposition — le document demande de « prévenir les risques de péremption ou de rupture »',
      aide: 'Nombre de jours de consommation que le stock détenu permet de tenir.' },
    { id: 'delai_transmission', axe: 'administratif', label: 'Délai de transmission des pièces assureur',
      unite: 'jours', cible: 15, alerte: 30, sens: 'bas', aValider: true,
      source: 'Proposition — « suivi du délai de codage, de facturation et de transmission »',
      aide: 'Jours écoulés entre la fin de la période couverte et l’émission de la facture mère.' },
    { id: 'facturation_normalisee', axe: 'administratif', label: 'Factures normalisées MECeF',
      unite: '%', cible: 95, alerte: 80, sens: 'haut', aValider: true,
      source: 'Proposition — obligation de normalisation fiscale',
      aide: 'Part des pièces dont la normalisation MECeF est validée.' },
  ];

  var AXES_PILOTAGE = [
    { id: 'tresorerie', label: 'Trésorerie & BFR', icone: 'wallet' },
    { id: 'activite', label: 'Activité clinique', icone: 'bed-double' },
    { id: 'logistique', label: 'Logistique & pharmacie', icone: 'package' },
    { id: 'administratif', label: 'Performance administrative', icone: 'file-check-2' },
  ];

  var GROUPES_PRESTATION = [
    { id: 'laboratoire', label: 'Laboratoire', categories: ['analyse'], icone: 'flask-conical' },
    { id: 'pharmacie', label: 'Pharmacie', categories: ['medicament'], icone: 'pill' },
    { id: 'consultation', label: 'Consultation', categories: ['consultation'], icone: 'stethoscope' },
    { id: 'echographie', label: 'Imagerie médicale', categories: ['imagerie'], icone: 'scan-line',
      secteurs: ['Imagerie médicale'] },
    { id: 'maternite', label: 'Maternité', categories: [], icone: 'baby',
      secteurs: ['Maternité', 'Gynéco-obstétrique'] },
    { id: 'hospitalisation', label: 'Hospitalisation et soins', categories: ['hospitalisation', 'acte'],
      icone: 'bed-double' },
  ];

  /* --------------------------------------------------------------------------
   * LE VOCABULAIRE DES SECTEURS — UNE SEULE NOMENCLATURE
   * --------------------------------------------------------------------------
   * Les mêmes services se nommaient différemment d'un écran à l'autre :
   * « Imagerie / Échographie » au plan analytique, « Imagerie médicale » au
   * catalogue des actes, « bloc » à l'origine d'une prescription, « Soins et
   * observation » aux secteurs NS 145. Comparer deux tableaux devenait un
   * exercice de traduction.
   *
   * Cette fabrique ramène TOUTE clé — secteur d'acte, centre de coûts, origine
   * de prescription — à l'un des SIX libellés arrêtés. Elle rend `null` pour
   * ce qui n'est pas un secteur productif (direction, entretien, ambulance) :
   * un support n'est pas un secteur, et le forcer dans l'un d'eux fabriquerait
   * une recette là où il n'y a qu'une charge.
   * ------------------------------------------------------------------------ */
  var SECTEURS_RECETTE = GROUPES_PRESTATION.map(function (g) { return g.label; });

  function secteurNormalise(cle) {
    var k = String(cle == null ? '' : cle).toLowerCase()
      .normalize('NFD').replace(/[̀-ͯ]/g, '');
    if (!k) return null;
    if (/labo/.test(k)) return 'Laboratoire';
    if (/pharma|dispensation|medicament/.test(k)) return 'Pharmacie';
    if (/maternit|obstetr|gyneco|accouch|cpn|pf\b/.test(k)) return 'Maternité';
    if (/imagerie|echograph|radio|ecg|scanner|irm|mammo/.test(k)) return 'Imagerie médicale';
    if (/consultation|medecine|accueil/.test(k)) return 'Consultation';
    if (/hospit|observation|soins|chirurgie|bloc|urgence/.test(k)) return 'Hospitalisation et soins';
    return null;
  }

  /** Le groupe de prestation portant ce libellé de secteur. */
  function groupeDuSecteur(cle) {
    var lib = secteurNormalise(cle);
    if (!lib) return null;
    return GROUPES_PRESTATION.filter(function (g) { return g.label === lib; })[0] || null;
  }

  var CATEGORIES_LIGNE = [
    { id: 'consultation', label: 'Consultation' },
    { id: 'acte', label: 'Acte / soin' },
    { id: 'analyse', label: 'Analyse' },
    { id: 'medicament', label: 'Médicament' },
    { id: 'hospitalisation', label: 'Hospitalisation' },
  ];

  /**
   * Le groupe d'une ligne de facture.
   *
   * `groupePrestation(categorie)` continue de répondre sur la seule catégorie —
   * les appelants anciens n'ont rien à changer. Passer la LIGNE en second
   * argument permet le raffinement par secteur : un accouchement et un
   * pansement sont tous deux des « actes », et seul le catalogue sait que le
   * premier relève de la maternité.
   *
   * Le catalogue est lu au MAGASIN et non à la semence : c'est la collection
   * `actes` qui fait foi depuis la phase 1 (D.ACTES n'en est que la semence).
   * La lecture est différée et protégée — data.js se charge avant store.js,
   * et cette fonction s'appelle bien plus tard.
   */
  function secteurDeLigne(ligne) {
    if (!ligne) return null;
    if (ligne.secteur) return ligne.secteur;
    if (!ligne.acteCode) return null;
    try {
      var actes = window.SIGH.store.collection('actes').all();
      for (var i = 0; i < actes.length; i++) {
        if (actes[i].code === ligne.acteCode) return actes[i].secteur || null;
      }
    } catch (e) { /* magasin indisponible : on s'en tient à la catégorie */ }
    return null;
  }

  function groupePrestation(categorie, ligne) {
    var secteur = secteurDeLigne(ligne);
    if (secteur) {
      var parSecteur = GROUPES_PRESTATION.filter(function (g) {
        return (g.secteurs || []).indexOf(secteur) >= 0;
      })[0];
      if (parSecteur) return parSecteur;
    }
    return GROUPES_PRESTATION.filter(function (g) {
      return g.categories.indexOf(categorie) >= 0;
    })[0] || null;
  }
  function libelleCategorieLigne(id) {
    var c = CATEGORIES_LIGNE.filter(function (x) { return x.id === id; })[0];
    return c ? c.label : (id || 'Autre');
  }

  var GROUPES_ARTICLES = [
    { id: 'pharmacie', label: 'Pharmacie et consommables de soins' },
    { id: 'laboratoire', label: 'Laboratoire' },
    { id: 'equipement', label: 'Équipement et petit matériel' },
    { id: 'logistique', label: 'Logistique et fonctionnement' },
  ];
  /* CONFIRMÉS par la Direction le 01/09/2026 (vague 49 — passage des
     validations en attente) : les quatre groupes cessent d'être une
     proposition. La note d'origine reste ci-dessus : elle documente qu'ils
     ne venaient d'aucun document avant cette décision. */
  GROUPES_ARTICLES.aConfirmer = false;
  GROUPES_ARTICLES.confirmesLe = '2026-09-01';
  GROUPES_ARTICLES.confirmesPar = 'Direction';
  GROUPES_ARTICLES.source = 'Regroupement proposé à partir des sept catégories de l’inventaire initial — à valider par la Direction';

  function familleDe(categorie) {
    return FAMILLES_ARTICLES.filter(function (f) { return f.id === categorie; })[0] || null;
  }
  function groupeDe(categorie) {
    var f = familleDe(categorie);
    if (!f) return null;
    return GROUPES_ARTICLES.filter(function (g) { return g.id === f.groupe; })[0] || null;
  }

  /** Catalogue des états imprimables — CDCT §21 + draf1 « Bibliothèque des États ». */
  var CATALOGUE_ETATS = [
    { domaine: 'Patients / Soins', etats: ['Carte patient', 'Fiche patient', 'Historique médical', 'Parcours de soins', 'Compte rendu de consultation', 'Ordonnance', 'Certificat médical', 'Bon d’examen'] },
    { domaine: 'Hospitalisation', etats: ['Bon d’admission', 'Feuille de température', 'Feuille de soins', 'Bon de sortie', 'Sortie contre avis médical', 'Rapport d’hospitalisation'] },
    { domaine: 'Maternité & Décès', etats: ['Fiche d’accouchement', 'Acte de naissance', 'Registre des naissances', 'Déclaration de décès', 'Registre des décès'] },
    { domaine: 'Laboratoire', etats: ['Résultat d’analyse', 'Rapport biologique', 'Bon de prélèvement', 'Registre des analyses', 'Bon de demande de sang'] },
    { domaine: 'Stock / Pharmacie', etats: ['Bon d’expression de besoins', 'Bon de commande', 'Bon de livraison', 'Bon de sortie de stock', 'État d’inventaire', 'État des produits périmés', 'État des alertes de stock', 'Étiquettes produits'] },
    { domaine: 'Facturation', etats: ['Facture normalisée MECeF', 'Facture pro-forma', 'Reçu de paiement', 'Avoir', 'État de caisse journalier', 'Historique des paiements'] },
    { domaine: 'Assurances', etats: ['Facture mensuelle par assureur', 'État des créances', 'Lettre de relance', 'État des prises en charge'] },
    { domaine: 'RH', etats: ['Contrat de travail', 'Fiche employé', 'Fiche d’évaluation (NS 131)', 'Planning de garde/permanence', 'État des présences', 'État des congés', 'Notification de sanction'] },
    { domaine: 'Paie', etats: ['Bulletin de paie', 'Fiche de solde mensuelle', 'Journal de paie', 'État des cotisations CNSS', 'État ITS', 'État VPS', 'État des primes'] },
    { domaine: 'Comptabilité', etats: ['Journaux comptables', 'Grand livre', 'Balance générale', 'Balance âgée', 'Tableau d’amortissement', 'État de rapprochement bancaire', 'Bilan', 'Compte de résultat', 'Tableau des flux de trésorerie'] },
    { domaine: 'Administration', etats: ['Registre des courriers', 'Compte rendu de réunion', 'Plan annuel de travail', 'Note de service'] },
    { domaine: 'Pilotage', etats: ['Tableau de bord financier', 'Tableau de bord stock', 'Tableau de bord RH', 'Tableau de bord d’activité', 'Rapport d’activité'] },
    { domaine: 'Sécurité', etats: ['Journal d’audit', 'Liste des comptes utilisateurs et rôles'] },
  ];

  /** Matrice « document collecté → rôle dans le logiciel » (draf1 §2). */
  var SOURCES_VERITE = [
    { document: 'Organigramme de la Clinique NASSIERA TOO', devient: 'Structure organisationnelle + RBAC', module: 'M14 / CFG', ecran: 'cfg-organisation', statut: 'Intégré' },
    { document: 'NS 131/07/DM/DA/CNT/2026', devient: 'Moteur d’évaluation et de sanctions', module: 'M10', ecran: 'm10-evaluations', statut: 'Intégré' },
    { document: 'NS 132/07/DM/DA/CNT/2026', devient: 'Moteur des primes', module: 'M10 / M11', ecran: 'm10-primes', statut: 'Intégré' },
    { document: 'Fiche d’évaluation et de solde (juillet 2026)', devient: 'Modèle d’état imprimable', module: 'M10 / RAP', ecran: 'm10-evaluations', statut: 'Intégré' },
    { document: 'Tarifs des analyses de laboratoire (48)', devient: 'Catalogue laboratoire', module: 'M5', ecran: 'm5-catalogue', statut: 'Intégré — tarifs à confirmer' },
    { document: 'Tarifs des médicaments et accessoires (144)', devient: 'Catalogue tarifaire pharmacie', module: 'M6', ecran: 'cfg-tarifs', statut: 'Intégré — tarifs à confirmer' },
    { document: 'Inventaire « Grand Stock » (reprise)', devient: 'Stock initial — 175 articles repris', module: 'M6', ecran: 'm6-import-grand-stock', statut: 'Intégré' },
    { document: 'Facture fournisseur SoBAPS (BL 26LNA00026)', devient: 'Modèle du workflow achat', module: 'M7', ecran: 'm7-receptions', statut: 'Intégré' },
    { document: 'Bon d’expression de besoins (modèle vierge)', devient: 'Workflow de demande interne', module: 'M7', ecran: 'm7-besoins', statut: 'Intégré' },
    { document: 'Classeur comptable SYSCOHADA', devient: 'Plan comptable + journaux', module: 'M12', ecran: 'm12-plan-comptable', statut: 'Intégré — partiel' },
    { document: 'Compte de résultat mensuel 2025', devient: 'Baseline financière de comparaison', module: 'M12 / M14', ecran: 'm12-etats-financiers', statut: 'À importer' },
    { document: 'Planning de travail des médecins', devient: 'Moteur de planning (garde 24h)', module: 'M10', ecran: 'm10-planning', statut: 'Intégré' },
    { document: 'Planning agents d’entretien et sécurité', devient: 'Moteur de planning RH', module: 'M10', ecran: 'm10-securite-entretien', statut: 'Intégré' },
    { document: 'Liste des 13 compagnies d’assurance', devient: 'Référentiel assureurs', module: 'M9', ecran: 'm9-compagnies', statut: 'Intégré' },
    { document: 'Photographies du site et entête officielle', devient: 'Brand Configuration Center', module: 'CFG', ecran: 'cfg-branding', statut: 'Intégré' },
  ];

  global.SIGH.data = {
    ORGANIGRAMME: ORGANIGRAMME, ORGANIGRAMME_PRECEDENT: ORGANIGRAMME_PRECEDENT, postesDeLaSemence: postesDeLaSemence, FONCTIONS: FONCTIONS,
    PARAM_EVENEMENTS: PARAM_EVENEMENTS,
    OBJECTIFS_PILOTAGE: OBJECTIFS_PILOTAGE, AXES_PILOTAGE: AXES_PILOTAGE,
    PATHOLOGIES: PATHOLOGIES, CHAPITRES_PATHOLOGIE: CHAPITRES_PATHOLOGIE,
    ETATS_RESULTAT: ETATS_RESULTAT, etatResultat: etatResultat, resultatRendu: resultatRendu,
    NS131: NS131, NS132: NS132,
    ASSUREURS: ASSUREURS, ANALYSES: ANALYSES,
    CATEGORIES_PRODUIT: CATEGORIES_PRODUIT, TYPES_STOCK: TYPES_STOCK, TYPES_MOUVEMENT: TYPES_MOUVEMENT,
    FOURNISSEURS: FOURNISSEURS, PLAN_COMPTABLE: PLAN_COMPTABLE, JOURNAUX: JOURNAUX, JOURNAUX_RESERVES: JOURNAUX_RESERVES, CENTRES_COUT: CENTRES_COUT,
    PARAM_FISCAL: PARAM_FISCAL,
    SITUATIONS_AIB: SITUATIONS_AIB,
    BAREME_AIB: BAREME_AIB,
    REGLAGES_AIB: REGLAGES_AIB,
    REGLAGES_AIB_SEMENCE: REGLAGES_AIB_SEMENCE,
    REGLAGES_CLOTURE: REGLAGES_CLOTURE, REGLAGES_CLOTURE_SEMENCE: REGLAGES_CLOTURE_SEMENCE,
    PARAM_PAIE: PARAM_PAIE, TYPES_CHAMBRE: TYPES_CHAMBRE, CHAMBRES: CHAMBRES,
    MODES_PAIEMENT: MODES_PAIEMENT, TYPES_PLANNING: TYPES_PLANNING, SERVICES: SERVICES,
    REGLES_PLANNING: REGLES_PLANNING, regleDe: regleDe,
    GROUPES_SANGUINS: GROUPES_SANGUINS, CATALOGUE_ETATS: CATALOGUE_ETATS, SOURCES_VERITE: SOURCES_VERITE,
    ANTECEDENTS: ANTECEDENTS, ANTECEDENTS_RISQUE: ANTECEDENTS_RISQUE,
    ALLERGIES: ALLERGIES, ACTES_SOINS: ACTES_SOINS,
    UNITES_OBSERVATION: UNITES_OBSERVATION, ORIENTATIONS_OBSERVATION: ORIENTATIONS_OBSERVATION,
    DUREE_OBSERVATION_REFERENCE: DUREE_OBSERVATION_REFERENCE,
    ACTES: ACTES, SECTEURS_ACTIVITE: SECTEURS_ACTIVITE, NS145: NS145,
    NATURES_FACTURE: NATURES_FACTURE, CENTRES_COUTS: CENTRES_COUTS,
    PARAM_STOCK: PARAM_STOCK, FAMILLES_ARTICLES: FAMILLES_ARTICLES, GROUPES_ARTICLES: GROUPES_ARTICLES,
    MODALITES_VERSEMENT_SEMENCE: MODALITES_VERSEMENT_SEMENCE, FAMILLES_VERSEMENT: FAMILLES_VERSEMENT, semenceModalitesVersement: semenceModalitesVersement, versionsModalitesVersement: versionsModalitesVersement,
    modaliteVersementALaDate: modaliteVersementALaDate, modalitesVersementActives: modalitesVersementActives, libelleModaliteVersement: libelleModaliteVersement,
    PARAMETRES_CLINIQUE: PARAMETRES_CLINIQUE, semenceParametresClinique: semenceParametresClinique, definitionParametreClinique: definitionParametreClinique,
    PLAN: { semenceReferentiels: semenceReferentielsPlan, referentiel: planReferentiel, etat: planEtat, axe: planAxe, nature: planNature, finTrimestre: planFinTrimestre, pourcentage: planPourcentage, nombre: planNombre,
      atteinteIndicateur: planAtteinteIndicateur, totaux: planTotaux, retard: planRetard },
    versionsParametreClinique: versionsParametreClinique, parametreCliniqueALaDate: parametreCliniqueALaDate, delaiPeremptionALaDate: delaiPeremptionALaDate,
    tranchesCreancesALaDate: tranchesCreancesALaDate, trancheCreance: trancheCreance, libellesTranches: libellesTranches, statutLotALaDate: statutLotALaDate,
    familleDe: familleDe, groupeDe: groupeDe,
    RUBRIQUES_RESULTAT: RUBRIQUES_RESULTAT, NATURE_CHARGE: NATURE_CHARGE,
    rubriqueDuCompte: rubriqueDuCompte, natureCharge: natureCharge,
    CATEGORIES_DEPENSE: CATEGORIES_DEPENSE, GED_CATEGORIES: GED_CATEGORIES,
    GROUPES_PRESTATION: GROUPES_PRESTATION, CATEGORIES_LIGNE: CATEGORIES_LIGNE,
    groupePrestation: groupePrestation, libelleCategorieLigne: libelleCategorieLigne,
    SECTEURS_RECETTE: SECTEURS_RECETTE, secteurNormalise: secteurNormalise,
    groupeDuSecteur: groupeDuSecteur,
    CALENDRIER_FISCAL: CALENDRIER_FISCAL, MONTANTS_FISCAUX: MONTANTS_FISCAUX,
    semenceObligations: semenceObligations, semenceOrtbParametres: semenceOrtbParametres,
    obligationsALaDate: obligationsALaDate, ortbALaDate: ortbALaDate,
    libelleEcheance: libelleEcheance, DELAIS_FISCAUX_ATTENTE: DELAIS_FISCAUX_ATTENTE, semenceParametresFiscaux: semenceParametresFiscaux,
    versionsParametreFiscal: versionsParametreFiscal, parametreFiscalALaDate: parametreFiscalALaDate,
    delaisFiscauxALaDate: delaisFiscauxALaDate, montantCcibALaDate: montantCcibALaDate,
    CAPACITES: CAPACITES, NATURES_PRESCRIPTION: NATURES_PRESCRIPTION,
    BAREME_REFERENCE: BAREME_REFERENCE, CATEGORIES_GARANTIE: CATEGORIES_GARANTIE, UNITES_PLAFOND: UNITES_PLAFOND,
    SPECIALITES_PRESTATAIRE: SPECIALITES_PRESTATAIRE, DOMAINES_UNITES_LABO: DOMAINES_UNITES_LABO, CATEGORIES_IMMOBILISATION: CATEGORIES_IMMOBILISATION, NATURES_BUDGET: NATURES_BUDGET, COURRIERS: COURRIERS, DOCUMENTS: DOCUMENTS, MOTIFS_COUVERTURE: MOTIFS_COUVERTURE,
  };
})(window);
