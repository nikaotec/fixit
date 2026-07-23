import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

import '../models/execution_models.dart';
import '../models/local_photo.dart';
import '../models/inventory_item.dart';
import '../models/quotation_model.dart';
import '../widgets/signature_pad_widget.dart';
import '../l10n/app_localizations.dart';

import '../services/analytics_service.dart';
import '../services/affiliate_search_service.dart';
import '../services/firestore_inventory_service.dart';
import 'quotation_editor_screen.dart';
import '../services/firestore_execution_service.dart';
import '../services/pdf_generator_service.dart';
import '../services/speech_service.dart';
import '../services/voice_preferences.dart';
import '../theme/app_colors.dart';
import 'package:printing/printing.dart';
import '../theme/app_typography.dart';
import '../presentation/widgets/glass_card.dart';
import '../presentation/widgets/action_button.dart';

class ExecutionReviewScreen extends StatefulWidget {
  final String orderId;
  final String executionId;
  final List<ExecutionChecklistItem> items;
  final Map<String, bool> itemStatus;
  final Map<String, TextEditingController> observations;
  final Map<String, List<LocalPhoto>> pendingEvidence;
  final String orderType;
  final TextEditingController? serviceDescriptionController;

  const ExecutionReviewScreen({
    super.key,
    required this.orderId,
    required this.executionId,
    required this.items,
    required this.itemStatus,
    required this.observations,
    required this.pendingEvidence,
    required this.orderType,
    this.serviceDescriptionController,
  });

  @override
  State<ExecutionReviewScreen> createState() => _ExecutionReviewScreenState();
}

class _ExecutionReviewScreenState extends State<ExecutionReviewScreen> {
  late final TextEditingController _finalObservationController;
  late final bool _ownsFinalObservationController;
  final SpeechService _speechService = SpeechService();
  bool _listeningObservation = false;
  bool _speechAvailable = true;
  String _observationBaseText = '';
  String _observationLocale = 'pt_BR';
  String _observationPartial = '';
  bool _loadedLocale = false;
  Uint8List? _signatureBytes;
  final List<LocalPhoto> _executionPhotos = [];
  bool _isSaving = false;
  final List<InventoryItem> _usedParts = [];

  @override
  void initState() {
    super.initState();
    _ownsFinalObservationController =
        widget.serviceDescriptionController == null;
    _finalObservationController =
        widget.serviceDescriptionController ?? TextEditingController();

    _speechService.onStatusCallback = (status) {
      if (status == 'notListening' || status == 'done') {
        if (mounted) setState(() {});
      }
    };

    _speechService.onErrorCallback = (error) {
      if (mounted) {
        setState(() {});
        _showSnack('Erro no reconhecimento de voz: $error');
      }
    };

    _loadVoiceLocale();
    _checkSpeechAvailability();
  }

  Future<void> _loadVoiceLocale() async {
    if (_loadedLocale) return;
    _loadedLocale = true;
    final saved = await VoicePreferences.getLocale();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final fallback = (l10n?.localeName ?? 'pt_BR').startsWith('en')
        ? 'en_US'
        : 'pt_BR';
    setState(() => _observationLocale = saved ?? fallback);
  }

  Future<void> _checkSpeechAvailability() async {
    final available = await _speechService.ensureInitialized();
    if (!mounted) return;
    setState(() => _speechAvailable = available);
  }

  @override
  void dispose() {
    if (_ownsFinalObservationController) {
      _finalObservationController.dispose();
    }
    super.dispose();
  }

  Future<void> _toggleObservationDictation() async {
    final l10n = AppLocalizations.of(context);
    final available = await _speechService.ensureInitialized();
    if (!available) {
      _showSnack(l10n?.voiceNotAvailable ?? 'Entrada de voz indisponível');
      return;
    }
    if (_speechService.isListening) {
      await _speechService.stop();
      if (mounted) setState(() => _listeningObservation = false);
      return;
    }
    _observationBaseText = _finalObservationController.text.trim();
    if (mounted) setState(() => _listeningObservation = true);
    AnalyticsService.logVoiceDictationUsed(context: 'final_observation');
    await _speechService.start(
      localeId: _observationLocale,
      onResult: (words, isFinal) {
        final prefix = _observationBaseText.isEmpty
            ? ''
            : '$_observationBaseText ';
        _finalObservationController.text = '$prefix$words';
        _finalObservationController.selection = TextSelection.fromPosition(
          TextPosition(offset: _finalObservationController.text.length),
        );
        if (mounted) {
          setState(() => _observationPartial = words);
        }
        if (isFinal && mounted) {
          setState(() {
            _listeningObservation = false;
            _observationPartial = '';
          });
        }
      },
    );
  }

  Widget _buildListeningBadge(bool isDark, String label) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, value, child) {
        return Opacity(
          opacity: _listeningObservation ? value : 0,
          child: child,
        );
      },
      onEnd: () {
        if (mounted && _listeningObservation) {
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
    final label = _observationLocale == 'en_US'
        ? (l10n?.englishUS ?? 'English (US)')
        : (l10n?.portugueseBrazil ?? 'Português (BR)');
    return PopupMenuButton<String>(
      onSelected: (value) {
        if (mounted) {
          setState(() => _observationLocale = value);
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.reviewExecution),
        backgroundColor: const Color(0xFF0D0D0D),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isMaintenance()) ...[
              _buildSummaryCard(isDark),
              const SizedBox(height: 16),
            ],
            _buildFinalObservation(isDark),
            const SizedBox(height: 16),
            _buildExecutionPhotos(isDark),
            const SizedBox(height: 16),
            if (_isMaintenance()) ...[
              _buildUsedPartsSection(isDark),
              const SizedBox(height: 16),
            ],
            _buildSignatureSection(isDark),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _isSaving ? () {} : _sharePdf,
              icon: const Icon(Icons.picture_as_pdf, color: Color(0xFFFF6D00)),
              label: const Text(
                'Visualizar PDF da OS',
                style: TextStyle(color: Color(0xFFFF6D00)),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A1A1A),
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _isSaving
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFFF6D00)),
                  )
                : ActionButton(
                    onPressed: _finalizeExecution,
                    label: 'Confirmar e finalizar',
                    leadingIcon: Icons.check_circle_outline,
                    isExpanded: true,
                    backgroundColor: const Color(0xFFFF6D00),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(bool isDark) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Resumo do checklist',
            style: AppTypography.headline3.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          for (final item in widget.items) _buildSummaryItem(item, isDark),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(ExecutionChecklistItem item, bool isDark) {
    final done = widget.itemStatus[item.id] ?? false;
    final observation = widget.observations[item.id]?.text ?? '';
    final evidenceCount = widget.pendingEvidence[item.id]?.length ?? 0;
    final subtitle = isDark ? AppColors.slate300 : AppColors.slate600;
    return InkWell(
      onTap: () {
        Navigator.pop(context, item.id);
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        child: GlassCard(
          padding: const EdgeInsets.all(12),
          borderRadius: 10,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      item.descricao,
                      style: AppTypography.bodyText.copyWith(
                        color: isDark ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                done ? 'Marcado como feito' : 'Não marcado',
                style: AppTypography.caption.copyWith(
                  color: done ? AppColors.success : AppColors.danger,
                ),
              ),
              if (observation.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Obs: $observation',
                  style: AppTypography.caption.copyWith(color: subtitle),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                'Evidências: $evidenceCount',
                style: AppTypography.caption.copyWith(color: subtitle),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinalObservation(bool isDark) {
    final isMaintenance = _isMaintenance();
    final l10n = AppLocalizations.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isMaintenance
                ? 'Observação final'
                : 'Descrição do serviço executado',
            style: AppTypography.headline3.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _finalObservationController,
            maxLines: 3,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: isMaintenance
                  ? 'Descreva o que foi feito...'
                  : 'Detalhe o serviço realizado...',
              labelText: isMaintenance
                  ? 'Descreva o que foi feito...'
                  : 'Detalhe o serviço realizado...',
              labelStyle: const TextStyle(color: Colors.grey),
              hintStyle: const TextStyle(color: Colors.grey),
              filled: true,
              fillColor: const Color(0xFF1A1A1A),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFFF6D00)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _speechAvailable
                    ? _toggleObservationDictation
                    : null,
                icon: Icon(_listeningObservation ? Icons.mic : Icons.mic_none),
                label: Text(
                  _listeningObservation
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
                            _listeningObservation = false;
                            _observationPartial = '';
                          });
                        }
                      }
                    : null,
                icon: const Icon(Icons.stop_circle_outlined),
                label: Text(l10n?.stopListening ?? 'Parar'),
              ),
              _buildLocaleSelector(l10n),
              if (_listeningObservation)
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
          if (_observationPartial.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${l10n?.transcribing ?? 'Transcrevendo'}: $_observationPartial',
              style: AppTypography.caption.copyWith(
                color: isDark ? AppColors.slate300 : AppColors.slate600,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExecutionPhotos(bool isDark) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Fotos e vídeos da execução',
            style: AppTypography.headline3.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final photo in _executionPhotos)
                _mediaPreview(photo, isDark),
              _addPhotoTile(isDark),
              _addVideoTile(isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mediaPreview(LocalPhoto photo, bool isDark) {
    final isVideo = photo.mimeType.startsWith('video');
    if (!isVideo) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          Uint8List.fromList(photo.bytes),
          width: 72,
          height: 72,
          fit: BoxFit.cover,
        ),
      );
    }
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate800 : AppColors.slate100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.slate700 : AppColors.slate200,
        ),
      ),
      child: const Icon(Icons.videocam, size: 22),
    );
  }

  Widget _addPhotoTile(bool isDark) {
    return InkWell(
      onTap: _pickExecutionPhoto,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate800 : AppColors.slate100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? AppColors.slate700 : AppColors.slate200,
          ),
        ),
        child: const Icon(Icons.add_a_photo, size: 20),
      ),
    );
  }

  Widget _addVideoTile(bool isDark) {
    return InkWell(
      onTap: _pickExecutionVideo,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate800 : AppColors.slate100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? AppColors.slate700 : AppColors.slate200,
          ),
        ),
        child: const Icon(Icons.videocam, size: 20),
      ),
    );
  }

  Widget _buildSignatureSection(bool isDark) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Assinatura',
            style: AppTypography.headline3.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          SignaturePadWidget(
            onSaved: (bytes) {
              setState(() {
                _signatureBytes = bytes;
              });
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickExecutionPhoto() async {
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
      _executionPhotos.add(
        LocalPhoto(
          bytes: compressedBytes,
          name: photo.name,
          mimeType: 'image/jpeg',
        ),
      );
    });
  }

  Future<void> _pickExecutionVideo() async {
    final picker = ImagePicker();
    final video = await picker.pickVideo(
      source: ImageSource.camera,
      maxDuration: const Duration(seconds: 20),
    );
    if (video == null) return;
    final bytes = await video.readAsBytes();
    setState(() {
      _executionPhotos.add(
        LocalPhoto(bytes: bytes, name: video.name, mimeType: 'video/mp4'),
      );
    });
  }

  Future<void> _finalizeExecution() async {
    if (_signatureBytes == null) {
      _showSnack('Assinatura obrigatória. Toque em Confirmar.');
      return;
    }

    if (_isMaintenance()) {
      if (!_allItemsMarked()) {
        _showSnack('Marque todos os itens antes de finalizar');
        return;
      }

      if (!_evidenceRequirementsMet()) {
        _showSnack('Adicione evidências obrigatórias');
        return;
      }
    } else {
      if (_finalObservationController.text.trim().isEmpty) {
        _showSnack('Descreva o serviço executado');
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      if (_isMaintenance()) {
        final execItemIds = <String, String>{};
        for (final item in widget.items) {
          final status = widget.itemStatus[item.id] ?? false;
          final observation = widget.observations[item.id]?.text;
          final response = await FirestoreExecutionService.recordItem(
            orderId: widget.orderId,
            executionId: widget.executionId,
            checklistItemId: item.id,
            status: status,
            observation: observation,
          );
          execItemIds[item.id] = response.id;
        }

        for (final entry in widget.pendingEvidence.entries) {
          final execItemId = execItemIds[entry.key];
          if (execItemId == null) continue;
          for (final photo in entry.value) {
            await FirestoreExecutionService.uploadEvidence(
              orderId: widget.orderId,
              executionId: widget.executionId,
              checklistExecutionItemId: execItemId,
              fileBytes: Uint8List.fromList(photo.bytes),
              fileName: photo.name,
              mimeType: photo.mimeType,
              existingUrl: photo.storageUrl,
            );
          }
        }
      }

      for (final photo in _executionPhotos) {
        await FirestoreExecutionService.uploadExecutionPhoto(
          orderId: widget.orderId,
          executionId: widget.executionId,
          fileBytes: Uint8List.fromList(photo.bytes),
          fileName: photo.name,
          mimeType: photo.mimeType,
        );
      }

      await FirestoreExecutionService.finalizeExecution(
        orderId: widget.orderId,
        executionId: widget.executionId,
        signatureBytes: _signatureBytes,
        finalObservation: _finalObservationController.text.trim(),
        usedParts: _usedParts,
      );

      AnalyticsService.logExecutionFinalized(
        withSignature: _signatureBytes != null && _signatureBytes!.isNotEmpty,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Finalization error: $e');
      final msg = e
          .toString()
          .replaceAll('Exception: ', '')
          .replaceAll('Instance of ', '');
      _showSnack('Erro ao finalizar: $msg');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _sharePdf() async {
    if (_signatureBytes == null) {
      _showSnack('Assinatura obrigatória para exibir o relatório.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final pdfBytes = await PdfGeneratorService.generateExecutionReport(
        orderId: widget.orderId,
        executionId: widget.executionId,
        items: widget.items,
        itemStatus: widget.itemStatus,
        observations: widget.observations,
        pendingEvidence: widget.pendingEvidence,
        executionPhotos: _executionPhotos,
        signatureBytes: _signatureBytes,
        finalObservation: _finalObservationController.text.trim(),
        orderType: widget.orderType,
        usedParts: _usedParts,
      );

      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: 'Fixit_OS_${widget.orderId}.pdf',
      );
    } catch (e) {
      debugPrint('Share PDF error: $e');
      final msg = e
          .toString()
          .replaceAll('Exception: ', '')
          .replaceAll('Instance of ', '');
      _showSnack('Erro ao gerar PDF: $msg');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  bool _allItemsMarked() {
    for (final item in widget.items) {
      if (widget.itemStatus[item.id] != true) return false;
    }
    return true;
  }

  bool _evidenceRequirementsMet() {
    for (final item in widget.items) {
      if (!item.obrigatorioFoto) continue;
      final count = widget.pendingEvidence[item.id]?.length ?? 0;
      if (count == 0) return false;
    }
    return true;
  }

  bool _isMaintenance() {
    return widget.orderType == 'MANUTENCAO';
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildUsedPartsSection(bool isDark) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Peças Utilizadas',
            style: AppTypography.headline3.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          if (_usedParts.isNotEmpty) ...[
            ..._usedParts.asMap().entries.map((entry) {
              final idx = entry.key;
              final part = entry.value;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.slate800 : AppColors.slate200,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            part.name,
                            style: AppTypography.bodyText.copyWith(
                              color: isDark
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Quantidade: 1 | Valor: R\$ ${part.price?.toStringAsFixed(2) ?? "0.00"}',
                            style: AppTypography.captionSmall.copyWith(
                              color: isDark
                                  ? AppColors.slate400
                                  : AppColors.slate600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.danger),
                      onPressed: () {
                        setState(() {
                          _usedParts.removeAt(idx);
                        });
                      },
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 12),
          ],
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _showLocalPartSelectionModal,
                icon: const Icon(Icons.inventory_2_outlined),
                label: Text(AppLocalizations.of(context)!.localInventory),
              ),
              OutlinedButton.icon(
                onPressed: _showAffiliatePartSelectionModal,
                icon: const Icon(Icons.travel_explore),
                label: Text(AppLocalizations.of(context)!.partnerSearch),
              ),
            ],
          ),
          if (_usedParts.isNotEmpty) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => QuotationEditorScreen(
                      orderId: widget.orderId,
                      initialDescription:
                          'Orçamento de Peças para a OS ${widget.orderId}',
                      initialItems: _usedParts
                          .map(
                            (p) => QuotationItem(
                              id: DateTime.now().millisecondsSinceEpoch
                                  .toString(),
                              name: p.name,
                              quantity: 1,
                              price: p.price ?? 0.0,
                              storeLink: p.affiliateUrl,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                );
              },
              icon: const Icon(
                Icons.request_quote_rounded,
                color: Colors.white,
              ),
              label: const Text(
                'Gerar Orçamento Oficial',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.warning,
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showLocalPartSelectionModal() async {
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
                    'Estoque Local',
                    style: AppTypography.headline3.copyWith(
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: queryController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Buscar peça',
                      hintText: 'Nome ou código',
                      labelStyle: const TextStyle(color: Colors.grey),
                      hintStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: const Color(0xFF1A1A1A),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFFF6D00)),
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.search, color: Colors.grey),
                        onPressed: performSearch,
                      ),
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
                              'R\$ ${item.price?.toStringAsFixed(2) ?? "0.00"}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.add_circle,
                                color: AppColors.primary,
                              ),
                              onPressed: () {
                                setState(() => _usedParts.add(item));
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

  Future<void> _showAffiliatePartSelectionModal() async {
    final queryController = TextEditingController();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          height: MediaQuery.of(context).size.height * 0.5,
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                'Buscar Partes em Parceiros',
                style: AppTypography.headline3.copyWith(
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: queryController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Qual peça você precisa?',
                  hintText: 'Ex: Filtro de óleo',
                  labelStyle: const TextStyle(color: Colors.grey),
                  hintStyle: const TextStyle(color: Colors.grey),
                  filled: true,
                  fillColor: const Color(0xFF1A1A1A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFFF6D00)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      AffiliateSearchService.searchMercadoLivre(
                        'fixit',
                        queryController.text,
                      );
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.store),
                    label: Text(AppLocalizations.of(context)!.mercadoLivre),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      AffiliateSearchService.searchAmazon(
                        'fixit',
                        queryController.text,
                      );
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.shopping_cart),
                    label: Text(AppLocalizations.of(context)!.amazon),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
