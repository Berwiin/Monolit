import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'i18n.dart';
import 'ai.dart';
import 'builder.dart';
import 'data.dart';
import 'idea_page.dart';
import 'random_page.dart';
import 'series_page.dart';
import 'storage.dart';

class C {
  static final bg = Color(0xFF0D0D0B);
  static final surface = Color(0xFF181815);
  static final surface2 = Color(0xFF22221E);
  static final line = Color(0xFF2E2D28);
  static final ivory = Color(0xFFEDE8DD);
  static final muted = Color(0xFF8C887E);
  static final accent = Color(0xFFD9542B);
  static final cobalt = Color(0xFF3A63D8);
}

final String serif = 'Georgia';
final String mono = 'Menlo';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  await lang.load();
  await store.load();
  await aiSettings.load();
  runApp(MonolitApp());
}

class MonolitApp extends StatelessWidget {
  MonolitApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.dark(
      primary: C.accent,
      onPrimary: C.ivory,
      secondary: C.cobalt,
      onSecondary: C.ivory,
      surface: C.surface,
      onSurface: C.ivory,
    );
    return ListenableBuilder(
      listenable: lang,
      builder: (_, __) => MaterialApp(
      title: 'Monolit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: scheme,
        scaffoldBackgroundColor: C.bg,
        dividerColor: C.line,
        snackBarTheme: SnackBarThemeData(
          backgroundColor: C.ivory,
          contentTextStyle: TextStyle(color: C.bg, fontWeight: FontWeight.w600),
          behavior: SnackBarBehavior.floating,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: C.surface,
          indicatorColor: C.surface2,
        ),
        sliderTheme: SliderThemeData(
          activeTrackColor: C.accent,
          inactiveTrackColor: C.line,
          thumbColor: C.ivory,
          overlayColor: Color(0x33D9542B),
        ),
      ),
      home: RootPage(),
    ),
    );
  }
}

class RootPage extends StatefulWidget {
  RootPage({super.key});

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
        children: [IdeaPage(), RandomPage(), GeneratorPage(), SavedPage()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        height: 64,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() => _index = i);
        },
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.lightbulb_outline),
            selectedIcon: Icon(Icons.lightbulb, color: C.accent),
            label: t('Nápad', 'Idea'),
          ),
          NavigationDestination(
            icon: Icon(Icons.casino_outlined),
            selectedIcon: Icon(Icons.casino, color: C.accent),
            label: t('Náhodný', 'Random'),
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome, color: C.accent),
            label: t('Připravené', 'Presets'),
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark, color: C.accent),
            label: t('Uložené', 'Saved'),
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
      duration: Duration(milliseconds: 1400),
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
  if (context.mounted) showToast(context, t('Zkopírováno', 'Copied'));
}

Future<void> openTarget(BuildContext context, Target target) async {
  final ok = await launchUrl(
    Uri.parse(target.openUrl),
    mode: LaunchMode.externalApplication,
  );
  if (!ok && context.mounted) showToast(context, t('Nepodařilo se otevřít ${target.label}', 'Could not open ${target.label}'));
}

ButtonStyle segmentedStyle() => ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (st) => st.contains(WidgetState.selected) ? C.ivory : C.surface,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (st) => st.contains(WidgetState.selected) ? C.bg : C.ivory,
      ),
      side: WidgetStatePropertyAll(BorderSide(color: C.line)),
    );

/// Karta s hotovým promptem: kopírovat, otevřít v aplikaci, uložit.
class PromptCard extends StatefulWidget {
  final String prompt;
  final Target target;
  final String sceneLabel;
  PromptCard({super.key, required this.prompt, required this.target, required this.sceneLabel});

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
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: C.line),
        ),
        padding: EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SelectableText(
              widget.prompt,
              style: TextStyle(fontFamily: mono, fontSize: 13, height: 1.5, color: C.ivory),
            ),
            SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => copyPrompt(context, widget.prompt,
                        target: widget.target, scene: widget.sceneLabel),
                    icon: Icon(Icons.copy, size: 18),
                    label: Text(t('Kopírovat', 'Copy')),
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: C.ivory,
                      side: BorderSide(color: C.line),
                    ),
                    onPressed: () async {
                      await copyPrompt(context, widget.prompt,
                          target: widget.target, scene: widget.sceneLabel);
                      if (context.mounted) await openTarget(context, widget.target);
                    },
                    icon: Icon(Icons.open_in_new, size: 18),
                    label: Text(mj ? t('Do MJ', 'To MJ') : t('Do Gemini', 'To Gemini')),
                  ),
                ),
                SizedBox(width: 4),
                IconButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    store.toggleFavorite(SavedPrompt(
                      text: widget.prompt,
                      target: widget.target.code,
                      scene: widget.sceneLabel,
                      createdAt: DateTime.now().millisecondsSinceEpoch,
                    ));
                    showToast(context, isFav ? t('Odebráno z oblíbených', 'Removed from favorites') : t('Uloženo do oblíbených', 'Saved to favorites'));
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
  SectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 26, 20, 10),
      child: Row(
        children: [
          Text(
            text.toUpperCase(),
            style: TextStyle(
              fontFamily: mono,
              fontSize: 11,
              letterSpacing: 2,
              color: C.accent,
            ),
          ),
          Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

InputDecoration fieldDecoration(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: C.muted, fontSize: 14),
      filled: true,
      fillColor: C.surface,
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: C.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: C.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: C.accent),
      ),
    );

// ---------------------------------------------------------------------------
// Generátor
// ---------------------------------------------------------------------------

class GeneratorPage extends StatefulWidget {
  GeneratorPage({super.key});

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
      shape: RoundedRectangleBorder(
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
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Text(
                    def.label,
                    style: TextStyle(fontFamily: serif, fontSize: 24, color: C.ivory),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: TextField(
                    controller: ctrl,
                    textInputAction: TextInputAction.done,
                    style: TextStyle(color: C.ivory),
                    decoration: fieldDecoration(t('Vlastní text (anglicky)', 'Your own text (in English)')).copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(Icons.check, color: C.accent),
                        onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                      ),
                    ),
                    onSubmitted: (t) => Navigator.pop(ctx, t.trim()),
                  ),
                ),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.fromLTRB(8, 4, 8, 24),
                    itemCount: pool.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: C.line, indent: 12, endIndent: 12),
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
                        trailing: selected ? Icon(Icons.check, color: C.accent, size: 20) : null,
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
        padding: EdgeInsets.only(bottom: 40),
        children: [
          // Hlavička
          Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MONOLIT',
                        style: TextStyle(fontFamily: serif, fontSize: 30, letterSpacing: 8, color: C.ivory),
                      ),
                      SizedBox(height: 2),
                      Text(
                        t('generátor promptů · surreálné monumenty', 'prompt generator · surreal monuments'),
                        style: TextStyle(fontFamily: mono, fontSize: 11, color: C.muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: t('Série ve stejném stylu', 'Series in one style'),
                  onPressed: () {
                    final st = cloneState(s)..sceneId = s.sceneId;
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => SeriesPage(from: st, target: s.target),
                    ));
                  },
                  icon: Icon(Icons.collections_outlined, color: C.ivory),
                ),
                IconButton.filledTonal(
                  onPressed: _shuffle,
                  icon: Icon(Icons.casino_outlined),
                  tooltip: t('Zamíchat', 'Shuffle'),
                ),
              ],
            ),
          ),

          // Cíl
          Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: SegmentedButton<Target>(
              showSelectedIcon: false,
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith(
                  (st) => st.contains(WidgetState.selected) ? C.ivory : C.surface,
                ),
                foregroundColor: WidgetStateProperty.resolveWith(
                  (st) => st.contains(WidgetState.selected) ? C.bg : C.ivory,
                ),
                side: WidgetStatePropertyAll(BorderSide(color: C.line)),
              ),
              segments: [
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
              padding: EdgeInsets.fromLTRB(8, 6, 8, 0),
              child: SwitchListTile(
                value: s.editMode,
                activeTrackColor: C.accent,
                onChanged: (v) => setState(() => s.editMode = v),
                title: Text(t('Úprava vlastní fotky', 'Edit my own photo'), style: TextStyle(color: C.ivory)),
                subtitle: Text(
                  t('Nahraješ svou fotku do Gemini a prompt do ní přidá monument.', 'You upload your own photo to Gemini and the prompt adds a monument to it.'),
                  style: TextStyle(color: C.muted, fontSize: 12),
                ),
              ),
            ),

          // Scény
          SectionLabel(t('Scéna', 'Scene')),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 20),
              itemCount: scenes.length,
              separatorBuilder: (_, __) => SizedBox(width: 8),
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
                  side: BorderSide(color: C.line),
                  onSelected: (_) => _setScene(sc.id),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Text(s.scene.hint, style: TextStyle(color: C.muted, fontSize: 13)),
          ),

          // Prompt
          SectionLabel('Prompt'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              decoration: BoxDecoration(
                color: C.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: C.line),
              ),
              padding: EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(
                    prompt,
                    style: TextStyle(fontFamily: mono, fontSize: 13, height: 1.5, color: C.ivory),
                  ),
                  SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => copyPrompt(context, prompt, target: s.target, scene: s.scene.name),
                          icon: Icon(Icons.copy, size: 18),
                          label: Text(t('Kopírovat', 'Copy')),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: C.ivory,
                            side: BorderSide(color: C.line),
                          ),
                          onPressed: () async {
                            await copyPrompt(context, prompt, target: s.target, scene: s.scene.name);
                            if (context.mounted) await openTarget(context, s.target);
                          },
                          icon: Icon(Icons.open_in_new, size: 18),
                          label: Text(mj ? t('Do MJ', 'To MJ') : t('Do Gemini', 'To Gemini')),
                        ),
                      ),
                      SizedBox(width: 4),
                      IconButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          store.toggleFavorite(SavedPrompt(
                            text: prompt,
                            target: s.target.code,
                            scene: s.scene.name,
                            createdAt: DateTime.now().millisecondsSinceEpoch,
                          ));
                          showToast(context, isFav ? t('Odebráno z oblíbených', 'Removed from favorites') : t('Uloženo do oblíbených', 'Saved to favorites'));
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
            t('Složky promptu', 'Prompt parts'),
            trailing: Text(
              t('zámek = nemíchat', 'lock = keep'),
              style: TextStyle(fontFamily: mono, fontSize: 10, color: C.muted.withAlpha(180)),
            ),
          ),
          for (final key in s.visibleKeys) _slotTile(slotByKey(key)),

          // Doplněk
          SectionLabel(t('Vlastní doplněk', 'Your own addition')),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _extra,
              maxLines: 2,
              minLines: 1,
              style: TextStyle(color: C.ivory),
              decoration: fieldDecoration(t('např. reflection in a still pond (anglicky)', 'e.g. reflection in a still pond')),
              onChanged: (t) => setState(() => s.extra = t),
            ),
          ),

          // Parametry
          SectionLabel(t('Poměr stran', 'Aspect ratio')),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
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
                    side: BorderSide(color: C.line),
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
          SectionLabel(mj ? t('Vynechat (--no)', 'Leave out (--no)') : t('Čemu se vyhnout', 'What to avoid')),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _avoid,
              style: TextStyle(color: C.ivory),
              decoration: fieldDecoration('text, watermark, logo'),
              onChanged: (t) => setState(() => s.avoid = t),
            ),
          ),

          // Tipy
          SectionLabel(t('Tipy', 'Tips')),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: C.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: C.line),
              ),
              child: Text(
                mj
                    ? t('Nahraj své oblíbené obrázky do Midjourney jako moodboard nebo vlož odkaz na jeden z nich do pole Style reference. Styl se pak drží napříč všemi prompty. Stylize kolem 100 až 300 drží fotku věrnou, vyšší hodnoty přidávají umělecký výraz.', 'Upload your favorite images to Midjourney as a moodboard or paste a link to one of them into Style reference. The style then holds across all prompts. Stylize around 100 to 300 keeps the photo faithful, higher values add artistic expression.')
                    : s.editMode
                        ? t('V Gemini nejdřív nahraj svou fotku (louka, hory, pobřeží) a až potom vlož prompt. Nejlépe fungují fotky s volným prostorem a jasným sluncem. Když se výsledek nelíbí, napiš jen krátkou opravu, třeba: make it twice as big.', 'In Gemini, upload your photo first (meadow, mountains, coast) and only then paste the prompt. Photos with open space and clear sun work best. If you do not like the result, just write a short fix, for example: make it twice as big.')
                        : t('Do Gemini můžeš přidat i 1 až 3 obrázky jako vzor stylu a napsat: match the style of the attached images. Když něco nesedí, uprav to dalším krátkým příkazem místo nového promptu.', 'You can also add 1 to 3 images to Gemini as a style sample and write: match the style of the attached images. If something is off, fix it with another short instruction instead of a new prompt.'),
                style: TextStyle(color: C.muted, fontSize: 13, height: 1.45),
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
      padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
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
            padding: EdgeInsets.fromLTRB(14, 10, 4, 10),
            child: Row(
              children: [
                Icon(def.icon, size: 20, color: C.muted),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        def.label,
                        style: TextStyle(fontFamily: mono, fontSize: 10, letterSpacing: 1, color: C.muted),
                      ),
                      SizedBox(height: 3),
                      Text(
                        value,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, height: 1.3, color: C.ivory),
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
                  icon: Icon(Icons.refresh, size: 20),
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
    final versions = {'': t('výchozí', 'default'), '8': 'V8', '7': 'V7'};
    return [
      SectionLabel(t('Verze', 'Version')),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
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
                side: BorderSide(color: C.line),
                labelStyle: TextStyle(fontSize: 13, color: s.version == e.key ? C.bg : C.ivory),
                onSelected: (_) => setState(() => s.version = e.key),
              ),
          ],
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: SwitchListTile(
          value: s.raw,
          activeTrackColor: C.accent,
          onChanged: (v) => setState(() => s.raw = v),
          title: Text('Style raw', style: TextStyle(color: C.ivory)),
          subtitle: Text(t('Víc fotografický, méně „midjourney“ vzhled', 'More photographic, less of the Midjourney look'),
              style: TextStyle(color: C.muted, fontSize: 12)),
        ),
      ),
      _sliderRow('Stylize', s.stylize, 1000, 40, (v) => s.stylize = v),
      _sliderRow('Chaos', s.chaos, 100, 20, (v) => s.chaos = v),
      _sliderRow('Weird', s.weird, 1000, 20, (v) => s.weird = v),
      SectionLabel('Style reference (--sref)'),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: TextField(
          controller: _sref,
          style: TextStyle(color: C.ivory, fontFamily: mono, fontSize: 13),
          decoration: fieldDecoration(t('odkaz na obrázek nebo číselný kód stylu', 'image link or numeric style code')),
          onChanged: (t) => setState(() => s.sref = t),
        ),
      ),
    ];
  }

  Widget _sliderRow(String label, int value, int max, int divisions, void Function(int) set) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 12, 0),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(label, style: TextStyle(color: C.ivory, fontSize: 14)),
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
              style: TextStyle(fontFamily: mono, fontSize: 13, color: C.muted),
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
  SavedPage({super.key});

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
            padding: EdgeInsets.fromLTRB(20, 18, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    t('Uložené', 'Saved'),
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
                          title: Text(t('Smazat historii?', 'Clear history?')),
                          content: Text(t('Oblíbené prompty zůstanou.', 'Your favorites will stay.')),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('Zrušit', 'Cancel'))),
                            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('Smazat', 'Delete'))),
                          ],
                        ),
                      );
                      if (ok == true) await store.clearHistory();
                    },
                    child: Text(t('Smazat vše', 'Clear all')),
                  ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith(
                  (st) => st.contains(WidgetState.selected) ? C.ivory : C.surface,
                ),
                foregroundColor: WidgetStateProperty.resolveWith(
                  (st) => st.contains(WidgetState.selected) ? C.bg : C.ivory,
                ),
                side: WidgetStatePropertyAll(BorderSide(color: C.line)),
              ),
              segments: [
                ButtonSegment(value: false, label: Text(t('Oblíbené (${store.favorites.length})', 'Favorites (${store.favorites.length})'))),
                ButtonSegment(value: true, label: Text(t('Historie (${store.history.length})', 'History (${store.history.length})'))),
              ],
              selected: {_showHistory},
              onSelectionChanged: (v) => setState(() => _showHistory = v.first),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Text(
                        _showHistory
                            ? t('Zkopírované prompty se objeví tady.', 'Copied prompts will appear here.')
                            : t('Ulož prompt záložkou v generátoru.', 'Save a prompt with the bookmark in the generator.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: C.muted),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.fromLTRB(20, 8, 20, 30),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final p = items[i];
                      final target = targetFromCode(p.target);
                      return Dismissible(
                        key: ValueKey('${p.createdAt}_${p.text.hashCode}_$_showHistory'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: EdgeInsets.only(right: 24),
                          margin: EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: C.accent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(Icons.delete_outline, color: C.ivory),
                        ),
                        onDismissed: (_) {
                          if (_showHistory) {
                            store.removeHistory(p);
                          } else {
                            store.removeFavorite(p);
                          }
                        },
                        child: Container(
                          margin: EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: C.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: C.line),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => copyPrompt(context, p.text, target: target, scene: p.scene),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(14, 12, 6, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: target == Target.midjourney ? C.cobalt : C.accent,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          target == Target.midjourney ? 'MJ' : 'NB',
                                          style: TextStyle(
                                            fontFamily: mono,
                                            fontSize: 10,
                                            color: C.ivory,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${p.scene}  ·  ${_date(p.createdAt)}',
                                          style: TextStyle(fontFamily: mono, fontSize: 11, color: C.muted),
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: t('Otevřít', 'Open'),
                                        onPressed: () async {
                                          await copyPrompt(context, p.text, target: target, scene: p.scene);
                                          if (context.mounted) await openTarget(context, target);
                                        },
                                        icon: Icon(Icons.open_in_new, size: 18, color: C.muted),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 6),
                                  Padding(
                                    padding: EdgeInsets.only(right: 8),
                                    child: Text(
                                      p.text,
                                      maxLines: 6,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 13, height: 1.45, color: C.ivory),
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
