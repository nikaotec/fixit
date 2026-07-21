import 'package:flutter/material.dart';
import '../../services/speech_service.dart';

class VoiceSuffixIcon extends StatefulWidget {
  final TextEditingController controller;
  final String localeId;

  const VoiceSuffixIcon({
    super.key,
    required this.controller,
    this.localeId = 'pt_BR',
  });

  @override
  State<VoiceSuffixIcon> createState() => _VoiceSuffixIconState();
}

class _VoiceSuffixIconState extends State<VoiceSuffixIcon> {
  final SpeechService _speechService = SpeechService();
  bool _isListening = false;
  String _previousText = '';

  @override
  void initState() {
    super.initState();
    _speechService.onStatusCallback = (status) {
      if (!mounted) return;
      if (status == 'notListening' || status == 'done') {
        setState(() => _isListening = false);
      }
    };
    _speechService.onErrorCallback = (error) {
      if (!mounted) return;
      setState(() => _isListening = false);
    };
  }

  @override
  void dispose() {
    if (_isListening) {
      _speechService.stop();
    }
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speechService.stop();
      if (mounted) {
        setState(() => _isListening = false);
      }
    } else {
      final available = await _speechService.ensureInitialized();
      if (!available) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reconhecimento de voz indisponível')),
        );
        return;
      }

      setState(() {
        _isListening = true;
        _previousText = widget.controller.text;
        if (_previousText.isNotEmpty && !_previousText.endsWith(' ')) {
          _previousText += ' ';
        }
      });

      await _speechService.start(
        localeId: widget.localeId,
        onResult: (words, isFinal) {
          if (!mounted) return;
          setState(() {
            final newText = _previousText + words;
            widget.controller.text = newText;
            widget.controller.selection = TextSelection.fromPosition(
              TextPosition(offset: newText.length),
            );
            
            if (isFinal) {
              _isListening = false;
            }
          });
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        _isListening ? Icons.mic : Icons.mic_none,
        color: _isListening ? Colors.redAccent : Colors.grey,
      ),
      onPressed: _toggleListening,
      tooltip: 'Ditar',
    );
  }
}
