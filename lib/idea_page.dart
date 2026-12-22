import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'i18n.dart';
import 'ai.dart';
import 'builder.dart';
import 'main.dart';
import 'settings_page.dart';
import 'storage.dart';
import 'voice.dart';

enum _Stage { input, questions, result }

class IdeaPage extends StatefulWidget {
  IdeaPage({super.key});

  @override
  State<IdeaPage> createState() => _IdeaPageState();
}

class _IdeaPageState extends State<IdeaPage> {
  _Stage _stage = _Stage.input;
  bool _busy = false;
  String? _error;

  Target _target = Target.nanoBanana;
  bool _editMode = false;
  String _ar = '3:4';

  final _idea = TextEditingController();
  final _concept = TextEditingController();
  final _extra = TextEditingController();
  final _change = TextEditingController();

  IdeaDraft? _draft;
  final Map<int, String> _answers = {};
  final Map<int, TextEditingController> _custom = {};
  PromptResult? _result;
  final List<String> _versions = [];

  @override
  void initState() {
    super.initState();
    aiSettings.addListener(_refresh);
    store.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    aiSettings.removeListener(_refresh);
    store.removeListener(_refresh);
    _idea.dispose();
    _concept.dispose();
    _extra.dispose();
    _change.dispose();
    for (final c in _custom.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() job) async {
    FocusScope.of(context).unfocus();
    if (Voice.instance.isListening) await Voice.instance.stop();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
    } on AiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = t('Něco se pokazilo: $e', 'Something went wrong: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _expand() {
    if (_idea.text.trim().isEmpty) {
      showToast(context, t('Napiš nebo nadiktuj nápad', 'Type or dictate an idea'));
      return;
    }
    _run(() async {
      final d = await expandIdea(_idea.text.trim(), _target, _editMode);
      for (final c in _custom.values) {
        c.dispose();
      }
      _custom.clear();
      _answers.clear();
      for (var i = 0; i < d.questions.length; i++) {
        _custom[i] = TextEditingController();
      }
      _draft = d;
      _concept.text = d.concept;
      _extra.clear();
      _stage = _Stage.questions;
      HapticFeedback.lightImpact();
    });
  }

  void _build() {
    final d = _draft;
    if (d == null) return;
    _run(() async {
      final answers = <int, String>{};
      for (var i = 0; i < d.questions.length; i++) {
        final custom = _custom[i]?.text.trim() ?? '';
        if (custom.isNotEmpty) {
          answers[i] = custom;
        } else if (_answers[i] != null) {
          answers[i] = _answers[i]!;
        }
      }
      final r = await buildFromIdea(
        idea: _idea.text.trim(),
        draft: d,
        concept: _concept.text.trim(),
        answers: answers,
        extra: _extra.text.trim(),
        target: _target,
        editMode: _editMode,
        ar: _ar,
      );
      _result = r;
      _versions
        ..clear()
        ..add(r.prompt);
      _change.clear();
      _stage = _Stage.result;
      HapticFeedback.mediumImpact();
    });
  }

  void _refine() {
    final r = _result;
    if (r == null || _change.text.trim().isEmpty) return;
    _run(() async {
      final n = await refinePrompt(
        prompt: r.prompt,
        change: _change.text.trim(),
        target: _target,
        editMode: _editMode,
        ar: _ar,
      );
      _result = n;
      _versions.add(n.prompt);
      _change.clear();
      HapticFeedback.mediumImpact();
    });
  }

  void _reset() {
    setState(() {
      _stage = _Stage.input;
      _draft = null;
      _result = null;
      _versions.clear();
      _error = null;
      _idea.clear();
    });
  }

  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          ListView(
            padding: EdgeInsets.only(bottom: 60),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              _header(),
              if (!aiSettings.hasKey) _noKeyBanner(),
              if (_stage == _Stage.input) ..._inputStage(),
              if (_stage == _Stage.questions) ..._questionStage(),
              if (_stage == _Stage.result) ..._resultStage(),
              if (_error != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Container(
                    padding: EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: C.accent.withAlpha(30),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: C.accent.withAlpha(120)),
                    ),
                    child: Text(_error!, style: TextStyle(color: C.ivory, fontSize: 13)),
                  ),
                ),
            ],
          ),
          if (_busy)
            Positioned.fill(
              child: Container(
                color: C.bg.withAlpha(170),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 34,
                      height: 34,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: C.accent),
                    ),
                    SizedBox(height: 16),
                    Text(
                      _stage == _Stage.input ? t('Rozvádím nápad…', 'Developing the idea…') : t('Píšu prompt…', 'Writing the prompt…'),
                      style: TextStyle(fontFamily: mono, fontSize: 12, color: C.muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _header() {
    final steps = [t('Nápad', 'Idea'), t('Otázky', 'Questions'), 'Prompt'];
    final current = _stage.index;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'MONOLIT',
                  style: TextStyle(fontFamily: serif, fontSize: 30, letterSpacing: 8, color: C.ivory),
                ),
              ),
              if (_stage != _Stage.input)
                IconButton(
                  tooltip: t('Nový nápad', 'New idea'),
                  onPressed: _busy ? null : _reset,
                  icon: Icon(Icons.add_circle_outline, color: C.ivory),
                ),
              IconButton(
                tooltip: t('Nastavení AI', 'Settings'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => SettingsPage()),
                ),
                icon: Icon(Icons.tune, color: C.ivory),
              ),
            ],
          ),
          SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: i == current ? C.ivory : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: i <= current ? C.ivory : C.line),
                  ),
                  child: Text(
                    '${i + 1}  ${steps[i]}',
                    style: TextStyle(
                      fontFamily: mono,
                      fontSize: 11,
                      color: i == current ? C.bg : (i < current ? C.ivory : C.muted),
                    ),
                  ),
                ),
                if (i < steps.length - 1)
                  Expanded(child: Container(height: 1, margin: EdgeInsets.symmetric(horizontal: 6), color: C.line)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _noKeyBanner() {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SettingsPage())),
        child: Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: C.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: C.line),
          ),
          child: Row(
            children: [
              Icon(Icons.key_outlined, color: C.accent, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  t('Bez AI klíče běží jen základní režim. Klepni a vlož klíč od Gemini (zdarma) nebo Claude.', 'Without an AI key only the basic mode works. Tap to add a Gemini (free) or Claude key.'),
                  style: TextStyle(color: C.muted, fontSize: 12, height: 1.35),
                ),
              ),
              Icon(Icons.chevron_right, color: C.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _targetPicker() {
    return SegmentedButton<Target>(
      showSelectedIcon: false,
      style: segmentedStyle(),
      segments: [
        ButtonSegment(value: Target.nanoBanana, label: Text('Nano Banana')),
        ButtonSegment(value: Target.midjourney, label: Text('Midjourney')),
      ],
      selected: {_target},
      onSelectionChanged: _busy
          ? null
          : (v) {
              HapticFeedback.selectionClick();
              setState(() => _target = v.first);
            },
    );
  }

  // ---- 1. Nápad ------------------------------------------------------------

  List<Widget> _inputStage() {
    return [
      SectionLabel(t('Tvůj nápad', 'Your idea')),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          decoration: BoxDecoration(
            color: C.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: C.line),
          ),
          padding: EdgeInsets.fromLTRB(16, 6, 10, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _idea,
                minLines: 4,
                maxLines: 10,
                style: TextStyle(color: C.ivory, fontSize: 16, height: 1.4),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: t('Třeba: obří spící tvář v Tatrách, u jezera jde malý mnich…', 'For example: a giant sleeping face in the mountains, a small monk walking by the lake…'),
                  hintStyle: TextStyle(color: C.muted, fontSize: 15),
                ),
                onChanged: (_) => setState(() {}),
              ),
              Row(
                children: [
                  if (_idea.text.isNotEmpty)
                    TextButton(
                      onPressed: () => setState(() => _idea.clear()),
                      child: Text(t('Smazat', 'Delete'), style: TextStyle(color: C.muted)),
                    ),
                  Spacer(),
                  MicButton(
                    controller: _idea,
                    accent: C.accent,
                    idle: C.surface2,
                    onChanged: () => setState(() {}),
                    onError: (m) => showToast(context, m),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(22, 8, 22, 0),
        child: Text(
          t('Klepni na mikrofon a mluv česky. Klidně jen pár slov, zbytek dovymyslíme.', 'Tap the microphone and speak. A few words are enough, we will work out the rest.'),
          style: TextStyle(color: C.muted, fontSize: 12),
        ),
      ),
      SectionLabel(t('Pro koho', 'For which model')),
      Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: _targetPicker()),
      if (_target == Target.nanoBanana)
        Padding(
          padding: EdgeInsets.fromLTRB(8, 6, 8, 0),
          child: SwitchListTile(
            value: _editMode,
            activeTrackColor: C.accent,
            onChanged: (v) => setState(() => _editMode = v),
            title: Text(t('Úprava vlastní fotky', 'Edit my own photo'), style: TextStyle(color: C.ivory)),
            subtitle: Text(t('Prompt bude počítat s tím, že do Gemini nahraješ svou fotku.', 'The prompt will assume you upload your own photo to Gemini.'),
                style: TextStyle(color: C.muted, fontSize: 12)),
          ),
        ),
      SectionLabel(t('Poměr stran', 'Aspect ratio')),
      _arPicker(),
      Padding(
        padding: EdgeInsets.fromLTRB(20, 26, 20, 0),
        child: SizedBox(
          height: 54,
          child: FilledButton.icon(
            onPressed: _busy ? null : _expand,
            icon: Icon(Icons.auto_awesome),
            label: Text(t('Rozvést nápad', 'Develop the idea'), style: TextStyle(fontSize: 16)),
          ),
        ),
      ),
    ];
  }

  Widget _arPicker() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final ar in ['3:4', '4:5', '2:3', '9:16', '1:1', '16:9'])
            ChoiceChip(
              label: Text(ar),
              selected: _ar == ar,
              showCheckmark: false,
              selectedColor: C.ivory,
              backgroundColor: C.surface,
              side: BorderSide(color: C.line),
              labelStyle: TextStyle(fontFamily: mono, fontSize: 13, color: _ar == ar ? C.bg : C.ivory),
              onSelected: (_) => setState(() => _ar = ar),
            ),
        ],
      ),
    );
  }

  // ---- 2. Otázky -----------------------------------------------------------

  List<Widget> _questionStage() {
    final d = _draft!;
    return [
      SectionLabel(d.offline ? t('Základní návrh', 'Basic draft') : t('Návrh: ${d.title}', 'Draft: ${d.title}')),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: TextField(
          controller: _concept,
          minLines: 3,
          maxLines: 12,
          style: TextStyle(color: C.ivory, fontSize: 15, height: 1.45),
          decoration: fieldDecoration(t('Návrh', 'Draft')).copyWith(
            helperText: t('Návrh můžeš přímo přepsat.', 'You can edit the draft directly.'),
            helperStyle: TextStyle(color: C.muted, fontSize: 11),
          ),
        ),
      ),
      for (var i = 0; i < d.questions.length; i++) _question(i, d.questions[i]),
      SectionLabel(t('Ještě něco dodat?', 'Anything to add?')),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _extra,
                minLines: 1,
                maxLines: 4,
                style: TextStyle(color: C.ivory),
                decoration: fieldDecoration(t('Nepovinné', 'Optional')),
              ),
            ),
            SizedBox(width: 10),
            MicButton(
              controller: _extra,
              accent: C.accent,
              idle: C.surface2,
              size: 46,
              onError: (m) => showToast(context, m),
            ),
          ],
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(20, 26, 20, 0),
        child: Row(
          children: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: C.ivory,
                side: BorderSide(color: C.line),
                minimumSize: Size(0, 54),
              ),
              onPressed: _busy ? null : () => setState(() => _stage = _Stage.input),
              child: Icon(Icons.arrow_back),
            ),
            SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _build,
                  icon: Icon(Icons.bolt),
                  label: Text(t('Vytvořit prompt', 'Create prompt'), style: TextStyle(fontSize: 16)),
                ),
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(22, 8, 22, 0),
        child: Text(
          t('Na otázky nemusíš odpovídat, co vynecháš, vybere AI sama.', 'You do not have to answer, the AI decides whatever you skip.'),
          style: TextStyle(color: C.muted, fontSize: 12),
        ),
      ),
    ];
  }

  Widget _question(int i, IdeaQuestion q) {
    final selected = _answers[i];
    final custom = _custom[i]!;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(q.question, style: TextStyle(color: C.ivory, fontSize: 15, fontWeight: FontWeight.w600)),
          SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in q.options)
                ChoiceChip(
                  label: Text(o),
                  selected: selected == o && custom.text.isEmpty,
                  showCheckmark: false,
                  selectedColor: C.ivory,
                  backgroundColor: C.surface,
                  side: BorderSide(color: C.line),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    color: selected == o && custom.text.isEmpty ? C.bg : C.ivory,
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      custom.clear();
                      _answers[i] = selected == o ? '' : o;
                    });
                  },
                ),
            ],
          ),
          if (!(_draft?.offline ?? false))
            Padding(
              padding: EdgeInsets.only(top: 8),
              child: TextField(
                controller: custom,
                style: TextStyle(color: C.ivory, fontSize: 14),
                decoration: fieldDecoration(t('Nebo vlastní odpověď', 'Or your own answer')),
                onChanged: (_) => setState(() {}),
              ),
            ),
        ],
      ),
    );
  }

  // ---- 3. Prompt -----------------------------------------------------------

  List<Widget> _resultStage() {
    final r = _result!;
    final title = _draft?.title ?? t('Nápad', 'Idea');
    return [
      if (r.summary.isNotEmpty)
        Padding(
          padding: EdgeInsets.fromLTRB(22, 20, 22, 0),
          child: Text(r.summary,
              style: TextStyle(fontFamily: serif, fontSize: 19, height: 1.35, color: C.ivory)),
        ),
      SectionLabel(
        t('Prompt pro ${_target.label}', 'Prompt for ${_target.label}'),
        trailing: _versions.length > 1
            ? Text(t('verze ${_versions.length}', 'version ${_versions.length}'),
                style: TextStyle(fontFamily: mono, fontSize: 10, color: C.muted))
            : null,
      ),
      PromptCard(prompt: r.prompt, target: _target, sceneLabel: title),
      if (_editMode && _target == Target.nanoBanana)
        Padding(
          padding: EdgeInsets.fromLTRB(22, 10, 22, 0),
          child: Text(t('V Gemini nejdřív nahraj svou fotku a pak vlož prompt.', 'In Gemini, upload your photo first, then paste the prompt.'),
              style: TextStyle(color: C.muted, fontSize: 12)),
        ),
      SectionLabel(t('Upravit slovem', 'Edit with words')),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _change,
                minLines: 1,
                maxLines: 4,
                style: TextStyle(color: C.ivory),
                decoration: fieldDecoration(t('Třeba: ať je noc a tvář je ze zlata', 'For example: make it night and the face gold')),
                onChanged: (_) => setState(() {}),
              ),
            ),
            SizedBox(width: 10),
            MicButton(
              controller: _change,
              accent: C.accent,
              idle: C.surface2,
              size: 46,
              onChanged: () => setState(() {}),
              onError: (m) => showToast(context, m),
            ),
          ],
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: C.ivory,
                  side: BorderSide(color: C.line),
                  minimumSize: Size(0, 48),
                ),
                onPressed: _busy || _change.text.trim().isEmpty ? null : _refine,
                icon: Icon(Icons.edit, size: 18),
                label: Text(t('Upravit prompt', 'Edit prompt')),
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: C.ivory,
                  side: BorderSide(color: C.line),
                  minimumSize: Size(0, 48),
                ),
                onPressed: _busy ? null : _build,
                icon: Icon(Icons.refresh, size: 18),
                label: Text(t('Jiná verze', 'Another version')),
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: TextButton.icon(
          onPressed: _busy ? null : () => setState(() => _stage = _Stage.questions),
          icon: Icon(Icons.arrow_back, size: 18, color: C.muted),
          label: Text(t('Zpět k otázkám', 'Back to questions'), style: TextStyle(color: C.muted)),
        ),
      ),
    ];
  }
}
