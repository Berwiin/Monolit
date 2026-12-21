import 'dart:math';

import 'data.dart';

enum Target { midjourney, nanoBanana }

extension TargetInfo on Target {
  String get label => this == Target.midjourney ? 'Midjourney' : 'Nano Banana';
  String get code => this == Target.midjourney ? 'mj' : 'nb';
  String get openUrl => this == Target.midjourney
      ? 'https://www.midjourney.com/imagine'
      : 'https://gemini.google.com/app';
}

Target targetFromCode(String code) =>
    code == 'nb' ? Target.nanoBanana : Target.midjourney;

class PromptState {
  Target target = Target.midjourney;
  bool editMode = false;
  String sceneId = 'faces';
  final Map<String, String> values = {};
  final Set<String> locked = {};

  String extra = '';
  String ar = '3:4';
  String version = '';
  bool raw = true;
  int stylize = 250;
  int chaos = 0;
  int weird = 0;
  String sref = '';
  String avoid = 'text, watermark, logo, frame';
  int? seed;

  Scene get scene => sceneById(sceneId);

  List<String> get visibleKeys {
    if (target == Target.nanoBanana && editMode) {
      return ['subject', 'placement', 'figure', 'mood'];
    }
    return [
      'subject',
      'setting',
      'figure',
      'light',
      'palette',
      'camera',
      'composition',
      'mood',
    ];
  }
}

final Random _rng = Random();

String pickFrom(List<String> pool, String? current) {
  if (pool.isEmpty) return current ?? '';
  if (pool.length == 1) return pool.first;
  String next = pool[_rng.nextInt(pool.length)];
  int guard = 0;
  while (next == current && guard < 8) {
    next = pool[_rng.nextInt(pool.length)];
    guard++;
  }
  return next;
}

/// Přelosuje všechny nezamčené složky (i ty, které teď nejsou vidět).
void rollAll(PromptState s, {bool force = false}) {
  for (final slot in allSlots) {
    if (!force && s.locked.contains(slot.key)) continue;
    s.values[slot.key] = pickFrom(poolFor(s.scene, slot.key), s.values[slot.key]);
  }
}

void rollOne(PromptState s, String key) {
  s.values[key] = pickFrom(poolFor(s.scene, key), s.values[key]);
}

bool _isNoPeople(String v) => v.trim().toLowerCase().startsWith('no ');

String _v(PromptState s, String key) => (s.values[key] ?? '').trim();

String _clean(String text) => text
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(' ,', ',')
    .replaceAll('..', '.')
    .trim();

String buildPrompt(PromptState s) {
  if (s.target == Target.midjourney) return _midjourney(s);
  return s.editMode ? _nanoEdit(s) : _nanoGenerate(s);
}

String _midjourney(PromptState s) {
  final figure = _v(s, 'figure');
  final parts = <String>[
    _v(s, 'subject'),
    _v(s, 'setting'),
    _isNoPeople(figure) ? 'no people' : figure,
    _v(s, 'light'),
    _v(s, 'palette'),
    _v(s, 'camera'),
    _v(s, 'composition'),
    _v(s, 'mood'),
    s.extra.trim(),
  ].where((p) => p.isNotEmpty);

  final params = <String>['--ar ${s.ar}'];
  if (s.version.isNotEmpty) params.add('--v ${s.version}');
  if (s.raw) params.add('--style raw');
  params.add('--s ${s.stylize}');
  if (s.chaos > 0) params.add('--c ${s.chaos}');
  if (s.weird > 0) params.add('--w ${s.weird}');
  if (s.sref.trim().isNotEmpty) params.add('--sref ${s.sref.trim()}');
  if (s.seed != null) params.add('--seed ${s.seed}');
  if (s.avoid.trim().isNotEmpty) params.add('--no ${s.avoid.trim()}');

  return _clean('${parts.join(', ')} ${params.join(' ')}');
}

String _orientation(String ar) {
  final p = ar.split(':');
  if (p.length != 2) return 'vertical';
  final w = double.tryParse(p[0]) ?? 3;
  final h = double.tryParse(p[1]) ?? 4;
  if (w == h) return 'square';
  return w > h ? 'horizontal' : 'vertical';
}

String _nanoGenerate(PromptState s) {
  final figure = _v(s, 'figure');
  final figureSentence = figure.isEmpty
      ? ''
      : _isNoPeople(figure)
          ? 'There are no people in the scene.'
          : 'In the scene: $figure.';
  final extra = s.extra.trim().isEmpty ? '' : 'Extra details: ${s.extra.trim()}.';
  final avoid = s.avoid.trim().isEmpty ? '' : 'Avoid: ${s.avoid.trim()}.';

  return _clean([
    'Create a photorealistic image of ${_v(s, 'subject')}.',
    'Setting: ${_v(s, 'setting')}.',
    figureSentence,
    'Lighting: ${_v(s, 'light')}, ${_v(s, 'palette')}.',
    'Shot as ${_v(s, 'camera')}.',
    'Composition: ${_v(s, 'composition')}, ${_orientation(s.ar)} ${s.ar} aspect ratio.',
    'Mood: ${_v(s, 'mood')}.',
    extra,
    'It must look like a real analog photograph, not a 3D render: natural film grain, believable materials and a true sense of monumental scale.',
    avoid,
  ].where((p) => p.isNotEmpty).join(' '));
}

String _nanoEdit(PromptState s) {
  final figure = _v(s, 'figure');
  final figureSentence = figure.isEmpty
      ? ''
      : _isNoPeople(figure)
          ? 'Do not add any people.'
          : 'If it helps the sense of scale, add $figure, small in the frame.';
  final extra = s.extra.trim().isEmpty ? '' : 'Extra details: ${s.extra.trim()}.';
  final avoid = s.avoid.trim().isEmpty ? '' : 'Avoid: ${s.avoid.trim()}.';

  return _clean([
    'Keep this photo exactly as it is, with the same framing, grain, light and colors.',
    'Add ${_v(s, 'subject')}, ${_v(s, 'placement')}.',
    'Match the sun direction, shadows, haze and perspective of the original so it looks truly photographed, at a monumental scale.',
    figureSentence,
    'Mood: ${_v(s, 'mood')}.',
    extra,
    'Do not change anything else in the photo.',
    avoid,
  ].where((p) => p.isNotEmpty).join(' '));
}
