import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ai.dart';
import 'builder.dart';
import 'data.dart';
import 'main.dart';
import 'series_page.dart';
import 'storage.dart';

class RandomPage extends StatefulWidget {
  const RandomPage({super.key});

  @override
  State<RandomPage> createState() => _RandomPageState();
}

class _RandomPageState extends State<RandomPage> {
  final PromptState s = PromptState()..target = Target.nanoBanana;
  Map<String, String> _sources = {};

  // Výsledek od AI (když je vyplněný, zobrazí se místo lokálního).
  String? _aiTitle;
  String? _aiConcept;
  String? _aiPrompt;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sources = rollChaos(s);
    aiSettings.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    aiSettings.removeListener(_refresh);
    super.dispose();
  }

  void _roll() {
    HapticFeedback.mediumImpact();
    setState(() {
      _aiPrompt = null;
      _error = null;
      _sources = rollChaos(s);
    });
  }

  Future<void> _surprise() async {
    HapticFeedback.mediumImpact();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await aiSurprise(s.target, s.ar);
      _aiTitle = r.title;
      _aiConcept = r.concept;
      _aiPrompt = r.prompt;
    } on AiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Něco se pokazilo: $e';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _copyAndOpen(String prompt) async {
    await copyPrompt(context, prompt, target: s.target, scene: 'Náhoda');
    if (mounted) await openTarget(context, s.target);
  }

  Future<void> _rollAndOpen() async {
    _roll();
    await _copyAndOpen(buildPrompt(s));
  }

  @override
  Widget build(BuildContext context) {
    final prompt = _aiPrompt ?? buildPrompt(s);
    final hasKey = aiSettings.hasKey;
    final mj = s.target == Target.midjourney;
    final isFav = store.isFavorite(prompt);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Kompaktní hlavička: název + přepínač na jednom řádku
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              children: [
                const Text('NÁHODA',
                    style: TextStyle(fontFamily: serif, fontSize: 22, letterSpacing: 5, color: C.ivory)),
                const Spacer(),
                SegmentedButton<Target>(
                  showSelectedIcon: false,
                  style: segmentedStyle().copyWith(
                    visualDensity: VisualDensity.compact,
                    textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 12)),
                  ),
                  segments: const [
                    ButtonSegment(value: Target.nanoBanana, label: Text('Nano')),
                    ButtonSegment(value: Target.midjourney, label: Text('MJ')),
                  ],
                  selected: {s.target},
                  onSelectionChanged: (v) => setState(() {
                    s.target = v.first;
                    _aiPrompt = null;
                  }),
                ),
              ],
            ),
          ),

          // Prompt: jediná část, která se posouvá
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: C.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: C.line),
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  children: [
                    if (_aiPrompt != null && (_aiTitle ?? '').isNotEmpty) ...[
                      Text(_aiTitle!,
                          style: const TextStyle(fontFamily: serif, fontSize: 19, color: C.ivory)),
                      if ((_aiConcept ?? '').isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4, bottom: 10),
                          child: Text(_aiConcept!,
                              style: const TextStyle(color: C.muted, fontSize: 13, height: 1.4)),
                        ),
                    ],
                    SelectableText(
                      prompt,
                      style: const TextStyle(fontFamily: mono, fontSize: 13, height: 1.5, color: C.ivory),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_error!, style: const TextStyle(color: C.accent, fontSize: 13)),
                      ),
                    if (_aiPrompt == null)
                      Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: EdgeInsets.zero,
                          iconColor: C.muted,
                          collapsedIconColor: C.muted,
                          title: const Text('Odkud se to vzalo',
                              style: TextStyle(fontFamily: mono, fontSize: 11, color: C.muted)),
                          children: [
                            for (final key in s.visibleKeys)
                              if ((s.values[key] ?? '').isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 100,
                                        child: Text(
                                          '${slotByKey(key).label}\n${_sources[key] ?? ''}',
                                          style: const TextStyle(
                                              fontFamily: mono, fontSize: 10, color: C.muted, height: 1.4),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(s.values[key]!,
                                            style: const TextStyle(
                                                color: C.ivory, fontSize: 12, height: 1.35)),
                                      ),
                                    ],
                                  ),
                                ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Ovládání: vždy dole, bez posouvání
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 56,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: C.ivory,
                            side: const BorderSide(color: C.line),
                          ),
                          onPressed: _busy ? null : _roll,
                          icon: const Icon(Icons.casino_outlined, size: 22),
                          label: const Text('Nový', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 56,
                        child: FilledButton.icon(
                          onPressed: _busy ? null : () => _copyAndOpen(prompt),
                          icon: const Icon(Icons.open_in_new, size: 20),
                          label: Text(mj ? 'Kopírovat a do MJ' : 'Kopírovat a do Gemini',
                              style: const TextStyle(fontSize: 15)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _busy
                            ? null
                            : () => Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => SeriesPage(from: s, target: s.target),
                                )),
                        icon: const Icon(Icons.collections_outlined, size: 18, color: C.accent),
                        label: const Text('Série 20 v tomto stylu',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: C.ivory, fontSize: 13)),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Nový rovnou do aplikace',
                      onPressed: _busy ? null : _rollAndOpen,
                      icon: const Icon(Icons.bolt, size: 20, color: C.accent),
                    ),
                    IconButton(
                      tooltip: 'Kopírovat',
                      onPressed: () => copyPrompt(context, prompt, target: s.target, scene: 'Náhoda'),
                      icon: const Icon(Icons.copy, size: 20, color: C.ivory),
                    ),
                    IconButton(
                      tooltip: 'Uložit',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        store.toggleFavorite(SavedPrompt(
                          text: prompt,
                          target: s.target.code,
                          scene: _aiPrompt != null ? (_aiTitle ?? 'Překvapení') : 'Náhoda',
                          createdAt: DateTime.now().millisecondsSinceEpoch,
                        ));
                        setState(() {});
                      },
                      icon: Icon(isFav ? Icons.bookmark : Icons.bookmark_border,
                          size: 22, color: isFav ? C.accent : C.ivory),
                    ),
                    IconButton(
                      tooltip: 'Překvapení od AI',
                      onPressed: _busy
                          ? null
                          : hasKey
                              ? _surprise
                              : () => showToast(context, 'Překvapení od AI potřebuje klíč v záložce Nápad'),
                      icon: _busy
                          ? const SizedBox(
                              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.auto_awesome, size: 20, color: C.ivory),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
