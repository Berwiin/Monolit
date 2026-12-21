import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ai.dart';
import 'builder.dart';
import 'data.dart';
import 'idea_page.dart';
import 'random_page.dart';
import 'series_page.dart';
import 'storage.dart';

class C {
  static const bg = Color(0xFF0D0D0B);
  static const surface = Color(0xFF181815);
  static const surface2 = Color(0xFF22221E);
  static const line = Color(0xFF2E2D28);
  static const ivory = Color(0xFFEDE8DD);
  static const muted = Color(0xFF8C887E);
  static const accent = Color(0xFFD9542B);
  static const cobalt = Color(0xFF3A63D8);
}

const String serif = 'Georgia';
const String mono = 'Menlo';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  await store.load();
  await aiSettings.load();
  runApp(const MonolitApp());
}

class MonolitApp extends StatelessWidget {
  const MonolitApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = const ColorScheme.dark(
      primary: C.accent,
      onPrimary: C.ivory,
      secondary: C.cobalt,
      onSecondary: C.ivory,
      surface: C.surface,
      onSurface: C.ivory,
    );
    return MaterialApp(
      title: 'Monolit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: scheme,
        scaffoldBackgroundColor: C.bg,
        dividerColor: C.line,
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: C.ivory,
          contentTextStyle: TextStyle(color: C.bg, fontWeight: FontWeight.w600),
          behavior: SnackBarBehavior.floating,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: C.surface,
          indicatorColor: C.surface2,
        ),
        sliderTheme: const SliderThemeData(
          activeTrackColor: C.accent,
          inactiveTrackColor: C.line,
          thumbColor: C.ivory,
          overlayColor: Color(0x33D9542B),
        ),
      ),
      home: const RootPage(),
    );
  }
}

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [IdeaPage(), RandomPage(), GeneratorPage(), SavedPage()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        height: 64,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() => _index = i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.lightbulb_outline),
            selectedIcon: Icon(Icons.lightbulb, color: C.accent),
            label: 'Nápad',
          ),
          NavigationDestination(
            icon: Icon(Icons.casino_outlined),
            selectedIcon: Icon(Icons.casino, color: C.accent),
            label: 'Náhodný',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome, color: C.accent),
            label: 'Připravené',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark, color: C.accent),
            label: 'Uložené',
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pomocné funkce
// ---------------------------------------------------------------------------

void showToast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      duration: const Duration(milliseconds: 1400),
    ));
}

Future<void> copyPrompt(BuildContext context, String text,
    {required Target target, required String scene}) async {
  await Clipboard.setData(ClipboardData(text: text));
  HapticFeedback.mediumImpact();
  await store.addHistory(SavedPrompt(
    text: text,
    target: target.code,
    scene: scene,
    createdAt: DateTime.now().millisecondsSinceEpoch,
  ));
  if (context.mounted) showToast(context, 'Zkopírováno');
}

Future<void> openTarget(BuildContext context, Target target) async {
  final ok = await launchUrl(
    Uri.parse(target.openUrl),
    mode: LaunchMode.externalApplication,
  );
  if (!ok && context.mounted) showToast(context, 'Nepodařilo se otevřít ${target.label}');
}

ButtonStyle segmentedStyle() => ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (st) => st.contains(WidgetState.selected) ? C.ivory : C.surface,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (st) => st.contains(WidgetState.selected) ? C.bg : C.ivory,
      ),
      side: const WidgetStatePropertyAll(BorderSide(color: C.line)),
    );

/// Karta s hotovým promptem: kopírovat, otevřít v aplikaci, uložit.
class PromptCard extends StatefulWidget {
  final String prompt;
  final Target target;
  final String sceneLabel;
  const PromptCard({super.key, required this.prompt, required this.target, required this.sceneLabel});

  @override
  State<PromptCard> createState() => _PromptCardState();
}

class _PromptCardState extends State<PromptCard> {
  @override
  void initState() {
    super.initState();
    store.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    store.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFav = store.isFavorite(widget.prompt);
    final mj = widget.target == Target.midjourney;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: C.line),
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SelectableText(
              widget.prompt,
              style: const TextStyle(fontFamily: mono, fontSize: 13, height: 1.5, color: C.ivory),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => copyPrompt(context, widget.prompt,
                        target: widget.target, scene: widget.sceneLabel),
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Kopírovat'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: C.ivory,
                      side: const BorderSide(color: C.line),
                    ),
                    onPressed: () async {
                      await copyPrompt(context, widget.prompt,
                          target: widget.target, scene: widget.sceneLabel);
                      if (context.mounted) await openTarget(context, widget.target);
                    },
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: Text(mj ? 'Do MJ' : 'Do Gemini'),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    store.toggleFavorite(SavedPrompt(
                      text: widget.prompt,
                      target: widget.target.code,
                      scene: widget.sceneLabel,
                      createdAt: DateTime.now().millisecondsSinceEpoch,
                    ));
                    showToast(context, isFav ? 'Odebráno z oblíbených' : 'Uloženo do oblíbených');
                  },
                  icon: Icon(isFav ? Icons.bookmark : Icons.bookmark_border,
                      color: isFav ? C.accent : C.ivory),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 10),
      child: Row(
        children: [
          Text(
            text.toUpperCase(),
            style: const TextStyle(
              fontFamily: mono,
              fontSize: 11,
              letterSpacing: 2,
              color: C.accent,
            ),
          ),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

InputDecoration fieldDecoration(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: C.muted, fontSize: 14),
      filled: true,
      fillColor: C.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: C.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: C.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: C.accent),
      ),
    );

// ---------------------------------------------------------------------------
// Generátor
// ---------------------------------------------------------------------------

class GeneratorPage extends StatefulWidget {
  const GeneratorPage({super.key});

  @override
  State<GeneratorPage> createState() => _GeneratorPageState();
}

class _GeneratorPageState extends State<GeneratorPage> {
  final PromptState s = PromptState();
  late final TextEditingController _extra;
  late final TextEditingController _sref;
  late final TextEditingController _avoid;

  @override
  void initState() {
    super.initState();
    rollAll(s, force: true);
    _extra = TextEditingController(text: s.extra);
    _sref = TextEditingController(text: s.sref);
    _avoid = TextEditingController(text: s.avoid);
    store.addListener(_onStore);
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    store.removeListener(_onStore);
    _extra.dispose();
    _sref.dispose();
    _avoid.dispose();
    super.dispose();
  }

  void _shuffle() {
    HapticFeedback.lightImpact();
    setState(() => rollAll(s));
  }

  void _setScene(String id) {
    if (id == s.sceneId) return;
    HapticFeedback.selectionClick();
    setState(() {
      s.sceneId = id;
      rollAll(s);
    });
  }

  Future<void> _openSlot(SlotDef def) async {
    final pool = poolFor(s.scene, def.key);
    final current = s.values[def.key] ?? '';
    final ctrl = TextEditingController(text: pool.contains(current) ? '' : current);

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        final maxH = MediaQuery.of(ctx).size.height * 0.82;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Text(
                    def.label,
                    style: const TextStyle(fontFamily: serif, fontSize: 24, color: C.ivory),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: TextField(
                    controller: ctrl,
                    textInputAction: TextInputAction.done,
                    style: const TextStyle(color: C.ivory),
                    decoration: fieldDecoration('Vlastní text (anglicky)').copyWith(
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.check, color: C.accent),
                        onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                      ),
                    ),
                    onSubmitted: (t) => Navigator.pop(ctx, t.trim()),
                  ),
                ),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
                    itemCount: pool.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, color: C.line, indent: 12, endIndent: 12),
                    itemBuilder: (_, i) {
                      final o = pool[i];
                      final selected = o == current;
                      return ListTile(
                        onTap: () => Navigator.pop(ctx, o),
                        title: Text(
                          o,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.35,
                            color: selected ? C.ivory : C.ivory.withAlpha(200),
                          ),
                        ),
                        trailing: selected ? const Icon(Icons.check, color: C.accent, size: 20) : null,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (result != null && result.isNotEmpty) {
      setState(() => s.values[def.key] = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prompt = buildPrompt(s);
    final isFav = store.isFavorite(prompt);
    final mj = s.target == Target.midjourney;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          // Hlavička
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MONOLIT',
                        style: TextStyle(fontFamily: serif, fontSize: 30, letterSpacing: 8, color: C.ivory),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'generátor promptů · surreálné monumenty',
                        style: TextStyle(fontFamily: mono, fontSize: 11, color: C.muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Série ve stejném stylu',
                  onPressed: () {
                    final st = cloneState(s)..sceneId = s.sceneId;
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => SeriesPage(from: st, target: s.target),
                    ));
                  },
                  icon: const Icon(Icons.collections_outlined, color: C.ivory),
                ),
                IconButton.filledTonal(
                  onPressed: _shuffle,
                  icon: const Icon(Icons.casino_outlined),
                  tooltip: 'Zamíchat',
                ),
              ],
            ),
          ),

          // Cíl
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: SegmentedButton<Target>(
              showSelectedIcon: false,
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith(
                  (st) => st.contains(WidgetState.selected) ? C.ivory : C.surface,
                ),
                foregroundColor: WidgetStateProperty.resolveWith(
                  (st) => st.contains(WidgetState.selected) ? C.bg : C.ivory,
                ),
                side: const WidgetStatePropertyAll(BorderSide(color: C.line)),
              ),
              segments: const [
                ButtonSegment(value: Target.midjourney, label: Text('Midjourney')),
                ButtonSegment(value: Target.nanoBanana, label: Text('Nano Banana')),
              ],
              selected: {s.target},
              onSelectionChanged: (v) {
                HapticFeedback.selectionClick();
                setState(() => s.target = v.first);
              },
            ),
          ),
          if (!mj)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
              child: SwitchListTile(
                value: s.editMode,
                activeTrackColor: C.accent,
                onChanged: (v) => setState(() => s.editMode = v),
                title: const Text('Úprava vlastní fotky', style: TextStyle(color: C.ivory)),
                subtitle: const Text(
                  'Nahraješ svou fotku do Gemini a prompt do ní přidá monument.',
                  style: TextStyle(color: C.muted, fontSize: 12),
                ),
              ),
            ),

          // Scény
          const SectionLabel('Scéna'),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: scenes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final sc = scenes[i];
                final sel = sc.id == s.sceneId;
                return ChoiceChip(
                  selected: sel,
                  showCheckmark: false,
                  avatar: Icon(sc.icon, size: 16, color: sel ? C.bg : C.ivory),
                  label: Text(sc.name),
                  labelStyle: TextStyle(color: sel ? C.bg : C.ivory, fontSize: 13),
                  selectedColor: C.ivory,
                  backgroundColor: C.surface,
                  side: const BorderSide(color: C.line),
                  onSelected: (_) => _setScene(sc.id),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Text(s.scene.hint, style: const TextStyle(color: C.muted, fontSize: 13)),
          ),

          // Prompt
          const SectionLabel('Prompt'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              decoration: BoxDecoration(
                color: C.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: C.line),
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(
                    prompt,
                    style: const TextStyle(fontFamily: mono, fontSize: 13, height: 1.5, color: C.ivory),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => copyPrompt(context, prompt, target: s.target, scene: s.scene.name),
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('Kopírovat'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: C.ivory,
                            side: const BorderSide(color: C.line),
                          ),
                          onPressed: () async {
                            await copyPrompt(context, prompt, target: s.target, scene: s.scene.name);
                            if (context.mounted) await openTarget(context, s.target);
                          },
                          icon: const Icon(Icons.open_in_new, size: 18),
                          label: Text(mj ? 'Do MJ' : 'Do Gemini'),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          store.toggleFavorite(SavedPrompt(
                            text: prompt,
                            target: s.target.code,
                            scene: s.scene.name,
                            createdAt: DateTime.now().millisecondsSinceEpoch,
                          ));
                          showToast(context, isFav ? 'Odebráno z oblíbených' : 'Uloženo do oblíbených');
                        },
                        icon: Icon(isFav ? Icons.bookmark : Icons.bookmark_border,
                            color: isFav ? C.accent : C.ivory),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Složky
          SectionLabel(
            'Složky promptu',
            trailing: Text(
              'zámek = nemíchat',
              style: TextStyle(fontFamily: mono, fontSize: 10, color: C.muted.withAlpha(180)),
            ),
          ),
          for (final key in s.visibleKeys) _slotTile(slotByKey(key)),

          // Doplněk
          const SectionLabel('Vlastní doplněk'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _extra,
              maxLines: 2,
              minLines: 1,
              style: const TextStyle(color: C.ivory),
              decoration: fieldDecoration('např. reflection in a still pond (anglicky)'),
              onChanged: (t) => setState(() => s.extra = t),
            ),
          ),

          // Parametry
          const SectionLabel('Poměr stran'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final ar in aspectRatios)
                  ChoiceChip(
                    label: Text(ar),
                    selected: s.ar == ar,
                    showCheckmark: false,
                    selectedColor: C.ivory,
                    backgroundColor: C.surface,
                    side: const BorderSide(color: C.line),
                    labelStyle: TextStyle(
                      fontFamily: mono,
                      fontSize: 13,
                      color: s.ar == ar ? C.bg : C.ivory,
                    ),
                    onSelected: (_) => setState(() => s.ar = ar),
                  ),
              ],
            ),
          ),
          if (mj) ..._midjourneyParams(),
          SectionLabel(mj ? 'Vynechat (--no)' : 'Čemu se vyhnout'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _avoid,
              style: const TextStyle(color: C.ivory),
              decoration: fieldDecoration('text, watermark, logo'),
              onChanged: (t) => setState(() => s.avoid = t),
            ),
          ),

          // Tipy
          const SectionLabel('Tipy'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: C.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: C.line),
              ),
              child: Text(
                mj
                    ? 'Nahraj své oblíbené obrázky do Midjourney jako moodboard nebo vlož odkaz na jeden z nich do pole Style reference. Styl se pak drží napříč všemi prompty. Stylize kolem 100 až 300 drží fotku věrnou, vyšší hodnoty přidávají umělecký výraz.'
                    : s.editMode
                        ? 'V Gemini nejdřív nahraj svou fotku (louka, hory, pobřeží) a až potom vlož prompt. Nejlépe fungují fotky s volným prostorem a jasným sluncem. Když se výsledek nelíbí, napiš jen krátkou opravu, třeba: make it twice as big.'
                        : 'Do Gemini můžeš přidat i 1 až 3 obrázky jako vzor stylu a napsat: match the style of the attached images. Když něco nesedí, uprav to dalším krátkým příkazem místo nového promptu.',
                style: const TextStyle(color: C.muted, fontSize: 13, height: 1.45),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _slotTile(SlotDef def) {
    final value = s.values[def.key] ?? '';
    final locked = s.locked.contains(def.key);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Material(
        color: C.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openSlot(def),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: locked ? C.accent.withAlpha(140) : C.line),
            ),
            padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
            child: Row(
              children: [
                Icon(def.icon, size: 20, color: C.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        def.label,
                        style: const TextStyle(fontFamily: mono, fontSize: 10, letterSpacing: 1, color: C.muted),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        value,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, height: 1.3, color: C.ivory),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (locked) {
                        s.locked.remove(def.key);
                      } else {
                        s.locked.add(def.key);
                      }
                    });
                  },
                  icon: Icon(
                    locked ? Icons.lock : Icons.lock_open,
                    size: 18,
                    color: locked ? C.accent : C.muted,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: locked
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          setState(() => rollOne(s, def.key));
                        },
                  icon: const Icon(Icons.refresh, size: 20),
                  color: C.ivory,
                  disabledColor: C.line,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _midjourneyParams() {
    const versions = {'': 'výchozí', '8': 'V8', '7': 'V7'};
    return [
      const SectionLabel('Verze'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Wrap(
          spacing: 8,
          children: [
            for (final e in versions.entries)
              ChoiceChip(
                label: Text(e.value),
                selected: s.version == e.key,
                showCheckmark: false,
                selectedColor: C.ivory,
                backgroundColor: C.surface,
                side: const BorderSide(color: C.line),
                labelStyle: TextStyle(fontSize: 13, color: s.version == e.key ? C.bg : C.ivory),
                onSelected: (_) => setState(() => s.version = e.key),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: SwitchListTile(
          value: s.raw,
          activeTrackColor: C.accent,
          onChanged: (v) => setState(() => s.raw = v),
          title: const Text('Style raw', style: TextStyle(color: C.ivory)),
          subtitle: const Text('Víc fotografický, méně „midjourney“ vzhled',
              style: TextStyle(color: C.muted, fontSize: 12)),
        ),
      ),
      _sliderRow('Stylize', s.stylize, 1000, 40, (v) => s.stylize = v),
      _sliderRow('Chaos', s.chaos, 100, 20, (v) => s.chaos = v),
      _sliderRow('Weird', s.weird, 1000, 20, (v) => s.weird = v),
      const SectionLabel('Style reference (--sref)'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: TextField(
          controller: _sref,
          style: const TextStyle(color: C.ivory, fontFamily: mono, fontSize: 13),
          decoration: fieldDecoration('odkaz na obrázek nebo číselný kód stylu'),
          onChanged: (t) => setState(() => s.sref = t),
        ),
      ),
    ];
  }

  Widget _sliderRow(String label, int value, int max, int divisions, void Function(int) set) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(label, style: const TextStyle(color: C.ivory, fontSize: 14)),
          ),
          Expanded(
            child: Slider(
              value: value.clamp(0, max).toDouble(),
              min: 0,
              max: max.toDouble(),
              divisions: divisions,
              onChanged: (v) => setState(() => set(v.round())),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '$value',
              textAlign: TextAlign.right,
              style: const TextStyle(fontFamily: mono, fontSize: 13, color: C.muted),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Uložené
// ---------------------------------------------------------------------------

class SavedPage extends StatefulWidget {
  const SavedPage({super.key});

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  bool _showHistory = false;

  @override
  void initState() {
    super.initState();
    store.addListener(_onStore);
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    store.removeListener(_onStore);
    super.dispose();
  }

  String _date(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day}. ${d.month}. ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final items = _showHistory ? store.history : store.favorites;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 0),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Uložené',
                    style: TextStyle(fontFamily: serif, fontSize: 30, color: C.ivory),
                  ),
                ),
                if (_showHistory && store.history.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: C.surface,
                          title: const Text('Smazat historii?'),
                          content: const Text('Oblíbené prompty zůstanou.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Zrušit')),
                            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Smazat')),
                          ],
                        ),
                      );
                      if (ok == true) await store.clearHistory();
                    },
                    child: const Text('Smazat vše'),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith(
                  (st) => st.contains(WidgetState.selected) ? C.ivory : C.surface,
                ),
                foregroundColor: WidgetStateProperty.resolveWith(
                  (st) => st.contains(WidgetState.selected) ? C.bg : C.ivory,
                ),
                side: const WidgetStatePropertyAll(BorderSide(color: C.line)),
              ),
              segments: [
                ButtonSegment(value: false, label: Text('Oblíbené (${store.favorites.length})')),
                ButtonSegment(value: true, label: Text('Historie (${store.history.length})')),
              ],
              selected: {_showHistory},
              onSelectionChanged: (v) => setState(() => _showHistory = v.first),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Text(
                        _showHistory
                            ? 'Zkopírované prompty se objeví tady.'
                            : 'Ulož prompt záložkou v generátoru.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: C.muted),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final p = items[i];
                      final target = targetFromCode(p.target);
                      return Dismissible(
                        key: ValueKey('${p.createdAt}_${p.text.hashCode}_$_showHistory'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: C.accent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.delete_outline, color: C.ivory),
                        ),
                        onDismissed: (_) {
                          if (_showHistory) {
                            store.removeHistory(p);
                          } else {
                            store.removeFavorite(p);
                          }
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: C.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: C.line),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => copyPrompt(context, p.text, target: target, scene: p.scene),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: target == Target.midjourney ? C.cobalt : C.accent,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          target == Target.midjourney ? 'MJ' : 'NB',
                                          style: const TextStyle(
                                            fontFamily: mono,
                                            fontSize: 10,
                                            color: C.ivory,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${p.scene}  ·  ${_date(p.createdAt)}',
                                          style: const TextStyle(fontFamily: mono, fontSize: 11, color: C.muted),
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Otevřít',
                                        onPressed: () async {
                                          await copyPrompt(context, p.text, target: target, scene: p.scene);
                                          if (context.mounted) await openTarget(context, target);
                                        },
                                        icon: const Icon(Icons.open_in_new, size: 18, color: C.muted),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Text(
                                      p.text,
                                      maxLines: 6,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 13, height: 1.45, color: C.ivory),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
