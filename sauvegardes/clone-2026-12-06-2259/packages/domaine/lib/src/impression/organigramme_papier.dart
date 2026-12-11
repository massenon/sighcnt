/// LA MISE EN PAGE DE L'ORGANIGRAMME IMPRIMÉ de la Clinique Nassiera Too (02/12/2026) : l'organigramme papier de la clinique (A4 paysage), un ARBRE de boîtes et de connecteurs, mis en page à partir des
/// FICHES DE POSTES actives (jamais d'un tracé écrit dans le moteur) : ce qui se corrige à l'écran (intitulé, effectif, titulaire, titre porté, rattachement) se retrouve sur la feuille. Port de
/// `orgMiseEnPage` de SIGH-CNT (mêmes mesures que `P.organigramme` de la maquette). Fonction PURE : elle ne lit ni n'écrit rien. L'autre rendu du dépôt (la fiche documentaire à cartouche,
/// `organigramme.dart`) reste disponible ; il n'est plus celui qu'imprime l'écran « Organisation ».
library;

typedef FichePosteOrg = Map<String, Object?>;

bool _vrai(Object? v) => v != null && v != false && v != 0 && v != '';

/// Un nœud de l'arbre des postes actifs, avec le titre de son titulaire (`titreAgent`).
class OrgNoeud {
  OrgNoeud(this.fiche, this.titreAgent);
  final FichePosteOrg fiche;
  final String? titreAgent;
  final List<OrgNoeud> enfants = [];
  String get id => '${fiche['id']}';
  String get poste => '${fiche['poste'] ?? ''}';
}

/// Une boîte dessinée : le poste, sa position et ses dimensions en millimètres dans le cadre, et ses lignes de texte.
class OrgBoite {
  const OrgBoite(this.poste, this.gauche, this.haut, this.largeur, this.hauteur, this.lignes, {this.racine = false});

  /// Un sommet de l'organigramme (aucun parent) : la boîte porte le ton du design system réservé aux sommets.
  final bool racine;
  final String poste;
  final double gauche, haut, largeur, hauteur;
  final List<String> lignes;
}

/// Un trait de connecteur (x1, y1, x2, y2) et une flèche (le triangle d'une descente), en millimètres.
class OrgTrait {
  const OrgTrait(this.x1, this.y1, this.x2, this.y2);
  final double x1, y1, x2, y2;
}

class OrgFleche {
  const OrgFleche(this.points);

  /// Les trois sommets du triangle : (x, y).
  final List<(double, double)> points;
}

class OrgMiseEnPage {
  const OrgMiseEnPage({required this.largeur, required this.hauteur, required this.niveaux, required this.boites, required this.traits, required this.fleches});
  final double largeur, hauteur;
  final int niveaux;
  final List<OrgBoite> boites;
  final List<OrgTrait> traits;
  final List<OrgFleche> fleches;
}

/// Ce que la feuille dit quand aucun poste actif n'est à représenter.
const String orgTexteAucunPoste = 'Aucun poste actif à représenter.';

/// Les mesures par défaut, en millimètres : la feuille A4 paysage offre 273 mm de large (12 mm de marge de chaque côté).
class OrgOptions {
  const OrgOptions({this.largeur = 273, this.hauteurMax = 120, this.hauteurBoite = 19, this.ecartMin = 6, this.boiteMin = 24, this.boiteMax = 52, this.gouttiere = 2.5});
  final double largeur, hauteurMax, hauteurBoite, ecartMin, boiteMin, boiteMax, gouttiere;
}

class _F {
  _F(this.n, this.parent);
  final OrgNoeud n;
  final _F? parent;
  final List<_F> enfants = [];
  double x = 0, cx = 0, w = 0;
  int fentes = 1;
}

/// La mise en page de l'arbre : un ARBRE ORDONNÉ. Les feuilles se rangent de gauche à droite (une fente chacune), un parent se CENTRE au-dessus de ses enfants (un enfant unique
/// tombe pile dessous) ; une boîte est au moins aussi large que sa fente, et plus quand la rangée a de la place, sans jamais chevaucher sa voisine. Aucun connecteur ne traverse
/// le sous-arbre d'un autre. Rend `null` s'il n'y a aucun poste à représenter.
OrgMiseEnPage? orgMiseEnPage(List<OrgNoeud> racines, {OrgOptions o = const OrgOptions()}) {
  final rangees = <List<_F>>[];
  _F fiche(OrgNoeud n, int niveau, _F? parent) {
    final f = _F(n, parent);
    parent?.enfants.add(f);
    while (rangees.length <= niveau) {
      rangees.add([]);
    }
    rangees[niveau].add(f);
    for (final e in n.enfants) {
      fiche(e, niveau + 1, f);
    }
    if (f.enfants.isNotEmpty) f.fentes = f.enfants.fold(0, (s, c) => s + c.fentes);
    return f;
  }

  final forets = [for (final r in racines) fiche(r, 0, null)];
  if (rangees.isEmpty) return null;
  final total = forets.fold<int>(0, (s, f) => s + f.fentes);
  void placer(List<_F> liste, double debut) {
    for (final f in liste) {
      if (f.enfants.isNotEmpty) {
        placer(f.enfants, debut);
        f.cx = (f.enfants.first.cx + f.enfants.last.cx) / 2;
      } else {
        f.cx = debut + 0.5;
      }
      debut += f.fentes;
    }
  }

  placer(forets, 0);
  final w = o.largeur;
  final fente = w / total;
  final bw = (fente - o.gouttiere).clamp(o.boiteMin, o.boiteMax).toDouble();
  final bh = o.hauteurBoite;
  final nb = rangees.length;
  final ecart = nb > 1 ? ((o.hauteurMax - nb * bh) / (nb - 1)).clamp(o.ecartMin, 14.0 < o.ecartMin ? o.ecartMin : 14.0).toDouble() : 0.0;
  final hTotal = nb * bh + (nb - 1) * ecart;
  double haut(int r) => r * (bh + ecart);
  for (final rg in rangees) {
    for (final f in rg) {
      f.x = f.cx * fente;
    }
  }
  for (final rg in rangees) {
    for (var i = 0; i < rg.length; i++) {
      final f = rg[i];
      var dispo = [2 * f.x, 2 * (w - f.x)].reduce((a, b) => a < b ? a : b);
      if (i > 0) dispo = dispo < f.x - rg[i - 1].x - o.gouttiere ? dispo : f.x - rg[i - 1].x - o.gouttiere;
      if (i < rg.length - 1) dispo = dispo < rg[i + 1].x - f.x - o.gouttiere ? dispo : rg[i + 1].x - f.x - o.gouttiere;
      final large = dispo > bw ? dispo : bw;
      f.w = large < o.boiteMax ? large : o.boiteMax;
    }
  }
  final traits = <OrgTrait>[];
  final fleches = <OrgFleche>[];
  for (var r = 0; r < rangees.length; r++) {
    for (final p in rangees[r].where((f) => f.enfants.isNotEmpty)) {
      final yb = haut(r) + bh, yh = haut(r + 1);
      final ym = yb + (yh - yb) / 2;
      final xs = [for (final c in p.enfants) c.x, p.x];
      traits.add(OrgTrait(p.x, yb, p.x, ym));
      traits.add(OrgTrait(xs.reduce((a, b) => a < b ? a : b), ym, xs.reduce((a, b) => a > b ? a : b), ym));
      for (final c in p.enfants) {
        traits.add(OrgTrait(c.x, ym, c.x, yh - 0.6));
        fleches.add(OrgFleche([(c.x - 0.9, yh - 1.8), (c.x, yh - 0.2), (c.x + 0.9, yh - 1.8)]));
      }
    }
  }
  final boites = <OrgBoite>[];
  for (var r = 0; r < rangees.length; r++) {
    for (final f in rangees[r]) {
      final n = f.n;
      final eff = n.fiche['effectif'];
      final e = eff is num ? eff.toInt() : (num.tryParse('${eff ?? ''}')?.toInt() ?? 0);
      final lignes = <String>['${n.poste} (${e.toString().padLeft(2, '0')})'];
      if (_vrai(n.fiche['titulaire'])) {
        lignes.add('${n.fiche['titulaire']}${_vrai(n.titreAgent) ? ' (${n.titreAgent})' : ''}${_vrai(n.fiche['chef']) ? ' C/S' : ''}');
      }
      boites.add(OrgBoite(n.poste, f.x - f.w / 2, haut(r), f.w, bh, lignes, racine: f.parent == null));
    }
  }
  return OrgMiseEnPage(largeur: w, hauteur: hTotal, niveaux: nb, boites: boites, traits: traits, fleches: fleches);
}
