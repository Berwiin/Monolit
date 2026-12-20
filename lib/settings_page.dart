import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ai.dart';
import 'main.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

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
        title: const Text('Nastavení AI', style: TextStyle(fontFamily: serif)),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          const SectionLabel('Kdo rozvíjí nápady'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SegmentedButton<Provider>(
              showSelectedIcon: false,
              style: segmentedStyle(),
              segments: const [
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
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
            child: Text(
              gemini
                  ? 'Klíč od Gemini je zdarma v Google AI Studio (s denním limitem). Je to stejný Google jako Nano Banana.'
                  : 'Klíč od Claude se platí podle spotřeby v Claude Console. Jeden nápad stojí zlomek koruny.',
              style: const TextStyle(color: C.muted, fontSize: 13, height: 1.4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse(gemini
                      ? 'https://aistudio.google.com/apikey'
                      : 'https://console.anthropic.com/settings/keys'),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: Text(gemini ? 'Získat klíč Gemini' : 'Získat klíč Claude'),
              ),
            ),
          ),
          const SectionLabel('API klíč'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: gemini ? _geminiKey : _claudeKey,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(color: C.ivory, fontFamily: mono, fontSize: 13),
              decoration: fieldDecoration('Vlož klíč').copyWith(
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off, color: C.muted),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
          ),
          const SectionLabel('Model'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: gemini ? _geminiModel : _claudeModel,
              autocorrect: false,
              style: const TextStyle(color: C.ivory, fontFamily: mono, fontSize: 13),
              decoration: fieldDecoration(
                gemini ? AiSettings.defaultGeminiModel : AiSettings.defaultClaudeModel,
              ).copyWith(
                helperText: 'Většinou neměň. Kdyby test hlásil neznámý model, vlož sem aktuální název.',
                helperMaxLines: 2,
                helperStyle: const TextStyle(color: C.muted, fontSize: 11),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: C.ivory,
                      side: const BorderSide(color: C.line),
                      minimumSize: const Size(0, 50),
                    ),
                    onPressed: _testing ? null : _test,
                    child: _testing
                        ? const SizedBox(
                            width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Otestovat'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                    onPressed: () async {
                      await _save();
                      if (context.mounted) {
                        showToast(context, 'Uloženo');
                        Navigator.of(context).pop();
                      }
                    },
                    child: const Text('Uložit'),
                  ),
                ),
              ],
            ),
          ),
          if (_testResult != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
              child: Text(_testResult!, style: const TextStyle(color: C.ivory, fontSize: 13)),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 28, 22, 0),
            child: Text(
              'Klíč zůstává jen v tomhle telefonu a posílá se jen vybrané službě.',
              style: TextStyle(color: C.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
