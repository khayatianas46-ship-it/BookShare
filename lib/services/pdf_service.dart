import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/loan.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import 'library_forms.dart';
import 'stats_service.dart';
import '../utils/i18n.dart';

/// Les polices PDF de base n'ont que les caractères Latin-1 : les accents
/// passent, les autres signes sont remplacés.
String pdfText(String value) {
  final cleaned = value
      .replaceAll('’', "'")
      .replaceAll('‘', "'")
      .replaceAll('“', '"')
      .replaceAll('”', '"')
      .replaceAll('œ', 'oe')
      .replaceAll('Œ', 'Oe')
      .replaceAll('…', '...')
      .replaceAll(RegExp('[–—]'), '-')
      .replaceAll('\u202f', ' ');
  return String.fromCharCodes(
    cleaned.runes.map((rune) => rune > 255 ? 0x3f : rune),
  );
}

class PdfService {
  Future<Uint8List> buildReceipt(Loan loan) {
    final document = pw.Document();
    pw.Widget line(String label, String value) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 4),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(width: 110, child: pw.Text(pdfText(label))),
              pw.Expanded(
                child: pw.Text(
                  pdfText(value),
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
            ],
          ),
        );
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'BookShare',
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(pdfText(
                loan.isReturned ? tr('Reçu de retour') : tr('Reçu de prêt'))),
            pw.Divider(),
            line(tr('Livre'), loan.bookTitle),
            line(tr('Auteur'), loan.author),
            line(tr('Membre'), loan.userName),
            line(tr('Emprunté le'), formatDate(loan.borrowedAt)),
            line(tr('À rendre le'), formatDate(loan.dueAt)),
            if (loan.isReturned) ...[
              line(tr('Rendu le'), formatDate(loan.returnedAt)),
              line(
                tr('Pénalité'),
                '${loan.penalty.toStringAsFixed(2)} ${LibraryConfig.currency}',
              ),
            ],
            pw.SizedBox(height: 20),
            pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: 'bookshare:book:${loan.bookId}',
              width: 80,
              height: 80,
            ),
            pw.Spacer(),
            pw.Text(
              pdfText(tr('Référence : {0}', [loan.id])),
              style: const pw.TextStyle(fontSize: 9),
            ),
          ],
        ),
      ),
    );
    return document.save();
  }

  Future<Uint8List> buildReport(LibraryStats stats, int days) {
    final document = pw.Document();
    List<pw.Widget> table(String title, List<MapEntry<String, int>> rows) => [
          pw.SizedBox(height: 18),
          pw.Text(
            pdfText(title),
            style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (rows.isEmpty)
            pw.Text(pdfText(tr('Aucune donnée.')))
          else
            pw.TableHelper.fromTextArray(
              headers: [pdfText(tr('Nom')), pdfText(tr('Prêts'))],
              data: [
                for (final row in rows) [pdfText(row.key), '${row.value}'],
              ],
            ),
        ];
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(
            pdfText(tr('BookShare - Rapport')),
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            pdfText(tr('{0} derniers jours, au {1}',
                [days, formatDate(DateTime.now())])),
          ),
          pw.SizedBox(height: 12),
          pw.Text(pdfText(tr('Prêts : {0}', [stats.loanCount]))),
          pw.Text(pdfText(tr('Prêts en cours : {0}', [stats.currentLoans]))),
          pw.Text(pdfText(tr('En retard : {0}', [stats.lateLoans]))),
          pw.Text(
            pdfText(tr(
                'Taux de rotation : {0}', [stats.turnover.toStringAsFixed(2)])),
          ),
          ...table(tr('Livres populaires'), stats.popularBooks),
          ...table(tr('Membres actifs'), stats.activeMembers),
        ],
      ),
    );
    return document.save();
  }

  Future<Uint8List> buildForm(LibraryForm form) {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text('BookShare'),
          pw.SizedBox(height: 6),
          pw.Text(
            pdfText(form.title),
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 18),
          for (final line in form.lines)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 9),
              child: line.endsWith(':')
                  ? pw.Row(
                      children: [
                        pw.Text(pdfText(line)),
                        pw.SizedBox(width: 8),
                        pw.Expanded(child: pw.Divider(height: 12)),
                      ],
                    )
                  : pw.Text(pdfText(line)),
            ),
        ],
      ),
    );
    return document.save();
  }

  Future<void> shareForm(LibraryForm form) async => Printing.sharePdf(
        bytes: await buildForm(form),
        filename: form.fileName,
      );

  Future<void> shareReceipt(Loan loan) async => Printing.sharePdf(
        bytes: await buildReceipt(loan),
        filename: 'recu_bookshare.pdf',
      );

  Future<void> shareReport(LibraryStats stats, int days) async =>
      Printing.sharePdf(
        bytes: await buildReport(stats, days),
        filename: 'rapport_bookshare.pdf',
      );
}
