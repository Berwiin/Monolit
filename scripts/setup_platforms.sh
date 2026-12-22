#!/bin/bash
# Vytvoří chybějící platformy (iOS, Android, macOS, Windows) a doplní oprávnění.
# Spouští se na Macu i v GitHub Actions. lib/ a pubspec.yaml nemění.
set -e
cd "$(dirname "$0")/.."

flutter create --org cz --project-name monolit --platforms ios,android,macos,windows . >/dev/null
rm -f test/widget_test.dart

python3 - <<'PY'
import os, re

def edit(path, fn):
    if not os.path.exists(path):
        return
    s = open(path, encoding='utf-8').read()
    n = fn(s)
    if n != s:
        open(path, 'w', encoding='utf-8').write(n)

MIC = 'Mikrofon slouží k diktování nápadů. The microphone is used to dictate ideas.'
SPEECH = 'Rozpoznávání řeči převádí tvůj hlas na text nápadu. Speech recognition turns your voice into text.'

def plist_keys(s):
    add = {
        'CFBundleDisplayName': 'Monolit',
        'NSMicrophoneUsageDescription': MIC,
        'NSSpeechRecognitionUsageDescription': SPEECH,
    }
    for k, v in add.items():
        if f'<key>{k}</key>' in s:
            s = re.sub(rf'(<key>{k}</key>\s*<string>)[^<]*(</string>)', rf'\g<1>{v}\g<2>', s)
        else:
            s = s.replace('<dict>', f'<dict>\n\t<key>{k}</key>\n\t<string>{v}</string>', 1)
    return s

edit('ios/Runner/Info.plist', plist_keys)
edit('macos/Runner/Info.plist', plist_keys)

def entitlements(s):
    for k in ['com.apple.security.network.client', 'com.apple.security.device.audio-input']:
        if k not in s:
            s = s.replace('<dict>', f'<dict>\n\t<key>{k}</key>\n\t<true/>', 1)
    return s

edit('macos/Runner/DebugProfile.entitlements', entitlements)
edit('macos/Runner/Release.entitlements', entitlements)

def manifest(s):
    perms = ['android.permission.INTERNET', 'android.permission.RECORD_AUDIO',
             'android.permission.BLUETOOTH', 'android.permission.BLUETOOTH_CONNECT']
    for p in perms:
        if p not in s:
            s = s.replace('<application', f'<uses-permission android:name="{p}"/>\n    <application', 1)
    if 'android.speech.RecognitionService' not in s:
        q = ('<queries>\n        <intent>\n            <action android:name="android.speech.RecognitionService" />\n'
             '        </intent>\n        <intent>\n            <action android:name="android.intent.action.VIEW" />\n'
             '            <data android:scheme="https" />\n        </intent>\n    </queries>\n')
        if '<queries>' in s:
            s = s.replace('<queries>', q.replace('</queries>\n', '').rstrip() + '\n', 1)
        else:
            s = s.replace('</manifest>', '    ' + q + '</manifest>')
    s = re.sub(r'android:label="[^"]*"', 'android:label="Monolit"', s, count=1)
    return s

edit('android/app/src/main/AndroidManifest.xml', manifest)

def win_title(s):
    return s.replace('L"monolit"', 'L"Monolit"')

edit('windows/runner/main.cpp', win_title)
PY

flutter pub get
dart run flutter_launcher_icons || echo "Ikony se nevygenerovaly, pokračuju."
echo "Platformy připravené."
