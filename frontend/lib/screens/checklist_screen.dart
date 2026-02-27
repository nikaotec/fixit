import 'package:flutter/material.dart';
import '../models/order.dart';
import 'package:signature/signature.dart';
import 'dart:typed_data';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/neumorphic_container.dart';
import '../widgets/neumorphic_button.dart';

class ChecklistScreen extends StatefulWidget {
  final Order order;

  const ChecklistScreen({super.key, required this.order});

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  final Map<String, bool> _answers = {};
  final Map<String, bool> _photosTaken = {};
  final SignatureController _signatureController = SignatureController(
    penStrokeWidth: 3,
    penColor: AppColors.primary,
    exportBackgroundColor: Colors.white,
  );

  int get _completedCount => _answers.values.where((v) => v).length;

  int get _totalCount => widget.order.checklist.itens.length;

  double get _progress => _totalCount == 0 ? 0 : _completedCount / _totalCount;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDarkTheme
          : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(widget.order.checklist.nome),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: _buildProgressBar(isDark),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Progress indicator text
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Checklist',
                    style: AppTypography.subtitle1.copyWith(
                      color: isDark ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _progress == 1.0
                          ? AppColors.success.withValues(alpha: 0.12)
                          : AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$_completedCount / $_totalCount',
                      style: AppTypography.caption.copyWith(
                        color: _progress == 1.0
                            ? AppColors.success
                            : AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Checklist items
            ...widget.order.checklist.itens.map((item) {
              final isChecked = _answers[item.id] ?? false;
              final hasPhoto = _photosTaken[item.id] ?? false;
              return _buildChecklistItem(item, isChecked, hasPhoto, isDark);
            }),
            const SizedBox(height: 24),
            // Signature section
            _buildSignatureSection(isDark),
            const SizedBox(height: 24),
            // Submit button
            NeumorphicButton(
              onPressed: _submit,
              isPrimary: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Finalizar Ordem',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar(bool isDark) {
    return Container(
      height: 4,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate700 : AppColors.slate200,
        borderRadius: BorderRadius.circular(2),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: _progress,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _progress == 1.0
                  ? [AppColors.success, AppColors.success]
                  : [
                      AppColors.primary,
                      AppColors.primary.withValues(alpha: 0.7),
                    ],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }

  Widget _buildChecklistItem(
    dynamic item,
    bool isChecked,
    bool hasPhoto,
    bool isDark,
  ) {
    return NeumorphicContainer(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      borderRadius: 14,
      child: Row(
        children: [
          // Checkbox
          GestureDetector(
            onTap: () {
              setState(() {
                _answers[item.id] = !isChecked;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isChecked ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isChecked
                      ? AppColors.primary
                      : (isDark ? AppColors.slate500 : AppColors.slate300),
                  width: 2,
                ),
              ),
              child: isChecked
                  ? const Icon(Icons.check, size: 18, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          // Description
          Expanded(
            child: Text(
              item.descricao,
              style: AppTypography.bodyText.copyWith(
                color: isDark ? AppColors.slate200 : AppColors.textPrimary,
                decoration: isChecked ? TextDecoration.lineThrough : null,
                decorationColor: AppColors.slate400,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Camera button (blue → green)
          GestureDetector(
            onTap: () => _simulatePhotoCapture(item.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: hasPhoto
                    ? AppColors.success.withValues(alpha: 0.12)
                    : AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                hasPhoto ? Icons.check_circle : Icons.camera_alt,
                size: 22,
                color: hasPhoto ? AppColors.success : AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignatureSection(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Assinatura',
              style: AppTypography.subtitle1.copyWith(
                color: isDark ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            IconButton(
              onPressed: () => _signatureController.clear(),
              icon: Icon(
                Icons.refresh,
                color: isDark ? AppColors.slate400 : AppColors.slate500,
                size: 22,
              ),
              tooltip: 'Limpar assinatura',
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 180,
          decoration: BoxDecoration(
            color: isDark ? AppColors.slate800 : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Signature(
              controller: _signatureController,
              backgroundColor: isDark ? AppColors.slate800 : Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  void _simulatePhotoCapture(String itemId) {
    // In production, this would open camera and upload
    setState(() {
      _photosTaken[itemId] = true;
    });
  }

  Future<void> _submit() async {
    if (_signatureController.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Assinatura é obrigatória'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }
    final Uint8List? signatureBytes = await _signatureController.toPngBytes();
    if (signatureBytes == null) return;
    // TODO: Send data to backend: answers map + signatureBytes + photos
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _signatureController.dispose();
    super.dispose();
  }
}
