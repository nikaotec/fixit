import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import '../../services/global_voice_service.dart';
import '../../theme/app_colors.dart';

class VoiceCommandOverlay extends StatefulWidget {
  final Widget child;

  const VoiceCommandOverlay({super.key, required this.child});

  @override
  State<VoiceCommandOverlay> createState() => _VoiceCommandOverlayState();
}

class _VoiceCommandOverlayState extends State<VoiceCommandOverlay>
    with SingleTickerProviderStateMixin {
  final GlobalVoiceService _voiceService = GlobalVoiceService();
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  Offset? _offset;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _voiceService.isListeningNotifier.addListener(_onListeningChanged);
  }

  void _onListeningChanged() {
    if (_voiceService.isListeningNotifier.value) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _voiceService.isListeningNotifier.removeListener(_onListeningChanged);
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final defaultLeft = 18.0;
    final defaultTop = screenSize.height - 150.0;

    final leftPos = _offset?.dx ?? defaultLeft;
    final topPos = _offset?.dy ?? defaultTop;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          widget.child,
          Positioned(
            left: leftPos.clamp(12.0, (screenSize.width - 60.0).clamp(12.0, double.infinity)),
            top: topPos.clamp(40.0, (screenSize.height - 80.0).clamp(40.0, double.infinity)),
            child: GestureDetector(
              onPanUpdate: (details) {
                setState(() {
                  final currentX = _offset?.dx ?? defaultLeft;
                  final currentY = _offset?.dy ?? defaultTop;
                  _offset = Offset(
                    (currentX + details.delta.dx).clamp(12.0, (screenSize.width - 60.0).clamp(12.0, double.infinity)),
                    (currentY + details.delta.dy).clamp(40.0, (screenSize.height - 80.0).clamp(40.0, double.infinity)),
                  );
                });
              },
              onTap: () {
                final userProvider = Provider.of<UserProvider>(
                  context,
                  listen: false,
                );
                _voiceService.toggleListening(userProvider.locale);
              },
              child: ValueListenableBuilder<bool>(
                valueListenable: _voiceService.isListeningNotifier,
                builder: (context, isListening, child) {
                  return AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      final scale = isListening ? _scaleAnimation.value : 1.0;
                      return Transform.scale(
                        scale: scale,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: isListening
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFFE53935),
                                      Color(0xFFC62828),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : const LinearGradient(
                                    colors: [
                                      Color(0xFF1E1E24),
                                      Color(0xFF121216),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: isListening
                                  ? AppColors.danger
                                  : AppColors.primary.withValues(alpha: 0.5),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isListening
                                    ? AppColors.danger.withValues(alpha: 0.5)
                                    : AppColors.primary.withValues(alpha: 0.35),
                                blurRadius: isListening ? 20 : 14,
                                spreadRadius: isListening ? 3 : 1,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isListening
                                    ? Icons.graphic_eq_rounded
                                    : Icons.mic_rounded,
                                color: isListening
                                    ? Colors.white
                                    : AppColors.primary,
                                size: 22,
                              ),
                              if (isListening) ...[
                                const SizedBox(width: 8),
                                const Text(
                                  'Ouvindo...',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

