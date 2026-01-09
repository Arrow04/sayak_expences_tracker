import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';

class PdfService {
  Future<void> generateTransactionPdf(List<TransactionModel> transactions, double income, double expense) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.poppinsRegular();
    final boldFont = await PdfGoogleFonts.poppinsBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(
          base: font,
          bold: boldFont,
        ),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Expense Report', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                pw.Text(DateFormat.yMMMMd().format(DateTime.now()), style: const pw.TextStyle(fontSize: 14)),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryItem('Total Income', income, PdfColors.green),
              _buildSummaryItem('Total Expense', expense, PdfColors.red),
              _buildSummaryItem('Balance', income - expense, PdfColors.blue),
            ],
          ),
          pw.SizedBox(height: 30),
          pw.Table.fromTextArray(
            headers: ['Date', 'Title', 'Category', 'Type', 'Amount'],
            data: transactions.map((tx) => [
              DateFormat('MMM d, y').format(tx.date),
              tx.title,
              tx.category,
              tx.type.name.toUpperCase(),
              '${tx.type == TransactionType.income ? '+' : '-'} ${tx.amount.toStringAsFixed(2)}',
            ]).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey900),
            cellAlignment: pw.Alignment.centerLeft,
            cellAlignments: {
              4: pw.Alignment.centerRight,
            },
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  pw.Widget _buildSummaryItem(String title, double amount, PdfColor color) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(title, style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 12)),
        pw.Text('Rs. ${amount.toStringAsFixed(2)}', style: pw.TextStyle(color: color, fontSize: 18, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }
}
