import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ai.dart';
import 'builder.dart';
import 'i18n.dart';
import 'main.dart';
import 'worlds.dart';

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

/// Pevný popis jednoho místa a stylu z aktuálního promptu.
String anchorDna(PromptState s, {String? fromPrompt}) {
  if (fromPrompt != null && fromPrompt.isNotEmpty) {
    final clean = fromPrompt.split(' --').first.trim();
    return 'Every picture shows the same place, materials, light, colors, weather and film look as described here: $clean';
  }
  String v(String k) => (s.values[k] ?? '').trim();
  final parts = <String>[
    'Every picture shows the same place: ${v('subject')}',
    v('setting'),
    v('light'),
    v('palette'),
    v('camera'),
    v('mood'),
    s.extra.trim(),
  ].where((p) => p.isNotEmpty);
  return parts.join(', ');
}

class SeriesPage extends StatefulWidget {
  /// Prompt, ze kterého se série otevřela (jedno místo, 20 záběrů).
  final PromptState? from;

  /// Hotový text od AI, když je na obrazovce místo losovaného promptu.
  final String? fromPrompt;
  final Target target;
  SeriesPage({super.key, this.from, this.fromPrompt, this.target = Target.nanoBanana});

  @override
  State<SeriesPage> createState() => _SeriesPageState();
}

class _SeriesPageState extends State<SeriesPage> {
  static const String currentId = '_current';
  static const String aiId = '_ai';

  late Target _target = widget.target;
  late String _worldId = widget.from != null ? currentId : worlds.first.id;
  int _count = 20;
  int _seed = Random().nextInt(1 << 31);
  bool _useReference = false;

  String _dna = '';
  String _hint = '';
  List<String> _shots = [];

  bool _busy = false;
  String? _error;
  final _theme = TextEditingController();

  String get _ar => widget.from?.ar ?? '3:4';

  List<String> get _items => [
        for (var i = 0; i < _shots.length; i++)
          seriesPrompt(
            target: _target,
            shot: _shots[i],
            dna: _dna,
            ar: _ar,
            seed: _seed,
            sref: widget.from?.sref ?? '',
            useReference: _useReference && i > 0,
          ),
      ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  void _load() {
    _error = null;
    if (_worldId == currentId && widget.from != null) {
      _dna = anchorDna(widget.from!, fromPrompt: widget.fromPrompt);
      _hint = t('Jedno místo z tvého promptu, nafocené z různých úhlů.',
          'The one place from your prompt, photographed from different angles.');
      _shots = pickShots(anchorShots, _count);
    } else {
      final w = worlds.firstWhere((x) => x.id == _worldId, orElse: () => worlds.first);
      _worldId = w.id;
      _dna = w.dna;
      _hint = w.hint;
      _shots = pickShots(w.shots, _count);
    }
  }

  void _select(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      _worldId = id;
      _seed = Random().nextInt(1 << 31);
      _load();
    });
  }

  void _randomWorld() {
    final others = worlds.where((w) => w.id != _worldId).toList();
    _select(others[Random().nextInt(others.length)].id);
  }

  Future<void> _generateAi() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final theme = _theme.text.trim();
      final r = await aiSeries(
        count: _count,
        // S vlastním tématem si AI vymyslí nový svět, jinak drží vybraný styl.
        styleHint: theme.isEmpty ? _dna : '',
        theme: theme,
      );
      _worldId = aiId;
      _dna = r.dna;
      _hint = r.style;
      _shots = r.shots;
      _seed = Random().nextInt(1 << 31);
    } on AiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = t('Něco se pokazilo: $e', 'Something went wrong: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _copyAll() async {
    final items = _items;
    if (items.isEmpty) return;
    final text = [
      for (var i = 0; i < items.length; i++) '${i + 1}. ${items[i]}',
    ].join('\n\n');
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();
    if (mounted) showToast(context, t('Zkopírováno ${items.length} promptů', 'Copied ${items.length} prompts'));
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final chips = <(String, String)>[
      if (widget.from != null) (currentId, t('Aktuální prompt', 'Current prompt')),
      if (_worldId == aiId) (aiId, t('Svět od AI', 'AI world')),
      for (final w in worlds) (w.id, w.name),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        foregroundColor: C.ivory,
        title: Text(t('Série v jednom světě', 'Series in one world'),
            style: TextStyle(fontFamily: serif, fontSize: 20)),
        actions: [
          IconButton(
            tooltip: t('Kopírovat vše', 'Copy all'),
            onPressed: items.isEmpty ? null : _copyAll,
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
                      onSelectionChanged: (v) => setState(() => _target = v.first),
                    ),
                  ),
                  SectionLabel(t('Svět', 'World')),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (id, name) in chips)
                          ChoiceChip(
                            selected: id == _worldId,
                            showCheckmark: false,
                            label: Text(name),
                            labelStyle:
                                TextStyle(color: id == _worldId ? C.bg : C.ivory, fontSize: 13),
                            selectedColor: C.ivory,
                            backgroundColor: C.surface,
                            side: BorderSide(color: C.line),
                            onSelected: _busy || id == aiId ? null : (_) => _select(id),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Text(_hint, style: TextStyle(color: C.muted, fontSize: 13, height: 1.4)),
                  ),
                  SectionLabel(t('Společný styl všech obrázků', 'Shared style of all images')),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: C.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: C.line),
                      ),
                      child: SelectableText(_dna,
                          style: TextStyle(color: C.muted, fontSize: 12, height: 1.45)),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, 14, 12, 0),
                    child: Row(
                      children: [
                        Text(t('Počet: $_count', 'Count: $_count'),
                            style: TextStyle(color: C.ivory, fontSize: 14)),
                        Expanded(
                          child: Slider(
                            value: _count.toDouble(),
                            min: 5,
                            max: 20,
                            divisions: 15,
                            onChanged: _busy ? null : (v) => setState(() => _count = v.round()),
                            onChangeEnd: (_) {
                              if (_worldId != aiId) setState(_load);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_target == Target.nanoBanana)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: SwitchListTile(
                        value: _useReference,
                        activeTrackColor: C.accent,
                        title: Text(t('Držet styl podle prvního obrázku', 'Match the first image'),
                            style: TextStyle(color: C.ivory)),
                        subtitle: Text(
                            t('Nejjednotnější výsledek. Vytvoř obrázek 1 a pak ho v Gemini přilož ke každému dalšímu promptu.',
                                'The most consistent result. Create image 1, then attach it in Gemini to every following prompt.'),
                            style: TextStyle(color: C.muted, fontSize: 12)),
                        onChanged: (v) => setState(() => _useReference = v),
                      ),
                    ),
                  if (aiSettings.hasKey) ...[
                    SectionLabel(t('Vlastní svět od AI (nepovinné)', 'Your own world from AI (optional)')),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        controller: _theme,
                        style: TextStyle(color: C.ivory),
                        decoration: fieldDecoration(
                            t('Třeba: Praha obrostlá mechem', 'For example: Prague overgrown with moss')),
                      ),
                    ),
                  ],
                  if (_error != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(22, 14, 22, 0),
                      child: Text(_error!, style: TextStyle(color: C.accent, fontSize: 13)),
                    ),
                  SectionLabel(t('${items.length} promptů', '${items.length} prompts')),
                  for (var i = 0; i < items.length; i++) _item(i, items[i]),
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
                        onPressed: _busy ? null : _randomWorld,
                        icon: Icon(Icons.casino_outlined, size: 20),
                        label: Text(t('Jiný svět', 'Other world')),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : (aiSettings.hasKey ? _generateAi : _copyAll),
                        icon: _busy
                            ? SizedBox(
                                width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : Icon(aiSettings.hasKey ? Icons.auto_awesome : Icons.copy_all, size: 20),
                        label: Text(aiSettings.hasKey
                            ? t('Série od AI', 'AI series')
                            : t('Kopírovat vše', 'Copy all')),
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

  Widget _item(int i, String text) {
    final label = t('Série', 'Series');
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
            // Styl je nahoře společný, tady je vidět jen to, čím se obrázek liší.
            Expanded(
              child: Text(_shots[i],
                  style: TextStyle(fontSize: 13, height: 1.45, color: C.ivory)),
            ),
            Column(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: t('Kopírovat', 'Copy'),
                  onPressed: () => copyPrompt(context, text, target: _target, scene: label),
                  icon: Icon(Icons.copy, size: 18, color: C.ivory),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: t('Otevřít', 'Open'),
                  onPressed: () async {
                    await copyPrompt(context, text, target: _target, scene: label);
                    if (mounted) await openTarget(context, _target);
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
