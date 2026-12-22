import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Jazyk aplikace: čeština nebo angličtina.
class Lang extends ChangeNotifier {
  static const _key = 'app_lang';
  bool en = false;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final saved = p.getString(_key);
      if (saved != null) {
        en = saved == 'en';
      } else {
        en = PlatformDispatcher.instance.locale.languageCode != 'cs';
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> set(bool english) async {
    en = english;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, english ? 'en' : 'cs');
    } catch (_) {}
  }
}

final Lang lang = Lang();

/// Vrátí text v aktuálním jazyce.
String t(String cs, String en) => lang.en ? en : cs;

const Map<String, (String, String)> sceneEn = {
  'faces': ('Giant faces', 'Mountains and buildings shaped like human faces'),
  'portals': ('Portals', 'Repeating frames, arches and tunnels'),
  'cities': ('Dream cities', 'White utopias, cathedrals and temples in rocks'),
  'brutal': ('Brutalism', 'Organic concrete buildings, mosaic, art deco'),
  'fashion': ('Fashion and machines', 'Editorial: costumes, cars, armor'),
  'green': ('Green land art', 'Grass, moss and landscape as sculpture'),
  'interior': ('Interiors', 'Concrete rooms with a view of the landscape'),
  'temples': ('Temple mountains', 'White palaces, megastructures and cities on rocks'),
  'gardens': ('Gardens and mazes', 'Hedges, reliefs, terraces and fashion editorial'),
  'liquid': ('Liquid sculptures', 'White porcelain and cream forms, dark sky'),
  'vortex': ('Vortices and warps', 'Landscape twisted into spirals, tunnels and streaks'),
  'cosmic': ('Cosmos and night', 'Starry sky, curvature of the Earth, golden megastructures'),
  'costume': ('Epic costumes', 'Armor, crowns, fire and couture like in a film'),
  'holes': ('Holes and bent Earth', 'Land curled into funnels, tunnels and waves, sky through a hole'),
  'retrofuture': ('Concrete future', 'Organic concrete, robots, quiet vehicles and elderly people'),
  'scifi': ('Sci-fi megastructures', 'Floating platforms, pyramids of light, retro future cities'),
  'darkfantasy': ('Dark fantasy', 'Black towers, fire, wizards, lightning and graves'),
  'neon': ('Neon beasts', 'Glowing animals and portraits, fire, rainbow, studio backdrop'),
  'jewels': ('Jewels and chrome', 'Animals and figures of crystal, chrome and pearls'),
  'ruins': ('Ruins and castles', 'Aqueducts, colosseums, cliff cathedrals, monks with torches'),
  'megacity': ('Megacities', 'Endless fractal cities, often seen from a window'),
  'machines': ('Machines and UFOs', 'Saucers, giant tanks, planes and ships in ordinary places'),
  'giants': ('Giant animals and nature', 'Cat on a hill, dinosaur, wall of clouds, sky high tree'),
  'mix': ('Mix', 'Motifs from all scenes at once'),
};

const Map<String, String> slotEn = {
  'subject': 'Main subject',
  'placement': 'Placement in photo',
  'setting': 'Landscape',
  'figure': 'Figure',
  'light': 'Light',
  'palette': 'Sky and colors',
  'camera': 'Film and camera',
  'composition': 'Composition',
  'mood': 'Mood',
};
