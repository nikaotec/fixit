import 'package:flutter/material.dart';
import '../../services/speech_service.dart';

class VoiceEnabledTextField extends StatefulWidget {
  final TextEditingController controller;
  final String labelText;
  final String? hintText;
  final int maxLines;
  final TextInputType keyboardType;
  final FormFieldValidator<String>? validator;

  const VoiceEnabledTextField({
    Key? key,
    required this.controller,
    required this.labelText,
    this.hintText,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
    this.validator,
  }) : super(key: key);

  @override
  State<VoiceEnabledTextField> createState() => _VoiceEnabledTextFieldState();
}

class _VoiceEnabledTextFieldState extends State<VoiceEnabledTextField> {
  final SpeechService _speechService = SpeechService();
  bool _isListening = false;
  String _previousText = '';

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
      setState(() => _isListening = false);
    } else {
      final available = await _speechService.ensureInitialized();
      if (!available) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reconhecimento de voz não disponível neste dispositivo.')),
        );
        return;
      }

      setState(() {
        _isListening = true;
        // Save what was already in the field so we can append
        _previousText = widget.controller.text;
        if (_previousText.isNotEmpty && !_previousText.endsWith(' ')) {
          _previousText += ' ';
        }
      });

      await _speechService.start(
        onResult: (words, isFinal) {
          if (!mounted) return;
          setState(() {
            // Append the dictated words to the previously typed text
            widget.controller.text = _previousText + words;
            // Move cursor to the end
            widget.controller.selection = TextSelection.fromPosition(
              TextPosition(offset: widget.controller.text.length),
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
    return TextFormField(
      controller: widget.controller,
      maxLines: widget.maxLines,
      keyboardType: widget.keyboardType,
      validator: widget.validator,
      decoration: InputDecoration(
        labelText: widget.labelText,
        hintText: widget.hintText,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        suffixIcon: IconButton(
          icon: Icon(
            _isListening ? Icons.mic : Icons.mic_none,
            color: _isListening ? Colors.redAccent : Colors.grey,
          ),
          onPressed: _toggleListening,
          tooltip: 'Ditar',
        ),
      ),
    );
  }
}
