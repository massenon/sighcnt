/* =============================================================================
 * MOTEUR DE NOTIFICATION ET D'ALERTE — couche transversale
 * -----------------------------------------------------------------------------
 * PRINCIPE DIRECTEUR : cette couche CONSOMME les événements que le logiciel
 * produit déjà. Elle ne redéfinit aucune règle métier.
 *
 * Concrètement, elle ne décide jamais « si le stock est sous X, alerter ».
 * C'est le module de stock qui a déjà déterminé qu'un article est sous son
 * seuil — seuil que la clinique a fixé, référence par référence. Le moteur se
 * contente de demander : « une situation déjà qualifiée doit-elle produire une
 * notification, pour qui, et sur quels canaux ? »
 *
 * Le jour où la clinique change un seuil, ce fichier n'a rien à changer.
 *
 * QUATRE COUCHES, dans cet ordre :
 *
 *   1. ÉVÉNEMENT MÉTIER  — produit par un module, lu ici sans interprétation ;
 *   2. MOTEUR            — collecte, déduplique, route, priorise ;
 *   3. DISTRIBUTION      — cloche, badge, toast, centre de notifications ;
 *   4. SONORISATION      — canal supplémentaire, jamais un point de défaillance.
 *
 * LE SON EST UN CANAL, PAS UNE LOGIQUE. Aucun module n'appelle `sonner()` :
 * ils émettent leur événement, et le service audio est le SEUL composant qui
 * lit un son. Sans cette règle, chaque module finirait par avoir sa propre
 * politique sonore, et les couper toutes demanderait de les retrouver.
 *
 * DEUX CHOSES QUE LE SON NE DOIT JAMAIS FAIRE :
 *   · porter une donnée médicale — le son est générique, le détail reste dans
 *     l'application, derrière les permissions existantes ;
 *   · bloquer quoi que ce soit — audio absent, refusé ou coupé, l'alerte
 *     visuelle demeure entière.
 * ========================================================================== */
(function (global) {
  'use strict';
  var C = global.SIGH.core, S = global.SIGH.store, N = global.SIGH.nav, D = global.SIGH.data;

  /* ==========================================================================
   * PARAMÈTRES DE L'UTILISATEUR — ils gouvernent le CANAL, jamais la règle
   * --------------------------------------------------------------------------
   * Couper le son ne coupe pas l'alerte : la cloche, le badge, le toast et
   * l'historique continuent. C'est la distinction qui rend le mode silencieux
   * utilisable en salle de soins sans perdre d'information.
   * ======================================================================== */
  var CLE_PARAMS = 'sigh-cnt:notifications';

  var PROFILS_AUDIO = [
    { id: 'silencieux', label: 'Silencieux', volume: 0, repetition: 0,
      note: 'Aucun son. La cloche, le badge et les toasts continuent de fonctionner.' },
    { id: 'discret', label: 'Discret', volume: 0.4, repetition: 0,
      note: 'Un son court, jamais répété. Pour les postes en salle.' },
    { id: 'standard', label: 'Standard', volume: 1, repetition: 0,
      note: 'Son court pour l’information, son renforcé pour l’urgent.' },
    { id: 'critique', label: 'Critique seulement', volume: 1, repetition: 1,
      note: 'Seules les alertes graves sonnent, et elles se répètent une fois.' },
  ];

  var DEFAUTS = {
    visuel: true,
    son: true,
    profil: 'standard',
    volume: 0.8,
    /* Délai minimal entre deux sonorisations d'une MÊME alerte, en minutes.
       Une alerte persistante — un stock sous son seuil le reste des jours —
       ne doit pas sonner à chaque passage. */
    temporisation: 30,
  };

  function params() {
    try {
      var brut = JSON.parse(S.storage.get(CLE_PARAMS));
      return Object.assign({}, DEFAUTS, brut || {});
    } catch (e) { return Object.assign({}, DEFAUTS); }
  }
  function setParams(p) {
    S.storage.set(CLE_PARAMS, JSON.stringify(Object.assign({}, params(), p || {})));
  }
  function profilAudio() {
    var p = params();
    return PROFILS_AUDIO.filter(function (x) { return x.id === p.profil; })[0] || PROFILS_AUDIO[2];
  }

  /* ==========================================================================
   * COUCHE 1 — LES ÉVÉNEMENTS, LUS OÙ ILS SONT DÉJÀ PRODUITS
   * --------------------------------------------------------------------------
   * Chaque source déclare : où elle lit, comment elle qualifie, à quel POSTE
   * elle s'adresse. Rien de tout cela n'est inventé ici — les seuils, les
   * états et les destinataires viennent des modules.
   *
   * La CATÉGORIE sépare le métier du système : c'est une classification
   * d'affichage, pas une règle. Elle permet à un poste de filtrer sans que le
   * moteur ait à connaître le métier.
   * ======================================================================== */
  /* Quels rôles tiennent un POSTE de notification. `null` = tout le monde
     (« tous » ou poste non précisé) ; un poste inconnu est lu comme un rôle. */
  /* Lot CLO-3 point 7 : la caisse et la pharmacie sont des postes lus de la fiche RBAC (gestes `poste_caisse`, `poste_pharmacie`), jamais les noms `caissier` ni `pharmacien`. */
  /* Les autres rôles de ces postes (hors caisse et pharmacie) restent déclarés tels quels : ils ne sont pas l'objet du point 7. */
  function lst() { return Array.prototype.slice.call(arguments); }
  function rolesGeste(g) { return N && N.rolesAvecGeste ? N.rolesAvecGeste(g) : []; }
  var POSTES_NOTIF = {
    tous: null,
    caisse: function () { return rolesGeste('poste_caisse'); },
    comptable: ['comptable', 'assistant_comptable', 'aide_comptable', 'da'],
    direction: ['direction', 'da', 'dm'],
    imagerie: ['echographiste'],
    laboratoire: ['laborantin'],
    prescripteur: ['medecin', 'chirurgien', 'anesthesiste', 'dm'],
    stock: function () { return lst('stock', 'da').concat(rolesGeste('poste_pharmacie')); },
    salle_soins: ['infirmier', 'aide_soignant', 'surveillant'],
    hospitalisation: ['infirmier', 'aide_soignant', 'surveillant', 'medecin'],
  };
  function rolesDuPoste(poste) {
    if (!poste || poste === 'tous') return null;
    var d = POSTES_NOTIF[poste];
    if (d === undefined) return [poste];
    return typeof d === 'function' ? d() : d;
  }
  /* `PR.notifier` écrit « haute » ou « normale » ; le moteur raisonne en critique, important, information. */
  function prioriteDePoste(n) {
    if (n.priorite === 'critique' || n.priorite === 'important' || n.priorite === 'information') return n.priorite;
    if (n.priorite === 'haute' || n.ton === 'danger') return 'critique';
    return 'information';
  }
  /* L'écran où se traite chaque type de notification de poste. */
  var LIENS_NOTIF = {
    demande_imagerie: 'm2-imagerie-demandes',
    prescription_soins: 'm2-salle-soins',
    resultat_disponible: 'm5-resultats',
    resultat_rectifie: 'm5-resultats',
    cloture: 'm12-cloture',
    prix_decide: 'cfg-tarifs',
  };

  var SOURCES = [
    {
      code: 'stock_seuil', categorie: 'metier', domaine: 'Stock',
      /* Le module de stock a DÉJÀ déterminé qu'un article est sous son seuil.
         Le seuil est fixé par la clinique, référence par référence ; une
         référence sans seuil n'alerte pas, et c'est déjà sa règle. */
      lire: function () {
        return S.collection('produits').active()
          .filter(function (p) { return p.seuilAlerte != null && p.stock <= p.seuilAlerte; })
          .map(function (p) {
            return {
              cle: 'stock:' + p.id,
              priorite: p.stock <= 0 ? 'critique' : 'important',
              titre: p.designation + ' : ' + C.num(p.stock) + ' en stock',
              detail: 'Seuil d’alerte fixé à ' + C.num(p.seuilAlerte) + '. Établir un bon '
                + 'de commande, validation de la Direction requise (RG-04).',
              lien: 'm6-alertes',
              postes: lst('stock', 'da').concat(rolesGeste('poste_pharmacie'), rolesGeste('poste_caisse')),
            };
          });
      },
    },
    {
      code: 'lots_peremption', categorie: 'metier', domaine: 'Pharmacie',
      lire: function () {
        /* Lot PARAM-CLINIQUE : le statut se LIT à la date, selon le préavis de péremption en vigueur (paramètre de clinique daté, RG-05), jamais le statut écrit à la saisie. */
        return S.collection('lots').active()
          .map(function (l) { return { l: l, st: D.statutLotALaDate(l, C.aujourdhui()) }; })
          .filter(function (x) { return x.st === 'perime' || x.st === 'alerte'; })
          .map(function (x) {
            var l = x.l;
            return {
              cle: 'lot:' + l.id,
              priorite: x.st === 'perime' ? 'critique' : 'important',
              titre: x.st === 'perime'
                ? 'Lot périmé : ' + (l.produit || l.numero)
                : 'Péremption proche : ' + (l.produit || l.numero),
              detail: x.st === 'perime'
                ? 'À sortir du rayon et à déclarer en perte.'
                : 'Appliquer le principe FEFO (RG-05).',
              lien: 'm6-lots',
              postes: lst('stock', 'laborantin').concat(rolesGeste('poste_pharmacie'), rolesGeste('poste_caisse')),
            };
          });
      },
    },
    {
      code: 'mecef_rejet', categorie: 'metier', domaine: 'Facturation',
      lire: function () {
        return S.collection('factures').active()
          .filter(function (f) { return f.statutMecef === 'rejete'; })
          .map(function (f) {
            return {
              cle: 'mecef:' + f.id,
              priorite: 'important',
              titre: 'Facture ' + (f.numero || f.id) + ' rejetée par la MECeF',
              detail: 'Corriger puis réémettre auprès de l’administration fiscale.',
              lien: 'mecef-transmission',
              postes: rolesGeste('poste_caisse').concat(lst('comptable', 'da', 'assistant_comptable')),
            };
          });
      },
    },
    {
      code: 'echeance_fiscale', categorie: 'metier', domaine: 'Comptabilité',
      /* Le calendrier fiscal est un référentiel : le moteur ne recalcule
         aucune date, il lit ce qui est déjà dépassé. */
      lire: function () {
        var auj = C.iso(C.aujourdhui());   /* la cloche et l'écran comptent à la même date (vague 68) */
        return S.collection('echeancesFiscales').active()
          .filter(function (e) { return !e.paye && String(e.echeance) < auj; })
          .map(function (e) {
            return {
              cle: 'fisc:' + e.id,
              priorite: 'critique',
              titre: (e.libelle || e.obligation) + ' : échéance dépassée',
              detail: 'Échéance au ' + C.dateFR(e.echeance) + '. Une pénalité court.',
              lien: 'm12-echeances',
              postes: ['comptable', 'da', 'assistant_comptable', 'direction'],
            };
          });
      },
    },
    {
      code: 'echeance_fiscale_proche', categorie: 'metier', domaine: 'Comptabilité',
      /* Une échéance NON dépassée mais PROCHE : le délai est le paramètre « à payer » du calendrier (cfg-comptabilite), le même que le
         suivi, la vue mensuelle et le planificateur du serveur. Ce fichier ne décide d'aucun seuil, il applique celui des paramètres. */
      lire: function () {
        var auj = C.iso(C.aujourdhui());
        var delai = D.delaisFiscauxALaDate(auj).delaiAPayer;
        return S.collection('echeancesFiscales').active()
          .filter(function (e) {
            var j = C.daysBetween(auj, String(e.echeance).slice(0, 10));
            return !e.paye && j >= 0 && j <= delai;
          })
          .map(function (e) {
            var j = C.daysBetween(auj, String(e.echeance).slice(0, 10));
            return {
              cle: 'fisc-proche:' + e.id,
              priorite: 'important',
              titre: (e.libelle || e.obligation) + ' : échéance dans ' + j + ' jour(s)',
              detail: 'Échéance au ' + C.dateFR(e.echeance) + '. Valider le règlement dans le suivi des échéances.',
              lien: 'm12-echeances',
              postes: ['comptable', 'da', 'assistant_comptable', 'direction'],
            };
          });
      },
    },
    {
      code: 'creance_agee', categorie: 'metier', domaine: 'Recouvrement',
      /* BFR_TABLEAU.txt : « si le délai de recouvrement d'un assureur
         partenaire dépasse un seuil critique paramétrable […] le SIGH
         déclenche une notification automatique ».
         LE SEUIL N'EST PAS ICI : il vit dans `objectifsPilotage`, où la
         Direction le règle, et le moteur du BFR l'applique. Cette source
         ROUTE, elle ne décide pas — le jour où le seuil passe de 60 à 45
         jours, ce fichier n'a rien à changer. C'est la règle de toute la
         couche de notification, et l'écrire ici en dur l'aurait rompue. */
      lire: function () {
        var PR = global.SIGH.parcours;
        if (!PR || !PR.alertesRecouvrement) return [];
        return PR.alertesRecouvrement().map(function (a) {
          var nom = (global.SIGH.data.ASSUREURS || [])
            .filter(function (x) { return x.code === a.assureur; })[0];
          return {
            cle: 'creance:' + a.assureur,
            priorite: a.jours > a.seuil * 1.5 ? 'critique' : 'important',
            titre: (nom ? nom.nom : a.assureur) + ' : ' + C.money(a.montant, false) + ' en souffrance',
            detail: C.num(a.nb) + ' facture(s), jusqu’à ' + a.jours + ' jours d’ancienneté '
              + '(seuil retenu : ' + a.seuil + ' jours). Cette créance pèse sur le besoin '
              + 'en fonds de roulement.',
            lien: 'm9-relances',
            postes: ['da', 'comptable', 'direction', 'assistant_comptable', 'aide_comptable'],
          };
        });
      },
    },
    {
      code: 'labo_a_traiter', categorie: 'metier', domaine: 'Laboratoire',
      /* L'encaissement a DÉJÀ fait passer la demande en attente de
         prélèvement : c'est la règle du circuit, on la lit, on ne la refait
         pas. */
      lire: function () {
        return S.collection('demandesAnalyses').active()
          .filter(function (d) { return d.etatAnalyse === 'attente_prelevement'; })
          .map(function (d) {
            return {
              cle: 'labo-prel:' + d.id,
              priorite: 'important',
              titre: 'Analyse réglée, prélèvement à faire',
              detail: (d.analyse || 'Analyse') + ' : le patient a payé, il peut être appelé.',
              lien: 'm5-prelevement',
              postes: ['laborantin'],
            };
          });
      },
    },
    {
      code: 'labo_a_saisir', categorie: 'metier', domaine: 'Laboratoire',
      lire: function () {
        return S.collection('demandesAnalyses').active()
          .filter(function (d) { return d.recuLaboLe && d.etatAnalyse === 'en_cours'; })
          .map(function (d) {
            return {
              cle: 'labo-saisie:' + d.id,
              priorite: 'information',
              titre: 'Échantillon reçu, résultat à saisir',
              detail: (d.analyse || 'Analyse') + ' : reçu le ' + C.dateFR(d.recuLaboLe) + '.',
              lien: 'm5-resultats',
              postes: ['laborantin'],
            };
          });
      },
    },
    {
      code: 'a_valider_besoins', categorie: 'metier', domaine: 'À valider',
      /* Les bons d'expression de besoins qui attendent l'arbitrage de la DAF
         (étapes « soumis » et « validation Direction »). La source LIT l'étape que le
         module a posée ; elle ne revalide rien. */
      lire: function () {
        return S.collection('besoins').active()
          .filter(function (b) { return b.etape === 'soumis' || b.etape === 'validation_da'; })
          .map(function (b) {
            return {
              cle: 'besoin:' + b.id,
              priorite: 'important',
              titre: 'Bon de besoins à valider' + (b.reference ? ' : ' + b.reference : ''),
              detail: (b.service || 'Service') + (b.motif ? ' : ' + b.motif : '') + '. La validation est un geste de la Direction.',
              lien: 'm7-besoins',
              /* ceux qui arbitrent : geste réservé `arbitrer_besoins` de la fiche RBAC (lot CLO-3), jamais une liste écrite ici */
              postes: global.SIGH.nav && global.SIGH.nav.rolesAvecGeste ? global.SIGH.nav.rolesAvecGeste('arbitrer_besoins') : null,
            };
          });
      },
    },
    {
      code: 'prix_a_valider', categorie: 'metier', domaine: 'À valider',
      /* Les changements de prix en attente de Oui ou Non (PRD-TARIFS 5.3) : UNE alerte par LOT (les propositions d'un même lot, par exemple la grille imprimée des
         analyses, ne sont qu'une alerte portant son compte ; une saisie à l'écran est un lot d'une ligne). La source LIT l'état des versions et ne décide d'aucun
         seuil ; elle cesse de produire l'alerte quand la dernière proposition du lot est décidée. Les destinataires sont les profils de la famille de décision
         (`PR.rolesDecidentPrix()`, geste réservé `decider_prix` de la fiche RBAC), jamais une liste écrite ici. */
      lire: function () {
        var PR = global.SIGH.parcours;
        var lots = {}, ordre = [];
        S.collection('versionsTarif').all().filter(function (v) { return v.statut === 'propose'; }).forEach(function (v) {
          var cle = v.lot || (v.origine === 'semence-grille' ? 'grille' : v.id);
          if (!lots[cle]) { lots[cle] = []; ordre.push(cle); }
          lots[cle].push(v);
        });
        return ordre.map(function (cle) {
          var g = lots[cle];
          return {
            cle: 'prix:' + cle,
            priorite: 'important',
            titre: g.length > 1 ? C.num(g.length) + ' changements de prix à valider' : 'Changement de prix à valider : ' + g[0].code,
            detail: g.length > 1
              ? 'Chaque ligne se décide (Oui ou Non) avec la comparaison de l’ancien et du nouveau prix : le prix en vigueur ne change pas avant le Oui.'
              : (g[0].proposePar ? 'Proposé par ' + g[0].proposePar + '. ' : '') + 'Le prix en vigueur ne change pas avant le Oui.',
            lien: 'cfg-tarifs', onglet: 'alertes',
            postes: PR && PR.rolesDecidentPrix ? PR.rolesDecidentPrix() : null,
          };
        });
      },
    },
    {
      code: 'produits_a_valoriser', categorie: 'metier', domaine: 'À valider',
      /* Les articles repris avec leur stock mais SANS prix d'achat (reprise du Grand Stock : le stock existe, RG-03) : ils ne se facturent pas tant qu'un premier prix n'est pas
         décidé. UNE alerte par article ; au-delà du seuil de regroupement, une ligne portant le compte. La source LIT la liste unique (`PR.produitsAValoriser`) et disparaît quand elle
         est vide ; le message ne porte AUCUNE donnée sensible (le code et la désignation de l'article, jamais une quantité ni une valeur). Les destinataires sont ceux de la
         famille de décision des prix (`PR.rolesDecidentPrix()`, geste `decider_prix`), jamais une liste écrite ici ; le RBAC de l'écran visé filtre ensuite (`pourMoi`). */
      lire: function () {
        var PR = global.SIGH.parcours;
        if (!PR || !PR.produitsAValoriser) return [];
        return PR.produitsAValoriser().map(function (x) {
          return {
            cle: 'valoriser:' + x.code,
            priorite: 'important',
            titre: 'Produit à valoriser : ' + x.code,
            detail: x.designation + ' : ' + x.raison + '. L’article ne se facture pas. '
              + (x.enAttente ? 'Un premier prix est proposé : il attend le Oui ou le Non.' : 'Proposez son premier prix d’achat (Oui ou Non de la Directrice Administrative).'),
            lien: 'cfg-tarifs', onglet: 'produits',
            postes: PR.rolesDecidentPrix ? PR.rolesDecidentPrix() : null,
          };
        });
      },
    },
    {
      code: 'a_valider_ecritures', categorie: 'metier', domaine: 'À valider',
      /* Une PIÈCE comptable en brouillon (deux lignes de même numéro) compte
         pour une : le comptable valide des pièces, pas des lignes (RG-10). */
      lire: function () {
        var vues = {};
        return S.collection('ecritures').active()
          .filter(function (e) {
            if (e.statut !== 'brouillon') return false;
            var k = e.numero || e.pieceNumero || e.id;
            if (vues[k]) return false;
            vues[k] = true;
            return true;
          })
          .map(function (e) {
            var k = e.numero || e.pieceNumero || e.id;
            return {
              cle: 'ecr:' + k,
              priorite: 'information',
              titre: 'Pièce comptable en brouillon : ' + k,
              detail: (e.libelle || 'Écriture') + '. La validation comptable reste un geste humain.',
              lien: 'm12-ecritures',
              postes: ['comptable', 'da', 'aide_comptable'],
            };
          });
      },
    },
    {
      code: 'prix_manquant', categorie: 'metier', domaine: 'Tarifs',
      /* LOT TARIF-FIX-2 (Direction, 16/11/2026) : une prescription acceptée avec une ligne SANS PRIX attend ce prix à la caisse. L'alerte part vers le profil qui le
         FIXE, lu dans la fiche RBAC (droit de modifier « Tarifs et prix » pour un acte, une analyse, un examen ; « Référentiel produits » pour un prix d'achat), jamais
         un nom de rôle. UNE alerte PAR CODE (jamais une par prescription), DÉRIVÉE : elle retombe d'elle-même dès qu'un prix est en vigueur à la date des pièces. Aucune
         donnée de santé : le code, le libellé de la prestation et le nombre de pièces, jamais un patient. */
      lire: function () {
        var PR = global.SIGH.parcours;
        if (!PR || !PR.prixManquantsEnAttente) return [];
        return PR.prixManquantsEnAttente().map(function (m) {
          var achat = m.nature === 'prix_achat';
          return {
            cle: 'prix:' + m.cle,
            priorite: 'important',
            titre: (achat ? 'Prix à valoriser : « ' : 'Prix à définir : « ') + m.code + ' » ' + m.libelle,
            detail: C.num(m.pieces.length) + ' pièce(s) en attente à la caisse. ' + m.geste,
            lien: achat ? 'm6-produits' : 'cfg-tarifs',
            postes: PR.rolesQuiFixent(m.nature),
          };
        });
      },
    },
    {
      code: 'plan_retard', categorie: 'metier', domaine: 'Plan annuel',
      /* LOT PTA (16/11/2026) : une action du plan annuel non réalisée dont le trimestre de fin est passé (plus la tolérance lue en base : `plan.graceRetardJours`). UNE alerte PAR ACTION,
         DÉRIVÉE : elle retombe d'elle-même quand l'action est réalisée ou replanifiée. Elle part vers les rôles qui détiennent le geste d'adoption du plan (fiche RBAC, jamais un nom de
         rôle). Aucune donnée de santé : la référence, le libellé de l'action et le trimestre. */
      lire: function () {
        var PA = global.SIGH.planAnnuel, N = global.SIGH.nav;
        if (!PA || !PA.alertes) return [];
        var roles = N && N.rolesAvecGeste ? N.rolesAvecGeste(PA.GESTE) : [];
        return PA.alertes().map(function (x) {
          return {
            cle: 'plan:' + x.action.id,
            priorite: 'important',
            titre: 'Action en retard : ' + x.action.reference + ' ' + x.action.action,
            detail: 'Prévue au plus tard fin T' + x.action.trimestreFin + ' (' + C.dateFR(x.retard.finTrimestre) + '), ' + C.num(x.retard.jours) + ' jour(s) de retard. Réaliser l’action ou la replanifier.',
            lien: 'm13-plan-annuel',
            postes: roles,
          };
        });
      },
    },
    {
      code: 'poste', categorie: 'metier', domaine: 'Poste',
      /* Les notifications de POSTE, écrites par le moteur transactionnel
         (`PR.notifier`). Elles s'adressent à un poste et non à une personne :
         le prescripteur peut être en congé, c'est le service qui doit voir
         passer l'information.
         Le POSTE d'une notification (« imagerie », « salle_soins »…) n'est pas
         un identifiant de rôle : `POSTES_NOTIF` dit quels rôles le tiennent,
         et « tous » s'adresse à chacun. Le titre est le `libelle` que
         `PR.notifier` écrit. */
      lire: function () {
        return S.collection('notifications').active()
          .filter(function (n) { return !n.lue; })
          .map(function (n) {
            return {
              cle: 'notif:' + n.id,
              priorite: prioriteDePoste(n),
              titre: n.titre || n.libelle || n.message || 'Notification',
              detail: n.detail || n.message || '',
              lien: n.ecran || LIENS_NOTIF[n.type] || null,
              onglet: n.type === 'prix_decide' ? 'historique' : null,
              postes: rolesDuPoste(n.poste),
              enregistree: n.id,
            };
          });
      },
    },
    {
      code: 'audio', categorie: 'systeme', domaine: 'Périphérique audio',
      /* Une notification SYSTÈME, distincte du métier : elle informe de l'état
         du poste, pas de celui de la clinique. */
      lire: function () {
        if (audioDisponible() !== false) return [];
        return [{
          cle: 'sys:audio',
          priorite: 'information',
          titre: 'Sonorisation indisponible sur ce poste',
          detail: 'Le périphérique audio n’a pas répondu. Les alertes restent visibles : '
            + 'cloche, badge et messages fonctionnent normalement.',
          lien: 'cfg-notifications',
          postes: null,
        }];
      },
    },
  ];

  /* ==========================================================================
   * COUCHE 2 — LE MOTEUR : collecte, routage, priorité, anti-spam
   * ======================================================================== */
  var PRIORITES = {
    critique: { rang: 0, ton: 'danger', son: 'alerte', label: 'Critique' },
    important: { rang: 1, ton: 'warning', son: 'rappel', label: 'Important' },
    information: { rang: 2, ton: 'info', son: 'information', label: 'Information' },
  };
  function priorite(id) { return PRIORITES[id] || PRIORITES.information; }

  /** Le poste courant, au sens du routage : rôle de la session. */
  function posteCourant() {
    var se = S.session() || {};
    return se.role || null;
  }

  /**
   * La notification s'adresse-t-elle à ce poste ?
   *
   * Le ciblage vient des règles DÉJÀ définies : les postes déclarés par la
   * source, et le RBAC pour l'écran visé. Une notification qui renvoie vers un
   * écran interdit au profil ne lui sert à rien — et lui promettrait une porte
   * fermée.
   */
  function pourMoi(n, poste) {
    if (!poste) return false;
    if (n.postes && n.postes.indexOf(poste) < 0) return false;
    if (n.lien) {
      var e = N.get(n.lien);
      if (e && !N.can(poste, e)) return false;
    }
    return true;
  }

  /* --- Acquittement et résolution ---------------------------------------- */
  var CLE_ACQ = 'sigh-cnt:notifications-acquittees';
  function acquittees() {
    try { return JSON.parse(S.storage.get(CLE_ACQ)) || {}; } catch (e) { return {}; }
  }
  /* Acquitter une ligne GROUPÉE acquitte ses membres : sinon le badge ne
     bougerait pas, et l'utilisateur cliquerait sans effet visible. */
  function acquitter(cle, membres) {
    var a = acquittees();
    var quand = new Date().toISOString();
    a[cle] = quand;
    (membres || []).forEach(function (m) { a[m] = quand; });
    S.storage.set(CLE_ACQ, JSON.stringify(a));
  }
  function reprendre(cle, membres) {
    var a = acquittees();
    delete a[cle];
    (membres || []).forEach(function (m) { delete a[m]; });
    S.storage.set(CLE_ACQ, JSON.stringify(a));
  }

  /**
   * ENTENDRE N'EST PAS TRAITER. Une alerte acquittée cesse de sonner et de
   * peser sur le badge, mais elle RESTE dans le centre de notifications tant
   * que la situation dure. Elle ne disparaît que lorsque sa cause disparaît —
   * c'est la source qui cesse de la produire, pas l'utilisateur qui la fait
   * taire.
   */
  /* --------------------------------------------------------------------------
   * REGROUPEMENT — une cloche à cent est une cloche qu'on n'ouvre plus
   * --------------------------------------------------------------------------
   * Une source qui produit plusieurs alertes de même priorité en rend UNE,
   * portant le compte. Le détail n'est pas perdu : il vit dans l'écran, qui est
   * fait pour l'afficher.
   *
   * LE SEUIL EST À TROIS. En dessous, nommer l'article rend service — « lot
   * périmé, AMOXICILLINE » se traite tout de suite. Au-delà, le nom devient du
   * bruit et c'est le NOMBRE qui informe.
   * ----------------------------------------------------------------------- */
  var SEUIL_REGROUPEMENT = 3;

  var LIBELLES_GROUPE = {
    stock_seuil: ['article(s) sous leur seuil d’alerte',
      'Établir un bon de commande, validation de la Direction requise (RG-04).'],
    lots_peremption: ['lot(s) périmés ou proches de la péremption',
      'Appliquer le principe FEFO (RG-05) et déclarer les pertes constatées.'],
    prix_manquant: ['prestation(s) sans prix attendue(s) à la caisse',
      'Poser le prix (« Tarifs et prix » ou « Changer le prix d’achat ») : les pièces en attente se valorisent à leur date.'],
    mecef_rejet: ['facture(s) rejetée(s) par la MECeF',
      'Corriger puis réémettre auprès de l’administration fiscale.'],
    echeance_fiscale: ['échéance(s) fiscale(s) dépassée(s)',
      'Une pénalité court sur chacune. Déclarer et payer.'],
    echeance_fiscale_proche: ['échéance(s) fiscale(s) proche(s)',
      'À payer dans le délai des paramètres du calendrier : déclarer puis payer.'],
    labo_a_traiter: ['analyse(s) réglée(s), prélèvement à faire',
      'Les patients ont payé : ils peuvent être appelés en salle de prélèvement.'],
    labo_a_saisir: ['échantillon(s) reçu(s), résultat à saisir',
      'Le prescripteur ne verra rien tant que le résultat n’est pas validé.'],
    creance_agee: ['créance(s) assureur en souffrance',
      'Relancer chaque compagnie : ces créances pèsent sur le besoin en fonds de roulement.'],
    a_valider_besoins: ['bon(s) de besoins à valider', 'Arbitrer chaque bon : validé, complément demandé ou rejeté avec son motif.'],
    produits_a_valoriser: ['produit(s) à valoriser', 'Proposer le premier prix d’achat de chaque article (« Tarifs et prix », onglet Produits) : la Directrice Administrative décide.'],
    prix_a_valider: ['lot(s) de changements de prix à valider', 'Décider chaque changement (Oui ou Non) à « Tarifs et prix », onglet Alertes.'],
    a_valider_ecritures: ['pièce(s) comptable(s) en brouillon', 'Contrôler l’équilibre (RG-10) puis valider.'],
    plan_retard: ['action(s) du plan annuel en retard', 'Réaliser chaque action ou la replanifier : l’alerte retombe d’elle-même.'],
    poste: ['notification(s) de poste', 'À consulter dans les écrans concernés.'],
  };

  function regrouper(liste) {
    /* Les acquittements déjà posés, y compris sur les clés de GROUPE : un
       appelant qui n'a que la clé sous la main doit obtenir le même résultat
       que celui qui énumère les membres. */
    var acq = acquittees();
    var paquets = {}, ordre = [];
    liste.forEach(function (x) {
      var cle = x.source + '|' + x.priorite;
      if (!paquets[cle]) { paquets[cle] = []; ordre.push(cle); }
      paquets[cle].push(x);
    });

    var out = [];
    ordre.forEach(function (cle) {
      var g = paquets[cle];
      if (g.length < SEUIL_REGROUPEMENT) { out = out.concat(g); return; }
      var lib = LIBELLES_GROUPE[g[0].source] || [g[0].domaine.toLowerCase() + ' : alertes', ''];
      /* Une alerte groupée est acquittée si TOUS ses membres le sont — faire
         taire la ligne alors que quinze articles restent en rupture ferait
         perdre l'information au moment où elle compte — OU si la ligne
         elle-même a été acquittée, ce qui est un geste délibéré de
         l'utilisateur sur ce qu'il voit. */
      var cleGroupe = 'groupe:' + cle;
      var toutesAcquittees = g.every(function (x) { return !!x.acquitteeLe; });
      var acquitteeLe = acq[cleGroupe] || (toutesAcquittees ? g[0].acquitteeLe : null);
      out.push({
        cle: cleGroupe,
        groupe: true,
        membres: g.map(function (x) { return x.cle; }),
        nombre: g.length,
        source: g[0].source, categorie: g[0].categorie, domaine: g[0].domaine,
        priorite: g[0].priorite,
        titre: C.num(g.length) + ' ' + lib[0],
        detail: lib[1],
        lien: g[0].lien, onglet: g[0].onglet || null,
        postes: g[0].postes,
        acquitteeLe: acquitteeLe,
      });
    });
    return out;
  }

  function collecter(opts) {
    opts = opts || {};
    var poste = opts.poste || posteCourant();
    var acq = acquittees();
    var out = [];
    SOURCES.forEach(function (src) {
      var lues;
      try { lues = src.lire() || []; } catch (e) { lues = []; }
      lues.forEach(function (n) {
        if (!opts.tousPostes && !pourMoi(n, poste)) return;
        /* Le serveur et le poste calculent parfois la MÊME alerte (même clé) :
           celle du poste, fraîche, l'emporte ; l'autre ne double pas la cloche. */
        if (out.some(function (x) { return x.cle === n.cle; })) return;
        out.push(Object.assign({}, n, {
          source: src.code,
          categorie: src.categorie,
          domaine: src.domaine,
          acquitteeLe: acq[n.cle] || null,
        }));
      });
    });
    /* On REGROUPE avant de trier : sans cela, la cloche porterait cent cinq
       lignes que personne ne lit. */
    if (!opts.detaille) out = regrouper(out);

    /* Le plus grave d'abord : c'est l'ordre dans lequel on veut les lire. */
    out.sort(function (a, b) {
      var pa = priorite(a.priorite).rang, pb = priorite(b.priorite).rang;
      if (pa !== pb) return pa - pb;
      return String(a.titre).localeCompare(String(b.titre));
    });
    return out;
  }

  /** Ce qui pèse sur le badge : les non acquittées. */
  function enAttente(poste) {
    return collecter({ poste: poste }).filter(function (n) { return !n.acquitteeLe; });
  }

  /* ==========================================================================
   * COUCHE 4 — LE SERVICE AUDIO : seul composant qui lit un son
   * --------------------------------------------------------------------------
   * Il est appelé par le moteur, jamais par un module. Sans cette règle,
   * chaque module finirait par avoir sa propre politique sonore, et les couper
   * toutes demanderait de les retrouver une à une.
   * ======================================================================== */
  var _audio = null;   /* null = pas encore testé, true/false = résultat */

  /** Détection au démarrage — une panne audio ne bloque jamais l'application. */
  function audioDisponible() {
    if (_audio !== null) return _audio;
    try {
      var Ctx = global.AudioContext || global.webkitAudioContext;
      _audio = !!Ctx;
    } catch (e) { _audio = false; }
    return _audio;
  }

  /* Dernière sonorisation par clé — c'est la temporisation anti-spam. */
  var _dernier = {};

  /**
   * sonoriser(notification) — applique la POLITIQUE du profil audio.
   *
   * La priorité appartient au métier ; le comportement sonore appartient à ce
   * moteur. C'est pourquoi on ne lit ici que `n.priorite`, jamais la nature de
   * l'événement.
   */
  function sonoriser(n) {
    var p = params();
    if (!p.son) return { joue: false, motif: 'son désactivé' };
    if (!audioDisponible()) return { joue: false, motif: 'audio indisponible' };

    var prof = profilAudio();
    if (prof.volume === 0) return { joue: false, motif: 'profil silencieux' };
    if (prof.id === 'critique' && n.priorite !== 'critique') {
      return { joue: false, motif: 'profil critique seulement' };
    }

    /* ANTI-SPAM. Une alerte persistante — un stock sous son seuil le reste des
       jours — ne doit pas sonner à chaque passage. La temporisation est une
       propriété du CANAL : l'alerte, elle, reste entière. */
    var maintenant = Date.now();
    var precedent = _dernier[n.cle] || 0;
    if (maintenant - precedent < (p.temporisation || 30) * 60000) {
      return { joue: false, motif: 'temporisation' };
    }
    _dernier[n.cle] = maintenant;

    var son = priorite(n.priorite).son;
    var joue = global.SIGH.ui.sonner(son);
    /* Répétition contrôlée : au plus une, et seulement si le profil l'exige. */
    if (joue && prof.repetition > 0 && n.priorite === 'critique') {
      global.setTimeout(function () { global.SIGH.ui.sonner(son); }, 900);
    }
    return { joue: !!joue, motif: joue ? null : 'lecture refusée' };
  }

  /**
   * TESTER LE SON sans créer de fausse alerte.
   * Ne crée aucune notification métier, ne modifie aucune donnée, ne déclenche
   * aucun workflow — un test qui laisserait une trace serait pire qu'aucun
   * test, puisqu'il faudrait ensuite la nettoyer.
   */
  function tester() {
    if (!audioDisponible()) return { joue: false, motif: 'Aucun périphérique audio détecté.' };
    var joue = global.SIGH.ui.sonner('rappel');
    return {
      joue: !!joue,
      motif: joue ? null : 'Le navigateur a refusé la lecture — cliquer dans la page puis réessayer.',
    };
  }

  /* ==========================================================================
   * COUCHE 3 — DISTRIBUTION
   * --------------------------------------------------------------------------
   * La surveillance tourne EN ARRIÈRE-PLAN, quelle que soit la page ouverte :
   * une alerte ne doit pas attendre que l'agent revienne au tableau de bord.
   * ======================================================================== */
  var _abonnes = [];
  var _timer = null;
  var _vues = {};     /* clés déjà annoncées dans cette session */

  function abonner(fn) {
    if (typeof fn === 'function') _abonnes.push(fn);
    return function () { _abonnes = _abonnes.filter(function (x) { return x !== fn; }); };
  }
  function prevenir(liste) {
    _abonnes.forEach(function (fn) {
      try { fn(liste); } catch (e) { /* un abonné défaillant n'arrête pas les autres */ }
    });
  }

  /**
   * Le tour de surveillance. Il ne calcule aucune règle : il relit les sources,
   * repère ce qui est NOUVEAU depuis le dernier tour, et distribue.
   */
  function tour(premier) {
    /* Les déclencheurs SMS (rappel de la veille, vœux, reprise de la file) se branchent ICI, sur le même tour que les alertes : ils ne
       dupliquent pas la tâche serveur rdv_lendemain, qui alerte le PERSONNEL ; eux préviennent le PATIENT, et seulement poste d’accueil. */
    try { if (global.SIGH.parcours && global.SIGH.parcours.declencherSmsAuto) global.SIGH.parcours.declencherSmsAuto(); } catch (e) { console.error('[SIGH] SMS :', e); }
    var liste = enAttente();
    var nouveaux = liste.filter(function (n) { return !_vues[n.cle]; });
    liste.forEach(function (n) { _vues[n.cle] = true; });

    prevenir(liste);

    if (!nouveaux.length) return liste;

    /* Au premier tour on ne sonne QUE pour le critique : ouvrir une page ne
       doit pas déclencher un concert pour des alertes qui durent depuis des
       jours. */
    var aSonoriser = premier
      ? nouveaux.filter(function (n) { return n.priorite === 'critique'; })
      : nouveaux;
    if (!aSonoriser.length) return liste;

    /* REGROUPEMENT : un seul son pour la salve, sur la plus grave. Cinq
       alertes simultanées ne doivent pas produire cinq sons. */
    var plusGrave = aSonoriser.slice().sort(function (a, b) {
      return priorite(a.priorite).rang - priorite(b.priorite).rang;
    })[0];
    sonoriser(plusGrave);

    if (params().visuel) {
      /* LE MESSAGE RESTE GÉNÉRIQUE : jamais de donnée médicale dans une alerte
         qui peut être lue ou entendue par-dessus l'épaule. Le détail vit dans
         l'application, derrière les permissions existantes. */
      var texte = aSonoriser.length === 1
        ? 'Une nouvelle alerte nécessite votre attention.'
        : aSonoriser.length + ' nouvelles alertes nécessitent votre attention.';
      global.SIGH.ui.toast(texte, {
        type: priorite(plusGrave.priorite).ton === 'danger' ? 'error' : 'warning',
        duration: 8000,
        detail: 'Ouvrir la cloche pour le détail.',
        silencieux: true,
      });
    }
    return liste;
  }

  /* ==========================================================================
   * LES ALERTES DU SERVEUR
   * --------------------------------------------------------------------------
   * Le planificateur du serveur (api/cron.php) évalue des règles à heure fixe,
   * poste ouvert ou non, et les écrit dans sa propre table. Le poste les LIT :
   * il les compte comme n'importe quelle source (cloche, badge, regroupement,
   * acquittement, son), sans rien recalculer. Hors ligne ou sans serveur, la
   * liste reste celle du dernier sondage — et vide au premier : le poste ne
   * perd rien de ce qu'il calcule lui-même.
   * ======================================================================== */
  var _serveur = [];
  var _serveurLe = null;
  var _sondageEnVol = false;
  function urlServeur() {
    var racine = '';
    try { racine = (document.documentElement.getAttribute('data-root')) || ''; } catch (e) { racine = ''; }
    return racine + 'api/notifications.php';
  }
  function sonderServeur() {
    if (_sondageEnVol || !global.fetch) return global.Promise.resolve(false);
    var jeton = S.jetonServeur ? S.jetonServeur() : null;
    if (!jeton || global.location.protocol === 'file:') return global.Promise.resolve(false);
    _sondageEnVol = true;
    return global.fetch(urlServeur(), { headers: { 'X-Sigh-Jeton': jeton, Accept: 'application/json' } })
      .then(function (r) { if (!r.ok) throw new Error(String(r.status)); return r.json(); })
      .then(function (o) {
        _serveur = (o && o.notifications) || [];
        _serveurLe = (o && o.serveur_le) || null;
        _sondageEnVol = false;
        return true;
      }, function () { _sondageEnVol = false; return false; });
  }
  SOURCES.push({
    code: 'serveur', categorie: 'metier', domaine: 'Planificateur',
    lire: function () {
      return _serveur.map(function (n) {
        return { cle: n.cle, priorite: n.priorite, titre: n.titre, detail: n.detail, lien: n.lien || null, postes: n.postes };
      });
    },
  });

  var INTERVALLE = 45000;   /* 45 s : assez pour être vivant, assez peu pour ne pas peser */

  function demarrer() {
    if (_timer) return;
    /* Le premier tour est différé : la page doit finir de se monter, et le
       magasin d'être amorcé. Sonner pendant l'amorçage donnerait une alerte
       sur un état transitoire. */
    /* Le sondage du serveur précède le premier tour : au premier regard, la
       cloche porte déjà ce que le planificateur a vu pendant la nuit. */
    global.setTimeout(function () { sonderServeur().then(function () { tour(true); }); }, 1500);
    _timer = global.setInterval(function () { sonderServeur().then(function () { tour(false); }); }, INTERVALLE);
  }
  function arreter() {
    if (_timer) { global.clearInterval(_timer); _timer = null; }
  }

  global.SIGH.notifications = {
    /* Lecture */
    sonderServeur: sonderServeur, etatServeur: function () { return { alertes: _serveur.slice(), le: _serveurLe }; },
    collecter: collecter, enAttente: enAttente, priorite: priorite, PRIORITES: PRIORITES,
    SOURCES: SOURCES,
    /* Acquittement */
    acquitter: acquitter, reprendre: reprendre, acquittees: acquittees,
    /* Paramètres — canal, jamais règle métier */
    params: params, setParams: setParams,
    PROFILS_AUDIO: PROFILS_AUDIO, profilAudio: profilAudio, DEFAUTS: DEFAUTS,
    /* Audio */
    audioDisponible: audioDisponible, tester: tester, sonoriser: sonoriser,
    /* Distribution */
    abonner: abonner, demarrer: demarrer, arreter: arreter, tour: tour,
  };
})(window);
