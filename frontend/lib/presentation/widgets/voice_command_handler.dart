import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/global_voice_service.dart';

/// A wrapper widget that listens to GlobalVoiceService's intents
/// and fires specific actions based on the spoken text matching provided labels.
class VoiceCommandHandler extends StatefulWidget {
  final Widget child;
  /// Map of { 'keyword or phrase' : callback }
  /// Example: { 'nova ordem': () => _createOrder(), 'filtros': () => _showFilters() }
  final Map<String, VoidCallback> commands;
  /// Ensure commands are only executed if this widget is logically active.
  final bool isActive;
  /// Optional ScrollController to support global voice scrolling (up/down)
  final ScrollController? scrollController;

  const VoiceCommandHandler({
    Key? key,
    required this.child,
    required this.commands,
    this.isActive = true,
    this.scrollController,
  }) : super(key: key);

  @override
  State<VoiceCommandHandler> createState() => _VoiceCommandHandlerState();
}

class _VoiceCommandHandlerState extends State<VoiceCommandHandler> {
  StreamSubscription<VoiceIntent>? _intentSubscription;
  final GlobalVoiceService _voiceService = GlobalVoiceService();

  @override
  void initState() {
    super.initState();
    _intentSubscription = _voiceService.intentStream.listen(_onVoiceIntent);
  }

  @override
  void dispose() {
    _intentSubscription?.cancel();
    super.dispose();
  }

  void _onVoiceIntent(VoiceIntent intent) {
    if (!mounted || !widget.isActive) return;

    if (intent is GenericVoiceIntent) {
      final text = intent.text.toLowerCase();
      // Iterate through the provided commands and see if the spoken text contains any of the keys.
      for (final entry in widget.commands.entries) {
        final keyLabel = entry.key.toLowerCase();
        if (text.contains(keyLabel)) {
          // Emulate a short delay to give UI feedback if needed, then execute.
          entry.value();
          return; // Stop after first match
        }
      }
    } else if (intent is VoiceScrollIntent && widget.scrollController != null) {
      final ctrl = widget.scrollController!;
      if (!ctrl.hasClients) return;
      
      final offset = ctrl.offset;
      final maxExtent = ctrl.position.maxScrollExtent;
      final amount = 300.0; // Scroll by 300 pixels
      
      if (intent.scrollUp) {
        ctrl.animateTo((offset - amount).clamp(0.0, maxExtent), 
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      } else {
        ctrl.animateTo((offset + amount).clamp(0.0, maxExtent), 
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
