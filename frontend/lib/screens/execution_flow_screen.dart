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
import '../models/inventory_item.dart';
import '../l10n/app_localizations.dart';
import 'quotation_editor_screen.dart';

import '../services/analytics_service.dart';
import '../services/device_service.dart';
import '../services/firestore_execution_service.dart';
import '../services/firestore_helper.dart';
import '../services/firestore_inventory_service.dart';
import '../services/speech_service.dart';
import '../services/voice_preferences.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/neumorphic_container.dart';
import '../widgets/neumorphic_button.dart';
import '../widgets/neumorphic_input.dart';
import '../widgets/mandatory_photo_widget.dart';
import 'execution_review_screen.dart';
import 'execution_report_preview_screen.dart';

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

  final Map<String, bool> _itemStatus = {};
  final Map<String, TextEditingController> _observations = {};
  final Map<String, List<LocalPhoto>> _pendingEvidence = {};
  final Map<String, List<InventoryItem>> _selectedParts = {};
  final Map<String, bool> _itemDefectStatus = {};
  bool _loadedLocale = false;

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
    _orderIdController.dispose();
    _serviceDescriptionController.dispose();
    for (final controller in _observations.values) {
      controller.dispose();
    }
    _ordersSub?.cancel();
    super.dispose();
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
    final title = _executionTitle();

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDarkTheme
          : AppColors.backgroundLight,
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          if (_execution != null && !_isFinalized)
            _buildStepperIndicators(isDark, isMaintenance),
          Expanded(
            child: SingleChildScrollView(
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
                          child: const Text('Avançar (Checklist)'),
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
                                child: const Text('Voltar'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: NeumorphicButton(
                                onPressed: () =>
                                    setState(() => _currentStep = 3),
                                isPrimary: true,
                                isSolid: true,
                                child: const Text('Avançar (Revisão)'),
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
                                      child: const Text('Voltar'),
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
    );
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
                    label: const Text('Scan QR'),
                  ),
                ),
              ],
            ),
            if (_qrPayload != null) ...[
              const SizedBox(height: 8),
              Text(
                'QR captured',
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
                  style: const TextStyle(color: Colors.white),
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
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _speechAvailable ? _toggleServiceDictation : null,
                  icon: Icon(_listeningService ? Icons.mic : Icons.mic_none),
                  label: Text(
                    _listeningService
                        ? (l10n?.listening ?? 'Ouvindo...')
                        : (l10n?.voiceInput ?? 'Entrada por voz'),
                  ),
                ),
                TextButton.icon(
                  onPressed: _speechService.isListening
                      ? () async {
                          await _speechService.stop();
                          if (mounted) {
                            setState(() {
                              _listeningService = false;
                              _servicePartial = '';
                            });
                          }
                        }
                      : null,
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: Text(l10n?.stopListening ?? 'Parar'),
                ),
                _buildLocaleSelector(l10n),
                if (_listeningService)
                  _buildListeningBadge(isDark, l10n?.listening ?? 'Ouvindo...'),
              ],
            ),
            if (!_speechAvailable) ...[
              const SizedBox(height: 6),
              Text(
                l10n?.voiceNotAvailable ?? 'Entrada de voz indisponível',
                style: AppTypography.caption.copyWith(
                  color: isDark ? AppColors.slate400 : AppColors.slate600,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            if (_servicePartial.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${l10n?.transcribing ?? 'Transcrevendo'}: $_servicePartial',
                style: AppTypography.caption.copyWith(
                  color: isDark ? AppColors.slate300 : AppColors.slate600,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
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

    return NeumorphicContainer(
      padding: const EdgeInsets.all(16),
      color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Checklist de Manutenção',
            style: AppTypography.headline3.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          for (final item in items) _buildChecklistItem(item, isDark),
        ],
      ),
    );
  }

  Widget _buildChecklistItem(ExecutionChecklistItem item, bool isDark) {
    final observationController = _observations.putIfAbsent(
      item.id,
      () => TextEditingController(),
    );

    return NeumorphicContainer(
      margin: const EdgeInsets.only(bottom: 12),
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
          CheckboxListTile(
            value: _itemStatus[item.id] ?? false,
            onChanged: (value) {
              if (value == true) {
                HapticFeedback.heavyImpact();
              }
              setState(() => _itemStatus[item.id] = value ?? false);
            },
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              'Marcar como feito',
              style: AppTypography.bodyText.copyWith(
                color: isDark ? AppColors.slate300 : AppColors.slate700,
                fontWeight: FontWeight.w600,
              ),
            ),
            activeColor: AppColors.success,
            checkColor: Colors.white,
          ),
          CheckboxListTile(
            value: _itemDefectStatus[item.id] ?? false,
            onChanged: (value) {
              if (value == true) {
                HapticFeedback.heavyImpact();
              }
              setState(() => _itemDefectStatus[item.id] = value ?? false);
            },
            contentPadding: const EdgeInsets.symmetric(
              vertical: 0,
              horizontal: 16,
            ),
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              'Apresenta defeito / Precisa de peça',
              style: AppTypography.bodyText.copyWith(
                color: isDark ? AppColors.slate300 : AppColors.slate700,
                fontWeight: FontWeight.w600,
              ),
            ),
            activeColor: AppColors.danger,
            checkColor: Colors.white,
          ),
          if (_itemDefectStatus[item.id] == true)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: NeumorphicButton(
                onPressed: () {
                  if (widget.orderId != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => QuotationEditorScreen(
                          orderId: widget.orderId!,
                          initialDescription:
                              'Orçamento para ${item.descricao}',
                        ),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'ID da OS não disponível para gerar orçamento.',
                        ),
                      ),
                    );
                  }
                },
                isPrimary: false,
                color: AppColors.warning, // Amber
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.request_quote_rounded,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Gerar Orçamento',
                      style: AppTypography.button.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          NeumorphicInput(
            controller: observationController,
            maxLines: 2,
            isSolid: true,
            labelText: 'Observação (opcional)',
            hintText: 'Detalhes ou justificativas...',
            suffixIcon: IconButton(
              icon: Icon(
                _listeningItem == item.id ? Icons.mic : Icons.mic_none,
                color: _listeningItem == item.id
                    ? Colors.red
                    : AppColors.primary,
              ),
              iconSize: 32,
              onPressed: () =>
                  _toggleItemDictation(item.id, observationController),
            ),
          ),
          const SizedBox(height: 8),
          _buildSelectedPartsList(item.id, isDark),
          OutlinedButton.icon(
            onPressed: () => _showPartSelectionModal(item.id),
            icon: const Icon(Icons.build),
            label: const Text('Adicionar Peça / Material'),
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
    );
  }

  Widget _buildSelectedPartsList(String itemId, bool isDark) {
    final parts = _selectedParts[itemId] ?? [];
    if (parts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Peças selecionadas:',
          style: AppTypography.captionSmall.copyWith(
            color: isDark ? AppColors.slate300 : AppColors.slate600,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        ...parts.asMap().entries.map((entry) {
          final idx = entry.key;
          final part = entry.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate800 : AppColors.slate200,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    part.name,
                    style: AppTypography.caption.copyWith(
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 16),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    setState(() {
                      _selectedParts[itemId]?.removeAt(idx);
                    });
                  },
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
      ],
    );
  }

  Future<void> _showPartSelectionModal(String itemId) async {
    final queryController = TextEditingController();
    List<InventoryItem> searchResults = [];
    bool isSearching = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setModalState) {
            void performSearch() async {
              setModalState(() => isSearching = true);
              final results = await FirestoreInventoryService.searchInventory(
                queryController.text,
              );
              setModalState(() {
                searchResults = results;
                isSearching = false;
              });
            }

            return Container(
              height: MediaQuery.of(context).size.height * 0.8,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.surfaceDarkTheme
                    : AppColors.surfaceLight,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Adicionar Peça',
                    style: AppTypography.headline3.copyWith(
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  NeumorphicInput(
                    controller: queryController,
                    labelText: 'Buscar peça',
                    hintText: 'Digite o nome ou código',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: performSearch,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (isSearching)
                    const Center(child: CircularProgressIndicator())
                  else
                    Expanded(
                      child: ListView.builder(
                        itemCount: searchResults.length,
                        itemBuilder: (context, index) {
                          final item = searchResults[index];
                          return ListTile(
                            title: Text(
                              item.name,
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              'Estoque: ${item.stockQuantity} | Preço: R\$ ${item.price?.toStringAsFixed(2) ?? "0.00"}',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.slate400
                                    : Colors.grey[700],
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.add_circle,
                                color: AppColors.primary,
                              ),
                              onPressed: () {
                                setState(() {
                                  _selectedParts
                                      .putIfAbsent(itemId, () => [])
                                      .add(item);
                                });
                                Navigator.pop(context);
                              },
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _removeEvidence(String itemId, int index) {
    setState(() {
      _pendingEvidence[itemId]?.removeAt(index);
    });
  }

  bool _canReview() {
    if (_execution == null) return false;
    if (_execution!.orderType != 'MANUTENCAO') return true;
    final items = _execution!.checklistItems;
    for (final item in items) {
      if (_itemStatus[item.id] != true) return false;
      if (item.obrigatorioFoto) {
        final count = _pendingEvidence[item.id]?.length ?? 0;
        if (count == 0) return false;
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
              _showSnack(
                'Marque todos os itens e adicione evidencias obrigatórias para prosseguir.',
              );
            },
      isPrimary: true,
      isSolid: true,
      isDisabled: !canReview,
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline, color: Colors.white),
          SizedBox(width: 8),
          Text('Revisar e concluir', style: TextStyle(color: Colors.white)),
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
            label: const Text('Visualizar PDF'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _downloadReport,
            icon: const Icon(Icons.share_outlined),
            label: const Text('Compartilhar PDF'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _goToDashboard,
            icon: const Icon(Icons.dashboard_outlined),
            label: const Text('Voltar ao dashboard'),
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
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _startExecution() async {
    final orderId = _orderIdController.text.trim();
    if (orderId.isEmpty) {
      _showSnack('Provide order id');
      return;
    }
    if (_isMaintenanceOrder() && (_qrPayload == null || _qrPayload!.isEmpty)) {
      _showSnack('Leia o QR code');
      return;
    }

    setState(() => _isStarting = true);
    try {
      final position = await _getPosition();
      final deviceId = await DeviceService.getDeviceId();
      final response = await FirestoreExecutionService.startExecution(
        maintenanceOrderId: orderId,
        qrCodePayload: _qrPayload,
        deviceId: deviceId,
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
      );

      _connectRealtime(response.maintenanceOrderId);

      setState(() {
        _execution = response;
        _currentStep = 1; // Auto-advance to step 1
        _serviceDescriptionController.text = '';
        for (final item in response.checklistItems) {
          _itemStatus.putIfAbsent(item.id, () => false);
        }
      });
    } catch (e) {
      debugPrint('Start execution error: $e');
      final msg = e
          .toString()
          .replaceAll('Exception: ', '')
          .replaceAll('Instance of ', '');
      _showSnack(msg);
    } finally {
      setState(() => _isStarting = false);
    }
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

    setState(() {
      final list = _pendingEvidence.putIfAbsent(item.id, () => []);
      list.add(
        LocalPhoto(
          bytes: compressedBytes,
          name: photo.name,
          mimeType: 'image/jpeg',
        ),
      );
    });
  }

  Future<void> _openReview() async {
    if (_execution == null) return;
    final items = _execution!.checklistItems;
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ExecutionReviewScreen(
          orderId: _execution!.maintenanceOrderId,
          executionId: _execution!.executionId,
          items: items,
          itemStatus: _itemStatus,
          observations: _observations,
          pendingEvidence: _pendingEvidence,
          selectedParts: _selectedParts,
          orderType: _execution!.orderType,
          serviceDescriptionController: _serviceDescriptionController,
        ),
      ),
    );
    if (result == true && mounted) {
      setState(() => _isFinalized = true);
      _showSnack('Execução finalizada');
    }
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

    return Geolocator.getCurrentPosition();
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
