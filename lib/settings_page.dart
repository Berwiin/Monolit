import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'i18n.dart';
import 'kofi.dart';
import 'ai.dart';
import 'main.dart';

class SettingsPage extends StatefulWidget {
  SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late Provider _provider = aiSettings.provider;
  late final _geminiKey = TextEditingController(text: aiSettings.geminiKey);
  late final _claudeKey = TextEditingController(text: aiSettings.claudeKey);
  late final _geminiModel = TextEditingController(text: aiSettings.geminiModel);
  late final _claudeModel = TextEditingController(text: aiSettings.claudeModel);
  bool _obscure = true;
  bool _testing = false;
  String? _testResult;

  @override
  void dispose() {
    _geminiKey.dispose();
    _claudeKey.dispose();
    _geminiModel.dispose();
    _claudeModel.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await aiSettings.save(
      provider: _provider,
      geminiKey: _geminiKey.text,
      claudeKey: _claudeKey.text,
      geminiModel: _geminiModel.text,
      claudeModel: _claudeModel.text,
    );
  }

  Future<void> _test() async {
    await _save();
    setState(() {
      _testing = true;
      _testResult = null;
    });
    try {
      _testResult = await testConnection();
    } catch (e) {
      _testResult = e.toString();
    }
    if (mounted) setState(() => _testing = false);
  }

  @override
  Widget build(BuildContext context) {
    final gemini = _provider == Provider.gemini;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        foregroundColor: C.ivory,
        title: Text(t('Nastavení', 'Settings'), style: TextStyle(fontFamily: serif)),
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: 40),
        children: [
          SectionLabel(t('Jazyk', 'Language')),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              style: segmentedStyle(),
              segments: const [
                ButtonSegment(value: false, label: Text('Čeština')),
                ButtonSegment(value: true, label: Text('English')),
              ],
              selected: {lang.en},
              onSelectionChanged: (v) {
                lang.set(v.first);
                setState(() {});
              },
            ),
          ),
          SectionLabel(t('Kdo rozvíjí nápady', 'Who develops the ideas')),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: SegmentedButton<Provider>(
              showSelectedIcon: false,
              style: segmentedStyle(),
              segments: [
                ButtonSegment(value: Provider.gemini, label: Text('Gemini')),
                ButtonSegment(value: Provider.claude, label: Text('Claude')),
              ],
              selected: {_provider},
              onSelectionChanged: (v) => setState(() {
                _provider = v.first;
                _testResult = null;
              }),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(22, 12, 22, 0),
            child: Text(
              gemini
                  ? t('Klíč od Gemini je zdarma v Google AI Studio (s denním limitem). Je to stejný Google jako Nano Banana.', 'A Gemini key is free in Google AI Studio (with a daily limit). It is the same Google as Nano Banana.')
                  : t('Klíč od Claude se platí podle spotřeby v Claude Console. Jeden nápad stojí zlomek koruny.', 'A Claude key is paid by usage in Claude Console. One idea costs a fraction of a cent.'),
              style: TextStyle(color: C.muted, fontSize: 13, height: 1.4),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse(gemini
                      ? 'https://aistudio.google.com/apikey'
                      : 'https://console.anthropic.com/settings/keys'),
                  mode: LaunchMode.externalApplication,
                ),
                icon: Icon(Icons.open_in_new, size: 16),
                label: Text(gemini ? t('Získat klíč Gemini', 'Get a Gemini key') : t('Získat klíč Claude', 'Get a Claude key')),
              ),
            ),
          ),
          SectionLabel(t('API klíč', 'API key')),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: gemini ? _geminiKey : _claudeKey,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              style: TextStyle(color: C.ivory, fontFamily: mono, fontSize: 13),
              decoration: fieldDecoration(t('Vlož klíč', 'Paste the key')).copyWith(
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off, color: C.muted),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
          ),
          SectionLabel('Model'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: gemini ? _geminiModel : _claudeModel,
              autocorrect: false,
              style: TextStyle(color: C.ivory, fontFamily: mono, fontSize: 13),
              decoration: fieldDecoration(
                gemini ? AiSettings.defaultGeminiModel : AiSettings.defaultClaudeModel,
              ).copyWith(
                helperText: t('Většinou neměň. Kdyby test hlásil neznámý model, vlož sem aktuální název.', 'Usually leave it. If the test reports an unknown model, paste the current name here.'),
                helperMaxLines: 2,
                helperStyle: TextStyle(color: C.muted, fontSize: 11),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: C.ivory,
                      side: BorderSide(color: C.line),
                      minimumSize: Size(0, 50),
                    ),
                    onPressed: _testing ? null : _test,
                    child: _testing
                        ? SizedBox(
                            width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(t('Otestovat', 'Test')),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: Size(0, 50)),
                    onPressed: () async {
                      await _save();
                      if (context.mounted) {
                        showToast(context, t('Uloženo', 'Saved'));
                        Navigator.of(context).pop();
                      }
                    },
                    child: Text(t('Uložit', 'Save')),
                  ),
                ),
              ],
            ),
          ),
          if (_testResult != null)
            Padding(
              padding: EdgeInsets.fromLTRB(22, 14, 22, 0),
              child: Text(_testResult!, style: TextStyle(color: C.ivory, fontSize: 13)),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(22, 28, 22, 0),
            child: Text(
              t('Klíč zůstává jen v tomhle telefonu a posílá se jen vybrané službě.', 'The key stays on this device and is only sent to the chosen service.'),
              style: TextStyle(color: C.muted, fontSize: 12),
            ),
          ),
          SectionLabel(t('Podpoř projekt', 'Support the project')),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            // Bez const, aby se karta po změně jazyka překreslila.
            // ignore: prefer_const_constructors
            child: KofiCard(),
          ),
          Center(
            child: TextButton.icon(
              onPressed: () => launchUrl(
                Uri.parse('https://github.com/Berwiin/Monolit'),
                mode: LaunchMode.externalApplication,
              ),
              icon: Icon(Icons.star_border, size: 18),
              label: Text(t('Pomůže i hvězdička na GitHubu.', 'A star on GitHub helps too.')),
            ),
          ),
        ],
      ),
    );
  }
}
