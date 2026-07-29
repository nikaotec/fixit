import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  Uint8List? _signatureBytes;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        if (_signatureBytes != null) ...[
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate800 : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? AppColors.slate600 : AppColors.slate300,
              ),
            ),
            child: Center(
              child: Image.memory(
                _signatureBytes!,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _signatureBytes = null;
                  });
                  widget.onSaved(null);
                },
                icon: const Icon(Icons.clear, color: Colors.red),
                label: Text(
                  'Limpar Assinatura',
                  style: AppTypography.button.copyWith(color: Colors.red),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _openFullscreenSignature,
                icon: const Icon(Icons.edit, color: AppColors.primary),
                label: Text(
                  'Refazer',
                  style: AppTypography.button.copyWith(color: AppColors.primary),
                ),
              ),
            ],
          ),
        ] else ...[
          InkWell(
            onTap: _openFullscreenSignature,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: isDark ? AppColors.slate800 : AppColors.slate100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark ? AppColors.slate700 : AppColors.slate300,
                  style: BorderStyle.solid,
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.draw, size: 36, color: AppColors.primary),
                    const SizedBox(height: 8),
                    Text(
                      'Toque para assinar em tela cheia',
                      style: AppTypography.bodyText.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openFullscreenSignature() async {
    final bytes = await Navigator.push<Uint8List?>(
      context,
      MaterialPageRoute(
        builder: (_) => const FullscreenSignaturePage(),
        fullscreenDialog: true,
      ),
    );
    if (bytes != null && mounted) {
      setState(() {
        _signatureBytes = bytes;
      });
      widget.onSaved(bytes);
    }
  }
}

class FullscreenSignaturePage extends StatefulWidget {
  const FullscreenSignaturePage({super.key});

  @override
  State<FullscreenSignaturePage> createState() => _FullscreenSignaturePageState();
}

class _FullscreenSignaturePageState extends State<FullscreenSignaturePage> {
  late SignatureController _controller;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _controller = SignatureController(
      penStrokeWidth: 4,
      penColor: Colors.white,
      exportBackgroundColor: Colors.black87,
    );
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        return true;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Assinatura do Cliente',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => _controller.clear(),
                          icon: const Icon(Icons.clear, color: Colors.redAccent),
                          label: const Text('Limpar', style: TextStyle(color: Colors.redAccent)),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () => Navigator.pop(context, null),
                          icon: const Icon(Icons.close, color: Colors.white),
                          label: const Text('Cancelar', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    border: Border.all(color: Colors.grey.shade800),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Signature(
                    controller: _controller,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (_controller.isNotEmpty) {
                      final bytes = await _controller.toPngBytes();
                      if (mounted) {
                        Navigator.pop(context, bytes);
                      }
                    } else {
                      if (mounted) {
                        Navigator.pop(context, null);
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  icon: const Icon(Icons.check, color: Colors.white),
                  label: const Text('Confirmar Assinatura', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
