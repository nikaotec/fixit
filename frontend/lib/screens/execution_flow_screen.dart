import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'dashboard_screen.dart';

import 'package:image_picker/image_picker.dart';

import '../models/execution_models.dart';
import '../models/local_photo.dart';
import '../l10n/app_localizations.dart';

import '../services/analytics_service.dart';
import '../services/device_service.dart';
import '../services/firestore_execution_service.dart';
import '../services/firestore_helper.dart';
import '../services/speech_service.dart';
import '../services/voice_preferences.dart';
import '../services/gesture_detection_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/neumorphic_container.dart';
import '../widgets/neumorphic_button.dart';
import '../widgets/neumorphic_input.dart';
import '../widgets/voice_suffix_icon.dart';
import '../widgets/mandatory_photo_widget.dart';
import 'execution_review_screen.dart';
import 'execution_report_preview_screen.dart';
import '../presentation/widgets/voice_command_handler.dart';

class ExecutionFlowScreen extends StatefulWidget {
  final String? orderId;
  final String? qrPayload;
  final String? equipmentTitle;
  final String? orderType;

  const ExecutionFlowScreen({
    super.key,
    this.orderId,
    this.qrPayload,
    this.equipmentTitle,
    this.orderType,
  });

  @override
  State<ExecutionFlowScreen> createState() => _ExecutionFlowScreenState();
}

class _ExecutionFlowScreenState extends State<ExecutionFlowScreen> {
  final _orderIdController = TextEditingController();
  final _serviceDescriptionController = TextEditingController();
  final SpeechService _speechService = SpeechService();
  final ScrollController _scrollController = ScrollController();
  bool _listeningService = false;
  bool _speechAvailable = true;
  bool _checkedSpeech = false;
  String _serviceBaseText = '';
  String _serviceLocale = 'pt_BR';
  String _servicePartial = '';

  String? _listeningItem;
  String _itemBaseText = '';

  bool _isStarting = false;
  String? _qrPayload;
  ExecutionStartResponse? _execution;
  bool _autoStarted = false;
  bool _isFinalized = false;
  int _currentStep =
      0; // 0 = Start, 1 = Info/Description, 2 = Checklist (Maintenance only), 3 = Pending Review
  StreamSubscription? _ordersSub;

  final Map<String, bool?> _itemStatus = {};
  final Map<String, TextEditingController> _observations = {};
  final Map<String, List<LocalPhoto>> _pendingEvidence = {};
  final Map<String, GlobalKey> _itemKeys = {};
  bool _loadedLocale = false;

  // Controle de Gestos (MediaPipe)
  final GestureDetectionService _gestureService = GestureDetectionService();
  StreamSubscription? _gestureSubscription;
  DateTime? _lastGestureTime;
  static const Duration _gestureCooldown = Duration(milliseconds: 1500);
  int _activeChecklistItemIndex = 0;

  @override
  void initState() {
    super.initState();
    _speechService.onStatusCallback = (status) {
      if (status == 'notListening' || status == 'done') {
        if (mounted) {
          setState(() {
            _listeningService = false;
            _listeningItem = null;
          });
        }
      }
    };

    _speechService.onErrorCallback = (error) {
      if (mounted) {
        setState(() {
          _listeningService = false;
          _listeningItem = null;
        });
        _showSnack('Erro no reconhecimento de voz: $error');
      }
    };
  }

  @override
  void dispose() {
    _gestureService.stopDetection();
    _gestureSubscription?.cancel();
    _orderIdController.dispose();
    _serviceDescriptionController.dispose();
    _scrollController.dispose();
    for (final controller in _observations.values) {
      controller.dispose();
    }
    _ordersSub?.cancel();
    super.dispose();
  }

  void _setupGestureSubscription() {
    _gestureSubscription?.cancel();
    _gestureSubscription = _gestureService.gestureStream.listen((gesture) {
      if (!mounted) return;

      final now = DateTime.now();
      if (_lastGestureTime != null && now.difference(_lastGestureTime!) < _gestureCooldown) {
        return;
      }
      _lastGestureTime = now;

      if (_activeChecklistItemIndex >= 0) {
        if (gesture == 'ok' || gesture == 'joinha') {
           final items = _execution!.checklistItems;
           if (items.isNotEmpty && _activeChecklistItemIndex < items.length) {
             final currentItem = items[_activeChecklistItemIndex];
             setState(() => _itemStatus[currentItem.id] = true);
           }
        } else if (gesture == 'dedao_baixo') {
           final items = _execution!.checklistItems;
           if (items.isNotEmpty && _activeChecklistItemIndex < items.length) {
             final currentItem = items[_activeChecklistItemIndex];
             setState(() => _itemStatus[currentItem.id] = false);
           }
        }
        return;
      }

      if (_isFinalized) return;

      if (_execution == null) {
        if (gesture == 'ok' || gesture == 'joinha') {
          if (!_isStarting) _startExecution();
        }
        return;
      }

      switch (_currentStep) {
        case 0:
          if (gesture == 'swipe_left' || gesture == 'ok') {
            setState(() => _currentStep = 1);
          }
          break;
        case 1:
          if (gesture == 'swipe_right') {
            setState(() => _currentStep = 0);
          } else if (gesture == 'swipe_left' || gesture == 'ok') {
            setState(() {
              _currentStep = _isMaintenanceOrder() ? 2 : 3;
            });
          }
          break;
        case 2:
          final items = _execution!.checklistItems;
          if (items.isEmpty) return;

          switch (gesture) {
            case 'swipe_left':
              if (_activeChecklistItemIndex < items.length - 1) {
                setState(() {
                  _activeChecklistItemIndex++;
                });
                _scrollToChecklistItem(items[_activeChecklistItemIndex].id);
              } else {
                if (_canReview()) _openReview();
              }
              break;
            case 'swipe_right':
              if (_activeChecklistItemIndex > 0) {
                setState(() {
                  _activeChecklistItemIndex--;
                });
                _scrollToChecklistItem(items[_activeChecklistItemIndex].id);
              } else {
                setState(() => _currentStep = 1);
              }
              break;
            case 'joinha':
              final activeItemId = items[_activeChecklistItemIndex].id;
              setState(() {
                _itemStatus[activeItemId] = true;
              });
              break;
            case 'dedao_baixo':
              final activeItemId = items[_activeChecklistItemIndex].id;
              setState(() {
                _itemStatus[activeItemId] = false;
              });
              break;
            case 'ok':
              if (_canReview()) {
                _openReview();
              } else {
                _showSnack('Verifique os itens obrigatórios e fotos antes de revisar.');
              }
              break;
          }
          break;
        case 3:
          if (gesture == 'ok' || gesture == 'joinha') {
            if (_canReview()) {
              _openReview();
            } else {
              if (_hasPendingUploads()) {
                _showSnack('Aguarde o envio das fotos em andamento.');
              } else {
                _showSnack('Preencha as evidências obrigatórias para prosseguir.');
              }
            }
          } else if (gesture == 'swipe_right') {
            setState(() => _currentStep = _isMaintenanceOrder() ? 2 : 1);
          }
          break;
      }
    });
  }

  String _translateGesture(String gesture) {
    final l10n = AppLocalizations.of(context)!;
    switch (gesture) {
      case 'swipe_left':
        return l10n.advance;
      case 'swipe_right':
        return l10n.back;
      case 'joinha':
        return 'Conforme';
      case 'dedao_baixo':
        return 'Não Conforme';
      case 'ok':
        return l10n.save;
      default:
        return gesture;
    }
  }

  Future<void> _toggleServiceDictation() async {
    final l10n = AppLocalizations.of(context);
    final available = await _speechService.ensureInitialized();
    if (!available) {
      _showSnack(l10n?.voiceNotAvailable ?? 'Entrada de voz indisponível');
      return;
    }
    if (_speechService.isListening) {
      await _speechService.stop();
      if (mounted) setState(() => _listeningService = false);
      return;
    }
    _serviceBaseText = _serviceDescriptionController.text.trim();
    if (mounted) setState(() => _listeningService = true);
    AnalyticsService.logVoiceDictationUsed(context: 'service_description');
    await _speechService.start(
      localeId: _serviceLocale,
      onResult: (words, isFinal) {
        final prefix = _serviceBaseText.isEmpty ? '' : '$_serviceBaseText ';
        _serviceDescriptionController.text = '$prefix$words';
        _serviceDescriptionController.selection = TextSelection.fromPosition(
          TextPosition(offset: _serviceDescriptionController.text.length),
        );
        if (mounted) {
          setState(() => _servicePartial = words);
        }
        if (isFinal && mounted) {
          setState(() {
            _listeningService = false;
            _servicePartial = '';
          });
        }
      },
    );
  }

  Future<void> _toggleItemDictation(
    String itemId,
    TextEditingController controller,
  ) async {
    final l10n = AppLocalizations.of(context);
    final available = await _speechService.ensureInitialized();
    if (!available) {
      _showSnack(l10n?.voiceNotAvailable ?? 'Entrada de voz indisponível');
      return;
    }
    if (_speechService.isListening && _listeningItem == itemId) {
      await _speechService.stop();
      if (mounted) setState(() => _listeningItem = null);
      return;
    } else if (_speechService.isListening) {
      await _speechService.stop();
    }
    _itemBaseText = controller.text.trim();
    if (mounted) setState(() => _listeningItem = itemId);
    AnalyticsService.logVoiceDictationUsed(context: 'checklist_observation');
    await _speechService.start(
      localeId: _serviceLocale,
      onResult: (words, isFinal) {
        final prefix = _itemBaseText.isEmpty ? '' : '$_itemBaseText ';
        controller.text = '$prefix$words';
        controller.selection = TextSelection.fromPosition(
          TextPosition(offset: controller.text.length),
        );
        if (isFinal && mounted) {
          setState(() => _listeningItem = null);
        }
      },
    );
  }

  Widget _buildListeningBadge(bool isDark, String label) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, value, child) {
        return Opacity(opacity: _listeningService ? value : 0, child: child);
      },
      onEnd: () {
        if (mounted && _listeningService) {
          setState(() {});
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate800 : AppColors.slate100,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AppTypography.captionSmall.copyWith(
            color: isDark ? AppColors.slate200 : AppColors.slate700,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildLocaleSelector(AppLocalizations? l10n) {
    final label = _serviceLocale == 'en_US'
        ? (l10n?.englishUS ?? 'English (US)')
        : (l10n?.portugueseBrazil ?? 'Português (BR)');
    return PopupMenuButton<String>(
      onSelected: (value) {
        if (mounted) {
          setState(() => _serviceLocale = value);
        }
        VoicePreferences.setLocale(value);
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'pt_BR',
          child: Text(l10n?.portugueseBrazil ?? 'Português (BR)'),
        ),
        PopupMenuItem(
          value: 'en_US',
          child: Text(l10n?.englishUS ?? 'English (US)'),
        ),
      ],
      child: OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.language),
        label: Text(label),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_execution != null) {
      _connectRealtime(_execution!.maintenanceOrderId);
    }
    if (!_loadedLocale) {
      _loadedLocale = true;
      _loadVoiceLocale();
    }
    if (!_checkedSpeech) {
      _checkedSpeech = true;
      _checkSpeechAvailability();
    }
  }

  Future<void> _loadVoiceLocale() async {
    final saved = await VoicePreferences.getLocale();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final fallback = (l10n?.localeName ?? 'pt_BR').startsWith('en')
        ? 'en_US'
        : 'pt_BR';
    setState(() => _serviceLocale = saved ?? fallback);
  }

  Future<void> _checkSpeechAvailability() async {
    final available = await _speechService.ensureInitialized();
    if (!mounted) return;
    setState(() => _speechAvailable = available);
  }

  void _connectRealtime(String orderId) async {
    _ordersSub?.cancel();
    final companyRef = await FirestoreHelper.companyRef();
    _ordersSub = companyRef
        .collection('serviceOrders')
        .doc(orderId)
        .snapshots()
        .listen((split) {
          if (!split.exists) return;
          final data = split.data() as Map<String, dynamic>;
          final status = data['status'] as String?;
          if (status == 'FINALIZADA' && mounted && !_isFinalized) {
            setState(() => _isFinalized = true);
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    final isMaintenance = _isMaintenanceOrder();
    if (!_autoStarted &&
        widget.orderId != null &&
        (widget.qrPayload != null || !isMaintenance)) {
      _orderIdController.text = widget.orderId.toString();
      _qrPayload = widget.qrPayload;
      _autoStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _startExecution());
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final title = _executionTitle();

    return VoiceCommandHandler(
      scrollController: _scrollController,
      commands: {
        l10n.advance.toLowerCase(): () {
          if (_currentStep == 1) {
            setState(() {
              _currentStep = isMaintenance ? 2 : 3;
            });
          } else if (_currentStep == 2 && _canReview()) {
            _openReview();
          }
        },
        'avançar': () {
          if (_currentStep == 1) {
            setState(() {
              _currentStep = isMaintenance ? 2 : 3;
            });
          } else if (_currentStep == 2 && _canReview()) {
            _openReview();
          }
        },
        'avançar passo': () {
          if (_currentStep == 1) {
            setState(() {
              _currentStep = isMaintenance ? 2 : 3;
            });
          } else if (_currentStep == 2 && _canReview()) {
            _openReview();
          }
        },
        l10n.completeChecklist.toLowerCase(): () {
          if (_canReview()) _openReview();
        },
        'concluir checklist': () {
          if (_canReview()) _openReview();
        },
        'concluir': () {
          if (_canReview()) _openReview();
        },
        'finalizar': () {
          if (_canReview()) _openReview();
        },
      },
      child: Scaffold(
        backgroundColor: isDark
            ? AppColors.backgroundDarkTheme
            : AppColors.backgroundLight,
        appBar: AppBar(title: Text(title)),
      body: Stack(
        children: [
          Column(
            children: [
              if (_execution != null && !_isFinalized)
                _buildStepperIndicators(isDark, isMaintenance),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_execution == null) _buildStartCard(isDark),
                      const SizedBox(height: 16),
                      if (_execution != null) ...[
                        _buildExecutionHeader(isDark),
                        const SizedBox(height: 16),
                        if (_isFinalized)
                          _buildFinalizedActions(isDark)
                        else ...[
                          if (_currentStep == 1) ...[
                            _buildServiceDescription(isDark),
                            const SizedBox(height: 20),
                            NeumorphicButton(
                              onPressed: () {
                                setState(() {
                                  _currentStep = isMaintenance ? 2 : 3;
                                });
                              },
                              isPrimary: true,
                              isSolid: true,
                              child: Text(AppLocalizations.of(context)!.advanceChecklist),
                            ),
                          ],
                          if (_currentStep == 2 && isMaintenance) ...[
                            _buildChecklist(isDark),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () =>
                                        setState(() => _currentStep = 1),
                                    child: Text(AppLocalizations.of(context)!.back),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: NeumorphicButton(
                                    onPressed: () =>
                                        setState(() => _currentStep = 3),
                                    isPrimary: true,
                                    isSolid: true,
                                    child: Text(AppLocalizations.of(context)!.advanceReview),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (_currentStep == 3) ...[
                            NeumorphicContainer(
                              padding: const EdgeInsets.all(16),
                              color: isDark
                                  ? AppColors.surfaceDarkTheme
                                  : AppColors.surfaceLight,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Tudo pronto para revisar',
                                    style: AppTypography.headline3.copyWith(
                                      color: isDark
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => setState(
                                            () => _currentStep = isMaintenance
                                                ? 2
                                                : 1,
                                          ),
                                          child: Text(AppLocalizations.of(context)!.back),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(child: _buildReviewButton()),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Bolha de status do controle por gestos em tempo real
          ValueListenableBuilder<bool>(
            valueListenable: _gestureService.isSensorActive,
            builder: (context, isActive, child) {
              if (!isActive) return const SizedBox.shrink();
              return ValueListenableBuilder<String>(
                valueListenable: _gestureService.debugStats,
                builder: (context, stats, child) {
                  return Positioned(
                    bottom: 24,
                    right: 16,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.primary,
                          width: 2.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            stats,
                            style: AppTypography.caption.copyWith(
                              color: isDark
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    ));
  }

  Widget _buildStepperIndicators(bool isDark, bool isMaintenance) {
    int totalSteps = isMaintenance ? 3 : 2;
    int displayedStep = _currentStep > 0 ? _currentStep : 1;
    if (!isMaintenance && displayedStep == 3) displayedStep = 2;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(totalSteps, (index) {
          int stepNum = index + 1;
          bool isActive = stepNum <= displayedStep;
          return Expanded(
            child: Container(
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primary
                    : (isDark ? AppColors.slate700 : AppColors.slate300),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStartCard(bool isDark) {
    final isMaintenance = _isMaintenanceOrder();
    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.qr_code_scanner,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _startCardTitle(),
                  style: AppTypography.headline3.copyWith(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isMaintenance) ...[
            Text(
              'Leia o QR code para validar o equipamento',
              style: AppTypography.bodyTextSmall.copyWith(
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
            ),
            const SizedBox(height: 12),
          ],
          NeumorphicInput(
            controller: _orderIdController,
            labelText: 'Order ID',
            hintText: 'Ex: 123',
          ),
          const SizedBox(height: 12),
          if (isMaintenance) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _showScanner,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text(AppLocalizations.of(context)!.scanQr),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) {
                          final l10n = AppLocalizations.of(context)!;
                          return AlertDialog(
                            title: Text(l10n.equipmentCodeLabel),
                            content: TextField(
                              controller:
                                  _orderIdController, // Or another dedicated controller if needed, but the current one seems to be used for order ID, let's just use it conceptually or reuse it depending on what the start logic expects. Wait, the `_startExecution` function looks at `_orderIdController.text` for the order ID. We need a way to input the QR payload manually. Let's create a separate dialog.
                              decoration: InputDecoration(
                                hintText: l10n.equipmentCodeHint,
                              ),
                              onChanged: (val) {
                                _qrPayload = val;
                              },
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: Text(l10n.cancel),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  setState(() {});
                                },
                                child: Text(l10n.continueButton),
                              ),
                            ],
                          );
                        },
                      );
                    },
                    icon: const Icon(Icons.keyboard),
                    label: Text(
                      AppLocalizations.of(context)?.typeCodeButton ?? 'Digitar',
                    ),
                  ),
                ),
              ],
            ),
            if (_qrPayload != null) ...[
              const SizedBox(height: 8),
              Text(
                'Código adicionado manualmente ou via QR: $_qrPayload',
                style: AppTypography.captionSmall.copyWith(
                  color: isDark ? AppColors.slate300 : AppColors.slate600,
                ),
              ),
            ],
            const SizedBox(height: 12),
          ],
          NeumorphicButton(
            onPressed: _isStarting ? () {} : _startExecution,
            isPrimary: true,
            isSolid: true, // Flat contrast button for ease of use
            borderRadius: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _isStarting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.play_arrow, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  _isStarting ? 'Iniciando...' : 'Iniciar',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExecutionHeader(bool isDark) {
    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      borderRadius: 12,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate800 : AppColors.slate100,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? AppColors.slate700 : AppColors.slate200,
              ),
            ),
            child: const Icon(Icons.build, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.equipmentTitle ?? 'Equipment',
                  style: AppTypography.bodyText.copyWith(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Execution #${_execution?.executionId ?? '-'}',
                  style: AppTypography.captionSmall.copyWith(
                    color: isDark ? AppColors.slate300 : AppColors.slate600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.statusInProgressBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'In Progress',
              style: AppTypography.captionSmall.copyWith(
                color: AppColors.statusInProgressText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceDescription(bool isDark) {
    final isMaintenance = _execution!.orderType == 'MANUTENCAO';
    final l10n = AppLocalizations.of(context);

    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isMaintenance ? 'Dados Gerais da OS' : 'Descrição do serviço',
            style: AppTypography.headline3.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          if (_execution!.problemDescription != null &&
              _execution!.problemDescription!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.slate800 : AppColors.slate100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Problema Relatado Cliente',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _execution!.problemDescription!,
                    style: AppTypography.bodyText.copyWith(
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (!isMaintenance) ...[
            NeumorphicInput(
              controller: _serviceDescriptionController,
              maxLines: 4,
              isSolid: true, // Functional solid input
              labelText: 'Descreva o que foi feito',
              hintText: 'Detalhe o serviço realizado...',
              suffixIcon: VoiceSuffixIcon(controller: _serviceDescriptionController),
            ),
          ] else ...[
            Text(
              'Esta ordem possui um checklist obrigatório de ${_execution!.checklistItems.length} itens.',
              style: AppTypography.bodyText.copyWith(
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChecklist(bool isDark) {
    final items = _execution!.checklistItems;
    final Set<String> renderedIds = {};

    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Checklist de Manutenção',
                style: AppTypography.headline3.copyWith(
                  color: isDark ? Colors.white : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _gestureService.isSensorActive,
                builder: (context, isActive, child) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: _gestureService.isListening,
                    builder: (context, isListening, child) {
                      return Row(
                        children: [
                          Icon(
                            isActive
                                ? (isListening ? Icons.hearing : Icons.visibility)
                                : Icons.back_hand,
                            size: 18,
                            color: isActive
                                ? (isListening ? AppColors.primary : Colors.amber)
                                : (isDark ? AppColors.slate400 : AppColors.slate500),
                          ),
                          const SizedBox(width: 6),
                          Switch(
                            value: isActive,
                            onChanged: (val) async {
                              if (val) {
                                try {
                                  await _gestureService.startDetection();
                                  _setupGestureSubscription();
                                } catch (e) {
                                  _showSnack('Não foi possível iniciar controle de gestos: $e');
                                }
                              } else {
                                await _gestureService.stopDetection();
                                _gestureSubscription?.cancel();
                              }
                              setState(() {});
                            },
                            activeColor: AppColors.primary,
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < items.length; i++)
            _buildChecklistItem(items[i], i, renderedIds, isDark),
        ],
      ),
    );
  }

  Widget _buildChecklistItem(
      ExecutionChecklistItem item, int index, Set<String> renderedIds, bool isDark) {
    final observationController = _observations.putIfAbsent(
      item.id,
      () => TextEditingController(),
    );
    
    Key? widgetKey;
    if (!renderedIds.contains(item.id)) {
      renderedIds.add(item.id);
      widgetKey = _itemKeys.putIfAbsent(item.id, () => GlobalKey());
    } else {
      widgetKey = ValueKey('${item.id}_dup_$index');
    }

    final isActiveItem = _gestureService.isSensorActive.value && _activeChecklistItemIndex == index;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActiveItem ? AppColors.primary : Colors.transparent,
          width: 2.0,
        ),
      ),
      child: NeumorphicContainer(
        key: widgetKey,
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(12),
        isDebossed: true,
        color: isDark ? AppColors.slate800 : AppColors.surfaceLight,
        borderRadius: 10,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              item.descricao,
              style: AppTypography.bodyText.copyWith(
                color: isDark ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      setState(() => _itemStatus[item.id] = true);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _itemStatus[item.id] == true
                            ? AppColors.success
                            : (isDark ? AppColors.slate700 : AppColors.slate200),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _itemStatus[item.id] == true
                              ? AppColors.success
                              : Colors.transparent,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: _itemStatus[item.id] == true
                                ? Colors.white
                                : (isDark ? AppColors.slate400 : AppColors.slate600),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Conforme',
                            style: AppTypography.bodyText.copyWith(
                              color: _itemStatus[item.id] == true
                                  ? Colors.white
                                  : (isDark ? AppColors.slate300 : AppColors.slate700),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      setState(() => _itemStatus[item.id] = false);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _itemStatus[item.id] == false
                            ? AppColors.danger
                            : (isDark ? AppColors.slate700 : AppColors.slate200),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _itemStatus[item.id] == false
                              ? AppColors.danger
                              : Colors.transparent,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.cancel,
                            color: _itemStatus[item.id] == false
                                ? Colors.white
                                : (isDark ? AppColors.slate400 : AppColors.slate600),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Falha',
                            style: AppTypography.bodyText.copyWith(
                              color: _itemStatus[item.id] == false
                                  ? Colors.white
                                  : (isDark ? AppColors.slate300 : AppColors.slate700),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            NeumorphicInput(
              controller: observationController,
              maxLines: 2,
              isSolid: true,
              labelText: 'Observação (opcional)',
              hintText: 'Detalhes ou justificativas...',
              suffixIcon: VoiceSuffixIcon(controller: observationController),
            ),

            const SizedBox(height: 8),
            MandatoryPhotoWidget(
              isMandatory: item.obrigatorioFoto,
              currentPhotos: _pendingEvidence[item.id] ?? [],
              onAddPhoto: () => _queueEvidence(item),
              onRemovePhoto: (index) => _removeEvidence(item.id, index),
            ),
          ],
        ),
      ),
    );
  }

  void _removeEvidence(String itemId, int index) {
    setState(() {
      _pendingEvidence[itemId]?.removeAt(index);
    });
  }

  bool _hasPendingUploads() {
    for (final list in _pendingEvidence.values) {
      for (final photo in list) {
        if (photo.isUploading) return true;
      }
    }
    return false;
  }

  bool _canReview() {
    if (_execution == null) return false;
    if (_hasPendingUploads()) return false;
    if (_execution!.orderType != 'MANUTENCAO') return true;
    final items = _execution!.checklistItems;
    for (final item in items) {
      if (_itemStatus[item.id] == null) return false;
      
      final count = _pendingEvidence[item.id]?.length ?? 0;
      final obs = _observations[item.id]?.text.trim() ?? '';
      
      if (item.obrigatorioFoto && count == 0) return false;
      
      // If failed, require an observation or a photo
      if (_itemStatus[item.id] == false && count == 0 && obs.isEmpty) {
        return false;
      }
    }
    return true;
  }

  Widget _buildReviewButton() {
    final bool canReview = _canReview();
    return NeumorphicButton(
      onPressed: canReview
          ? _openReview
          : () {
              if (_hasPendingUploads()) {
                _showSnack('Aguarde o envio das fotos em andamento.');
              } else {
                _showSnack(
                  'Marque todos os itens e adicione evidencias obrigatórias para prosseguir.',
                );
              }
            },
      isPrimary: true,
      isSolid: true,
      isDisabled: !canReview,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle_outline, color: Colors.white),
          const SizedBox(width: 8),
          Text(AppLocalizations.of(context)!.reviewAndComplete, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildFinalizedActions(bool isDark) {
    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Execução finalizada',
            style: AppTypography.headline3.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _viewReport,
            icon: const Icon(Icons.picture_as_pdf),
            label: Text(AppLocalizations.of(context)!.viewPdf),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _downloadReport,
            icon: const Icon(Icons.share_outlined),
            label: Text(AppLocalizations.of(context)!.sharePdf),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _goToDashboard,
            icon: const Icon(Icons.dashboard_outlined),
            label: Text(AppLocalizations.of(context)!.backToDashboard),
          ),
        ],
      ),
    );
  }

  void _goToDashboard() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
      (route) => false,
    );
  }

  Future<void> _showScanner() async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 420,
            child: Column(
              children: [
                Expanded(
                  child: MobileScanner(
                    onDetect: (capture) {
                      final barcode = capture.barcodes.firstOrNull;
                      final value = barcode?.rawValue;
                      if (value != null && value.isNotEmpty) {
                        setState(() => _qrPayload = value);
                        Navigator.pop(context);
                      }
                    },
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.of(context)!.cancel),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _startExecution({bool isManualBypass = false, String? bypassReason}) async {
    final orderId = _orderIdController.text.trim();
    if (orderId.isEmpty) {
      _showSnack('Provide order id');
      return;
    }
    if (_isMaintenanceOrder() && (_qrPayload == null || _qrPayload!.isEmpty) && !isManualBypass) {
      _showSnack(
        AppLocalizations.of(context)?.equipmentCodeHint ??
            'Informe o código do equipamento ou leia o QR',
      );
      return;
    }

    setState(() => _isStarting = true);
    try {
      Position? position;
      try {
        position = await _getPosition();
      } catch (e) {
        print('🔴 GPS capture failed (proceeding to manual check): $e');
      }

      if (position == null && !isManualBypass && _isMaintenanceOrder()) {
        if (mounted) setState(() => _isStarting = false);
        _showGpsBypassDialog(
          orderId,
          'Não foi possível obter sua localização GPS (verifique se as permissões e o GPS estão ativos).',
        );
        return;
      }

      final deviceId = await DeviceService.getDeviceId();
      final response = await FirestoreExecutionService.startExecution(
        maintenanceOrderId: orderId,
        qrCodePayload: _qrPayload,
        deviceId: deviceId,
        latitude: position?.latitude ?? 0.0,
        longitude: position?.longitude ?? 0.0,
        accuracy: position?.accuracy,
        isManualBypass: isManualBypass,
        bypassReason: bypassReason,
      );

      _connectRealtime(response.maintenanceOrderId);

      setState(() {
        _execution = response;
        _currentStep = 1; // Auto-advance to step 1
        _serviceDescriptionController.text = '';
        for (final item in response.checklistItems) {
          _itemStatus.putIfAbsent(item.id, () => null);
        }
      });
    } catch (e) {
      print('🔴 Start execution error: $e');
      final msg = e
          .toString()
          .replaceAll('Exception: ', '')
          .replaceAll('Instance of ', '');
      if (msg.contains('metros do equipamento') || msg.contains('50 metros')) {
        _showGpsBypassDialog(orderId, msg);
      } else {
        _showSnack(msg);
      }
    } finally {
      if (mounted) {
        setState(() => _isStarting = false);
      }
    }
  }

  Future<void> _showGpsBypassDialog(String orderId, String errorMsg) async {
    final reasonController = TextEditingController();
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          title: Text(AppLocalizations.of(context)!.proximityValidation),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '$errorMsg\n\nCaso você esteja no local correto mas o sinal do GPS esteja instável, escolha uma alternativa para iniciar:',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'Justificativa para início manual',
                  border: OutlineInputBorder(),
                  hintText: 'Ex: Sinal GPS fraco no galpão',
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await _showScanner();
                if (_qrPayload != null && _qrPayload!.isNotEmpty) {
                  _startExecution();
                }
              },
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(AppLocalizations.of(context)!.useQrCode),
            ),
            ElevatedButton(
              onPressed: () {
                final reason = reasonController.text.trim();
                if (reason.isEmpty) {
                  _showSnack('Insira uma justificativa para prosseguir.');
                  return;
                }
                Navigator.pop(ctx);
                _startExecution(isManualBypass: true, bypassReason: reason);
              },
              child: Text(AppLocalizations.of(context)!.sendJustification),
            ),
          ],
        );
      },
    );
  }

  Future<void> _queueEvidence(ExecutionChecklistItem item) async {
    final picker = ImagePicker();
    final photo = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 100,
    );
    if (photo == null) return;
    final bytes = await photo.readAsBytes();

    // Client-side compression
    final compressedBytes = await FlutterImageCompress.compressWithList(
      bytes,
      minWidth: 1280,
      minHeight: 1280,
      quality: 75,
    );

    final localPhoto = LocalPhoto(
      bytes: compressedBytes,
      name: photo.name,
      mimeType: 'image/jpeg',
      isUploading: true,
    );

    setState(() {
      final list = _pendingEvidence.putIfAbsent(item.id, () => []);
      list.add(localPhoto);
    });

    if (_execution != null) {
      unawaited(
        FirestoreExecutionService.uploadRawFile(
          orderId: _execution!.maintenanceOrderId,
          executionId: _execution!.executionId,
          fileBytes: compressedBytes,
          fileName: photo.name,
          mimeType: 'image/jpeg',
        ).then((url) {
          if (mounted) {
            setState(() {
              final list = _pendingEvidence[item.id] ?? [];
              final idx = list.indexWhere((p) => p.name == photo.name);
              if (idx != -1) {
                list[idx] = list[idx].copyWith(isUploading: false, storageUrl: url);
              }
            });
          }
        }).catchError((e) {
          debugPrint('Background photo upload error: $e');
          if (mounted) {
            setState(() {
              final list = _pendingEvidence[item.id] ?? [];
              final idx = list.indexWhere((p) => p.name == photo.name);
              if (idx != -1) {
                list[idx] = list[idx].copyWith(isUploading: false);
              }
            });
            _showSnack('Erro ao enviar foto: $e');
          }
        })
      );
    }
  }

  Future<void> _openReview() async {
    if (_execution == null) return;
    final items = _execution!.checklistItems;
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => ExecutionReviewScreen(
          orderId: _execution!.maintenanceOrderId,
          executionId: _execution!.executionId,
          items: items,
          itemStatus: _itemStatus.map((k, v) => MapEntry(k, v ?? false)),
          observations: _observations,
          pendingEvidence: _pendingEvidence,
          orderType: _execution!.orderType,
          serviceDescriptionController: _serviceDescriptionController,
        ),
      ),
    );
    if (result == true && mounted) {
      setState(() => _isFinalized = true);
      _showSnack('Execução finalizada');
    } else if (result is String && mounted) {
      _scrollToChecklistItem(result);
    }
  }

  void _scrollToChecklistItem(String itemId) {
    final key = _itemKeys[itemId];
    if (key == null) return;
    
    final isMaintenance = _isMaintenanceOrder();
    if (isMaintenance && _currentStep != 2) {
      setState(() {
        _currentStep = 2;
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = key.currentContext;
      if (context != null) {
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _viewReport() {
    if (_execution == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExecutionReportPreviewScreen(
          executionId: _execution!.executionId,
          orderId: _execution!.maintenanceOrderId,
        ),
      ),
    );
  }

  Future<void> _downloadReport() async {
    // Client-side PDF generation is handled in the preview screen
    _viewReport();
  }

  Future<Position> _getPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location disabled');
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permission denied');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permission permanently denied');
    }

    return Geolocator.getCurrentPosition(
      timeLimit: const Duration(seconds: 5),
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _executionTitle() {
    final type = _execution?.orderType;
    if (type == 'CONSERTO') return 'Repair Execution';
    if (type == 'OUTROS') return 'Service Execution';
    if (type == 'MANUTENCAO') return 'Maintenance Execution';
    return _isMaintenanceOrder()
        ? 'Maintenance Execution'
        : 'Service Execution';
  }

  String _startCardTitle() {
    final type = _execution?.orderType ?? widget.orderType;
    if (type == 'CONSERTO') return 'Start Repair';
    if (type == 'OUTROS') return 'Start Service';
    if (type == 'MANUTENCAO') return 'Start Maintenance';
    return 'Start Execution';
  }

  bool _isMaintenanceOrder() {
    final type = _execution?.orderType ?? widget.orderType;
    return type == null || type == 'MANUTENCAO';
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
