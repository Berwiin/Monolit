import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'i18n.dart';
import 'ai.dart';
import 'builder.dart';
import 'data.dart';
import 'main.dart';

/// Složky, které můžou zůstat v celé sérii stejné (styl autora).
final List<String> seriesStyleKeys = [
  'camera',
  'light',
  'palette',
  'mood',
  'figure',
  'composition',
  'setting',
];

PromptState cloneState(PromptState s) {
  final n = PromptState()
    ..target = s.target
    ..editMode = s.editMode
    ..sceneId = s.sceneId
    ..extra = s.extra
    ..ar = s.ar
    ..version = s.version
    ..raw = s.raw
    ..stylize = s.stylize
    ..chaos = s.chaos
    ..weird = s.weird
    ..sref = s.sref
    ..avoid = s.avoid
    ..seed = s.seed;
  n.values.addAll(s.values);
  n.locked.addAll(s.locked);
  return n;
}

/// Vytvoří [count] promptů: složky v [keep] zůstanou stejné, ostatní se mění.
List<String> buildSeries(PromptState base, {required int count, required Set<String> keep}) {
  final rng = Random();
  final pools = <String, List<String>>{};
  for (final slot in allSlots) {
    pools[slot.key] = [...poolFor(base.scene, slot.key)]..shuffle(rng);
  }
  final out = <String>[];
  final seen = <String>{};
  var guard = 0;
  while (out.length < count && guard < count * 25) {
    guard++;
    final s = cloneState(base);
    for (final slot in allSlots) {
      if (keep.contains(slot.key)) continue;
      final p = pools[slot.key]!;
      if (p.isEmpty) continue;
      final i = slot.key == 'subject' ? out.length % p.length : rng.nextInt(p.length);
      s.values[slot.key] = p[i];
    }
    final text = buildPrompt(s);
    if (seen.add(text)) out.add(text);
  }
  return out;
}

class SeriesPage extends StatefulWidget {
  /// Když je zadaný, série převezme styl z tohoto promptu (z Náhody).
  final PromptState? from;
  final Target target;
  SeriesPage({super.key, this.from, this.target = Target.nanoBanana});

  @override
  State<SeriesPage> createState() => _SeriesPageState();
}

class _SeriesPageState extends State<SeriesPage> {
  static final String fromId = '__from';

  late Target _target = widget.target;
  late String _sceneId = widget.from != null ? fromId : 'faces';
  late PromptState _base;
  final Set<String> _keep = {'camera', 'light', 'palette', 'mood'};
  int _count = 20;
  bool _sameSeed = true;

  List<String> _items = [];
  String _aiStyle = '';
  bool _busy = false;
  String? _error;
  final _theme = TextEditingController();

  @override
  void initState() {
    super.initState();
    _newStyle();
    _generate();
  }

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  void _newStyle() {
    if (_sceneId == fromId && widget.from != null) {
      _base = cloneState(widget.from!);
    } else {
      _base = PromptState()
        ..sceneId = _sceneId
        ..ar = '3:4';
      rollAll(_base, force: true);
    }
    _base.target = _target;
    _base.seed = _sameSeed ? Random().nextInt(1 << 31) : null;
  }

  void _generate() {
    _base.target = _target;
    setState(() {
      _error = null;
      _aiStyle = '';
      _items = buildSeries(_base, count: _count, keep: _keep);
    });
  }

  Future<void> _generateAi() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final hint = [
        for (final k in _keep)
          if ((_base.values[k] ?? '').isNotEmpty) _base.values[k]!,
      ].join(', ');
      final r = await aiSeries(
        target: _target,
        ar: _base.ar,
        count: _count,
        styleHint: hint,
        theme: _theme.text.trim(),
      );
      _items = r.prompts;
      _aiStyle = r.style;
    } on AiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = t('Něco se pokazilo: $e', 'Something went wrong: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _copyAll() async {
    if (_items.isEmpty) return;
    final text = [
      for (var i = 0; i < _items.length; i++) '${i + 1}. ${_items[i]}',
    ].join('\n\n');
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();
    if (mounted) showToast(context, t('Zkopírováno ${_items.length} promptů', 'Copied ${_items.length} prompts'));
  }

  @override
  Widget build(BuildContext context) {
    final sceneChips = <(String, String)>[
      if (widget.from != null) (fromId, t('Aktuální styl', 'Current style')),
      for (final s in scenes) (s.id, s.name),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        foregroundColor: C.ivory,
        title: Text(t('Série ve stejném stylu', 'Series in one style'), style: TextStyle(fontFamily: serif, fontSize: 20)),
        actions: [
          IconButton(
            tooltip: t('Kopírovat vše', 'Copy all'),
            onPressed: _items.isEmpty ? null : _copyAll,
            icon: Icon(Icons.copy_all),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.only(bottom: 20),
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: SegmentedButton<Target>(
                      showSelectedIcon: false,
                      style: segmentedStyle(),
                      segments: [
                        ButtonSegment(value: Target.nanoBanana, label: Text('Nano Banana')),
                        ButtonSegment(value: Target.midjourney, label: Text('Midjourney')),
                      ],
                      selected: {_target},
                      onSelectionChanged: (v) {
                        _target = v.first;
                        _generate();
                      },
                    ),
                  ),
                  SectionLabel(t('Styl', 'Style')),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      itemCount: sceneChips.length,
                      separatorBuilder: (_, __) => SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final (id, name) = sceneChips[i];
                        final sel = id == _sceneId;
                        return ChoiceChip(
                          selected: sel,
                          showCheckmark: false,
                          label: Text(name),
                          labelStyle: TextStyle(color: sel ? C.bg : C.ivory, fontSize: 13),
                          selectedColor: C.ivory,
                          backgroundColor: C.surface,
                          side: BorderSide(color: C.line),
                          onSelected: (_) {
                            _sceneId = id;
                            _newStyle();
                            _generate();
                          },
                        );
                      },
                    ),
                  ),
                  SectionLabel(t('Stejné v celé sérii', 'Same across the series')),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final k in seriesStyleKeys)
                          FilterChip(
                            label: Text(slotByKey(k).label),
                            selected: _keep.contains(k),
                            showCheckmark: false,
                            selectedColor: C.ivory,
                            backgroundColor: C.surface,
                            side: BorderSide(color: C.line),
                            labelStyle: TextStyle(
                              fontSize: 13,
                              color: _keep.contains(k) ? C.bg : C.ivory,
                            ),
                            onSelected: (v) {
                              if (v) {
                                _keep.add(k);
                              } else {
                                _keep.remove(k);
                              }
                              _generate();
                            },
                          ),
                      ],
                    ),
                  ),
                  if (_keep.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: C.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: C.line),
                        ),
                        child: Text(
                          [
                            for (final k in seriesStyleKeys)
                              if (_keep.contains(k) && (_base.values[k] ?? '').isNotEmpty)
                                '${slotByKey(k).label}: ${_base.values[k]}',
                          ].join('\n'),
                          style: TextStyle(color: C.muted, fontSize: 12, height: 1.45),
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, 14, 12, 0),
                    child: Row(
                      children: [
                        Text(t('Počet: $_count', 'Count: $_count'), style: TextStyle(color: C.ivory, fontSize: 14)),
                        Expanded(
                          child: Slider(
                            value: _count.toDouble(),
                            min: 5,
                            max: 30,
                            divisions: 25,
                            onChanged: (v) => setState(() => _count = v.round()),
                            onChangeEnd: (_) => _generate(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_target == Target.midjourney)
                    Padding(
                      padding: EdgeInsets.fromLTRB(8, 0, 8, 0),
                      child: SwitchListTile(
                        value: _sameSeed,
                        activeTrackColor: C.accent,
                        title: Text(t('Stejný seed', 'Same seed'), style: TextStyle(color: C.ivory)),
                        subtitle: Text(t('Midjourney pak drží podobný vzhled celé série', 'Midjourney then keeps a similar look across the series'),
                            style: TextStyle(color: C.muted, fontSize: 12)),
                        onChanged: (v) {
                          _sameSeed = v;
                          _base.seed = v ? Random().nextInt(1 << 31) : null;
                          _generate();
                        },
                      ),
                    ),
                  if (aiSettings.hasKey) ...[
                    SectionLabel(t('Téma pro AI (nepovinné)', 'Theme for the AI (optional)')),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        controller: _theme,
                        style: TextStyle(color: C.ivory),
                        decoration: fieldDecoration(t('Třeba: díry do měst, nebo Praha', 'For example: holes in cities, or Prague')),
                      ),
                    ),
                  ],
                  if (_aiStyle.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.fromLTRB(22, 16, 22, 0),
                      child: Text(_aiStyle,
                          style: TextStyle(fontFamily: serif, fontSize: 16, color: C.ivory)),
                    ),
                  if (_error != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(22, 14, 22, 0),
                      child: Text(_error!, style: TextStyle(color: C.accent, fontSize: 13)),
                    ),
                  SectionLabel(t('${_items.length} promptů', '${_items.length} prompts')),
                  for (var i = 0; i < _items.length; i++) _item(i),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: C.ivory,
                          side: BorderSide(color: C.line),
                        ),
                        onPressed: _busy
                            ? null
                            : () {
                                _newStyle();
                                _generate();
                              },
                        icon: Icon(Icons.casino_outlined, size: 20),
                        label: Text(t('Jiný styl', 'New style')),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : (aiSettings.hasKey ? _generateAi : _generate),
                        icon: _busy
                            ? SizedBox(
                                width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : Icon(aiSettings.hasKey ? Icons.auto_awesome : Icons.refresh, size: 20),
                        label: Text(aiSettings.hasKey ? t('Série od AI', 'AI series') : t('Nová série', 'New series')),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(int i) {
    final text = _items[i];
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: C.line),
        ),
        padding: EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 26,
              child: Text('${i + 1}',
                  style: TextStyle(fontFamily: mono, fontSize: 12, color: C.accent)),
            ),
            Expanded(
              child: SelectableText(text,
                  style: TextStyle(fontFamily: mono, fontSize: 12, height: 1.45, color: C.ivory)),
            ),
            Column(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: t('Kopírovat', 'Copy'),
                  onPressed: () => copyPrompt(context, text, target: _target, scene: t('Série', 'Series')),
                  icon: Icon(Icons.copy, size: 18, color: C.ivory),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: t('Otevřít', 'Open'),
                  onPressed: () async {
                    await copyPrompt(context, text, target: _target, scene: t('Série', 'Series'));
                    if (context.mounted) await openTarget(context, _target);
                  },
                  icon: Icon(Icons.open_in_new, size: 18, color: C.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
