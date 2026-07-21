import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';

import '../models/order.dart';
import '../services/firestore_order_service.dart';
import '../services/firestore_execution_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class ExecutionReportPreviewScreen extends StatefulWidget {
  final String executionId;
  final String orderId;

  const ExecutionReportPreviewScreen({
    super.key,
    required this.executionId,
    required this.orderId,
  });

  @override
  State<ExecutionReportPreviewScreen> createState() =>
      _ExecutionReportPreviewScreenState();
}

class _ExecutionReportPreviewScreenState
    extends State<ExecutionReportPreviewScreen> {
  Order? _order;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    try {
      final order = await FirestoreOrderService.getById(id: widget.orderId);
      if (mounted) {
        setState(() {
          _order = order;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to load order for PDF actions: $e');
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _shareViaWhatsApp() async {
    final clientPhone = _order?.cliente?.telefone;
    if (clientPhone == null || clientPhone.isEmpty) {
      _showSnack('Cliente não possui telefone cadastrado.');
      return;
    }

    try {
      final pdfBytes = await FirestoreExecutionService.generateReport(
        orderId: widget.orderId,
        executionId: widget.executionId,
      );
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/Relatorio_OS_${widget.orderId}.pdf');
      await file.writeAsBytes(pdfBytes);

      final cleanPhone = clientPhone.replaceAll(RegExp(r'[^\d]'), '');
      // Usa a URL do WhatsApp para iniciar a conversa direto no número
      final whatsappUrl = Uri.parse('https://wa.me/$cleanPhone?text=Olá, segue o Relatório de Execução da OS ${widget.orderId}.');
      
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      }
      
      // Compartilha o arquivo para que o usuário possa selecionar o contato no WhatsApp
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Relatório de Execução da OS ${widget.orderId}',
      );
    } catch (e) {
      _showSnack('Erro ao compartilhar por WhatsApp: $e');
    }
  }

  Future<void> _shareViaEmail() async {
    final clientEmail = _order?.cliente?.email;
    
    try {
      final pdfBytes = await FirestoreExecutionService.generateReport(
        orderId: widget.orderId,
        executionId: widget.executionId,
      );
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/Relatorio_OS_${widget.orderId}.pdf');
      await file.writeAsBytes(pdfBytes);

      if (clientEmail != null && clientEmail.isNotEmpty) {
        final emailUri = Uri(
          scheme: 'mailto',
          path: clientEmail,
          queryParameters: {
            'subject': 'Relatório de Execução da OS ${widget.orderId}',
            'body': 'Olá, segue em anexo o Relatório de Execução da Ordem de Serviço ${widget.orderId}.',
          },
        );
        if (await canLaunchUrl(emailUri)) {
          await launchUrl(emailUri);
        }
      }

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Relatório de Execução da OS ${widget.orderId}',
      );
    } catch (e) {
      _showSnack('Erro ao compartilhar por e-mail: $e');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDarkTheme
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Visualizar PDF'),
        actions: _loading
            ? null
            : [
                if (_order?.cliente?.telefone != null)
                  IconButton(
                    icon: const Icon(Icons.chat_bubble_outline),
                    tooltip: 'Enviar por WhatsApp',
                    onPressed: _shareViaWhatsApp,
                  ),
                IconButton(
                  icon: const Icon(Icons.mail_outline),
                  tooltip: 'Enviar por E-mail',
                  onPressed: _shareViaEmail,
                ),
              ],
      ),
      body: PdfPreview(
        build: (format) async {
          return FirestoreExecutionService.generateReport(
            orderId: widget.orderId,
            executionId: widget.executionId,
          );
        },
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
        loadingWidget: Center(
          child: Text(
            'Gerando relatório...',
            style: AppTypography.bodyText.copyWith(
              color: isDark ? AppColors.slate300 : AppColors.slate600,
            ),
          ),
        ),
      ),
    );
  }
}
