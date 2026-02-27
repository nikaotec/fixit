import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/quotation.dart';

class QuotationPdfService {
  /// Gera o arquivo PDF baseado no [QuotationModel]
  static Future<Uint8List> generateQuotationPdf(
    QuotationModel quotation, {
    String customerName = 'Cliente Não Informado',
    String document = '',
    Uint8List? signatureImage,
  }) async {
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: await PdfGoogleFonts.interRegular(),
        bold: await PdfGoogleFonts.interBold(),
      ),
    );

    // Definindo as cores da paleta Cobalt Enterprise
    final cobaltBlue = PdfColor.fromHex('#0b3fda');
    final darkGray = PdfColor.fromHex('#333333');
    final lightGray = PdfColor.fromHex('#f5f5f5');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'FIXIT ENTERPRISE',
                    style: pw.TextStyle(
                      color: cobaltBlue,
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Orçamento #${quotation.id.substring(0, 6).toUpperCase()}',
                    style: pw.TextStyle(
                      color: darkGray,
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'OS Ref: ${quotation.orderId}',
                style: const pw.TextStyle(fontSize: 12),
              ),
              pw.SizedBox(height: 20),
              pw.Divider(color: cobaltBlue, thickness: 2),
              pw.SizedBox(height: 20),
            ],
          );
        },
        build: (pw.Context context) {
          return [
            // Informações do Cliente
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: lightGray,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'DADOS DO CLIENTE',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: cobaltBlue,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text('Nome: $customerName'),
                  if (document.isNotEmpty) pw.Text('CPF/CNPJ: $document'),
                ],
              ),
            ),
            pw.SizedBox(height: 24),

            // Tabela de Itens (Peças)
            pw.Text(
              'PEÇAS E MATERIAIS',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: cobaltBlue,
              ),
            ),
            pw.SizedBox(height: 8),
            _buildItemsTable(quotation.items),
            pw.SizedBox(height: 16),

            // Resumo Financeiro
            pw.Container(
              alignment: pw.Alignment.centerRight,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  _buildCostRow('Total Peças:', quotation.partsTotal),
                  _buildCostRow('Mão de Obra:', quotation.laborCost),
                  if (quotation.discount > 0)
                    _buildCostRow('Desconto:', -quotation.discount),
                  pw.SizedBox(height: 8),
                  pw.Container(width: 200, child: pw.Divider()),
                  pw.SizedBox(height: 8),
                  pw.Row(
                    mainAxisSize: pw.MainAxisSize.min,
                    children: [
                      pw.Text(
                        'TOTAL: ',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'R\$ ${quotation.grandTotal.toStringAsFixed(2)}',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: cobaltBlue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 40),

            // Assinatura
            if (signatureImage != null)
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Image(pw.MemoryImage(signatureImage), height: 100),
                  pw.Container(width: 250, child: pw.Divider()),
                  pw.Text(
                    'Assinatura do Cliente',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                  pw.Text(
                    customerName,
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Data: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              )
            else
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.SizedBox(height: 60),
                  pw.Container(width: 250, child: pw.Divider()),
                  pw.Text(
                    'Assinatura do Cliente',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                ],
              ),
          ];
        },
        footer: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Divider(),
              pw.SizedBox(height: 8),
              pw.Text(
                'Documento gerado pelo aplicativo FixIT - Tecnologias Em Campo',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
              ),
              pw.Text(
                'Página ${context.pageNumber} de ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildItemsTable(List<QuotationItem> items) {
    if (items.isEmpty) {
      return pw.Text(
        'Nenhuma peça adicionada.',
        style: const pw.TextStyle(color: PdfColors.grey),
      );
    }

    return pw.TableHelper.fromTextArray(
      headers: ['Item', 'Qtd', 'Vlr Unit', 'Subtotal'],
      data: items.map((item) {
        return [
          item.name,
          item.quantity.toString(),
          'R\$ ${item.unitPrice.toStringAsFixed(2)}',
          'R\$ ${item.totalPrice.toStringAsFixed(2)}',
        ];
      }).toList(),
      headerStyle: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#0b3fda')),
      cellHeight: 30,
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.center,
        2: pw.Alignment.centerRight,
        3: pw.Alignment.centerRight,
      },
    );
  }

  static pw.Row _buildCostRow(String label, double value) {
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Container(
          width: 100,
          child: pw.Text(label, textAlign: pw.TextAlign.right),
        ),
        pw.SizedBox(width: 16),
        pw.Container(
          width: 80,
          child: pw.Text(
            'R\$ ${value.toStringAsFixed(2)}',
            textAlign: pw.TextAlign.right,
          ),
        ),
      ],
    );
  }
}
