import 'dart:typed_data';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/material.dart' show TextEditingController;

import '../models/execution_models.dart';
import '../models/local_photo.dart';
import '../models/inventory_item.dart';

class PdfGeneratorService {
  static Future<Uint8List> generateExecutionReport({
    required String orderId,
    required String executionId,
    required List<ExecutionChecklistItem> items,
    required Map<String, bool> itemStatus,
    required Map<String, TextEditingController> observations,
    required Map<String, List<LocalPhoto>> pendingEvidence,
    required List<LocalPhoto> executionPhotos,
    required Uint8List? signatureBytes,
    required String? finalObservation,
    required String orderType,
    required List<InventoryItem> usedParts,
  }) async {
    final pdf = pw.Document();

    // Generate Verification Hash
    final hashInput = '$orderId-$executionId-${signatureBytes?.length ?? 0}';
    final hashBytes = utf8.encode(hashInput);
    final digest = sha256.convert(hashBytes);
    final verificationHash = digest.toString().substring(0, 16).toUpperCase();

    // Primary Brand Color (Cobalt Blue derivative)
    final primaryColor = PdfColor.fromHex('#0047AB');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'FIXIT SOLUTION',
                    style: pw.TextStyle(
                      color: primaryColor,
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Relatório de Execução',
                    style: const pw.TextStyle(
                      fontSize: 14,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Divider(color: primaryColor, thickness: 2),
              pw.SizedBox(height: 16),
            ],
          );
        },
        footer: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Página ${context.pageNumber} de ${context.pagesCount}',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey,
                    ),
                  ),
                  pw.Text(
                    'Hash Seg.: $verificationHash',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
        build: (context) {
          return [
            _buildInfoSection(orderId, executionId, orderType),
            pw.SizedBox(height: 24),

            if (finalObservation != null && finalObservation.trim().isNotEmpty)
              _buildParecerTecnico(finalObservation.trim(), primaryColor),

            if (orderType == 'MANUTENCAO') ...[
              pw.Text(
                'Checklist Executado',
                style: pw.TextStyle(
                  fontSize: 18,
                  color: primaryColor,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 12),
              ..._buildChecklist(items, itemStatus, observations),
              pw.SizedBox(height: 24),
            ],

            if (usedParts.isNotEmpty) ...[
              pw.Text(
                'Peças e Materiais Utilizados',
                style: pw.TextStyle(
                  fontSize: 18,
                  color: primaryColor,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 12),
              _buildPartsSection(usedParts),
              pw.SizedBox(height: 24),
            ],

            pw.Text(
              'Evidências Visuais',
              style: pw.TextStyle(
                fontSize: 18,
                color: primaryColor,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 12),
            _buildPhotosGrid(items, pendingEvidence, executionPhotos),

            pw.SizedBox(height: 32),
            _buildSignature(signatureBytes),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildInfoSection(
    String orderId,
    String executionId,
    String orderType,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: const pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Detalhes da Ordem de Serviço',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [pw.Text('OS ID: $orderId'), pw.Text('Tipo: $orderType')],
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Data de Finalização: ${DateTime.now().toString().split('.')[0]}',
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildParecerTecnico(String text, PdfColor color) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 24),
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: color, width: 1.5),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        color: PdfColor.fromHex('#F4F6F9'),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Parecer Técnico / Conclusões',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(text, style: const pw.TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  static List<pw.Widget> _buildChecklist(
    List<ExecutionChecklistItem> items,
    Map<String, bool> itemStatus,
    Map<String, TextEditingController> observations,
  ) {
    return items.map((item) {
      final status = itemStatus[item.id] ?? false;
      final obs = observations[item.id]?.text ?? '';
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 8),
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              children: [
                pw.Container(
                  width: 12,
                  height: 12,
                  decoration: pw.BoxDecoration(
                    color: status ? PdfColors.green : PdfColors.grey300,
                    shape: pw.BoxShape.circle,
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Text(
                    item.descricao,
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            if (obs.isNotEmpty) ...[
              pw.SizedBox(height: 4),
              pw.Text(
                'Obs: $obs',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ],
        ),
      );
    }).toList();
  }

  static pw.Widget _buildPhotosGrid(
    List<ExecutionChecklistItem> items,
    Map<String, List<LocalPhoto>> pendingEvidence,
    List<LocalPhoto> executionPhotos,
  ) {
    final List<pw.Widget> allPhotos = [];

    for (final photo in executionPhotos) {
      if (photo.mimeType.startsWith('image')) {
        allPhotos.add(_buildPhotoItem(photo.bytes, 'Foto Geral'));
      }
    }

    for (final item in items) {
      final evs = pendingEvidence[item.id] ?? [];
      for (final ev in evs) {
        if (ev.mimeType.startsWith('image')) {
          allPhotos.add(
            _buildPhotoItem(ev.bytes, 'Checklist: ${item.descricao}'),
          );
        }
      }
    }

    if (allPhotos.isEmpty) {
      return pw.Text(
        'Nenhuma evidência fotográfica registrada.',
        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
      );
    }

    return pw.Wrap(spacing: 12, runSpacing: 12, children: allPhotos);
  }

  static pw.Widget _buildPhotoItem(List<int> bytes, String label) {
    return pw.Container(
      width: 140,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Container(
            height: 100,
            width: 140,
            child: pw.Image(
              pw.MemoryImage(Uint8List.fromList(bytes)),
              fit: pw.BoxFit.cover,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSignature(Uint8List? signatureBytes) {
    if (signatureBytes == null || signatureBytes.isEmpty) {
      return pw.SizedBox();
    }
    return pw.Container(
      width: double.infinity,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Container(
            height: 100,
            child: pw.Image(pw.MemoryImage(signatureBytes)),
          ),
          pw.SizedBox(height: 4),
          pw.Container(width: 250, height: 1, color: PdfColors.black),
          pw.SizedBox(height: 4),
          pw.Text(
            'Assinatura do Cliente / Responsável',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.black),
          ),
          pw.Text(
            'Assinado digitalmente via app',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPartsSection(List<InventoryItem> parts) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: {
        0: const pw.FlexColumnWidth(3),
        1: const pw.FlexColumnWidth(1),
        2: const pw.FlexColumnWidth(2),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey100),
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                'Item',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                'Valor Unit.',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                'Link Sugerido',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
        ...parts.map(
          (p) => pw.TableRow(
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(p.name, style: const pw.TextStyle(fontSize: 10)),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  p.price != null && p.price! > 0
                      ? 'R\$ ${p.price!.toStringAsFixed(2)}'
                      : '-',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  p.affiliateUrl ?? '-',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.blue),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
