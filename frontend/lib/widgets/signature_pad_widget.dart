import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:signature/signature.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class SignaturePadWidget extends StatefulWidget {
  final Function(Uint8List?) onSaved;
  const SignaturePadWidget({super.key, required this.onSaved});

  @override
  SignaturePadWidgetState createState() => SignaturePadWidgetState();
}

class SignaturePadWidgetState extends State<SignaturePadWidget> {
  late SignatureController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.white,
      exportBackgroundColor: Colors.transparent,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _exportSignature() async {
    if (_controller.isNotEmpty) {
      final exportedSignature = await _controller.toPngBytes();
      widget.onSaved(exportedSignature);
    } else {
      widget.onSaved(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.slate800 : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark ? AppColors.slate600 : AppColors.slate300,
            ),
          ),
          child: Signature(
            controller: _controller,
            height: 200,
            backgroundColor: Colors.transparent,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextButton.icon(
              onPressed: () {
                _controller.clear();
                widget.onSaved(null);
              },
              icon: const Icon(Icons.clear, color: Colors.red),
              label: Text(
                'Limpar Assinatura',
                style: AppTypography.button.copyWith(color: Colors.red),
              ),
            ),
            ElevatedButton.icon(
              onPressed: _exportSignature,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size(0, 48), // Hitbox > 48dp
              ),
              icon: const Icon(Icons.save, color: Colors.white),
              label: Text(
                'Confirmar',
                style: AppTypography.button.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
