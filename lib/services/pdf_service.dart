import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/loan.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import 'stats_service.dart';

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
            pw.Text(pdfText(loan.isReturned ? 'Reçu de retour' : 'Reçu de prêt')),
            pw.Divider(),
            line('Livre', loan.bookTitle),
            line('Auteur', loan.author),
            line('Membre', loan.userName),
            line('Emprunté le', formatDate(loan.borrowedAt)),
            line('À rendre le', formatDate(loan.dueAt)),
            if (loan.isReturned) ...[
              line('Rendu le', formatDate(loan.returnedAt)),
              line(
                'Pénalité',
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
              pdfText('Référence : ${loan.id}'),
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
            pw.Text('Aucune donnée.')
          else
            pw.TableHelper.fromTextArray(
              headers: ['Nom', 'Prêts'],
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
            'BookShare - Rapport',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            pdfText('$days derniers jours, au ${formatDate(DateTime.now())}'),
          ),
          pw.SizedBox(height: 12),
          pw.Text(pdfText('Prêts : ${stats.loanCount}')),
          pw.Text(pdfText('Prêts en cours : ${stats.currentLoans}')),
          pw.Text(pdfText('En retard : ${stats.lateLoans}')),
          pw.Text(
            pdfText('Taux de rotation : ${stats.turnover.toStringAsFixed(2)}'),
          ),
          ...table('Livres populaires', stats.popularBooks),
          ...table('Membres actifs', stats.activeMembers),
        ],
      ),
    );
    return document.save();
  }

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
