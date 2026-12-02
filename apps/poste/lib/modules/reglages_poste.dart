import 'package:flutter/material.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sigh_domaine/sigh_domaine.dart' show dateFR;

import '../core/config_poste.dart';
import '../core/controleur_poste.dart';
import '../core/theme.dart';
import '../kit/kit.dart';
import '../mere/activation.dart';
import '../shell/contexte_ecran.dart';
import '../sync/etat_sync.dart';

/// « Ce poste » : où l'on active le MODE MÈRE sur le serveur local, et où on le désactive. Réservé à l'administrateur
/// et à la DAF. Un seul poste peut être mère : le relais refuse la deuxième déclaration en nommant la première.
class ReglagesPoste extends StatefulWidget with EcranMaquette {
  const ReglagesPoste({super.key, required this.controleur, this.etatSync});
  final ControleurPoste controleur;

  /// L'état de la synchronisation, LU SUR LA MÊME SOURCE que la pastille de la barre (lot R45). Absent : « non mesurée », jamais « synchronisé ».
  final SourceEtatSync? etatSync;

  // L'en-tête de `cfg-poste` de la maquette (titre, description, règle) : le mode du poste se lit en deux indicateurs, puis la note de ce qu'il exige.
  @override
  String get titre => 'Ce poste';
  @override
  String get description => 'Mode du poste : fileul ou mère. La mère est le même logiciel avec ses modules complémentaires (synchronisation, supervision, sauvegardes).';
  @override
  String get regle =>
      'Il ne peut y avoir qu’un seul poste mère par clinique : le relais refuse une seconde déclaration en nommant la première. L’activation est atomique : si le service ne démarre pas, le poste reste fileul.';

  @override
  State<ReglagesPoste> createState() => _ReglagesPosteState();
}

class _ReglagesPosteState extends State<ReglagesPoste> {
  final _relais = TextEditingController();
  final _secret = TextEditingController();
  final _cle = TextEditingController();
  final _nom = TextEditingController(text: 'Serveur de la clinique');
  String? _erreur;
  String? _codeErreur;
  bool _occupe = false;

  /// Le nom de l'ancienne mère que le relais a rendu (refus `mere_deja_active`) et sa saisie de confirmation (exigée par le relais pour un remplacement).
  String? _ancienneMere;
  final _confirmation = TextEditingController();

  Future<void> _activer({bool remplacer = false}) async {
    setState(() {
      _occupe = true;
      _erreur = null;
      _codeErreur = null;
      if (!remplacer) _ancienneMere = null;
    });
    try {
      await widget.controleur.activer(
          relais: _relais.text,
          secretMere: _secret.text,
          cleClinique: _cle.text,
          nomPoste: _nom.text,
          remplacer: remplacer,
          confirmation: remplacer ? _confirmation.text : null);
      _secret.clear();
      _cle.clear();
    } on ActivationRefusee catch (e) {
      if (mounted) {
        setState(() {
          _erreur = e.motif;
          _codeErreur = e.code;
          if (e.etiquetteActuelle != null) _ancienneMere = e.etiquetteActuelle;
        });
      }
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  Future<void> _desactiver() async {
    setState(() => _occupe = true);
    try {
      await widget.controleur.desactiver(secretMere: _secret.text);
      _secret.clear();
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  /// Un champ de secret : masqué, avec son œil (`<clé>:oeil`).
  Widget _champSecret(String cle, TextEditingController c, String libelle) =>
      OeilMotDePasse(
          nomCle: cle,
          construire: (_, masque, oeil) => TextField(
              key: Key(cle),
              controller: c,
              obscureText: masque,
              decoration: InputDecoration(labelText: libelle, suffixIcon: oeil)));

  /// « 24/11/2026 à 09:05 ».
  static String _quand(DateTime d) => '${dateFR(d)} à ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  /// Le bloc de SANTÉ de la synchronisation (lot R45) : l'état de la liaison lu à la source de la pastille, ce que le poste porte, puis l'activation de la mère.
  /// Rien n'est inventé : ce que le poste ne sait pas (port, version du schéma, journal de synchronisation) n'est pas affiché ; une mesure absente se dit.
  Widget _blocSante(ControleurPoste ctl) {
    final c = ctl.config;
    final source = widget.etatSync;
    final e = source?.value;
    return CarteSigh(
        key: const Key('reglages:bloc-sante'),
        titre: 'Santé de la synchronisation',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          DescListeSigh([
            ('Liaison', e == null ? 'Non mesurée' : e.libelle),
            if (e?.depuis != null && e!.niveau != NiveauSync.synchronise) ('Depuis', _quand(e.depuis!)),
            if (e?.niveau == NiveauSync.premierEchange) ('Détail', 'Aucun échange réussi depuis l’appairage'),
            ('Opérations en attente d’envoi', e == null ? 'Non mesurées' : '${e.enAttente}'),
            ('Refus à traiter', e == null ? 'Non mesurés' : '${e.aTraiter}'),
          ]),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Text('Activation de la mère', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          if (c.estMere)
            DescListeSigh([
              ('Active depuis', ctl.activeDepuis == null ? null : _quand(ctl.activeDepuis!)),
              ('Relais déclaré', ctl.relais),
              ('Nom du poste', c.nomPoste),
            ])
          else
            const Text('Ce poste n’est pas la mère : aucune activation n’est déclarée au relais.', key: Key('reglages:sans-activation')),
          const SizedBox(height: 12),
          const NoteSigh('Une seule mère par clinique : le relais refuse une seconde déclaration en nommant la première.'),
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.etatSync;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controleur, if (source != null) source]),
      builder: (context, _) {
        final c = widget.controleur.config;
        final formulaire = CarteSigh(
            key: const Key('reglages:bloc-formulaire'),
            titre: 'Activation du mode mère',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _formulaire(context, c)));
        return ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
          KpiGrilleSigh(kpis: [
            KpiSigh(
                libelle: 'Mode de ce poste',
                valeur: c.estMere ? 'Mère' : 'Fileul',
                icone: c.estMere ? LucideIcons.server : LucideIcons.monitor,
                ton: c.estMere ? TonSigh.succes : TonSigh.navy),
            KpiSigh(libelle: 'Service de synchronisation', valeur: c.estMere ? 'En marche' : 'Arrêté', icone: LucideIcons.power, ton: c.estMere ? TonSigh.succes : TonSigh.neutre),
          ]),
          const SizedBox(height: 16),
          // Deux blocs côte à côte à partir de 1024 px (comme la maquette), empilés dessous : l'activation d'abord, la santé ensuite.
          LayoutBuilder(builder: (context, k) {
            final sante = _blocSante(widget.controleur);
            if (k.maxWidth < 1024) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [formulaire, const SizedBox(height: 16), sante]);
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: formulaire),
              const SizedBox(width: 16),
              Expanded(child: sante),
            ]);
          }),
        ]);
      },
    );
  }

  /// Le contenu du bloc d'activation : la note, le mode courant, l'avertissement, puis l'activation (fileul) ou la désactivation (mère). Clés inchangées.
  List<Widget> _formulaire(BuildContext context, ConfigPoste c) {
    return [
          if (!c.estMere)
            const NoteSigh('À faire sur le serveur local uniquement. Exige l’adresse du relais, le secret de la mère et la clé de clinique.')
          else
            const NoteSigh('Les modules du groupe Poste mère sont maintenant disponibles pour l’administrateur et la DAF.', ton: TonSigh.succes, icone: LucideIcons.check),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(c.estMere ? Icons.dns : Icons.computer,
                  color: ThemeSigh.navy),
              title: Text(
                  c.estMere
                      ? 'Ce poste est la MÈRE de la clinique'
                      : 'Ce poste est un poste fileul',
                  key: const Key('mode-courant')),
              subtitle: Text(c.estMere
                  ? 'Il porte aussi le service de synchronisation et les modules « Poste mère ».'
                  : 'Il travaille avec la mère de la clinique ; il peut en devenir la mère (une seule par clinique).'),
            ),
          ),
          if (widget.controleur.avertissement != null)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(widget.controleur.avertissement!,
                    key: const Key('avertissement'),
                    style: TextStyle(color: ThemeSigh.attention))),
          const SizedBox(height: 12),
          if (!c.estMere) ...[
            Text('Activer le mode mère',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
                'Le relais déclare la mère : il exige le secret de la mère et la clé de clinique, saisis ici et jamais conservés dans le fichier des réglages.'),
            const SizedBox(height: 8),
            TextField(
                key: const Key('relais'),
                controller: _relais,
                decoration: const InputDecoration(
                    labelText: 'Adresse du relais',
                    hintText: 'sighcnt.nassieratoo.com')),
            _champSecret('secret', _secret, 'Secret de la mère'),
            _champSecret('cle', _cle, 'Clé de clinique'),
            TextField(
                key: const Key('nom'),
                controller: _nom,
                decoration:
                    const InputDecoration(labelText: 'Nom de ce poste')),
            if (_erreur != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_erreur!,
                    key: const Key('erreur'),
                    style: TextStyle(color: ThemeSigh.danger)),
              ),
            const SizedBox(height: 12),
            Wrap(spacing: 12, runSpacing: 8, children: [
              FilledButton.icon(
                  key: const Key('activer'),
                  onPressed: _occupe ? null : _activer,
                  icon: const Icon(Icons.dns),
                  label:
                      Text(_occupe ? 'Activation…' : 'Activer le mode mère')),
              // Reprise après sinistre : proposée SEULEMENT quand le relais a dit « une mère existe » (jamais d'emblée).
              if (_codeErreur == 'mere_deja_active' || _codeErreur == 'confirmation_remplacement_invalide') ...[
                SizedBox(
                    width: 320,
                    child: TextField(
                        key: const Key('confirmation-remplacement'),
                        controller: _confirmation,
                        decoration: InputDecoration(labelText: 'Nom de l’ancienne mère${_ancienneMere == null ? '' : ' (« $_ancienneMere »)'}'))),
                OutlinedButton(
                    key: const Key('remplacer'),
                    onPressed: _occupe ? null : () => _activer(remplacer: true),
                    child: const Text('Remplacer la mère silencieuse')),
              ],
            ]),
          ] else ...[
            Text('Désactiver le mode mère',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
                'Arrête le service de synchronisation, libère la place au relais, conserve toutes les données. Le secret de la mère est demandé.'),
            _champSecret('secret', _secret, 'Secret de la mère'),
            const SizedBox(height: 12),
            OutlinedButton.icon(
                key: const Key('desactiver'),
                onPressed: _occupe ? null : _desactiver,
                icon: const Icon(Icons.power_settings_new),
                label: const Text('Désactiver le mode mère')),
          ],
    ];
  }
}
