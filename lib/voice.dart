import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'i18n.dart';

/// Diktování přes Apple rozpoznávání řeči (čeština, živě píše text).
class Voice {
  Voice._();
  static final Voice instance = Voice._();

  final SpeechToText _stt = SpeechToText();
  bool _ready = false;
  String? _localeId;

  bool get isListening => _stt.isListening;

  Future<bool> _init(void Function(String) onError) async {
    if (_ready) return true;
    try {
      _ready = await _stt.initialize(
        onError: (e) => onError(e.errorMsg),
      );
    } catch (_) {
      _ready = false;
    }
    if (!_ready) return false;
    return true;
  }

  /// Spustí diktování. [onText] dostává průběžně celý rozpoznaný text.
  Future<bool> start({
    required void Function(String text, bool isFinal) onText,
    required VoidCallback onDone,
    required void Function(String) onError,
  }) async {
    final ok = await _init(onError);
    if (!ok) {
      onError(t('Rozpoznávání řeči není dostupné. Povol mikrofon a rozpoznávání řeči v Nastavení iPhonu.', 'Speech recognition is not available. Allow the microphone and speech recognition in system settings.'));
      return false;
    }
    _stt.statusListener = (status) {
      if (status == 'done' || status == 'notListening') onDone();
    };
    try {
      final want = lang.en ? 'en' : 'cs';
      final locales = await _stt.locales();
      final hit = locales.where((l) => l.localeId.toLowerCase().startsWith(want));
      _localeId = hit.isNotEmpty ? hit.first.localeId : null;
    } catch (_) {}
    await _stt.listen(
      onResult: (SpeechRecognitionResult r) => onText(r.recognizedWords, r.finalResult),
      localeId: _localeId,
      listenFor: Duration(minutes: 2),
      pauseFor: Duration(seconds: 6),
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.dictation,
        cancelOnError: true,
        autoPunctuation: true,
      ),
    );
    return true;
  }

  Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (_) {}
  }
}

/// Tlačítko mikrofonu, které diktuje do daného pole (přidá text na konec).
class MicButton extends StatefulWidget {
  final TextEditingController controller;
  final double size;
  final Color accent;
  final Color idle;
  final VoidCallback? onChanged;
  final void Function(String message)? onError;

  MicButton({
    super.key,
    required this.controller,
    required this.accent,
    required this.idle,
    this.size = 56,
    this.onChanged,
    this.onError,
  });

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> with SingleTickerProviderStateMixin {
  bool _listening = false;
  String _base = '';
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: Duration(milliseconds: 900));

  @override
  void dispose() {
    _pulse.dispose();
    if (_listening) Voice.instance.stop();
    super.dispose();
  }

  void _setListening(bool v) {
    if (!mounted) return;
    setState(() => _listening = v);
    if (v) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  Future<void> _toggle() async {
    HapticFeedback.mediumImpact();
    if (_listening) {
      await Voice.instance.stop();
      _setListening(false);
      return;
    }
    final current = widget.controller.text.trimRight();
    _base = current.isEmpty ? '' : '$current ';
    final ok = await Voice.instance.start(
      onText: (text, _) {
        widget.controller.text = '$_base$text';
        widget.controller.selection =
            TextSelection.collapsed(offset: widget.controller.text.length);
        widget.onChanged?.call();
      },
      onDone: () => _setListening(false),
      onError: (m) {
        _setListening(false);
        widget.onError?.call(m);
      },
    );
    if (ok) _setListening(true);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, __) {
        final glow = _listening ? 6 + 10 * _pulse.value : 0.0;
        return GestureDetector(
          onTap: _toggle,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _listening ? widget.accent : widget.idle,
              boxShadow: [
                if (_listening)
                  BoxShadow(color: widget.accent.withAlpha(120), blurRadius: glow, spreadRadius: glow / 3),
              ],
            ),
            child: Icon(
              _listening ? Icons.stop_rounded : Icons.mic_rounded,
              size: widget.size * 0.46,
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }
}
