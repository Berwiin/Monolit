import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'i18n.dart';
import 'builder.dart';
import 'data.dart';

// ---------------------------------------------------------------------------
// Nastavení AI
// ---------------------------------------------------------------------------

enum Provider { gemini, claude }

class AiSettings extends ChangeNotifier {
  static const _kProvider = 'ai_provider';
  static const _kKeyGemini = 'ai_key_gemini';
  static const _kKeyClaude = 'ai_key_claude';
  static const _kModelGemini = 'ai_model_gemini';
  static const _kModelClaude = 'ai_model_claude';

  static const defaultGeminiModel = 'gemini-flash-latest';
  static const defaultClaudeModel = 'claude-haiku-5-5';

  Provider provider = Provider.gemini;
  String geminiKey = '';
  String claudeKey = '';
  String geminiModel = defaultGeminiModel;
  String claudeModel = defaultClaudeModel;

  String get key => provider == Provider.gemini ? geminiKey : claudeKey;
  String get model => provider == Provider.gemini ? geminiModel : claudeModel;
  bool get hasKey => key.trim().isNotEmpty;
  String get providerLabel => provider == Provider.gemini ? 'Gemini' : 'Claude';

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      provider = p.getString(_kProvider) == 'claude' ? Provider.claude : Provider.gemini;
      geminiKey = p.getString(_kKeyGemini) ?? '';
      claudeKey = p.getString(_kKeyClaude) ?? '';
      geminiModel = p.getString(_kModelGemini) ?? defaultGeminiModel;
      claudeModel = p.getString(_kModelClaude) ?? defaultClaudeModel;
    } catch (_) {}
    notifyListeners();
  }

  Future<void> save({
    required Provider provider,
    required String geminiKey,
    required String claudeKey,
    required String geminiModel,
    required String claudeModel,
  }) async {
    this.provider = provider;
    this.geminiKey = geminiKey.trim();
    this.claudeKey = claudeKey.trim();
    this.geminiModel = geminiModel.trim().isEmpty ? defaultGeminiModel : geminiModel.trim();
    this.claudeModel = claudeModel.trim().isEmpty ? defaultClaudeModel : claudeModel.trim();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kProvider, provider == Provider.claude ? 'claude' : 'gemini');
    await p.setString(_kKeyGemini, this.geminiKey);
    await p.setString(_kKeyClaude, this.claudeKey);
    await p.setString(_kModelGemini, this.geminiModel);
    await p.setString(_kModelClaude, this.claudeModel);
  }
}

final AiSettings aiSettings = AiSettings();

class AiException implements Exception {
  final String message;
  AiException(this.message);
  @override
  String toString() => message;
}

// ---------------------------------------------------------------------------
// Volání modelu
// ---------------------------------------------------------------------------

const _timeout = Duration(seconds: 60);

Future<String> _callModel(String system, String user, {double temperature = 0.9, int maxTokens = 1500}) async {
  final s = aiSettings;
  if (!s.hasKey) throw AiException(t('Chybí API klíč. Doplň ho v nastavení.', 'The API key is missing. Add it in settings.'));

  http.Response res;
  try {
    if (s.provider == Provider.gemini) {
      final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/${s.model}:generateContent');
      res = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': s.key,
            },
            body: jsonEncode({
              'systemInstruction': {
                'parts': [
                  {'text': system}
                ]
              },
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': user}
                  ]
                }
              ],
              'generationConfig': {
                'temperature': temperature,
                'responseMimeType': 'application/json',
              },
            }),
          )
          .timeout(_timeout);
    } else {
      res = await http
          .post(
            Uri.parse('https://api.anthropic.com/v1/messages'),
            headers: {
              'Content-Type': 'application/json',
              'x-api-key': s.key,
              'anthropic-version': '2023-06-01',
            },
            body: jsonEncode({
              'model': s.model,
              'max_tokens': maxTokens,
              'temperature': temperature,
              'system': system,
              'messages': [
                {'role': 'user', 'content': user}
              ],
            }),
          )
          .timeout(_timeout);
    }
  } catch (e) {
    throw AiException(t('Nepodařilo se spojit s ${s.providerLabel}. Zkontroluj připojení.', 'Could not connect to ${s.providerLabel}. Check your connection.'));
  }

  final body = utf8.decode(res.bodyBytes);
  if (res.statusCode != 200) {
    String msg = 'Chyba ${res.statusCode}';
    try {
      final j = jsonDecode(body);
      final m = j['error']?['message'];
      if (m is String) msg = '$msg: $m';
    } catch (_) {}
    throw AiException(msg);
  }

  try {
    final j = jsonDecode(body);
    if (s.provider == Provider.gemini) {
      final parts = j['candidates'][0]['content']['parts'] as List;
      return parts.map((p) => p['text'] ?? '').join();
    } else {
      final content = j['content'] as List;
      return content.where((c) => c['type'] == 'text').map((c) => c['text']).join();
    }
  } catch (_) {
    throw AiException(t('Model vrátil prázdnou odpověď. Zkus to znovu.', 'The model returned an empty answer. Try again.'));
  }
}

Map<String, dynamic> _parseJson(String text) {
  final start = text.indexOf('{');
  final end = text.lastIndexOf('}');
  if (start < 0 || end <= start) throw AiException(t('Model nevrátil čitelný výsledek. Zkus to znovu.', 'The model did not return a readable result. Try again.'));
  try {
    final j = jsonDecode(text.substring(start, end + 1));
    if (j is Map<String, dynamic>) return j;
  } catch (_) {}
  throw AiException(t('Model nevrátil čitelný výsledek. Zkus to znovu.', 'The model did not return a readable result. Try again.'));
}

Future<Map<String, dynamic>> _callJson(String system, String user,
    {double temperature = 0.9, int maxTokens = 1500}) async {
  final text = await _callModel(system, user, temperature: temperature, maxTokens: maxTokens);
  return _parseJson(text);
}

Future<String> testConnection() async {
  final j = await _callJson(_baseSystem, 'Reply with JSON {"ok": true}.', temperature: 0);
  return j['ok'] == true ? t('Funguje', 'Works') : t('Odpověď přišla, ale je divná', 'An answer came, but it looks odd');
}

// ---------------------------------------------------------------------------
// Instrukce pro model
// ---------------------------------------------------------------------------

const String _styleGuide = '''
HOUSE STYLE (always apply unless the user clearly wants otherwise):
Surreal monumental photography that must look like a real analog film photograph (Kodak Portra, Ektachrome, Fuji, medium or large format), never like a 3D render or illustration.
Real landscapes: alpine meadows, Mediterranean cliffs and coasts, high plateaus with lakes, canyons, moors, salt flats, forests.
One colossal, impossible structure or phenomenon dominates the frame, for example: giant serene faces carved into snowy mountains; white marble palaces and temple cities crowning peaks above the sea; megastructures with huge flat platforms; endless carved classical walls with giant round arches; hedge mazes and marble reliefs inside cliffs; white porcelain, bone or whipped cream like fluid sculptures full of holes, spikes and tendrils against pitch black or stormy skies; landscapes and cities warped into spirals, tunnels, vortices and stretched glitch streaks; starry night skies with the curvature of the Earth and gold lit megastructures; ruined aqueducts, colosseums and cliff monasteries with torch carrying monks and horse riders; endless fractal megacities seen through a window; flying saucers and giant machines in ordinary places; whole landscapes and cities bending up like waves, funnel holes and round tunnels through the earth with sky visible through them (Inception like); giant animals on hills; sci fi floating platforms and pyramids of light; dark fantasy towers and fire; also, less often, glowing neon animals and jewelled chrome creatures on plain studio backgrounds; organic brutalist buildings with mosaic tiles; fashion editorial with sculptural couture.
Almost always a tiny human figure (often in a robe or dark coat, usually seen from behind) to show monumental scale.
Hard sunlight with deep shadows, or dramatic low key light; saturated cobalt blue skies or pitch black skies; believable materials, haze and perspective; fine film grain; calm, sacred, eerie, dreamlike mood. Default framing vertical 3:4.
''';

/// Jazyk textů pro uživatele (prompty jsou vždy anglicky).
String get _lng => lang.en ? 'English' : 'Czech';

String get _baseSystem => '''
You are the creative engine of "Monolit", an iPhone app that turns rough ideas into image prompts for Google Nano Banana (Gemini image model) and Midjourney.
$_styleGuide
Rules:
Always answer with ONE valid JSON object and nothing else.
All text meant for the user (titles, concepts, questions, options, summaries) is in natural $_lng. Never use dashes (the characters - – —) in that text; use commas or separate sentences instead. The user may write in Czech or English, understand both.
Final image prompts are always in English.
''';

String _targetRules(Target target, bool editMode, String ar) {
  if (target == Target.midjourney) {
    return '''
TARGET: Midjourney. Write the prompt as one line of rich descriptive phrases separated by commas: subject first, then setting, figure, light, sky and colors, film stock or camera, composition, mood. 40 to 80 words. End with the parameters: --ar $ar --style raw --s 250 --no text, watermark. Do not add --v.''';
  }
  if (editMode) {
    return '''
TARGET: Nano Banana, EDITING the user's own photo (the user uploads a photo first). Write one natural English paragraph of 60 to 120 words that starts with: "Keep this photo exactly as it is, with the same framing, grain, light and colors." Then describe precisely what to add or transform, where in the photo, its scale, materials and how it must match the sun direction, shadows, haze and perspective so it looks truly photographed. End with: "Do not change anything else in the photo."''';
  }
  return '''
TARGET: Nano Banana, generating from scratch. Write one natural, vivid English paragraph of 90 to 160 words, like a brief for a photographer: start with "Create a photorealistic analog film photograph of", then describe the main subject and its scale, the setting, the human figure, the light and sky, the film stock and camera, the composition ($ar vertical unless stated otherwise) and the mood. End with: "It must look like a real photograph, not a 3D render. No text, no watermark."''';
}

// ---------------------------------------------------------------------------
// Datové typy
// ---------------------------------------------------------------------------

class IdeaQuestion {
  final String question;
  final List<String> options;
  final List<String>? optionsEn; // jen pro offline režim
  IdeaQuestion(this.question, this.options, [this.optionsEn]);
}

class IdeaDraft {
  final String title;
  final String concept;
  final List<IdeaQuestion> questions;
  final bool offline;
  final String? sceneId; // jen pro offline režim
  IdeaDraft({
    required this.title,
    required this.concept,
    required this.questions,
    this.offline = false,
    this.sceneId,
  });
}

class PromptResult {
  final String prompt;
  final String summary;
  final bool offline;
  PromptResult(this.prompt, this.summary, {this.offline = false});
}

// ---------------------------------------------------------------------------
// AI funkce
// ---------------------------------------------------------------------------

Future<IdeaDraft> expandIdea(String idea, Target target, bool editMode) async {
  if (!aiSettings.hasKey) return _localExpand(idea);

  final user = jsonEncode({
    'task': 'expand_idea',
    'idea_from_user': idea,
    'target': target.label,
    'editing_own_photo': editMode,
    'return_format': {
      'title': 'short $_lng title, max 4 words',
      'concept':
          '$_lng, 3 to 5 sentences: take the user idea seriously, keep everything they asked for, and develop it in the house style into a concrete, striking image (what exactly is colossal, where, from which point of view, which light, which figure). Be specific and visual.',
      'questions': [
        {
          'q': '$_lng question about a decision that really changes the image',
          'options': ['3 or 4 short $_lng answers, the first one is your recommendation']
        }
      ]
    },
    'question_rules':
        'Ask 2 to 4 questions. Do not ask about things the user already decided. Good topics: scale and material of the main subject, place, time of day and sky, the human figure, camera position. Keep options concrete and short (max 6 words).',
  });

  final j = await _callJson(_baseSystem, user);
  final qs = <IdeaQuestion>[];
  final rawQs = j['questions'];
  if (rawQs is List) {
    for (final q in rawQs) {
      if (q is! Map) continue;
      final text = (q['q'] ?? q['question'] ?? '').toString().trim();
      final opts = (q['options'] is List)
          ? (q['options'] as List).map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
          : <String>[];
      if (text.isNotEmpty && opts.isNotEmpty) qs.add(IdeaQuestion(text, opts.take(4).toList()));
    }
  }
  return IdeaDraft(
    title: (j['title'] ?? t('Nápad', 'Idea')).toString(),
    concept: (j['concept'] ?? idea).toString(),
    questions: qs.take(4).toList(),
  );
}

Future<PromptResult> buildFromIdea({
  required String idea,
  required IdeaDraft draft,
  required String concept,
  required Map<int, String> answers,
  required String extra,
  required Target target,
  required bool editMode,
  required String ar,
}) async {
  if (draft.offline || !aiSettings.hasKey) {
    return _localBuild(idea, draft, answers, extra, target, editMode, ar);
  }

  final answered = <Map<String, String>>[];
  for (var i = 0; i < draft.questions.length; i++) {
    final a = answers[i];
    if (a != null && a.isNotEmpty) {
      answered.add({'question': draft.questions[i].question, 'answer': a});
    }
  }

  final system = '$_baseSystem\n${_targetRules(target, editMode, ar)}';
  final user = jsonEncode({
    'task': 'write_final_prompt',
    'original_idea': idea,
    'agreed_concept': concept,
    'answers': answered,
    'extra_wishes': extra,
    'return_format': {
      'prompt': 'the final English prompt following the TARGET rules',
      'summary': 'one $_lng sentence describing the resulting image',
    },
  });

  final j = await _callJson(system, user, temperature: 0.8);
  final prompt = (j['prompt'] ?? '').toString().trim();
  if (prompt.isEmpty) throw AiException(t('Model nevrátil prompt. Zkus to znovu.', 'The model did not return a prompt. Try again.'));
  return PromptResult(prompt, (j['summary'] ?? '').toString());
}

Future<PromptResult> refinePrompt({
  required String prompt,
  required String change,
  required Target target,
  required bool editMode,
  required String ar,
}) async {
  if (!aiSettings.hasKey) {
    throw AiException(t('Úpravy slovem potřebují AI klíč. Doplň ho v nastavení.', 'Editing with words needs an AI key. Add it in settings.'));
  }
  final system = '$_baseSystem\n${_targetRules(target, editMode, ar)}';
  final user = jsonEncode({
    'task': 'revise_prompt',
    'current_prompt': prompt,
    'requested_change': change,
    'instructions': 'Apply the change, keep everything else that still fits, keep the TARGET rules.',
    'return_format': {
      'prompt': 'the revised English prompt',
      'summary': 'one $_lng sentence describing the resulting image',
    },
  });
  final j = await _callJson(system, user, temperature: 0.7);
  final p = (j['prompt'] ?? '').toString().trim();
  if (p.isEmpty) throw AiException(t('Model nevrátil prompt. Zkus to znovu.', 'The model did not return a prompt. Try again.'));
  return PromptResult(p, (j['summary'] ?? '').toString());
}

Future<({String title, String concept, String prompt})> aiSurprise(Target target, String ar) async {
  final system = '$_baseSystem\n${_targetRules(target, false, ar)}';
  final seed = Random().nextInt(1 << 30);
  final user = jsonEncode({
    'task': 'surprise_me',
    'random_seed': seed,
    'instructions':
        'Invent one completely original, unexpected image in the house style that is NOT one of the listed examples. Combine an unusual colossal subject, an unexpected real place and a strange but beautiful detail.',
    'return_format': {
      'title': 'short $_lng title',
      'concept': '$_lng, 2 sentences',
      'prompt': 'final English prompt following the TARGET rules',
    },
  });
  final j = await _callJson(system, user, temperature: 1.0);
  final p = (j['prompt'] ?? '').toString().trim();
  if (p.isEmpty) throw AiException(t('Model nevrátil prompt. Zkus to znovu.', 'The model did not return a prompt. Try again.'));
  return (
    title: (j['title'] ?? t('Překvapení', 'Surprise')).toString(),
    concept: (j['concept'] ?? '').toString(),
    prompt: p,
  );
}

// ---------------------------------------------------------------------------
// Offline záloha (bez API klíče)
// ---------------------------------------------------------------------------

const Map<String, List<String>> _keywords = {
  'faces': ['tvář', 'tvar obl', 'obličej', 'hlav', 'socha', 'maska', 'oči', 'face', 'head', 'statue', 'mask', 'eyes'],
  'portals': ['portál', 'brán', 'oblouk', 'dveře', 'rám', 'portal', 'gate', 'arch', 'door', 'frame'],
  'cities': ['utopi', 'bílé měst', 'snové', 'utopia', 'white city'],
  'brutal': ['beton', 'brutal', 'mozaik', 'art deco', 'concrete'],
  'fashion': ['mód', 'model', 'šaty', 'auto', 'brně', 'kostým', 'editorial', 'fashion', 'dress', 'suit'],
  'green': ['tráv', 'mech', 'louk', 'kopec', 'strom', 'grass', 'moss', 'meadow', 'hill'],
  'interior': ['interiér', 'pokoj', 'kuchyň', 'místnost', 'sál', 'room', 'kitchen', 'interior', 'hall'],
  'temples': ['chrám', 'palác', 'měst', 'katedr', 'hrad', 'věž', 'kupol', 'pevnost', 'temple', 'palace', 'cathedral', 'dome'],
  'gardens': ['zahrad', 'labyrint', 'bludiš', 'živý plot', 'reliéf', 'teras', 'garden', 'maze', 'hedge', 'terrace'],
  'liquid': ['tekut', 'krém', 'porcelán', 'kost', 'pěn', 'mlék', 'bouř', 'blesk', 'liquid', 'cream', 'porcelain', 'bone', 'foam', 'milk'],
  'vortex': ['vír', 'spirál', 'tunel', 'deformac', 'glitch', 'stoč', 'duh', 'vortex', 'spiral', 'tunnel', 'rainbow'],
  'holes': ['díra', 'díru', 'trychtýř', 'ohnut', 'ohyb', 'stoč', 'propad', 'zakřiv', 'hole', 'funnel', 'bent', 'curl', 'sinkhole'],
  'retrofuture': ['robot', 'beton', 'budoucn', 'letiš', 'concrete', 'airport'],
  'scifi': ['sci', 'ufo', 'plošin', 'pyramid', 'futur', 'vesmírn lo', 'platform', 'future'],
  'darkfantasy': ['temn', 'čaroděj', 'hřbitov', 'fantasy', 'sauron', 'blesk', 'dark', 'wizard', 'cemetery', 'lightning'],
  'neon': ['neon', 'zář', 'plamen', 'duh', 'psychedel', 'glow', 'flame'],
  'jewels': ['šperk', 'krystal', 'diamant', 'chrom', 'perl', 'jewel', 'crystal', 'diamond', 'pearl'],
  'cosmic': ['vesmír', 'hvězd', 'planet', 'měsíc', 'orbit', 'noc', 'zlat', 'space', 'star', 'moon', 'night', 'gold'],
  'costume': ['brně', 'helm', 'korun', 'kostým', 'král', 'rytíř', 'armor', 'crown', 'king', 'knight'],
  'ruins': ['ruin', 'akvadukt', 'hrad', 'koloseum', 'mnich', 'pochod', 'kůň', 'kon', 'aqueduct', 'castle', 'colosseum', 'monk', 'torch', 'horse'],
  'megacity': ['megaměst', 'okn', 'manhattan', 'paříž', 'paneláky', 'fraktál', 'kráter', 'megacity', 'window', 'paris', 'skyscraper'],
  'machines': ['ufo', 'talíř', 'tank', 'letad', 'lod', 'stroj', 'saucer', 'plane', 'ship', 'machine'],
  'giants': ['kočk', 'dinosaur', 'zvíř', 'kráva', 'strom', 'mrak', 'vln', 'cat', 'animal', 'cow', 'tree', 'cloud', 'wave'],
};

String _detectScene(String idea) {
  final low = idea.toLowerCase();
  String best = 'mix';
  int bestScore = 0;
  _keywords.forEach((scene, words) {
    var score = 0;
    for (final w in words) {
      if (low.contains(w)) score++;
    }
    if (score > bestScore) {
      bestScore = score;
      best = scene;
    }
  });
  return best;
}

IdeaDraft _localExpand(String idea) {
  final sceneId = _detectScene(idea);
  final scene = sceneById(sceneId);
  return IdeaDraft(
    title: scene.name,
    concept:
        t('Bez AI klíče umím nápad jen zasadit do stylu. Vybral jsem scénu ${scene.name} (${scene.hint.toLowerCase()}). Tvůj nápad dám do promptu tak, jak jsi ho napsal, Nano Banana česky rozumí. Doplň odpovědi a zbytek dotáhnu z připravených složek.',
            'Without an AI key I can only place your idea into the style. I picked the scene ${scene.name} (${scene.hint.toLowerCase()}). Your idea goes into the prompt exactly as you wrote it. Answer the questions and I will fill in the rest from the prepared parts.'),
    offline: true,
    sceneId: sceneId,
    questions: [
      IdeaQuestion(
        t('Jaké má být nebe a světlo?', 'What should the sky and light be like?'),
        [t('Polední slunce, kobaltové nebe', 'Midday sun, cobalt sky'), t('Černé noční nebe', 'Black night sky'), t('Temná bouře', 'Dark storm'), t('Zlatá hodina', 'Golden hour')],
        [
          'harsh midday sun with deep hard shadows|deep cobalt blue sky',
          'single hard light with deep blacks|pitch black sky',
          'dramatic light breaking through a storm|dark stormy navy sky with heavy clouds',
          'low golden afternoon sun with long shadows|warm clear sky',
        ],
      ),
      IdeaQuestion(
        t('Kdo bude ve fotce kvůli měřítku?', 'Who is in the photo for scale?'),
        [t('Malá postava zády', 'Small figure from behind'), t('Mnich v oranžovém', 'Monk in orange'), t('Skupinka lidí', 'A few people'), t('Nikdo', 'Nobody')],
        [
          'a tiny lone figure in a long black robe, seen from behind',
          'a solitary monk in a bright orange robe, small in the frame',
          'a few tiny people scattered in the landscape',
          'no people',
        ],
      ),
      IdeaQuestion(
        t('Odkud se díváme?', 'Where are we looking from?'),
        [t('Z louky zespodu', 'Low from the meadow'), t('Z dálky, teleobjektiv', 'From afar, telephoto'), t('Letecký pohled', 'Aerial view'), t('Přesně souměrně', 'Perfectly symmetrical')],
        [
          'low angle from the meadow looking up',
          'telephoto compressed perspective from far away',
          'aerial view from a neighboring mountain',
          'perfectly centered symmetrical composition',
        ],
      ),
    ],
  );
}

PromptResult _localBuild(String idea, IdeaDraft draft, Map<int, String> answers, String extra,
    Target target, bool editMode, String ar) {
  final s = PromptState()
    ..target = target
    ..editMode = editMode
    ..sceneId = draft.sceneId ?? 'mix'
    ..ar = ar;
  rollAll(s, force: true);

  // Odpovědi přepíšou náhodné hodnoty.
  String? pick(int qi) {
    final a = answers[qi];
    if (a == null || qi >= draft.questions.length) return null;
    final q = draft.questions[qi];
    final i = q.options.indexOf(a);
    if (i < 0 || q.optionsEn == null) return null;
    return q.optionsEn![i];
  }

  final light = pick(0);
  if (light != null) {
    final parts = light.split('|');
    s.values['light'] = parts.first;
    if (parts.length > 1) s.values['palette'] = parts[1];
  }
  final figure = pick(1);
  if (figure != null) s.values['figure'] = figure;
  final comp = pick(2);
  if (comp != null) s.values['composition'] = comp;

  // Vlastní nápad je hlavní motiv.
  s.values['subject'] = 'the main idea (written in $_lng): "${idea.trim()}", rendered at a colossal scale';
  s.extra = extra.trim().isEmpty ? '' : '$_lng notes: "${extra.trim()}"';

  return PromptResult(
    buildPrompt(s),
    t('Základní prompt bez AI. S klíčem by byl rozvedenější a v angličtině.', 'Basic prompt without AI. With a key it would be more developed.'),
    offline: true,
  );
}

// ---------------------------------------------------------------------------
// Úplně náhodný prompt z připravených složek (bez AI)
// ---------------------------------------------------------------------------

final Random _rng = Random();

/// Každou složku vezme z jiné náhodné scény, takže vznikají nečekané kombinace.
Map<String, String> rollChaos(PromptState s) {
  final used = <String, String>{};
  for (final slot in allSlots) {
    final sc = baseScenes[_rng.nextInt(baseScenes.length)];
    final pool = poolFor(sc, slot.key);
    s.values[slot.key] = pool.isEmpty ? '' : pool[_rng.nextInt(pool.length)];
    used[slot.key] = sc.name;
  }
  s.sceneId = 'mix';
  s.ar = const ['3:4', '3:4', '4:5', '2:3', '9:16'][_rng.nextInt(5)];
  s.stylize = 100 + _rng.nextInt(5) * 100;
  s.chaos = const [0, 0, 10, 25][_rng.nextInt(4)];
  s.weird = const [0, 0, 150, 400][_rng.nextInt(4)];
  return used;
}

// ---------------------------------------------------------------------------
// Série od AI: N promptů ve stejném stylu
// ---------------------------------------------------------------------------

Future<({String style, String dna, List<String> shots})> aiSeries({
  required int count,
  required String styleHint,
  required String theme,
}) async {
  final user = jsonEncode({
    'task': 'photo_series',
    'count': count,
    'random_seed': Random().nextInt(1 << 30),
    'theme_from_user': theme,
    'style_to_follow_in_english': styleHint,
    'instructions':
        'Design ONE coherent photo series, as if one photographer spent one day in one imaginary world. First define "dna": one English description of 50 to 70 words that fixes the world for all images: one architecture or material language, one kind of people and clothing, one light and weather, one limited color palette, one camera and lens, one mood. The dna must not mention any single scene. Then write the "shots": each is one English sentence of 15 to 35 words describing a different moment in that same world, mixing wide exteriors, interiors, vehicles or objects, portraits and quiet human moments. Shots must obviously belong together and must never contradict the dna or repeat its style words. If a theme is given, build the world around it. If a style to follow is given, keep it.',
    'return_format': {
      'style': 'one $_lng sentence describing the world',
      'dna': 'English',
      'shots': 'array of exactly $count English sentences',
    },
  });
  final j = await _callJson(_baseSystem, user, temperature: 0.9, maxTokens: 6000);
  final list = j['shots'];
  final shots = <String>[
    if (list is List)
      for (final p in list)
        if (p.toString().trim().isNotEmpty) p.toString().trim(),
  ];
  final dna = (j['dna'] ?? '').toString().trim();
  if (shots.isEmpty || dna.isEmpty) {
    throw AiException(t('Model nevrátil žádné prompty. Zkus to znovu.', 'The model returned no prompts. Try again.'));
  }
  return (style: (j['style'] ?? '').toString(), dna: dna, shots: shots);
}
