import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:geolocator/geolocator.dart';

import '../models/execution_models.dart';
import '../services/firestore_execution_service.dart';
import '../services/firestore_order_service.dart';
import '../services/firestore_helper.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../l10n/app_localizations.dart';
import '../widgets/neumorphic_container.dart';
import '../widgets/neumorphic_button.dart';
import '../widgets/neumorphic_input.dart';
import 'execution_flow_screen.dart';

class MaintenanceExecutionEntryScreen extends StatefulWidget {
  final String? initialEquipmentCode;
  final String? initialQrPayload;

  const MaintenanceExecutionEntryScreen({
    super.key,
    this.initialEquipmentCode,
    this.initialQrPayload,
  });

  @override
  State<MaintenanceExecutionEntryScreen> createState() =>
      _MaintenanceExecutionEntryScreenState();
}

class _MaintenanceExecutionEntryScreenState
    extends State<MaintenanceExecutionEntryScreen>
    with SingleTickerProviderStateMixin {
  final _codeController = TextEditingController();
  int _step = 0;
  bool _isLoading = false;
  String? _error;
  ExecutionLookupResponse? _lookup;

  late AnimationController _scanLineController;
  final MobileScannerController _cameraController = MobileScannerController();

  @override
  void initState() {
    super.initState();
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    if (widget.initialEquipmentCode != null &&
        widget.initialEquipmentCode!.isNotEmpty) {
      _codeController.text = widget.initialEquipmentCode!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _lookupByCode());
    } else if (widget.initialQrPayload != null &&
        widget.initialQrPayload!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _lookupByQr(widget.initialQrPayload!),
      );
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _scanLineController.dispose();
    _cameraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDarkTheme
          : AppColors.backgroundLight,
      appBar: AppBar(title: Text(l10n.maintenanceExecutionTitle)),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeInOut,
          switchOutCurve: Curves.easeInOut,
          child: _buildStep(context, isDark, l10n),
        ),
      ),
    );
  }

  Widget _buildStep(BuildContext context, bool isDark, AppLocalizations l10n) {
    switch (_step) {
      case 0:
        return _entryStep(isDark, l10n);
      case 1:
        return _scanStep(isDark, l10n);
      case 2:
        return _successStep(isDark, l10n);
      default:
        return _errorStep(isDark, l10n);
    }
  }

  // ─── STEP 0: Entry ──────────────────────────────────────────────

  Widget _entryStep(bool isDark, AppLocalizations l10n) {
    return SingleChildScrollView(
      key: const ValueKey('entry'),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary,
                    AppColors.primary.withValues(alpha: 0.7),
                  ],
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(
                Icons.qr_code_scanner,
                size: 52,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            l10n.maintenanceExecutionStartTitle,
            textAlign: TextAlign.center,
            style: AppTypography.headline3.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.maintenanceExecutionEntrySubtitle,
            textAlign: TextAlign.center,
            style: AppTypography.bodyText.copyWith(
              color: isDark ? AppColors.slate300 : AppColors.slate600,
            ),
          ),
          const SizedBox(height: 24),
          NeumorphicInput(
            controller: _codeController,
            labelText: l10n.equipmentCodeLabel,
            hintText: l10n.equipmentCodeHint,
          ),
          const SizedBox(height: 16),
          NeumorphicButton(
            onPressed: _isLoading ? () {} : _lookupByCode,
            isPrimary: true,
            child: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    l10n.lookupOrderButton,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Divider(
                  color: isDark
                      ? AppColors.slate600
                      : AppColors.slate300.withValues(alpha: 0.5),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  l10n.orDivider,
                  style: AppTypography.caption.copyWith(
                    color: isDark ? AppColors.slate400 : AppColors.slate500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Divider(
                  color: isDark
                      ? AppColors.slate600
                      : AppColors.slate300.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          NeumorphicButton(
            onPressed: _isLoading ? () {} : () => setState(() => _step = 1),
            isPrimary: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.qr_code_scanner,
                  size: 20,
                  color: isDark ? Colors.white : AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.scanQrCodeButton,
                  style: TextStyle(
                    color: isDark ? Colors.white : AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.statusFailedBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber,
                    size: 18,
                    color: AppColors.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── STEP 1: Scanner with animated overlay ──────────────────────

  Widget _scanStep(bool isDark, AppLocalizations l10n) {
    return Column(
      key: const ValueKey('scan'),
      children: [
        Expanded(
          child: Stack(
            children: [
              // Camera feed
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(24),
                    bottomRight: Radius.circular(24),
                  ),
                  child: MobileScanner(
                    controller: _cameraController,
                    onDetect: (capture) {
                      final barcode = capture.barcodes.firstOrNull;
                      final value = barcode?.rawValue;
                      if (value != null && value.isNotEmpty && !_isLoading) {
                        _lookupByQr(value);
                      }
                    },
                  ),
                ),
              ),
              // Semi-transparent mask + viewfinder
              Positioned.fill(
                child: CustomPaint(
                  painter: _ScannerOverlayPainter(
                    borderColor: AppColors.primary,
                    overlayColor: Colors.black.withValues(alpha: 0.5),
                  ),
                ),
              ),
              // Animated scan line
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final viewfinderSize = constraints.maxWidth * 0.65;
                    final top = (constraints.maxHeight - viewfinderSize) / 2;
                    return AnimatedBuilder(
                      animation: _scanLineController,
                      builder: (context, child) {
                        final y =
                            top + _scanLineController.value * viewfinderSize;
                        return Positioned(
                          top: y,
                          left: (constraints.maxWidth - viewfinderSize) / 2,
                          child: Container(
                            width: viewfinderSize,
                            height: 2,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primary.withValues(alpha: 0.0),
                                  AppColors.primary,
                                  AppColors.primary.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              if (_isLoading)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              // Flashlight Toggle Button
              Positioned(
                top: 16,
                right: 16,
                child: ValueListenableBuilder<MobileScannerState>(
                  valueListenable: _cameraController,
                  builder: (context, state, child) {
                    final isOn = state.torchState == TorchState.on;
                    return IconButton(
                      onPressed: () => _cameraController.toggleTorch(),
                      icon: Icon(
                        isOn ? Icons.flash_on : Icons.flash_off,
                        color: Colors.white,
                        size: 32,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.5),
                        padding: const EdgeInsets.all(12),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        // Bottom controls
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
          ),
          child: Column(
            children: [
              Text(
                l10n.alignQrInstruction,
                textAlign: TextAlign.center,
                style: AppTypography.bodyTextSmall.copyWith(
                  color: isDark ? AppColors.slate300 : AppColors.slate600,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: NeumorphicButton(
                  onPressed: () => setState(() => _step = 0),
                  isPrimary: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.keyboard_alt_outlined,
                        size: 18,
                        color: isDark ? Colors.white : AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.typeCodeButton,
                        style: TextStyle(
                          color: isDark ? Colors.white : AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── STEP 2: Success ────────────────────────────────────────────

  Widget _successStep(bool isDark, AppLocalizations l10n) {
    final equipmentName = _lookup?.equipmentName ?? l10n.equipmentLabel;
    final equipmentCode = _lookup?.equipmentCode ?? '-';
    final orderId = _lookup?.maintenanceOrderId;
    final orderStatus = _formatStatus(_lookup?.maintenanceOrderStatus, l10n);
    final clientName = _lookup?.clientName ?? '-';
    final scheduledFor = _formatScheduledFor(_lookup?.scheduledFor, l10n);

    return Padding(
      key: const ValueKey('success'),
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Icon(
              Icons.check_circle_outline,
              size: 56,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.orderFoundTitle,
            style: AppTypography.headline3.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$equipmentName • $equipmentCode',
            style: AppTypography.bodyText.copyWith(
              color: isDark ? AppColors.slate300 : AppColors.slate600,
            ),
          ),
          const SizedBox(height: 16),
          NeumorphicContainer(
            padding: const EdgeInsets.all(16),
            isDebossed: true,
            color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
            borderRadius: 16,
            child: Column(
              children: [
                _infoRow(
                  Icons.assignment,
                  l10n.orderNumberLabel(orderId?.toString() ?? '-'),
                  isDark,
                ),
                const SizedBox(height: 8),
                _infoRow(Icons.sync, orderStatus, isDark),
                const SizedBox(height: 8),
                _infoRow(
                  Icons.person_outline,
                  l10n.clientLabel(clientName),
                  isDark,
                ),
                const SizedBox(height: 8),
                _infoRow(
                  Icons.schedule,
                  l10n.scheduledForLabel(scheduledFor),
                  isDark,
                ),
              ],
            ),
          ),
          const Spacer(),
          NeumorphicButton(
            onPressed: _startExecutionFlow,
            isPrimary: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.play_arrow, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  l10n.goToChecklistButton,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => setState(() {
              _lookup = null;
              _step = 0;
            }),
            child: Text(
              l10n.searchAnotherEquipmentButton,
              style: TextStyle(
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppTypography.bodyTextSmall.copyWith(
              color: isDark ? AppColors.slate200 : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  // ─── STEP 3: Error ──────────────────────────────────────────────

  Widget _errorStep(bool isDark, AppLocalizations l10n) {
    return Padding(
      key: const ValueKey('error'),
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Icon(
              Icons.error_outline,
              size: 56,
              color: AppColors.danger,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.orderNotFoundTitle,
            style: AppTypography.headline3.copyWith(
              color: isDark ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? l10n.tryAnotherCode,
            textAlign: TextAlign.center,
            style: AppTypography.bodyText.copyWith(
              color: isDark ? AppColors.slate300 : AppColors.slate600,
            ),
          ),
          const Spacer(),
          NeumorphicButton(
            onPressed: () => setState(() => _step = 0),
            isPrimary: true,
            child: Text(
              l10n.tryAgainButton,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Business Logic (unchanged) ─────────────────────────────────

  Future<void> _lookupByCode() async {
    final l10n = AppLocalizations.of(context)!;
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _error = l10n.equipmentCodeRequiredError);
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final orderId = _parseOrderId(code);
      if (orderId != null) {
        final resolved = await _lookupByOrderId(orderId);
        if (resolved) return;
      }
      final response = await FirestoreExecutionService.lookupExecution(
        equipmentCode: code,
      );
      if (!mounted) return;
      setState(() {
        _lookup = response;
        _step = 2;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = l10n.orderNotFoundError;
        _step = 3;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _lookupByQr(String payload) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      if (payload.startsWith('FIXIT_')) {
        final parts = payload.split('_');
        if (parts.length >= 3) {
          final qrCompanyId = parts[1];
          final currentCompanyId = await FirestoreHelper.getCompanyId();
          if (qrCompanyId != currentCompanyId) {
            if (!mounted) return;
            setState(() {
              _error =
                  'QR Code bloqueado: Equipamento pertence a outra empresa.';
              _step = 3;
              _isLoading = false;
            });
            return;
          }
        }
      }

      final response = await FirestoreExecutionService.lookupExecution(
        qrCodePayload: payload,
      );
      if (!mounted) return;
      setState(() {
        _lookup = response;
        _step = 2;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = l10n.qrNotRecognizedError;
        _step = 3;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _parseOrderId(String input) {
    final normalized = input.trim();
    if (normalized.toUpperCase().startsWith('SO-')) {
      return normalized.substring(3);
    }
    if (normalized.isNotEmpty && !normalized.contains(' ')) {
      return normalized;
    }
    return null;
  }

  Future<bool> _lookupByOrderId(String orderId) async {
    try {
      final order = await FirestoreOrderService.getById(id: orderId);
      final qrPayload = order.equipamento.qrCode.trim();
      if (qrPayload.isNotEmpty) {
        final response = await FirestoreExecutionService.lookupExecution(
          qrCodePayload: qrPayload,
        );
        if (!mounted) return false;
        setState(() {
          _lookup = response;
          _step = 2;
        });
        return true;
      }
      final equipmentCode = order.equipamento.codigo.trim();
      if (equipmentCode.isNotEmpty) {
        final response = await FirestoreExecutionService.lookupExecution(
          equipmentCode: equipmentCode,
        );
        if (!mounted) return false;
        setState(() {
          _lookup = response;
          _step = 2;
        });
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<void> _startExecutionFlow() async {
    final data = _lookup;
    if (data == null) return;

    if (data.equipmentLatitude != null && data.equipmentLongitude != null) {
      try {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) throw Exception('Location disabled');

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

        final position = await Geolocator.getCurrentPosition();
        final distance = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          data.equipmentLatitude!,
          data.equipmentLongitude!,
        );

        if (distance > 50.0) {
          if (!mounted) return;
          final l10n = AppLocalizations.of(context)!;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.distanceExceededError(distance.toInt())),
            ),
          );
          return;
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
        return;
      }
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ExecutionFlowScreen(
          orderId: data.maintenanceOrderId,
          qrPayload: data.qrCodePayload,
          equipmentTitle: data.equipmentName,
          orderType: 'MANUTENCAO',
        ),
      ),
    );
  }

  String _formatStatus(String? raw, AppLocalizations l10n) {
    switch (raw) {
      case 'EM_ANDAMENTO':
        return l10n.statusInProgress;
      case 'FINALIZADA':
        return l10n.statusFinished;
      case 'ATRASADA':
        return l10n.statusOverdue;
      case 'CANCELADA':
        return l10n.statusCancelled;
      case 'ABERTA':
        return l10n.statusOpen;
      default:
        return l10n.statusUnavailable;
    }
  }

  String _formatScheduledFor(String? raw, AppLocalizations l10n) {
    if (raw == null || raw.isEmpty) return l10n.scheduledNotDefined;
    try {
      final date = DateTime.parse(raw);
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year.toString();
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return '$day/$month/$year $hour:$minute';
    } catch (_) {
      return raw;
    }
  }
}

// ─── Scanner Overlay Painter ──────────────────────────────────────

class _ScannerOverlayPainter extends CustomPainter {
  final Color borderColor;
  final Color overlayColor;

  _ScannerOverlayPainter({
    required this.borderColor,
    required this.overlayColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final viewfinderSize = size.width * 0.65;
    final left = (size.width - viewfinderSize) / 2;
    final top = (size.height - viewfinderSize) / 2;
    final rect = Rect.fromLTWH(left, top, viewfinderSize, viewfinderSize);
    final cornerRadius = 16.0;
    final cornerLength = 32.0;
    final strokeWidth = 4.0;

    // Draw dark overlay with transparent center
    final overlayPaint = Paint()..color = overlayColor;
    final viewfinderPath = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(cornerRadius)));
    final fullPath = Path()..addRect(Offset.zero & size);
    final combinedPath = Path.combine(
      PathOperation.difference,
      fullPath,
      viewfinderPath,
    );
    canvas.drawPath(combinedPath, overlayPaint);

    // Draw corner brackets
    final cornerPaint = Paint()
      ..color = borderColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Top-left
    canvas.drawLine(
      Offset(left, top + cornerLength),
      Offset(left, top + cornerRadius),
      cornerPaint,
    );
    canvas.drawArc(
      Rect.fromLTWH(left, top, cornerRadius * 2, cornerRadius * 2),
      3.14,
      1.57,
      false,
      cornerPaint,
    );
    canvas.drawLine(
      Offset(left + cornerRadius, top),
      Offset(left + cornerLength, top),
      cornerPaint,
    );

    // Top-right
    final right = left + viewfinderSize;
    canvas.drawLine(
      Offset(right - cornerLength, top),
      Offset(right - cornerRadius, top),
      cornerPaint,
    );
    canvas.drawArc(
      Rect.fromLTWH(
        right - cornerRadius * 2,
        top,
        cornerRadius * 2,
        cornerRadius * 2,
      ),
      -1.57,
      1.57,
      false,
      cornerPaint,
    );
    canvas.drawLine(
      Offset(right, top + cornerRadius),
      Offset(right, top + cornerLength),
      cornerPaint,
    );

    // Bottom-left
    final bottom = top + viewfinderSize;
    canvas.drawLine(
      Offset(left, bottom - cornerLength),
      Offset(left, bottom - cornerRadius),
      cornerPaint,
    );
    canvas.drawArc(
      Rect.fromLTWH(
        left,
        bottom - cornerRadius * 2,
        cornerRadius * 2,
        cornerRadius * 2,
      ),
      1.57,
      1.57,
      false,
      cornerPaint,
    );
    canvas.drawLine(
      Offset(left + cornerRadius, bottom),
      Offset(left + cornerLength, bottom),
      cornerPaint,
    );

    // Bottom-right
    canvas.drawLine(
      Offset(right - cornerLength, bottom),
      Offset(right - cornerRadius, bottom),
      cornerPaint,
    );
    canvas.drawArc(
      Rect.fromLTWH(
        right - cornerRadius * 2,
        bottom - cornerRadius * 2,
        cornerRadius * 2,
        cornerRadius * 2,
      ),
      0,
      1.57,
      false,
      cornerPaint,
    );
    canvas.drawLine(
      Offset(right, bottom - cornerRadius),
      Offset(right, bottom - cornerLength),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerOverlayPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor;
}
