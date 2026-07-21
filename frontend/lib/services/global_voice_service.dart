import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:ui' as ui;
import 'speech_service.dart';

abstract class VoiceIntent {}

class VoiceScrollIntent extends VoiceIntent {
  final bool scrollUp;
  VoiceScrollIntent({required this.scrollUp});
}

class OpenOrderIntent extends VoiceIntent {
  final int orderIndex;
  OpenOrderIntent(this.orderIndex);
}

class StartActionIntent extends VoiceIntent {
  final String actionType;
  StartActionIntent(this.actionType);
}

class GenericVoiceIntent extends VoiceIntent {
  final String text;
  GenericVoiceIntent(this.text);
}

class GlobalVoiceService {
  static final GlobalVoiceService _instance = GlobalVoiceService._internal();
  factory GlobalVoiceService() => _instance;

  GlobalVoiceService._internal() {
    _speechService.onStatusCallback = (status) {
      isListeningNotifier.value = _speechService.isListening;
    };
  }

  final SpeechService _speechService = SpeechService();
  final StreamController<VoiceIntent> _intentController = StreamController<VoiceIntent>.broadcast();

  Stream<VoiceIntent> get intentStream => _intentController.stream;
  final ValueNotifier<bool> isListeningNotifier = ValueNotifier<bool>(false);

  Future<void> toggleListening([ui.Locale? appLocale]) async {
    final available = await _speechService.ensureInitialized();
    if (!available) return;

    if (_speechService.isListening) {
      await _speechService.stop();
      isListeningNotifier.value = false;
    } else {
      isListeningNotifier.value = true;
      final effectiveLocale = appLocale ?? ui.PlatformDispatcher.instance.locale;
      final localeStr = effectiveLocale.toString();
      await _speechService.start(
        localeId: localeStr.replaceAll('-', '_'),
        onResult: (words, isFinal) {
          if (isFinal) {
            _parseCommand(words.toLowerCase());
          }
        },
      );
    }
  }

  void _parseCommand(String text) {
    debugPrint('Global Voice Command parsing: $text');

    // Comandos de scroll (Múltiplos idiomas: PT, EN, ES, DE, FR, IT, FIL, HI, JA, KO, TH, ZH)
    if (text.contains('subir') || text.contains('para cima') || text.contains('voltar a lista') || // PT, ES
        text.contains('scroll up') || text.contains('go up') || // EN
        text.contains('arriba') || text.contains('hacia arriba') || // ES
        text.contains('hoch') || text.contains('nach oben') || // DE
        text.contains('monter') || text.contains('vers le haut') || // FR
        text.contains('su') || text.contains("verso l'alto") || // IT
        text.contains('pataas') || // FIL
        text.contains('oopar') || text.contains('upar') || // HI
        text.contains('上') || text.contains('ue') || text.contains('shang') || // JA, ZH
        text.contains('위') || text.contains('wi') || // KO
        text.contains('ขึ้น') || text.contains('khuen')) { // TH
      _intentController.add(VoiceScrollIntent(scrollUp: true));
      return;
    }
    
    if (text.contains('descer') || text.contains('para baixo') || text.contains('rolar') || // PT
        text.contains('scroll down') || text.contains('go down') || // EN
        text.contains('bajar') || text.contains('abajo') || text.contains('hacia abajo') || // ES
        text.contains('runter') || text.contains('nach unten') || // DE
        text.contains('descendre') || text.contains('vers le bas') || // FR
        text.contains('giù') || text.contains('verso il basso') || // IT
        text.contains('pababa') || // FIL
        text.contains('neeche') || text.contains('niche') || // HI
        text.contains('下') || text.contains('shita') || text.contains('xia') || // JA, ZH
        text.contains('아래') || text.contains('arae') || // KO
        text.contains('ลง') || text.contains('long')) { // TH
      _intentController.add(VoiceScrollIntent(scrollUp: false));
      return;
    }

    // Comandos de ação global (ex: iniciar manutenção na tela de detalhes) em 12 idiomas
    final bool isStart = text.contains('iniciar') || text.contains('start') || text.contains('comenzar') ||
                         text.contains('démarrer') || text.contains('demarrer') || text.contains('commencer') ||
                         text.contains('avviare') || text.contains('iniziare') || text.contains('starten') ||
                         text.contains('beginnen') || text.contains('simulan') || text.contains('magsimula') ||
                         text.contains('shuru') || text.contains('kaishi') || text.contains('開始') ||
                         text.contains('sijak') || text.contains('시작') || text.contains('roem') ||
                         text.contains('เริ่ม') || text.contains('开始');
                         
    final bool isMaintenance = text.contains('manutenção') || text.contains('manutencao') || text.contains('maintenance') ||
                               text.contains('mantenimiento') || text.contains('entretien') || text.contains('manutenzione') ||
                               text.contains('wartung') || text.contains('pagpapanatili') || text.contains('rakhrakhav') ||
                               text.contains('mente') || text.contains('hozen') || text.contains('保守') ||
                               text.contains('yuji') || text.contains('보수') || text.contains('유지') ||
                               text.contains('bamsung') || text.contains('บำรุง') || text.contains('weihu') || text.contains('维护');

    if (isStart && isMaintenance) {
      _intentController.add(StartActionIntent('maintenance'));
      return;
    }

    // Seleção de ordens: "abrir ordem X", "selecionar X", "número X", "open order X"
    final regex = RegExp(r'(ordem|número|numero|abrir|selecionar|open|order|number|orden|seleccionar|ordre|numéro|ouvrir|sélectionner|ordine|aprire|selezionare|auftrag|nummer|öffnen|auswählen|buksan|piliin|kholo|chune|chuumon|bango|hiraku|sentaku|注文|番号|開く|選択|jumun|beonho|yeolgi|seontaek|주문|열기|선택|kham sang|mai lek|poet|lueak|คำสั่ง|หมายเลข|เปิด|เลือก|dingdan|haoma|dakai|xuanze|订单|号码|打开|选择)\s+(\d+|um|dois|tres|três|quatro|cinco|seis|sete|oito|nove|dez|one|two|three|four|five|six|seven|eight|nine|ten|uno|dos|cuatro|siete|ocho|nueve|diez|un|deux|trois|quatre|cinq|sept|huit|neuf|dix|due|tre|cinque|otto|eins|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|isa|dalawa|tatlo|apat|lima|anim|pito|walo|siyam|sampu|ek|do|teen|char|paanch|che|saat|aath|nau|das|ichi|ni|san|yon|shi|go|roku|nana|shichi|hachi|kyu|juu|一|二|三|四|五|六|七|八|九|十|il|i|sam|sa|o|yuk|chil|pal|gu|sip|hana|dul|set|net|dasot|yasot|ilgop|yodol|ahop|yol|일|이|삼|사|오|육|칠|팔|구|십|하나|둘|셋|넷|다섯|여섯|일곱|여덟|아홉|열|nueng|song|sam|si|ha|hok|chet|paet|kao|sip|หนึ่ง|สอง|สาม|สี่|ห้า|หก|เจ็ด|แปด|เก้า|สิบ|yi|er|san|si|wu|liu|qi|ba|jiu|shi)');
    final match = regex.firstMatch(text);
    if (match != null) {
      final numberStr = match.group(2);
      int? index;
      
      switch (numberStr) {
        case 'um': case 'one': case 'uno': case 'un': case 'eins': case 'isa': case 'ek': case 'ichi': case '一': case 'il': case 'hana': case '일': case '하나': case 'nueng': case 'หนึ่ง': case 'yi': index = 1; break;
        case 'dois': case 'two': case 'dos': case 'deux': case 'due': case 'zwei': case 'dalawa': case 'do': case 'ni': case '二': case 'i': case 'dul': case '이': case '둘': case 'song': case 'สอง': case 'er': index = 2; break;
        case 'tres': case 'três': case 'three': case 'tre': case 'trois': case 'drei': case 'tatlo': case 'teen': case 'san': case '三': case 'sam': case 'set': case '삼': case '셋': case 'sam ': case 'สาม': index = 3; break;
        case 'quatro': case 'four': case 'cuatro': case 'quatre': case 'quattro': case 'vier': case 'apat': case 'char': case 'yon': case 'shi': case '四': case 'sa': case 'net': case '사': case '넷': case 'si': case 'สี่': index = 4; break;
        case 'cinco': case 'five': case 'cinq': case 'cinque': case 'fünf': case 'lima': case 'paanch': case 'go': case '五': case 'o': case 'dasot': case '오': case '다섯': case 'ha': case 'ห้า': case 'wu': index = 5; break;
        case 'seis': case 'six': case 'sechs': case 'anim': case 'che': case 'roku': case '六': case 'yuk': case 'yasot': case '육': case '여섯': case 'hok': case 'หก': case 'liu': index = 6; break;
        case 'sete': case 'seven': case 'siete': case 'sept': case 'sette': case 'sieben': case 'pito': case 'saat': case 'nana': case 'shichi': case '七': case 'chil': case 'ilgop': case '칠': case '일곱': case 'chet': case 'เจ็ด': case 'qi': index = 7; break;
        case 'oito': case 'eight': case 'ocho': case 'huit': case 'otto': case 'acht': case 'walo': case 'aath': case 'hachi': case '八': case 'pal': case 'yodol': case '팔': case '여덟': case 'paet': case 'แปด': case 'ba': index = 8; break;
        case 'nove': case 'nine': case 'nueve': case 'neuf': case 'nove ': case 'neun': case 'siyam': case 'nau': case 'kyu': case '九': case 'gu': case 'ahop': case '구': case '아홉': case 'kao': case 'เก้า': case 'jiu': index = 9; break;
        case 'dez': case 'ten': case 'diez': case 'dix': case 'dieci': case 'zehn': case 'sampu': case 'das': case 'juu': case '十': case 'sip': case 'yol': case '십': case '열': case 'สิบ': index = 10; break;
        default:
          index = int.tryParse(numberStr ?? '');
      }

      if (index != null && index > 0) {
        _intentController.add(OpenOrderIntent(index));
        return;
      }
    }

    // Se nenhum comando fixo foi reconhecido, emite como Genérico
    _intentController.add(GenericVoiceIntent(text.trim()));
  }

  void dispose() {
    _intentController.close();
  }
}
