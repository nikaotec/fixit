import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:fixit/theme/app_colors.dart';
import 'package:fixit/theme/app_typography.dart';
import 'package:fixit/services/tracking_link_service.dart';
import 'package:fixit/core/di/injection.dart';

class TrackingShareScreen extends StatefulWidget {
  final String orderId;

  const TrackingShareScreen({
    super.key,
    required this.orderId,
  });

  @override
  State<TrackingShareScreen> createState() => _TrackingShareScreenState();
}

class _TrackingShareScreenState extends State<TrackingShareScreen> {
  String? _trackingLink;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _generateLink();
  }

  Future<void> _generateLink() async {
    try {
      final service = getIt<TrackingLinkService>();
      final link = await service.generateTrackingLink(widget.orderId);
      setState(() {
        _trackingLink = service.buildTrackingUrl(link.orderId, link.hash);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _copyToClipboard() {
    if (_trackingLink != null) {
      Clipboard.setData(ClipboardData(text: _trackingLink!));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link copiado!')),
      );
    }
  }

  void _shareViaWhatsApp() {
    if (_trackingLink != null) {
      SharePlus.instance.share(
        ShareParams(text: 'Acompanhe minha chegada: $_trackingLink'),
      );
    }
  }

  void _shareViaSMS() {
    if (_trackingLink != null) {
      SharePlus.instance.share(
        ShareParams(text: 'Acompanhe minha chegada: $_trackingLink'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compartilhar Tracking'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _trackingLink == null
              ? const Center(child: Text('Erro ao gerar link'))
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        'Compartilhe este link com o cliente para que ele possa acompanhar sua chegada em tempo real.',
                        style: AppTypography.bodyText.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: QrImageView(
                          data: _trackingLink!,
                          version: QrVersions.auto,
                          size: 200,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _trackingLink!,
                                style: AppTypography.bodyTextSmall.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy),
                              onPressed: _copyToClipboard,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _shareViaWhatsApp,
                              icon: const Icon(Icons.chat),
                              label: const Text('WhatsApp'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.success,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _shareViaSMS,
                              icon: const Icon(Icons.sms),
                              label: const Text('SMS'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        'Este link expira em 24 horas ou quando o serviço for concluído.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
    );
  }
}