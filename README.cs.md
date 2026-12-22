[English](README.md) | Čeština

<p align="center"><img src="assets/icon.png" width="160" alt="Monolit"></p>

<h1 align="center">Monolit</h1>

Generátor promptů pro **Nano Banana (Gemini)** a **Midjourney** ve stylu surreálné monumentální fotografie: obří tváře v horách, chrámová města, víry a deformace, megaměsta za oknem, ruiny s mnichy, UFO, kosmos.

Běží na **iPhonu, Androidu, Macu a Windows**.

## Stažení

Klepni na svou platformu, stáhne se poslední verze:

| Platforma | Stáhnout | Instalace |
|---|---|---|
| iPhone | [Monolit-ios.ipa](../../releases/latest/download/Monolit-ios.ipa) | přes SideStore nebo FlareStore |
| Android | [Monolit-android.apk](../../releases/latest/download/Monolit-android.apk) | otevřít a povolit instalaci z neznámých zdrojů |
| Mac | [Monolit-macos.zip](../../releases/latest/download/Monolit-macos.zip) | rozbalit, poprvé otevřít pravým tlačítkem a Otevřít |
| Windows | [Monolit-windows.zip](../../releases/latest/download/Monolit-windows.zip) | rozbalit a spustit `monolit.exe` |

Starší verze jsou v [Releases](../../releases).

## První spuštění

1. V záložce **Nápad** klepni na ikonu vpravo nahoře.
2. Vlož klíč od Gemini, je zdarma na [aistudio.google.com/apikey](https://aistudio.google.com/apikey).
3. Klepni na Otestovat a Uložit. Klíč zůstává jen v tvém zařízení.

Bez klíče fungují záložky Náhodný a Připravené naplno, Nápad jen v základním režimu.

## Chyby a nápady

Když něco nefunguje, založ [Issue](../../issues/new) a napiš platformu a co se stalo.

## Co umí

Čtyři záložky:

1. **Nápad:** napíšeš nebo nadiktuješ česky, co chceš. AI nápad rozvede, zeptá se na pár věcí a napíše prompt. Hotový prompt jde upravit větou typu „ať je noc“.
2. **Náhodný:** úplně náhodný prompt, každá složka z jiné scény. Tlačítka jsou dole, takže stačí mačkat Nový a Kopírovat a do Gemini. S klíčem i Překvapení od AI.
3. **Připravené:** 22 scén plus Mix, každá složka promptu jde vybrat, přelosovat nebo zamknout.
4. **Uložené:** oblíbené a historie.

**Série:** v Náhodném i Připravených vytvoříš 5 až 30 promptů ve stejném stylu (stejný film, světlo, barvy a nálada, jiný motiv), jako když autor dělá jeden karusel. Kopírovat jde každý zvlášť nebo všechny najednou.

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
