import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sigh_domaine/sigh_domaine.dart';

import '../kit/qr_code.dart' show QrCodeSigh;
import '../shell/logo_clinique.dart';
import 'piece.dart';

/// Génération PDF des mêmes pièces que l'aperçu — à partir des MÊMES lignes (`lignesTicket`, `TableauEtat.pied`) : l'écran et le papier
/// ne peuvent pas diverger. Polices Liberation (métriques d'Arial/Courier, licence SIL OFL) : le paquet `pdf` n'embarque pas les OTF d'Inter.
class PolicesPdf {
  PolicesPdf(this.sans, this.gras, this.italique, this.mono, this.monoGras);
  final pw.Font sans, gras, italique, mono, monoGras;

  static Future<PolicesPdf> charger() async {
    Future<pw.Font> f(String n) async =>
        pw.Font.ttf(await rootBundle.load('assets/polices/pdf/$n.ttf'));
    return PolicesPdf(
        await f('LiberationSans-Regular'),
        await f('LiberationSans-Bold'),
        await f('LiberationSans-Italic'),
        await f('LiberationMono-Regular'),
        await f('LiberationMono-Bold'));
  }
}

const _mm = PdfPageFormat.mm;

/// Les lignes « cadre » consécutives du ticket de caisse forment UN cadre bordé ; les autres suivent une à une.
List<pw.Widget> _regrouperCadre(List<LigneTicket> lignes, pw.Widget Function(LigneTicket) ligne) {
  final out = <pw.Widget>[];
  final cadre = <LigneTicket>[];
  void vider() {
    if (cadre.isEmpty) return;
    out.add(pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 4),
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.6)),
        child: pw.Column(children: [for (final c in cadre) ligne(c)])));
    cadre.clear();
  }

  for (final l in lignes) {
    if (l.style == StyleLigne.cadre || l.style == StyleLigne.cadreTitre) {
      cadre.add(l);
    } else {
      vider();
      out.add(ligne(l));
    }
  }
  vider();
  return out;
}

/// Rouleau 80 mm : largeur fixe, hauteur selon le contenu (les imprimantes thermiques coupent au bout).
Future<Uint8List> pdfTicket(EntreeTicket? e, String reference, PolicesPdf p,
    {bool compresser = true, IdentiteImprimee identite = IdentiteImprimee.semence, List<LigneTicket>? lignesDirectes}) async {
  final doc = pw.Document(
      compress: compresser,
      title: 'Ticket $reference',
      author: identite.nom);
  final lignes = lignesDirectes ?? lignesTicketCaisse(e!, identite: identite);
  pw.Widget ligne(LigneTicket l) {
    if (l.estTableau) {
      final c = l.cellules!;
      final s = pw.TextStyle(font: l.gras ? p.gras : p.sans, fontSize: 6.5);
      return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Expanded(flex: 5, child: pw.Text(c[0], style: s)),
        pw.Expanded(flex: 1, child: pw.Text(c[1], textAlign: pw.TextAlign.right, style: s)),
        pw.Expanded(flex: 2, child: pw.Text(c[2], textAlign: pw.TextAlign.right, style: s)),
        pw.Expanded(flex: 2, child: pw.Text(c[3], textAlign: pw.TextAlign.right, style: s)),
      ]);
    }
    if (l.style == StyleLigne.fiscal) return pw.Text(l.gauche, style: pw.TextStyle(font: p.mono, fontSize: 6.5));
    if (l.style == StyleLigne.entete) return pw.Padding(padding: const pw.EdgeInsets.only(left: 2), child: pw.Text(l.gauche, style: pw.TextStyle(font: p.sans, fontSize: 6.5)));
    if (l.style == StyleLigne.cadre || l.style == StyleLigne.cadreTitre) {
      return pw.Text(l.gauche,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(font: l.style == StyleLigne.cadreTitre ? p.gras : p.sans, fontSize: l.style == StyleLigne.cadreTitre ? 8.5 : 6.5));
    }
    if (l.estPaire) {
      final s = pw.TextStyle(font: l.gras ? p.gras : p.sans, fontSize: 6.5);
      return pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Flexible(child: pw.Text(l.gauche, style: s)),
            pw.SizedBox(width: 6),
            pw.Text(l.droite!, style: s),
          ]);
    }
    final gras = l.style == StyleLigne.titre ||
        l.style == StyleLigne.centreGras ||
        l.style == StyleLigne.lettres;
    final centre = l.style == StyleLigne.titre ||
        l.style == StyleLigne.centre ||
        l.style == StyleLigne.centreGras;
    return pw.Text(l.gauche,
        textAlign: centre ? pw.TextAlign.center : pw.TextAlign.left,
        style: pw.TextStyle(
            font: gras ? p.gras : p.sans,
            fontSize: l.style == StyleLigne.titre
                ? 8.5
                : (l.style == StyleLigne.centre ? 6 : 6.5)));
  }

  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat(80 * _mm, double.infinity, marginAll: 4 * _mm),
    build: (_) =>
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      ..._regrouperCadre(lignes, ligne),
      pw.SizedBox(height: 3),
      pw.Text('Réf. $reference',
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(font: p.mono, fontSize: 5)),
    ]),
  ));
  return doc.save();
}

/// Le code QR d'un texte au PDF : la matrice de l'encodeur local (`QrCodeSigh.matrice`), modules noirs sur fond blanc, zone de silence de quatre modules.
pw.Widget _qrPdf(String texte, double cote) {
  final m = QrCodeSigh.matrice(texte);
  return pw.Container(
      width: cote,
      height: cote,
      child: pw.CustomPaint(painter: (canvas, taille) {
        final n = m.length + 8;
        final u = taille.x / n;
        canvas.setFillColor(PdfColors.white);
        canvas.drawRect(0, 0, taille.x, taille.y);
        canvas.fillPath();
        canvas.setFillColor(PdfColors.black);
        for (var r = 0; r < m.length; r++) {
          for (var c = 0; c < m[r].length; c++) {
            if (m[r][c]) canvas.drawRect((c + 4) * u, taille.y - (r + 5) * u, u + 0.2, u + 0.2);
          }
        }
        canvas.fillPath();
      }));
}

pw.Widget _ligneRichePdf(LigneRiche l, PolicesPdf p, pw.TextStyle Function(double, {pw.Font? f}) s) {
  final taille = l.type == TypeLigneRiche.titre ? (l.niveau == 1 ? 11.0 : (l.niveau == 2 ? 9.5 : 8.5)) : 8.0;
  final tete = switch (l.type) {
    TypeLigneRiche.puce => '•  ',
    TypeLigneRiche.numero => '${l.numero}.  ',
    TypeLigneRiche.citation => '«  ',
    _ => '',
  };
  pw.TextSpan passage(PassageRiche x) {
    final f = (l.type == TypeLigneRiche.titre || x.gras) ? p.gras : ((x.italique || l.type == TypeLigneRiche.citation) ? p.italique : null);
    final deco = [if (x.souligne || x.lien != null) pw.TextDecoration.underline, if (x.barre) pw.TextDecoration.lineThrough];
    return pw.TextSpan(
        text: x.texte,
        style: s(taille, f: f).copyWith(decoration: deco.isEmpty ? null : pw.TextDecoration.combine(deco)));
  }

  final align = switch (l.alignement) { 'centre' => pw.TextAlign.center, 'droite' => pw.TextAlign.right, 'justifie' => pw.TextAlign.justify, _ => pw.TextAlign.left };
  return pw.Padding(
      padding: pw.EdgeInsets.only(left: l.retrait * 14.0 + (tete.isEmpty ? 0 : 8), bottom: l.type == TypeLigneRiche.titre ? 3 : 1.5, top: l.type == TypeLigneRiche.titre ? 3 : 0),
      child: pw.RichText(
          textAlign: align,
          text: pw.TextSpan(style: s(taille), children: [
            if (tete.isNotEmpty) pw.TextSpan(text: tete, style: s(taille)),
            if (l.passages.isEmpty) pw.TextSpan(text: ' ', style: s(taille)),
            for (final x in l.passages) passage(x),
          ])));
}

/// Le dessin vectoriel au PDF : les MÊMES primitives (millimètres, origine en haut à gauche) que l'aperçu ; les textes sont posés par des widgets, les traits par le canevas.
pw.Widget _dessinPdf(BlocDessin b, PolicesPdf p) {
  const m = PdfPageFormat.mm;
  final h = b.hauteurMm * m;
  PdfColor gris(double g) => PdfColor(g, g, g);
  return pw.SizedBox(
      width: b.largeurMm * m,
      height: h,
      child: pw.Stack(children: [
        pw.CustomPaint(
            size: PdfPoint(b.largeurMm * m, h),
            painter: (canvas, size) {
              for (final q in b.primitives) {
                switch (q) {
                  case TraitD():
                    canvas
                      ..setStrokeColor(gris(q.gris))
                      ..setLineWidth(q.epaisseur * m);
                    if (q.tirets) canvas.setLineDashPattern([1.2 * m, 1.2 * m]);
                    canvas
                      ..drawLine(q.x1 * m, h - q.y1 * m, q.x2 * m, h - q.y2 * m)
                      ..strokePath();
                    if (q.tirets) canvas.setLineDashPattern();
                  case RectD():
                    if (q.remplissage != null) {
                      canvas
                        ..setFillColor(gris(q.remplissage!))
                        ..drawRect(q.x * m, h - (q.y + q.h) * m, q.l * m, q.h * m)
                        ..fillPath();
                    }
                    canvas
                      ..setStrokeColor(PdfColors.black)
                      ..setLineWidth(q.epaisseur * m)
                      ..drawRect(q.x * m, h - (q.y + q.h) * m, q.l * m, q.h * m)
                      ..strokePath();
                  case CercleD():
                    canvas
                      ..setStrokeColor(PdfColors.black)
                      ..setFillColor(PdfColors.black)
                      ..setLineWidth(q.epaisseur * m)
                      ..drawEllipse(q.x * m, h - q.y * m, q.r * m, q.r * m);
                    if (q.plein) {
                      canvas.fillPath();
                    } else {
                      canvas.strokePath();
                    }
                  case CroixD():
                    canvas
                      ..setStrokeColor(PdfColors.black)
                      ..setLineWidth(q.epaisseur * m)
                      ..drawLine((q.x - q.t) * m, h - (q.y - q.t) * m, (q.x + q.t) * m, h - (q.y + q.t) * m)
                      ..drawLine((q.x - q.t) * m, h - (q.y + q.t) * m, (q.x + q.t) * m, h - (q.y - q.t) * m)
                      ..strokePath();
                  case TexteD():
                    break;
                }
              }
            }),
        for (final q in b.primitives.whereType<TexteD>())
          pw.Positioned(
              left: q.centre ? q.x * m - 60 * m : q.x * m,
              top: q.y * m - q.taille * 0.62,
              child: q.centre
                  ? pw.SizedBox(width: 120 * m, child: pw.Text(q.texte, textAlign: pw.TextAlign.center, style: pw.TextStyle(font: q.gras ? p.gras : p.sans, fontSize: q.taille)))
                  : pw.Text(q.texte, style: pw.TextStyle(font: q.gras ? p.gras : p.sans, fontSize: q.taille))),
      ]));
}

/// Un intertitre (ou libellé) solidaire et le bloc court qui le suit : posés ensemble dans un `Inseparable`, ils ne se séparent pas d'une page à l'autre.
class _GroupeSolidaire {
  _GroupeSolidaire(this.blocs);
  final List<BlocPiece> blocs;
}

/// Regroupe chaque suite de `BlocTexte(solidaire: true)` avec le bloc qui la suit, SI ce bloc est court (un paragraphe de 500 caractères au plus, un tableau de 8 lignes au plus) :
/// un bloc plus haut qu'une page ne se pose jamais dans un groupe insécable (la mise en page échouerait), il garde son comportement d'avant.
List<Object> _grouperSolidaires(List<BlocPiece> blocs) {
  final sortie = <Object>[];
  var i = 0;
  while (i < blocs.length) {
    if (blocs[i] is BlocTexte && (blocs[i] as BlocTexte).solidaire) {
      var j = i;
      while (j < blocs.length && blocs[j] is BlocTexte && (blocs[j] as BlocTexte).solidaire) {
        j++;
      }
      final suivant = j < blocs.length ? blocs[j] : null;
      final court = suivant is BlocTexte
          ? suivant.texte.length <= 500
          : (suivant is BlocTableau ? suivant.tableau.lignes.length <= 8 : false);
      if (court) {
        sortie.add(_GroupeSolidaire([...blocs.sublist(i, j), suivant!]));
        i = j + 1;
        continue;
      }
    }
    sortie.add(blocs[i]);
    i++;
  }
  return sortie;
}

/// Le formulaire imprimé au PDF : la MÊME description que l'aperçu (cellules bordées, cases, pointillés, groupe à cellule haute). Les rangées sont des TABLEAUX à une ligne
/// (la hauteur d'une rangée est celle de sa plus haute cellule, sans `stretch` : une rangée « étirée » n'a pas de hauteur finie dans une page qui se découpe).
pw.Widget _formulairePdf(BlocFormulaire b, PolicesPdf p) {
  final trait = pw.BorderSide(width: 0.6);
  pw.TextStyle st({bool gras = false, bool italique = false}) => pw.TextStyle(font: gras ? p.gras : (italique ? p.italique : p.sans), fontSize: 7.5);
  pw.Widget part(PartForm x, [double? t]) => switch (x) {
        TxtForm() => pw.Text(x.texte, style: st(gras: x.gras, italique: x.italique).copyWith(fontSize: t)),
        CaseForm() => pw.Row(mainAxisSize: pw.MainAxisSize.min, children: [
            if (!x.apres && x.libelle.isNotEmpty) pw.Text('${x.libelle} ', style: st().copyWith(fontSize: t)),
            pw.Container(
                width: 9,
                height: 9,
                alignment: pw.Alignment.center,
                decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.6)),
                child: x.cochee ? pw.Text('X', style: st(gras: true)) : null),
            if (!x.apres) pw.SizedBox(width: 6),
            if (x.apres && x.libelle.isNotEmpty) pw.Text(' ${x.libelle}', style: st().copyWith(fontSize: t)),
          ]),
        PointsForm() => x.valeur.trim().isEmpty ? pw.Text(pointillesForm(x.largeurMm), style: st()) : pw.Text(x.valeur, style: st().copyWith(decoration: pw.TextDecoration.underline)),
      };
  pw.Widget contenu(CelluleForm c) => pw.Container(
      constraints: pw.BoxConstraints(minHeight: c.hauteurMm * PdfPageFormat.mm),
      padding: pw.EdgeInsets.symmetric(horizontal: 3, vertical: b.serre ? 0.6 : 2),
      child: pw.Column(crossAxisAlignment: c.centre ? pw.CrossAxisAlignment.center : pw.CrossAxisAlignment.start, children: [
        for (final l in c.lignes) pw.Wrap(alignment: c.centre ? pw.WrapAlignment.center : pw.WrapAlignment.start, crossAxisAlignment: pw.WrapCrossAlignment.center, children: [for (final x in l) part(x, c.taille)]),
      ]));
  pw.Widget rangee(RangeeForm r) => pw.Table(
      columnWidths: {for (var i = 0; i < r.cellules.length; i++) i: pw.FlexColumnWidth(r.cellules[i].flex.toDouble())},
      border: pw.TableBorder(verticalInside: trait),
      children: [pw.TableRow(children: [for (final c in r.cellules) contenu(c)])]);
  pw.Widget filet() => pw.Container(height: 0.6, color: PdfColors.black);
  pw.Widget ligne(LigneFormulaire l) => switch (l) {
        RangeeForm() => rangee(l),
        GroupeForm() => pw.Table(
            columnWidths: {0: pw.FlexColumnWidth(l.flexGauche.toDouble()), 1: pw.FlexColumnWidth(l.flexDroite.toDouble())},
            border: pw.TableBorder(verticalInside: trait),
            children: [
              pw.TableRow(children: [
                pw.Column(children: [
                  for (var i = 0; i < l.gauche.length; i++) ...[if (i > 0) filet(), rangee(l.gauche[i])]
                ]),
                contenu(l.droite),
              ])
            ]),
      };
  return pw.Container(
      decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.6)),
      child: pw.Column(children: [
        for (var i = 0; i < b.lignes.length; i++) ...[if (i > 0) filet(), ligne(b.lignes[i])]
      ]));
}

/// A4 : en-tête légal, titre, filtres, tableaux (total refait), signatures, pied normalisé répété sur chaque page.
Future<Uint8List> pdfA4(PieceA4 x, PolicesPdf p,
    {bool compresser = true}) async {
  final doc = pw.Document(
      compress: compresser,
      title: x.titre,
      author: x.identiteImprimee.nom,
      subject: x.reference);
  final i = x.identiteImprimee;
  pw.TextStyle s(double t, {pw.Font? f}) =>
      pw.TextStyle(font: f ?? p.sans, fontSize: t);
  // Le logo monochrome déposé en base (emplacement « Logo monochrome » de l'identité visuelle) prime ; l'asset est le repli.
  final logo = pw.MemoryImage(LogoClinique.monoDeBase ?? (await rootBundle.load(LogoClinique.assetImpression)).buffer.asUint8List());
  final bleu = PdfColor.fromInt(0xFF12315E);

  pw.Widget entete() => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 6),
        decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: bleu, width: 2.2))),
        child:
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
          pw.Image(logo, width: 48, height: 48),
          pw.SizedBox(width: 12),
          pw.Column(children: [
            pw.Text(i.nomCourt, style: s(18, f: p.gras)),
            pw.Text(
                '${i.bp}   TÉL. : ${i.telephones.join('  /  ')}',
                style: s(7.5)),
            pw.Text('AUTORISATION D’OUVERTURE ${i.autorisation}',
                style: s(7)),
            pw.Text(
                'IFU : ${i.ifu}   RCCM : ${i.rccm}',
                style: s(7, f: p.gras)),
            pw.Text('E-mail : ${i.email}', style: s(7)),
            pw.Text(i.slogan, style: s(7, f: p.italique)),
          ]),
          pw.SizedBox(width: 12),
          pw.SizedBox(width: 48, height: 48),
        ]),
      );

  // La liasse fiscale : en-tête du formulaire (ministère, cabinet, QR du code de dépôt), date de dépôt, dénomination, IFU ; pied de la Direction Générale des Impôts et « n / N ».
  pw.Widget enteteLiasse(EnteteLiasse l) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(flex: 4, child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [for (final t in EnteteLiasse.ministere) pw.Text(t, style: s(8.5, f: p.gras))])),
          pw.Expanded(flex: 3, child: pw.Column(children: [for (var i = 0; i < EnteteLiasse.cabinet.length; i++) pw.Text(EnteteLiasse.cabinet[i], style: s(7, f: i == 2 ? p.gras : null))])),
          pw.Expanded(
              flex: 3,
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                _qrPdf(l.code, 18 * _mm),
                pw.Text('CODE : ${l.code}', style: s(7, f: p.gras)),
              ])),
        ]),
        pw.SizedBox(height: 10),
        for (final (a, b) in l.lignes)
          pw.Padding(padding: const pw.EdgeInsets.only(bottom: 1), child: pw.Row(children: [pw.SizedBox(width: 42 * _mm, child: pw.Text(a, style: s(8, f: p.gras))), pw.Text(b, style: s(8))])),
      ]);

  pw.Widget piedLiasse(pw.Context c) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Expanded(child: pw.Center(child: pw.Text(EnteteLiasse.pied, style: s(6.5, f: p.gras)))),
        pw.Text('${c.pageNumber}/${c.pagesCount}', style: s(6.5, f: p.gras)),
      ]);

  pw.Widget pied(pw.Context c) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: const pw.BoxDecoration(
            border: pw.Border(
                top: pw.BorderSide(color: PdfColors.grey500, width: 0.5))),
        child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                        '${i.nom} — ${i.rccm} — IFU ${i.ifu}',
                        style: s(6)),
                    pw.Text(
                        'Document généré par ${x.utilisateur} le ${dateHeure(x.edite)}',
                        style: s(6)),
                  ]),
              pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Réf. document : ${x.reference}',
                        style: s(6, f: p.mono)),
                    pw.Text(
                        'Page ${c.pageNumber} / ${c.pagesCount} — Édité depuis le SIGH-CNT',
                        style: s(6)),
                  ]),
            ]),
      );

  pw.Widget tableau(TableauEtat t) {
    final pi = t.pied;
    return pw.TableHelper.fromTextArray(
      headers: [for (final c in t.colonnes) c.libelle],
      data: [...t.cellules, if (pi != null) pi],
      headerStyle: s(7.5, f: p.gras),
      cellStyle: s(7.5),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
      border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.4),
      cellAlignments: {
        for (var i = 0; i < t.colonnes.length; i++)
          i: t.colonnes[i].droite
              ? pw.Alignment.centerRight
              : pw.Alignment.centerLeft
      },
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3),
    );
  }

  /// L'organigramme en PDF : les boîtes aux mesures du domaine (millimètres), les connecteurs tracés dessous. L'axe vertical d'un PDF monte : la hauteur se retourne.
  pw.Widget organigramme(OrgMiseEnPage m) {
    final gris = PdfColor.fromInt(0xFF64748B);
    return pw.Center(
        child: pw.SizedBox(
            width: m.largeur * _mm,
            height: m.hauteur * _mm,
            child: pw.Stack(children: [
              pw.Positioned.fill(
                  child: pw.CustomPaint(painter: (canvas, taille) {
                double y(double v) => taille.y - v * _mm;
                canvas
                  ..setStrokeColor(gris)
                  ..setLineWidth(0.35 * _mm)
                  ..setLineCap(PdfLineCap.square);
                for (final t in m.traits) {
                  canvas
                    ..moveTo(t.x1 * _mm, y(t.y1))
                    ..lineTo(t.x2 * _mm, y(t.y2))
                    ..strokePath();
                }
                canvas.setFillColor(gris);
                for (final f in m.fleches) {
                  canvas.moveTo(f.points[0].$1 * _mm, y(f.points[0].$2));
                  for (final q in f.points.skip(1)) {
                    canvas.lineTo(q.$1 * _mm, y(q.$2));
                  }
                  canvas
                    ..closePath()
                    ..fillPath();
                }
              })),
              for (final b in m.boites)
                pw.Positioned(
                    left: b.gauche * _mm,
                    top: b.haut * _mm,
                    child: pw.Container(
                        width: b.largeur * _mm,
                        height: b.hauteur * _mm,
                        padding: const pw.EdgeInsets.symmetric(horizontal: 3),
                        alignment: pw.Alignment.center,
                        decoration: pw.BoxDecoration(
                            color: b.racine ? PdfColor.fromInt(0xFFEEF2F8) : PdfColors.white,
                            border: pw.Border.all(color: b.racine ? bleu : gris, width: 0.6),
                            borderRadius: pw.BorderRadius.circular(1.5)),
                        child: pw.Column(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
                          for (var i = 0; i < b.lignes.length; i++)
                            pw.Text(b.lignes[i], textAlign: pw.TextAlign.center, style: s(i == 0 ? 6.8 : 6.4, f: i == 0 ? p.gras : null)),
                        ]))),
            ])));
  }

  doc.addPage(pw.MultiPage(
    pageFormat: (x.paysage ? PdfPageFormat.a4.landscape : PdfPageFormat.a4).copyWith(
        marginLeft: 12 * _mm,
        marginRight: 12 * _mm,
        marginTop: 12 * _mm,
        marginBottom: 12 * _mm),
    header: (c) => x.liasse != null ? enteteLiasse(x.liasse!) : (c.pageNumber == 1 ? entete() : pw.SizedBox()),
    footer: x.liasse != null ? piedLiasse : pied,
    build: (_) => [
      pw.SizedBox(height: 12),
      if (x.liasse != null)
        pw.Center(child: pw.Text(x.titre.toUpperCase(), style: s(11, f: p.gras)))
      else
      pw.Center(
          child: pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 3, left: 18, right: 18),
              decoration: pw.BoxDecoration(
                  border: pw.Border(
                      bottom: pw.BorderSide(color: bleu, width: 1.5))),
              child: pw.Text(x.titre.toUpperCase(), style: s(12, f: p.gras)))),
      if (x.sousTitre != null)
        pw.Center(child: pw.Text(x.sousTitre!, style: s(8))),
      pw.SizedBox(height: 10),
      if (x.filtres.isNotEmpty)
        pw.Container(
            padding: const pw.EdgeInsets.all(6),
            margin: const pw.EdgeInsets.only(bottom: 10),
            decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey500, width: 0.5)),
            child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('FILTRES APPLIQUÉS À CET ÉTAT',
                      style: s(7, f: p.gras)),
                  for (final f in x.filtres)
                    pw.Text('${f.$1} : ${f.$2}', style: s(7.5)),
                  pw.Text(
                      'L’état ne porte que les enregistrements retenus par ces filtres.',
                      style: s(7, f: p.italique)),
                ])),
      if (x.cartouche.isNotEmpty)
        pw.Container(
            padding: const pw.EdgeInsets.all(6),
            margin: const pw.EdgeInsets.only(bottom: 10),
            decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey500, width: 0.5)),
            child: pw.Wrap(spacing: 16, runSpacing: 2, children: [
              for (final c in x.cartouche)
                pw.SizedBox(
                    width: 230,
                    child: pw.Text('${c.$1} : ${c.$2}', style: s(7.5))),
            ])),
      for (final it in _grouperSolidaires(x.blocs)) ...[
        if (it is _GroupeSolidaire) ...[
          // Un intertitre et le bloc COURT qui le suit se posent dans un `Inseparable` : le groupe passe tout entier à la page suivante plutôt que de laisser le titre seul en bas
          // (un simple `Container` ne suffit pas : il transmet « peut se couper » à son contenu).
          pw.Inseparable(
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            for (final g in it.blocs)
              if (g is BlocTexte)
                pw.Text(g.texte, style: s(8, f: g.gras ? p.gras : (g.italique ? p.italique : null)))
              else if (g is BlocTableau) ...[
                if (g.titre != null) pw.Padding(padding: const pw.EdgeInsets.only(bottom: 3), child: pw.Text(g.titre!.toUpperCase(), style: s(8, f: p.gras))),
                tableau(g.tableau),
              ],
          ])),
          pw.SizedBox(height: 10),
        ] else
        for (final b in [it as BlocPiece]) ...[
        // LOT TFIN : le titre du tableau et le tableau sont deux éléments de la liste, JAMAIS un `Column` : un `Column` ne se coupe pas entre deux pages, et un tableau plus haut qu'une
        // page (la grille tarifaire de 201 lignes) faisait créer des pages sans fin (`PdfTooBigPageException`) dès qu'un pied de page existait. Le `Table` se coupe, son en-tête se répète.
        ...switch (b) {
          BlocTableau() => [
              if (b.titre != null) pw.Text(b.titre!.toUpperCase(), style: s(8, f: p.gras)),
              tableau(b.tableau),
            ],
          BlocTexte() => [
              pw.Text(b.texte, style: s(8, f: b.gras ? p.gras : (b.italique ? p.italique : null)))
            ],
          BlocOrganigramme() => [organigramme(b.miseEnPage)],
          BlocRiche() => [
              for (final l in b.lignes) _ligneRichePdf(l, p, s),
            ],
          SautDePage() => [pw.NewPage()],
          BlocDessin() => [_dessinPdf(b, p)],
          BlocFormulaire() => [_formulairePdf(b, p)],
          BlocCadreFiscal() => [
              pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey600, width: 0.6, style: pw.BorderStyle.dashed)),
                  child: pw.Stack(alignment: pw.Alignment.center, children: [
                    if (b.echantillon)
                      pw.Positioned.fill(
                          child: pw.Center(
                              child: pw.Text('ÉCHANTILLON,\nSANS VALEUR FISCALE',
                                  textAlign: pw.TextAlign.center,
                                  style: pw.TextStyle(font: p.gras, fontSize: 18, color: const PdfColor(0.97, 0.87, 0.87))))),
                    pw.Column(children: [
                      pw.Text(b.titre, style: s(9, f: p.gras)),
                      for (final l in b.lignes) pw.Text(l, textAlign: pw.TextAlign.center, style: s(8.5)),
                      pw.SizedBox(height: 2),
                      _qrPdf(b.qr, 28 * PdfPageFormat.mm),
                      pw.SizedBox(height: 4),
                      if (b.contenuQr != null) pw.Text(b.contenuQr!, textAlign: pw.TextAlign.center, style: s(7)),
                      if (b.pied != null) pw.Text(b.pied!, textAlign: pw.TextAlign.center, style: s(8.5)),
                    ]),
                  ])),
            ],
          BlocQr() => [
              pw.Center(
                  child: pw.Column(children: [
                pw.Container(
                    width: b.cote,
                    height: b.cote,
                    child: pw.CustomPaint(painter: (canvas, taille) {
                      final n = b.matrice.length + 8;
                      final u = taille.x / n;
                      canvas.setFillColor(PdfColors.white);
                      canvas.drawRect(0, 0, taille.x, taille.y);
                      canvas.fillPath();
                      canvas.setFillColor(PdfColors.black);
                      for (var r = 0; r < b.matrice.length; r++) {
                        for (var c = 0; c < b.matrice[r].length; c++) {
                          if (b.matrice[r][c]) canvas.drawRect((c + 4) * u, taille.y - (r + 5) * u, u + 0.2, u + 0.2);
                        }
                      }
                      canvas.fillPath();
                    })),
                if (b.legende != null) pw.Padding(padding: const pw.EdgeInsets.only(top: 6), child: pw.Text(b.legende!, textAlign: pw.TextAlign.center, style: s(9))),
              ])),
            ],
        },
        pw.SizedBox(height: 10),
      ],
      ],
      if (x.lieuDate)
        pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text('Fait à Natitingou, le ${dateLong(x.edite)}',
                style: s(8, f: p.italique))),
      if (x.signatures.isNotEmpty)
        pw.Padding(
            padding: const pw.EdgeInsets.only(top: 28),
            child: pw.Row(children: [
              for (final g in x.signatures.take(4))
                pw.Expanded(
                    child: pw.Column(children: [
                  pw.Text(g.role, style: s(8, f: p.gras)),
                  if (g.nom != null) pw.Text(g.nom!, style: s(7)),
                  pw.SizedBox(height: 32),
                  pw.Container(
                      margin: const pw.EdgeInsets.symmetric(horizontal: 10),
                      height: 0.5,
                      color: PdfColors.grey600),
                  pw.Text(g.mention, style: s(6)),
                ])),
            ])),
    ],
  ));
  return doc.save();
}
