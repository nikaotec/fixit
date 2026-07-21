import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/quotation_model.dart';
import '../services/firestore_quotation_service.dart';
import '../theme/app_typography.dart';
import '../theme/app_colors.dart';
import '../widgets/neumorphic_container.dart';
import '../widgets/neumorphic_button.dart';
import 'package:intl/intl.dart';
import 'quotation_approval_screen.dart';

class QuotationPreviewScreen extends StatefulWidget {
  final String quotationId;

  const QuotationPreviewScreen({super.key, required this.quotationId});

  @override
  State<QuotationPreviewScreen> createState() => _QuotationPreviewScreenState();
}

class _QuotationPreviewScreenState extends State<QuotationPreviewScreen> {
  QuotationModel? _quotation;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadQuotation();
  }

  Future<void> _loadQuotation() async {
    try {
      final q = await FirestoreQuotationService.getById(widget.quotationId);
      if (q != null) {
        setState(() {
          _quotation = q;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Orçamento não encontrado.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Erro ao carregar orçamento: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _sendToClient() async {
    if (_quotation == null) return;

    // In a real flow, this would change state to 'sent', generate PDF, and open share dialog
    // We update the status to sent and navigate back to execution flow.
    setState(() => _isLoading = true);
    try {
      _quotation!.status = 'sent';
      _quotation!.updatedAt = DateTime.now();
      await FirestoreQuotationService.update(_quotation!.id, {
        'status': 'sent',
        'updatedAt': _quotation!.updatedAt!.toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Orçamento marcado como enviado e pronto para aprovação do cliente!',
            ),
          ),
        );
        Navigator.pop(context); // Pop preview
        Navigator.pop(context); // Pop editor (back to OS flow)
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.errorSending(e.toString()))));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : AppColors.backgroundLight,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _quotation == null) {
      return Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context)!.errorTitle)),
        body: Center(child: Text(_error ?? 'Unknown error')),
      );
    }

    final formatCurrency = NumberFormat.simpleCurrency(locale: 'pt_BR');
    final q = _quotation!;
    final subtotalParts = q.items.fold(0.0, (sum, i) => sum + i.total);
    final subtotalLabor = q.labor.fold(0.0, (sum, l) => sum + l.total);
    final total = subtotalParts + subtotalLabor - (q.discount ?? 0.0);

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Pré-visualização do Orçamento',
          style: AppTypography.headline3.copyWith(
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(
          color: isDark ? Colors.white : AppColors.textPrimary,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Info
            NeumorphicContainer(
              padding: const EdgeInsets.all(16),
              color: isDark ? AppColors.slate800 : AppColors.surfaceLight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'FIXIT SERVIÇOS TÉCNICOS',
                      style: AppTypography.headline1.copyWith(
                        fontSize: 20,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const Divider(),
                  Text(
                    'OS Referência: ${q.orderId}',
                    style: AppTypography.bodyText,
                  ),
                  Text(
                    'Data: ${DateFormat('dd/MM/yyyy').format(q.createdAt)}',
                    style: AppTypography.bodyText,
                  ),
                  Text(
                    'Situação: ${q.status.toUpperCase()}',
                    style: AppTypography.bodyText.copyWith(
                      color: q.status == 'approved'
                          ? AppColors.success
                          : AppColors.warning,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            Text(
              'PEÇAS E COMPONENTES',
              style: AppTypography.headline3.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 8),
            if (q.items.isEmpty)
              Text(AppLocalizations.of(context)!.noPartsAdded)
            else
              ...q.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text('${item.quantity}x ${item.name}')),
                      Text(formatCurrency.format(item.total)),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),
            Text(
              'MÃO DE OBRA',
              style: AppTypography.headline3.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 8),
            if (q.labor.isEmpty)
              Text(AppLocalizations.of(context)!.noServicesAdded)
            else
              ...q.labor.map(
                (labor) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(labor.description)),
                      Text(formatCurrency.format(labor.total)),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 24),
            // Totals
            NeumorphicContainer(
              padding: const EdgeInsets.all(16),
              color: isDark ? AppColors.slate900 : AppColors.slate100,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppLocalizations.of(context)!.subtotalParts),
                      Text(formatCurrency.format(subtotalParts)),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppLocalizations.of(context)!.subtotalServices),
                      Text(formatCurrency.format(subtotalLabor)),
                    ],
                  ),
                  if ((q.discount ?? 0.0) > 0)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Desconto',
                          style: TextStyle(color: AppColors.danger),
                        ),
                        Text(
                          formatCurrency.format(-(q.discount ?? 0.0)),
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ],
                    ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'TOTAL GERAL',
                        style: AppTypography.headline3.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        formatCurrency.format(total),
                        style: AppTypography.headline1.copyWith(
                          color: AppColors.primary,
                          fontSize: 24,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
            NeumorphicButton(
              onPressed: _sendToClient,
              isPrimary: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.send_rounded, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(AppLocalizations.of(context)!.sendToClient),
                ],
              ),
            ),
            const SizedBox(height: 12),
            NeumorphicButton(
              onPressed: () async {
                final approved = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => QuotationApprovalScreen(
                      quotationId: widget.quotationId,
                    ),
                  ),
                );
                if (approved == true) {
                  _loadQuotation(); // Recarrega para exibir o status atualizado
                }
              },
              isPrimary: false,
              color: AppColors.success,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.draw, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'Aprovar Agora (Assinatura Digital)',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
