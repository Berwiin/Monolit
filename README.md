# Monolit

Generátor promptů pro **Nano Banana (Gemini)** a **Midjourney** ve stylu surreálné monumentální fotografie: obří tváře v horách, chrámová města, víry a deformace, megaměsta za oknem, ruiny s mnichy, UFO, kosmos.

Běží na **iPhonu, Androidu, Macu a Windows**.

## Stažení

Hotové verze jsou v [Releases](../../releases/latest):

| Platforma | Soubor | Instalace |
|---|---|---|
| iPhone | `Monolit-ios.ipa` | SideStore nebo FlareStore |
| Android | `Monolit-android.apk` | otevřít a povolit instalaci z neznámých zdrojů |
| Mac | `Monolit-macos.zip` | rozbalit, poprvé otevřít pravým tlačítkem a Otevřít |
| Windows | `Monolit-windows.zip` | rozbalit a spustit `monolit.exe` |

## Co umí

Čtyři záložky:

1. **Nápad:** napíšeš nebo nadiktuješ česky, co chceš. AI nápad rozvede, zeptá se na pár věcí a napíše prompt. Hotový prompt jde upravit větou typu „ať je noc“.
2. **Náhodný:** úplně náhodný prompt, každá složka z jiné scény. Tlačítka jsou dole, takže stačí mačkat Nový a Kopírovat a do Gemini. S klíčem i Překvapení od AI.
3. **Připravené:** 17 scén plus Mix, každá složka promptu jde vybrat, přelosovat nebo zamknout.
4. **Uložené:** oblíbené a historie.

AI klíč se nastavuje ikonou vpravo nahoře v záložce Nápad. Gemini klíč je zdarma na aistudio.google.com/apikey, jde použít i Claude. Bez klíče běží Nápad v základním režimu.

## Nové vydání

V GitHubu otevři **Actions > Release > Run workflow**. Za zhruba 15 minut se v Releases objeví všechny čtyři verze. Případně pushni tag, třeba `git tag v1.2.0 && git push --tags`.

## Vlastní build

```
bash scripts/setup_platforms.sh   # vytvoří složky platforem a oprávnění
flutter build apk                 # Android
flutter build macos               # Mac
flutter build windows             # Windows (na Windows)
bash build_ipa.sh                 # iPhone IPA (na Macu)
```

Scény a nabídky jsou v `lib/data.dart`, instrukce pro AI v `lib/ai.dart`.
