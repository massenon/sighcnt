import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../../core/jetons_shell.dart';
import '../../core/service_parametres.dart' show bornesBalanceAgeeAssureur;
import '../../donnees/magasin.dart';
import '../../impression/apercu.dart';
import '../../impression/piece.dart';
import '../../kit/kit.dart';
import '../../shell/contexte_ecran.dart';
import '../m7/pv_crud.dart';
import 'commun.dart';
import 'recouvrement.dart' show badgeRecouvrement;
import 'suivi.dart';

/// Le formulaire « Nouveau » / « Modifier » (`cfg.fields`).
final champsCompagnie = <ChampDef>[
  const ChampDef(nom: 'code', libelle: 'Code', requis: true),
  const ChampDef(
      nom: 'nom', libelle: 'Raison sociale', requis: true, col: ColChamp.plein),
  const ChampDef(
      nom: 'email', libelle: 'Adresse électronique', type: TypeChamp.email),
  // L'aide disait « exigé pour normaliser » : la facture à la compagnie ne se normalise plus (Direction, 06/12/2026) ; l'IFU est une mention d'identification, portée sur ses pièces.
  const ChampDef(
      nom: 'ifu',
      libelle: 'IFU de la compagnie',
      aide: 'Facultatif. Mention d’identification de la compagnie, reprise sur sa fiche et ses relevés. Le relevé adressé à la compagnie ne se normalise pas (chaque facture patient l’est à la caisse).'),
  ChampDef(
      nom: 'convention',
      libelle: 'État de la convention',
      type: TypeChamp.select,
      options: [for (final x in assConventions) OptionChamp(x)]),
  const ChampDef(nom: 'contact', libelle: 'Personne de contact'),
  // LA FICHE COMPLÈTE (Direction, 06/12/2026) : contacts, conditions de paiement et de facturation, plafond d'encours. Rien n'est proposé : chaque valeur vient de la convention signée.
  const ChampDef(nom: 'rccm', libelle: 'RCCM'),
  const ChampDef(nom: 'adresse', libelle: 'Adresse', col: ColChamp.plein),
  const ChampDef.section('Médecin-conseil'),
  const ChampDef(nom: 'medecinConseilNom', libelle: 'Médecin-conseil'),
  const ChampDef(nom: 'medecinConseilTel', libelle: 'Téléphone du médecin-conseil'),
  const ChampDef(nom: 'medecinConseilEmail', libelle: 'Courriel du médecin-conseil', type: TypeChamp.email),
  const ChampDef.section('Facturation et recouvrement'),
  const ChampDef(nom: 'facturationNom', libelle: 'Contact facturation / recouvrement'),
  const ChampDef(nom: 'facturationTel', libelle: 'Téléphone facturation / recouvrement'),
  const ChampDef(nom: 'facturationEmail', libelle: 'Courriel facturation / recouvrement', type: TypeChamp.email),
  ChampDef(
      nom: 'modeFacturation',
      libelle: 'Mode de facturation',
      type: TypeChamp.select,
      indicatif: '— Non renseigné —',
      options: [const OptionChamp('', '— Non renseigné —'), for (final x in assModesFacturation) OptionChamp(x.$1, x.$2)]),
  const ChampDef(
      nom: 'delaiPaiementJours',
      libelle: 'Délai de paiement contractuel (jours)',
      type: TypeChamp.nombre,
      aide: 'Celui de la convention. Vide : aucun délai ; les créances de la compagnie sont alors tenues pour échues dès leur date. Il fixe la tranche « non échu » et l’entrée dans la file des relances.'),
  const ChampDef(
      nom: 'plafondGlobal',
      libelle: 'Plafond global d’encours (FCFA)',
      type: TypeChamp.nombre,
      aide: 'Vide : aucun plafond. Renseigné : la fiche signale l’encours qui le dépasse.'),
  // LE BON DE PRISE EN CHARGE (Direction, 06/12/2026) : réglage PAR COMPAGNIE. Coché, la caisse refuse de valider une facture qui porte une part assurance sans numéro de bon.
  const ChampDef(
      nom: 'bonExige',
      libelle: 'La convention exige un numéro de bon (accord de prise en charge) à la validation de la facture',
      type: TypeChamp.case_,
      col: ColChamp.plein),
  const ChampDef(
      nom: 'observations',
      libelle: 'Observations',
      type: TypeChamp.textarea,
      lignes: 2,
      col: ColChamp.plein),
];

/// Le formulaire de MODIFICATION : le code est l'identifiant sous lequel les assurés, les factures et les créances retrouvent la compagnie ; il se fige après la création (lecture seule).
final champsCompagnieEdition = <ChampDef>[
  const ChampDef(
      nom: 'code',
      libelle: 'Code (verrouillé, non modifiable)',
      requis: true,
      lectureSeule: true,
      aide: 'Verrouillé : les assurés et les factures retrouvent la compagnie par ce code.'),
  ...champsCompagnie.skip(1),
];

/// La fiche d'une compagnie (coordonnées, assurés, factures avec prise en charge, créance) : celle du tiroir de `m9-compagnies`, servie aussi par la FICHE `m9-compagnie-fiche` (recherche globale, 23/11/2026).
Widget detailCompagnie(ContexteEcran c, Fiche a) => EcranCompagnies._detail(c, a, assAssures(actives(c, 'patients')), assFacturesAssurance(actives(c, 'factures')));

/// `m9-compagnies` — « Compagnies d’assurance partenaires » : référentiel, convention, assurés et créances (calculés, jamais saisis).
class EcranCompagnies extends StatelessWidget with EcranMaquette {
  const EcranCompagnies({super.key});

  @override
  String get titre => 'Compagnies d’assurance partenaires';

  @override
  String get description =>
      'Référentiel des compagnies conventionnées avec la clinique : coordonnées, convention, assurés et créances.';

  @override
  List<Widget> actionsEntete(BuildContext context) => [...actionsImporter(context, 'assureurs')];

  @override
  Widget build(BuildContext context) {
    final c = ContexteEcran.of(context);
    return ListenableBuilder(
      listenable: ecoute(c, ['patients', 'factures', 'couverturesAssurance', 'facturesMere', 'souscripteurs']),
      builder: (context, _) {
        final assures = assAssures(actives(c, 'patients'));
        final fa = assFacturesAssurance(actives(c, 'factures'));
        final auj = c.aujourdhui;
        num creance(Fiche a) => assCreance(fa, '${a['code']}');
        int nbAssures(Fiche a) =>
            assures.where((p) => p['assureur'] == a['code']).length;

        bool filtre(String nom, Fiche a, String v) => assFiltreCompagnie(
            nom, v, a,
            assures: assures,
            facturesAssurance: fa,
            carteValide: (p) => carteValideLe(c, p),
            auj: auj,
            bornes: bornesBalanceAgeeAssureur(c.magasin, auj));

        return CrudFormulaireSigh(
          collection: c.magasin.collection('assureurs'),
          entite: 'compagnie',
          entiteP: 'compagnies',
          prefixeId: 'ASS',
          triInitial: 'n',
          taillePage: 15,
          provenance:
              'Liste et contacts des assurances partenaires de la ${IdentiteClinique.nomCourt}.',
          champs: champsCompagnie,
          valeursCreation: const {'convention': 'Signée'},
          // La liste affiche « Signée » pour une compagnie sans convention renseignée (`assConvention`) : la modification affiche la même valeur, pas une case vide.
          champsEdition: champsCompagnieEdition,
          defautsEdition: const {'convention': 'Signée'},
          versFiche: _versFiche,
          // Règle « sigle unique » : le code de la compagnie est comparé à toutes les compagnies, archivées comprises.
          sigle: const SigleUnique(champ: 'code', champLibelle: 'nom', entite: 'compagnie'),
          colonnes: [
            const ColonneTableau(
                cle: 'n', libelle: 'N°', droite: true, sansCoupure: true),
            ColonneTableau(
                cle: 'code',
                libelle: 'Code',
                sansCoupure: true,
                texte: (a) => '${a['code'] ?? ''}',
                rendu: (_, a) => Text('${a['code'] ?? ''}',
                    style: mono.copyWith(
                        color: JetonsShell.navy800,
                        fontWeight: FontWeight.w600))),
            const ColonneTableau(cle: 'nom', libelle: 'Compagnie'),
            ColonneTableau(
                cle: 'tel',
                libelle: 'Téléphones',
                texte: (a) => ((a['tel'] as List?) ?? const []).join(' / '),
                rendu: (_, a) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final t in (a['tel'] as List?) ?? const [])
                        Text('$t',
                            style: mono.copyWith(color: JetonsShell.slate600))
                    ])),
            ColonneTableau(
                cle: 'email',
                libelle: 'Adresse électronique',
                texte: (a) => '${a['email'] ?? ''}',
                rendu: (_, a) => Text('${a['email'] ?? ''}',
                    style: const TextStyle(
                        color: JetonsShell.slate600,
                        fontSize: 12,
                        height: 16 / 12))),
            ColonneTableau(
                cle: 'convention',
                libelle: 'Convention',
                texte: (a) => assConvention(a),
                rendu: (_, a) =>
                    BadgeSigh(assConvention(a), ton: TonSigh.succes)),
            ColonneTableau(
                cle: 'nbAssures',
                libelle: 'Assurés',
                droite: true,
                valeur: nbAssures,
                texte: (a) => '${nbAssures(a)}'),
            ColonneTableau(
                cle: 'creance',
                libelle: 'Créances',
                droite: true,
                valeur: creance,
                texte: (a) => money(creance(a), avecDevise: false),
                rendu: (_, a) => creance(a) > 0
                    ? montantFort(creance(a))
                    : tiret()),
          ],
          filtres: [
            FiltreTableau(
                nom: 'convention',
                libelle: 'Convention',
                options: [for (final x in assConventions) OptionChamp(x)],
                correspond: (a, v) => filtre('convention', a, v)),
            FiltreTableau(
                nom: 'creanceEtat',
                libelle: 'Créances',
                options: [
                  OptionChamp('avec', 'Avec créance ouverte'),
                  OptionChamp('sans', 'Sans créance'),
                  OptionChamp('grosse', 'Créance > 500 000 F'),
                ],
                correspond: (a, v) => filtre('creanceEtat', a, v)),
            FiltreTableau(
                nom: 'anciennete',
                libelle: 'Ancienneté de la dette',
                options: [
                  // Libellés calculés des bornes RÉGLÉES de la balance des assureurs, du plus ancien au plus récent (comme avant).
                  for (final t in assTranchesDef(bornesBalanceAgeeAssureur(c.magasin, c.aujourdhui)).reversed) OptionChamp(t.id, t.libelle),
                ],
                correspond: (a, v) => filtre('anciennete', a, v)),
            FiltreTableau(
                nom: 'portefeuille',
                libelle: 'Portefeuille d’assurés',
                options: [
                  OptionChamp('aucun', 'Aucun assuré rattaché'),
                  OptionChamp('petit', '1 à 9 assurés'),
                  OptionChamp('grand', '10 assurés et plus'),
                ],
                correspond: (a, v) => filtre('portefeuille', a, v)),
            FiltreTableau(
                nom: 'carte',
                libelle: 'Cartes des assurés',
                options: [
                  OptionChamp('expiree', 'Au moins une carte expirée'),
                  OptionChamp('toutes', 'Toutes les cartes valides'),
                ],
                correspond: (a, v) => filtre('carte', a, v)),
          ],
          kpis: (rows) => [
            KpiSigh(
                libelle: 'Compagnies partenaires',
                valeur: nombre(rows.length),
                icone: LucideIcons.building2),
            KpiSigh(
                libelle: 'Conventions actives',
                valeur: nombre(
                    rows.where((a) => assConvention(a) == 'Signée').length),
                icone: LucideIcons.fileCheck2,
                ton: TonSigh.succes),
            KpiSigh(
                libelle: 'Assurés couverts',
                valeur: nombre(assures.length),
                icone: LucideIcons.users,
                ton: TonSigh.info),
            KpiSigh(
                libelle: 'Créances totales',
                valeur: money(rows.fold<num>(0, (s, a) => s + creance(a))),
                icone: LucideIcons.handCoins,
                ton: TonSigh.attention),
          ],
          titreDetail: (a) => '${a['code']}',
          sousTitreDetail: (a) => '${a['nom']}',
          detail: (a) => _detail(c, a, assures, fa),
          etat: (ctx, a) {
            final e = ContexteEcran.of(ctx);
            final mes = assures.where((p) => p['assureur'] == a['code']).toList();
            afficherApercu(
                ctx,
                pieceM9(e,
                    titre: 'Fiche compagnie d’assurance',
                    sousTitre: '${a['nom']}',
                    cartouche: [
                      ('Code', '${a['code']}'),
                      ('Raison sociale', '${a['nom']}'),
                      ('Téléphones', ((a['tel'] as List?) ?? const []).join(' / ')),
                      ('Courriel', '${a['email'] ?? ''}'),
                      ('IFU', '${a['ifu'] ?? ''}'.isEmpty ? '—' : '${a['ifu']}'),
                      ('RCCM', '${a['rccm'] ?? ''}'.isEmpty ? '—' : '${a['rccm']}'),
                      ('Adresse', '${a['adresse'] ?? ''}'.isEmpty ? '—' : '${a['adresse']}'),
                      ('Délai de paiement', assDelaiPaiement(a) > 0 ? '${assDelaiPaiement(a)} jours' : 'Non renseigné'),
                      ('Convention', assConvention(a)),
                      ('Assurés', nombre(mes.length)),
                    ],
                    tableaux: mes.isEmpty
                        ? const []
                        : [
                            TableauEtat(colonnes: [
                              ColonneEtat(
                                  libelle: 'Dossier', valeur: (p) => p['code']),
                              ColonneEtat(
                                  libelle: 'Assuré',
                                  valeur: (p) => '${p['nom']} ${p['prenom']}'),
                              ColonneEtat(
                                  libelle: 'N° police',
                                  valeur: (p) => p['numeroPolice']),
                              ColonneEtat(
                                  libelle: 'Taux',
                                  droite: true,
                                  valeur: (p) => '${p['tauxPriseEnCharge']} %'),
                              ColonneEtat(
                                  libelle: 'Expiration',
                                  valeur: (p) => dateDe(p['carteExpiration'])),
                            ], lignes: mes)
                          ],
                    blocs: mes.isEmpty
                        ? const [BlocTexte('Aucun assuré rattaché.', italique: true)]
                        : const [],
                    signatures: const [signDaf]));
          },
        );
      },
    );
  }

  /// `transform` : les champs saisis ; le téléphone et le numéro d'ordre déjà portés par la fiche ne sont pas touchés (le formulaire ne les porte pas).
  /// CORRIGÉ le 06/12/2026 : l'IFU était saisi mais jamais écrit (il manquait ici).
  static Fiche _versFiche(Map<String, Object?> s) {
    String t(String k) => '${s[k] ?? ''}'.trim();
    num? nb(String k) => t(k).isEmpty ? null : num.tryParse(t(k).replaceAll(RegExp(r'\s'), '').replaceAll(',', '.'));
    return {
        'code': s['code'],
        'nom': s['nom'],
        'email': s['email'] ?? '',
        'ifu': assIfuCompagnie(s['ifu']),
        'rccm': t('rccm'),
        'adresse': t('adresse'),
        for (final k in const ['medecinConseilNom', 'medecinConseilTel', 'medecinConseilEmail', 'facturationNom', 'facturationTel', 'facturationEmail', 'modeFacturation']) k: t(k),
        // Un délai ou un plafond laissé vide reste VIDE (non renseigné), jamais zéro.
        'delaiPaiementJours': nb('delaiPaiementJours'),
        'plafondGlobal': nb('plafondGlobal'),
        'convention': s['convention'] ?? '',
        'contact': s['contact'] ?? '',
        'bonExige': s['bonExige'] == true,
        'observations': s['observations'] ?? '',
      };
  }

  /// La fiche en tiroir : deux KPI, puis trois onglets (coordonnées, assurés, factures).
  static Widget _detail(
      ContexteEcran c, Fiche a, List<Fiche> assures, List<Fiche> fa) {
    final mes = assures.where((p) => p['assureur'] == a['code']).toList();
    final mesF = fa.where((f) => f['assureur'] == a['code']).toList();
    final facturesTriees =
        trierPar<Fiche>(mesF, (f) => f['date'], descendant: true);
    // LA FICHE COMPLÈTE (Direction, 06/12/2026) : conventions, relevés, règlements et rejets de la compagnie, son encours réel et son plafond.
    final code = '${a['code']}';
    final meres = actives(c, 'facturesMere');
    final mesMeres = trierPar<Fiche>([for (final x in meres) if ('${x['compagnieCode']}' == code) x], (x) => '${x['dateEmission'] ?? ''}', descendant: true);
    final conventions = [for (final s in actives(c, 'souscripteurs')) if ('${s['assureur']}' == code) s];
    final garanties = actives(c, 'garanties');
    final reglements = assReglementsCompagnie(code, meres);
    final rejets = assRejetsCompagnie(code, meres);
    final e = assEncoursCompagnie(a, lignesOuvertes(c));
    String ou(Object? v) => '${v ?? ''}'.trim().isEmpty ? '—' : '$v';
    String joint(List<Object?> l) => ou(l.where((x) => '${x ?? ''}'.trim().isNotEmpty).join(' — '));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      KpiGrilleSigh(colonnes: 2, kpis: [
        KpiSigh(
            libelle: 'Assurés',
            valeur: nombre(mes.length),
            icone: LucideIcons.users),
        KpiSigh(
            libelle: 'Créances',
            valeur: money(assCreance(fa, '${a['code']}')),
            icone: LucideIcons.handCoins,
            ton: TonSigh.attention),
        KpiSigh(
            libelle: 'Encours réel',
            valeur: money(e.encours),
            indice: 'lignes non lettrées, hors pertes et reports patient',
            icone: LucideIcons.scale,
            ton: e.depasse ? TonSigh.danger : TonSigh.info),
        KpiSigh(
            libelle: 'Plafond global',
            valeur: e.plafond == null ? 'Non renseigné' : money(e.plafond!),
            icone: LucideIcons.gauge,
            ton: TonSigh.neutre),
      ]),
      if (e.depasse) ...[
        const SizedBox(height: 12),
        NoteSigh('L’encours de ${a['nom']} (${money(e.encours)}) dépasse le plafond global de sa fiche (${money(e.plafond!)}).', key: const Key('compagnie:plafond-depasse'), ton: TonSigh.danger, icone: LucideIcons.triangleAlert),
      ],
      const SizedBox(height: 16),
      OngletsSigh(onglets: [
        OngletDef(
            id: 'infos',
            libelle: 'Coordonnées',
            construire: (_) => DescListeSigh([
                  ('Code', a['code']),
                  ('Raison sociale', a['nom']),
                  ('Téléphones', ((a['tel'] as List?) ?? const []).join(' / ')),
                  ('Adresse électronique', a['email']),
                  ('Convention',
                      BadgeSigh(assConvention(a), ton: TonSigh.succes)),
                  ('Personne de contact', a['contact'] ?? '—'),
                  ('IFU', ou(a['ifu'])),
                  ('RCCM', ou(a['rccm'])),
                  ('Adresse', ou(a['adresse'])),
                  ('Médecin-conseil', joint([a['medecinConseilNom'], a['medecinConseilTel'], a['medecinConseilEmail']])),
                  ('Facturation / recouvrement', joint([a['facturationNom'], a['facturationTel'], a['facturationEmail']])),
                  ('Mode de facturation', assLibelleModeFacturation(a['modeFacturation'])),
                  ('Délai de paiement contractuel', assDelaiPaiement(a) > 0 ? '${assDelaiPaiement(a)} jours' : 'Non renseigné'),
                  ('Plafond global d’encours', e.plafond == null ? 'Non renseigné' : money(e.plafond!)),
                  ('Bon de prise en charge', a['bonExige'] == true ? 'Exigé à la validation de la facture' : 'Non exigé'),
                ])),
        OngletDef(
            id: 'conventions',
            libelle: 'Conventions',
            compte: conventions.length,
            construire: (_) => conventions.isEmpty
                ? const VideSigh('Aucune convention (souscripteur) saisie pour cette compagnie.', icone: LucideIcons.fileSignature)
                : MiniTableauSigh(colonnes: [
                    ColonneMini('Souscripteur', (s) => '${s['nom'] ?? ''}'),
                    ColonneMini('Police', (s) => '${s['police'] ?? ''}', rendu: (s) => monoTexte(s['police'])),
                    ColonneMini('Garanties', (s) => '${garanties.where((g) => g['souscripteurId'] == s['id']).length}', droite: true),
                    ColonneMini('Assurés', (s) => '${mes.where((p) => p['souscripteurId'] == s['id']).length}', droite: true),
                  ], lignes: conventions)),
        OngletDef(
            id: 'assures',
            libelle: 'Assurés',
            compte: mes.length,
            construire: (_) => mes.isEmpty
                ? const VideSigh('Aucun assuré rattaché à cette compagnie.',
                    icone: LucideIcons.users)
                : MiniTableauSigh(colonnes: [
                    ColonneMini('Dossier', (p) => '${p['code']}',
                        rendu: (p) => monoTexte(p['code'])),
                    ColonneMini('Assuré', (p) => '${p['nom']} ${p['prenom']}'),
                    ColonneMini('Police', (p) => '${p['numeroPolice'] ?? ''}'),
                    ColonneMini('Taux', (p) => '${p['tauxPriseEnCharge']} %',
                        droite: true),
                    ColonneMini('Carte', (p) => '',
                        rendu: (p) => carteValideLe(c, p)
                            ? const BadgeSigh('Valide', ton: TonSigh.succes)
                            : const BadgeSigh('Expirée', ton: TonSigh.danger)),
                  ], lignes: mes.take(25).toList())),
        OngletDef(
            id: 'factures',
            libelle: 'Factures & bordereaux',
            compte: mesF.length + mesMeres.length,
            construire: (_) => mesF.isEmpty && mesMeres.isEmpty
                ? const VideSigh('Aucune facture avec prise en charge.',
                    icone: LucideIcons.receipt)
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (mesMeres.isNotEmpty) ...[
                    MiniTableauSigh(colonnes: [
                      ColonneMini('Bordereau', (x) => '${x['numero'] ?? 'Brouillon'}', rendu: (x) => monoTexte(x['numero'] ?? 'Brouillon')),
                      ColonneMini('Émis le', (x) => '${x['dateEmission'] ?? ''}'.isEmpty ? '—' : dateDe(x['dateEmission'])),
                      ColonneMini('Réclamé', (x) => m(x['montantReclame']), droite: true),
                      ColonneMini('Reste dû', (x) => m(assResteDuMere(x)), droite: true),
                      ColonneMini('Statut', (x) => assLibelleStatutRecouvrement(assStatutRecouvrement(x, meres: meres)), rendu: (x) => badgeRecouvrement(assStatutRecouvrement(x, meres: meres))),
                    ], lignes: mesMeres.take(25).toList()),
                    const SizedBox(height: 16),
                  ],
                  MiniTableauSigh(colonnes: [
                    ColonneMini('N°', (f) => '${f['numero']}',
                        rendu: (f) => monoTexte(f['numero'])),
                    ColonneMini('Date', (f) => dateDe(f['date'])),
                    ColonneMini('Patient', (f) => '${f['patient'] ?? ''}'),
                    ColonneMini('Total', (f) => m(f['montantTTC']),
                        droite: true),
                    ColonneMini('Part assureur', (f) => m(f['partAssurance']),
                        droite: true),
                  ], lignes: facturesTriees.take(25).toList()),
                ])),
        OngletDef(
            id: 'reglements',
            libelle: 'Règlements & rejets',
            compte: reglements.length + rejets.length,
            construire: (_) => reglements.isEmpty && rejets.isEmpty
                ? const VideSigh('Aucun règlement ni rejet enregistré pour cette compagnie.', icone: LucideIcons.landmark)
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    MiniTableauSigh(vide: 'Aucun règlement reçu.', colonnes: [
                      ColonneMini('Date', (x) => dateDe(x['date'])),
                      ColonneMini('Bordereau', (x) => '${x['mereNumero']}', rendu: (x) => monoTexte(x['mereNumero'])),
                      ColonneMini('Mode', (x) => '${x['modeLibelle'] ?? '—'}'),
                      ColonneMini('Référence', (x) => '${x['reference'] ?? ''}'),
                      ColonneMini('Montant', (x) => m(x['montant']), droite: true),
                    ], lignes: reglements.take(25).toList()),
                    const SizedBox(height: 16),
                    MiniTableauSigh(vide: 'Aucune ligne rejetée.', colonnes: [
                      ColonneMini('Bordereau', (x) => '${x['mereNumero']}', rendu: (x) => monoTexte(x['mereNumero'])),
                      ColonneMini('Facture', (x) => '${x['factureNumero'] ?? x['cle']}'),
                      ColonneMini('Patient', (x) => '${x['patientNom'] ?? ''}'),
                      ColonneMini('Rejeté', (x) => m(x['rejete']), droite: true),
                      ColonneMini('Motif', (x) => '${x['motifLibelle'] ?? ''}'),
                      ColonneMini('Issue', (x) => '${x['issueLibelle']}'),
                    ], lignes: rejets.take(25).toList()),
                  ])),
      ]),
    ]);
  }
}
