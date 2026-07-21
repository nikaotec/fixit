import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import '../../services/global_voice_service.dart';

class VoiceCommandOverlay extends StatefulWidget {
  final Widget child;

  const VoiceCommandOverlay({Key? key, required this.child}) : super(key: key);

  @override
  State<VoiceCommandOverlay> createState() => _VoiceCommandOverlayState();
}

class _VoiceCommandOverlayState extends State<VoiceCommandOverlay> {
  final GlobalVoiceService _voiceService = GlobalVoiceService();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          widget.child,
          Positioned(
            right: 16.0,
            bottom: 150.0,
            child: ValueListenableBuilder<bool>(
              valueListenable: _voiceService.isListeningNotifier,
              builder: (context, isListening, child) {
                return Material(
                  color: Colors.transparent,
                  child: FloatingActionButton(
                    heroTag: 'global_voice_fab',
                    onPressed: () {
                      final userProvider = Provider.of<UserProvider>(context, listen: false);
                      _voiceService.toggleListening(userProvider.locale);
                    },
                    backgroundColor: isListening ? Colors.red : Colors.blue,
                    elevation: 4,
                    child: Icon(
                      isListening ? Icons.mic : Icons.mic_none,
                      color: Colors.white,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
