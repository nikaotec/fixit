import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/firestore_quotation_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/neumorphic_button.dart';
import '../widgets/signature_pad_widget.dart';

class QuotationApprovalScreen extends StatefulWidget {
  final String quotationId;

  const QuotationApprovalScreen({super.key, required this.quotationId});

  @override
  State<QuotationApprovalScreen> createState() =>
      _QuotationApprovalScreenState();
}

class _QuotationApprovalScreenState extends State<QuotationApprovalScreen> {
  bool _isSaving = false;
  Uint8List? _signatureBytes;

  Future<void> _approve() async {
    HapticFeedback.mediumImpact();
    if (_signatureBytes == null || _signatureBytes!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, assine para aprovar.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await FirestoreQuotationService.approveQuotation(
        widget.quotationId,
        _signatureBytes!,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Orçamento aprovado com sucesso!')),
      );
      // Retorna true indicando sucesso
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Error approving quotation: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao aprovar: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Aprovação Digital'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Aprovação do Orçamento',
                style: AppTypography.headline2.copyWith(
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Ao assinar abaixo, você concorda com os valores e serviços descritos no orçamento prévio.',
                style: AppTypography.bodyText.copyWith(
                  color: isDark ? AppColors.slate300 : AppColors.slate700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SignaturePadWidget(
                          onSaved: (bytes) {
                            setState(() {
                              _signatureBytes = bytes;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              NeumorphicButton(
                onPressed: _isSaving ? () {} : _approve,
                isPrimary: true,
                color: AppColors.success,
                child: _isSaving
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_circle, color: Colors.white),
                          const SizedBox(width: 8),
                          Text(
                            'Confirmar Aprovação',
                            style: AppTypography.button.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
