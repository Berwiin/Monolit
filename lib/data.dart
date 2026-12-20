import 'package:flutter/material.dart';

/// Jedna složka promptu (motiv, krajina, světlo...).
class SlotDef {
  final String key;
  final String label;
  final IconData icon;
  const SlotDef(this.key, this.label, this.icon);
}

const List<SlotDef> allSlots = [
  SlotDef('subject', 'Hlavní motiv', Icons.account_balance_outlined),
  SlotDef('placement', 'Umístění ve fotce', Icons.open_with),
  SlotDef('setting', 'Krajina', Icons.landscape_outlined),
  SlotDef('figure', 'Postava', Icons.person_outline),
  SlotDef('light', 'Světlo', Icons.wb_sunny_outlined),
  SlotDef('palette', 'Obloha a barvy', Icons.palette_outlined),
  SlotDef('camera', 'Film a fotoaparát', Icons.camera_alt_outlined),
  SlotDef('composition', 'Kompozice', Icons.crop_portrait),
  SlotDef('mood', 'Nálada', Icons.auto_awesome_outlined),
];

SlotDef slotByKey(String key) => allSlots.firstWhere((s) => s.key == key);

/// Tématická scéna. Pools přepisují výchozí nabídku jen pro uvedené složky.
class Scene {
  final String id;
  final String name;
  final String hint;
  final IconData icon;
  final Map<String, List<String>> pools;
  const Scene({
    required this.id,
    required this.name,
    required this.hint,
    required this.icon,
    required this.pools,
  });
}

const Map<String, List<String>> basePools = {
  'placement': [
    'rising from the hillside in the background',
    'standing in the middle distance on open ground',
    'carved into the largest cliff or mountain in the photo',
    'replacing the mountain on the horizon',
    'floating just above the horizon',
    'framing the path in the foreground',
  ],
  'setting': [
    'a high altitude plateau with a deep blue lake and a white salt shore',
    'rolling green hills under a wide open sky',
    'a dry golden highland moor with rocky ridges',
    'a windswept coastal headland above the open sea',
    'a vast green meadow dotted with low shrubs',
    'a misty limestone valley with a waterfall',
    'an empty pale desert plain',
    'a quiet clearing in a dense pine forest',
  ],
  'figure': [
    'a tiny lone figure in a long black robe, seen from behind',
    'a small woman in a white coat standing still, back turned',
    'a solitary monk in a bright orange cloak',
    'a figure in a white robe and a tall conical hat',
    'a small man in a dark suit looking up',
    'two cyclists riding past in the foreground',
    'no people',
  ],
  'light': [
    'harsh midday sun with deep hard shadows',
    'crisp clear high altitude light',
    'soft overcast daylight',
    'low golden afternoon sun with long shadows',
    'bright high noon light with bleached highlights',
  ],
  'palette': [
    'deep cobalt blue sky',
    'blue sky with puffy white cumulus clouds',
    'pale hazy blue sky',
    'saturated greens against a vivid blue sky',
    'muted earthy tones under a soft blue sky',
  ],
  'camera': [
    'a 35mm analog film photograph on Kodak Portra 400 with fine grain',
    'a medium format film photograph on Fujifilm Pro 400H',
    'a Kodak Ektachrome slide photograph with rich saturation',
    'a Hasselblad medium format photograph with an 80mm lens',
    'a 1990s editorial film photograph with soft halation',
    'a large format film photograph with razor sharp detail',
  ],
  'composition': [
    'perfectly centered symmetrical composition',
    'the human figure tiny in the frame to emphasize monumental scale',
    'low angle looking up at the structure',
    'telephoto compressed perspective',
    'framed by trees in the foreground',
    'wide establishing shot with a deep horizon',
  ],
  'mood': [
    'quiet, sacred and dreamlike',
    'surreal land art, monumental and calm',
    'eerie and mythic',
    'editorial surrealism, timeless',
    'utopian and serene',
  ],
};

const List<Scene> baseScenes = [
  Scene(
    id: 'faces',
    name: 'Obří tváře',
    hint: 'Hory a stavby ve tvaru lidské tváře',
    icon: Icons.face_outlined,
    pools: {
      'subject': [
        'a colossal snow white mountain peak carved into a serene sleeping human face with closed eyes',
        'a giant human head built from polished stainless steel panels like a futuristic building, eyes closed',
        'an endless tunnel of giant weathered stone heads in profile forming a row of arches',
        'a monumental riveted metal mask with a staircase leading up into its mouth, rising from a rocky outcrop',
        'a colossal pale limestone face emerging from a mountainside, half buried in the earth',
        'a giant stone head lying on its side in the grass, partly covered in moss',
      ],
    },
  ),
  Scene(
    id: 'portals',
    name: 'Portály',
    hint: 'Opakující se rámy, oblouky a tunely',
    icon: Icons.door_front_door_outlined,
    pools: {
      'subject': [
        'a sequence of giant concrete door frames shaped like human profiles, receding into the distance',
        'a steep green hillside folding into concentric grassy arches around a dark cave entrance',
        'a colossal ornate golden ring structure with glowing crystal nodes floating above the clouds',
        'a massive layered stone archway sculpted like geological strata, opening onto the sky',
        'a row of monumental white arches marching across a valley like a surreal aqueduct',
      ],
    },
  ),
  Scene(
    id: 'cities',
    name: 'Snová města',
    hint: 'Bílé utopie, katedrály a chrámy ve skalách',
    icon: Icons.location_city_outlined,
    pools: {
      'subject': [
        'a white futuristic temple of filigree arches and greenhouse glass built into a sheer cliff, with a mushroom shaped canopy',
        'a vast gothic white stone city with soaring spires, seen through a colossal natural rock archway',
        'a white Mediterranean utopian city with a needle tower and a giant golden sphere at its base',
        'a colossal stepped mountain of red brick terraces crowned with white marble temples',
        'a cluster of white baroque temples half swallowed by velvet green moss covered mountains',
      ],
      'composition': [
        'aerial view from a hillside high above',
        'framed through a giant natural archway',
        'telephoto compressed perspective',
        'framed by tall cypress trees in the foreground',
        'perfectly centered symmetrical composition',
      ],
    },
  ),
  Scene(
    id: 'brutal',
    name: 'Brutalismus',
    hint: 'Organické betonové stavby, mozaika, art deco',
    icon: Icons.architecture,
    pools: {
      'subject': [
        'a giant mushroom shaped brutalist building clad in white mosaic tiles with arched colonnades',
        'a towering cylindrical building covered in pale blue mosaic tiles with a stepped cross shaped opening full of plants',
        'an art deco entrance with two giant teal bronze faces, a sunburst grille and golden statues',
        'a curved concrete amphitheater shaped like a seashell, covered in iridescent tiles',
        'a monumental pink travertine temple with a single huge circular window',
      ],
      'setting': [
        'a steep slope of wild grass and pink thistle flowers',
        'a lush garden of palms and cycads',
        'a hillside covered in yellow blooming flowers with a tiled staircase',
        'a quiet plaza of pale stone',
      ],
      'composition': [
        'low angle looking up at the structure',
        'perfectly centered symmetrical composition',
        'figure in the foreground, building filling the frame',
      ],
    },
  ),
  Scene(
    id: 'fashion',
    name: 'Móda a stroje',
    hint: 'Editorial: kostýmy, auta, brnění',
    icon: Icons.checkroom,
    pools: {
      'subject': [
        'a model in sculptural grey velvet haute couture with exaggerated angular shoulders and a chrome sphere belt',
        'a sleek silver retro futuristic concept car parked alone on an empty concrete runway',
        'a stern bearded man in mirror polished full plate armor with a pointed riveted helmet',
        'a glossy black streamlined concept car with chrome fins',
        'a figure in a flowing ivory couture coat with huge rounded shoulders',
      ],
      'setting': [
        'an empty concrete runway by the open sea',
        'a pale desert quarry under a huge rock overhang',
        'an overgrown classical colonnade',
        'a sunlit meadow of wildflowers on a steep slope',
        'a brutalist plaza of white concrete',
      ],
      'figure': [
        'a model with a shaved head and black wrap sunglasses facing the camera',
        'a figure in a long black coat with long straight hair, back turned',
        'a model in a long white robe standing in the foreground',
        'tiny tourists far in the background',
        'no people',
      ],
      'composition': [
        'perfectly centered symmetrical composition',
        'tight frontal portrait, mirror reflections of the landscape',
        'figure in the foreground, subject behind on the central axis',
        'high angle looking down the runway toward the sea',
      ],
    },
  ),
  Scene(
    id: 'green',
    name: 'Zelený land art',
    hint: 'Tráva, mech a krajina jako socha',
    icon: Icons.grass,
    pools: {
      'subject': [
        'rolling hills of manicured grass sculpted into flowing waves and smooth craters',
        'a giant lone pine tree on a steep green slope above a sea of clouds',
        'velvet moss covered mountains that drape and fold like heavy fabric',
        'a perfectly round grassy crater lake with terraced green rings',
        'a winding river of grass carved into a meadow, leading to a cliff',
        'a white chalk path snaking up a huge green hill into a sunken stone amphitheater, a flock of sheep on it',
      ],
      'setting': [
        'a dramatic limestone cliff wall',
        'a sea of clouds below a mountain ridge',
        'a coastal headland with windswept trees',
        'a quiet alpine valley',
        'a misty northern fjord',
      ],
    },
  ),
  Scene(
    id: 'interior',
    name: 'Interiéry',
    hint: 'Betonové prostory s výhledem do krajiny',
    icon: Icons.chair_outlined,
    pools: {
      'subject': [
        'a brutalist raw concrete kitchen with black marble counters and a vivid Berber rug runner',
        'a vast concrete hall with a single tall doorway opening onto mountains',
        'a minimalist stone bathhouse with a pool reflecting a framed landscape',
        'a circular concrete library carved into a cliff',
      ],
      'setting': [
        'a remote mountain landscape seen through a tall doorway',
        'a rocky fjord outside floor to ceiling windows',
        'a desert canyon visible through a slit window',
      ],
      'figure': [
        'a man in a long black coat standing by the doorway',
        'a figure in a dark robe in silhouette',
        'no people',
      ],
      'light': [
        'cool diffused daylight with glossy reflections',
        'soft overcast window light',
        'a single shaft of sunlight',
        'moody cinematic light',
      ],
      'composition': [
        'one point perspective down the room',
        'perfectly centered symmetrical composition',
        'low wide angle with the floor leading the eye',
      ],
    },
  ),
  Scene(
    id: 'temples',
    name: 'Chrámové hory',
    hint: 'Bílé paláce, megastavby a města na skalách',
    icon: Icons.castle,
    pools: {
      'subject': [
        'a colossal white marble palace with a golden dome crowning a steep forested mountain above a deep blue sea, long formal gardens and canals running down the slope',
        'a giant dark T shaped tower with a vast flat platform on top carrying a white city and a golden dome, rising above white classical terraces',
        'an enormous carved stone temple city floating in the sky above a sea of clouds, seen through a cave opening',
        'a miles long wall of carved classical facades with a giant circular arch opening in the middle',
        'a towering ornate white stupa covered in relief carvings above a river city with red sailing junks',
        'a colossal flat platform city on top of a rock pillar, reached by a single straight ramp from a canyon town below',
        'white swept spire islands rising from the deep blue sea like giant seashells',
        'a monumental cliff crowned by a white classical temple under a huge arch, terraced lawns full of tiny people climbing up',
        'an immense black and gold dome in the middle of a dense ancient city, on one long axis of canals and gardens',
        'a pale fortress cathedral with two bell towers rising from jagged sand colored rocks above still water',
        'a steep mountain with a giant silver arch carved into it, a straight avenue of white temples climbing to the summit',
        'a white wedding cake palace crowning a green hill striped with flowing white grass patterns',
      ],
      'figure': [
        'riders on horseback in the foreground, seen from behind',
        'a crowd of tiny pilgrims climbing the stairs',
        'a figure in an orange robe walking across a lawn',
        'people in white tunics sitting on a meadow, looking at the city',
        'a model in a black and gold cape in the foreground, looking back',
        'no people',
      ],
      'composition': [
        'aerial view from a far mountain, telephoto compressed',
        'perfectly centered symmetrical composition along one long axis',
        'low angle looking up at the structure',
        'framed between two dark cliffs in the foreground',
        'wide establishing shot with a deep horizon',
      ],
    },
  ),
  Scene(
    id: 'gardens',
    name: 'Zahrady a labyrinty',
    hint: 'Živé ploty, reliéfy, terasy a módní editorial',
    icon: Icons.park_outlined,
    pools: {
      'subject': [
        'a giant hedge maze carved into a sheer cliff face, white marble reliefs between the hedges and a white door frame in the center',
        'colossal white marble reliefs of classical gods embedded in a green hillside, a stone staircase between them leading to the sea, a round hedge garden below',
        'baroque terraced gardens with cypress trees and obelisks covering a whole peninsula on a mountain lake, a swirling parterre with a fountain',
        'a deep green hedge labyrinth in front of a colossal weathered cathedral facade with a cave like portal',
        'a ruined classical arcade swallowed by a lush garden with a tall waterfall and curving grassy terraces',
        'a white gothic cathedral arch standing in a jungle, reflected in a still pond',
      ],
      'figure': [
        'two models in emerald green couture gowns with huge shoulders standing in the maze corridors',
        'a tiny woman in a white shirt walking across the lawn',
        'a small man in white walking up the meadow',
        'no people',
      ],
      'composition': [
        'high angle looking down',
        'perfectly centered symmetrical composition',
        'aerial telephoto view from a neighboring mountain',
        'framed by dark foliage in the foreground',
      ],
    },
  ),
  Scene(
    id: 'liquid',
    name: 'Tekuté sochy',
    hint: 'Bílé porcelánové a krémové formy, tmavé nebe',
    icon: Icons.water_drop_outlined,
    pools: {
      'subject': [
        'a colossal white porous sculpture like melted porcelain and bone, full of round holes, with sharp curling horns',
        'a giant white wave of thick cream frozen mid splash, with long sharp tendrils',
        'a white medieval village built on a twisting porous bone like structure, a white gravel road leading onto it from a cliff',
        'a gothic white castle on top of a huge porous bone arch bridging a canyon',
        'a white tree that melts into the shape of a grazing horse, glossy milky marble swirls',
        'a galloping horse made of white foam and cloud with branching antlers like lightning',
        'a giant white tornado shaped like a muscular tree, crackling with lightning',
        'a white flower like sculpture with spiky curved petals on a twisted porous stem',
        'a giant white female figure melting into a mossy hill, her roots full of round holes, small horns on her head',
        'a huge white cube wall with a single giant human eye and bony tendrils',
        'white fluid structures with bonsai trees growing from them, forming arches over a meadow',
        'a twisted white spire of whipped meringue rising from a white salt plain',
      ],
      'setting': [
        'a dark empty moor',
        'a white salt flat',
        'a white sand beach by a black stormy sea',
        'a green meadow with tiny white flowers',
        'a dark pine forest',
        'a mossy green valley',
        'a pale desert plain with distant mountains',
      ],
      'light': [
        'single hard sunlight against a pitch black sky',
        'dramatic low key lighting with deep blacks',
        'cold moonlight, high contrast',
        'harsh light under a dark storm',
      ],
      'palette': [
        'pitch black sky',
        'dark stormy navy sky with heavy clouds',
        'deep midnight blue sky',
        'monochrome white and black with muted greens',
      ],
      'figure': [
        'a tiny lone figure in black standing far below',
        'a tiny figure in a white robe, back turned',
        'a small man in a dark suit walking away',
        'no people',
      ],
      'camera': [
        'a large format film photograph with razor sharp detail',
        'an infrared film photograph',
        'a medium format film photograph on Kodak Portra 160',
        'a 35mm analog film photograph with fine grain',
      ],
      'mood': [
        'eerie and mythic',
        'dark surreal sublime',
        'otherworldly and silent',
        'quiet, sacred and dreamlike',
      ],
    },
  ),
  Scene(
    id: 'vortex',
    name: 'Víry a deformace',
    hint: 'Krajina stočená do spirál, tunelů a pruhů',
    icon: Icons.cyclone,
    pools: {
      'subject': [
        'a colossal spiral tunnel of layered sandstone curling out of the hillside, a hole of blue sky at its end',
        'an entire white Mediterranean city curling up into the sky like a giant wave',
        'a gigantic vertical whirlpool of dark ocean water standing upright between two cliffs',
        'a vortex of star trails swirling into a black hole above a green meadow',
        'a funnel shaped crater of striped earth layers bending into the ground',
        'a tunnel of glass skyscraper windows curving through a jungle mountain',
        'a cave entrance wrapped in rainbow striped rock layers flowing into a green lagoon',
        'a towering wall of cumulus clouds with a perfect tunnel leading to a white gate',
        'an ancient temple on a hill glitching into long vertical pixel streaks',
        'a giant flying city of color stretched streaks hovering above a mountain',
        'a canyon whose cliffs are stacked like shifted layers, clouds flowing through it',
        'a hillside of grass flowing in wavy stripes like marble, a white palace on top',
      ],
      'figure': [
        'a monk in a red robe walking toward it',
        'monks in brown habits scattered on the slope',
        'a man in a blue sweater standing still, back turned',
        'a person in an orange jacket pulling a cart, a white sheep nearby',
        'no people',
      ],
      'composition': [
        'wide angle low view with the meadow in the foreground',
        'the human figure tiny in the frame to emphasize monumental scale',
        'centered composition looking into the tunnel',
        'framed by trees in the foreground',
      ],
    },
  ),
  Scene(
    id: 'cosmic',
    name: 'Kosmos a noc',
    hint: 'Hvězdné nebe, zakřivení Země, zlatě svítící megastavby',
    icon: Icons.nightlight_outlined,
    pools: {
      'subject': [
        'a colossal domed megastructure covered in thousands of tiny golden lights, a huge arched gate at its base opening onto a beach',
        'a giant hammered gold sphere with a tall vertical slit of light, rising behind a white stone quay',
        'a vast classical rotunda with a glowing lit dome on top of monumental stairs, crowded with people in golden armor and torches',
        'twin colossal golden obelisks with a blazing beam of light between them, above a white ancient city and a reflecting lake',
        'a giant ring shaped space station glowing with warm lights, floating low above green land with the curvature of the Earth behind',
        'a gigantic dark flat starship with a glowing dome hovering just above the sea near a sandy coast',
        'an endless curved megastructure of glowing windows arching across the sky above a white classical avenue',
        'a golden spire skyscraper and gothic citadels on cliffs above a glittering night city seen from the edge of space',
        'a mile high golden tower rising from a glowing night city along a dark river, the Earth curving away',
        'a stepped amphitheater city of warm lights around a black lake, with a glowing arched gate and a planet in the sky',
        'a view from a mountain summit so high that the curve of the Earth and towering cumulus clouds are visible, a huge full moon above',
        'a colossal curved wall of glittering stone with a giant arch full of drifting lights, a planet hanging in the black sky',
      ],
      'setting': [
        'a high alpine summit above the clouds',
        'a quiet beach below green cliffs',
        'a desert canyon at night',
        'a white stone quay by black water',
        'low orbit above green continents and clouds',
        'a Mediterranean coast at dusk',
      ],
      'light': [
        'warm glowing window lights against deep night',
        'golden low sun mixed with starlight',
        'moonlight and warm lamp light, cinematic',
        'hard daylight in space with deep black shadows',
      ],
      'palette': [
        'pitch black starry sky with the thin blue line of the atmosphere',
        'deep navy night sky with a huge moon',
        'black sky with a planet hanging above the horizon',
        'pale pink dusk with a small moon',
      ],
      'figure': [
        'a tiny woman in a white dress walking on the beach',
        'a figure in a draped gold lamé robe seen from behind',
        'a robed figure sitting on the ground, looking at it',
        'a man in a dark suit standing at the edge of a cliff',
        'a crowd of tiny people in golden armor',
        'no people',
      ],
      'camera': [
        'a 35mm film still from a 1980s science fiction epic',
        'a medium format film photograph on Kodak Ektachrome',
        'an anamorphic film still with warm halation',
        'a large format film photograph with razor sharp detail',
      ],
      'composition': [
        'aerial view from extreme altitude',
        'telephoto compressed from a far cliff',
        'perfectly centered symmetrical composition',
        'the human figure tiny in the frame to emphasize monumental scale',
      ],
      'mood': [
        'epic, silent and sacred',
        'retro futuristic and awe inspiring',
        'dreamlike and cosmic',
        'mythic and timeless',
      ],
    },
  ),
  Scene(
    id: 'costume',
    name: 'Epické kostýmy',
    hint: 'Brnění, koruny, oheň a vysoká móda jako z filmu',
    icon: Icons.shield_outlined,
    pools: {
      'subject': [
        'a figure entirely coated in glossy black liquid with a single spike on the head and glowing eyes, standing still',
        'a close portrait of a model in a polished gold riveted helmet mask and a gold chainmail and mirror scale top',
        'a woman with floor length platinum hair in a heavy ivory couture gown, looking back over her shoulder',
        'seven models in red vinyl, olive wool and ivory coats sitting around a long glossy mahogany boardroom table',
        'a royal couple in gold embroidered brocade robes, one with a jeweled crown and a scepter, the other in a huge fur coat',
        'a knight in sculptural mirror chrome armor with a beaked helmet and a long chainmail cape, holding a tall spear',
      ],
      'setting': [
        'in front of a towering wildfire with black smoke on a dry hillside',
        'a dark mossy forest',
        'a candle lit stone pier at night by a gothic harbor city under a full moon',
        'a grand hall with red velvet curtains, black marble pillars and candelabras',
        'a grassy rocky coast by a dark blue fjord',
        'a marble palace pool hall with green stone and carved reliefs',
      ],
      'figure': [
        'no extra people',
        'a lone attendant far in the background',
        'tiny guards standing in the distance',
      ],
      'light': [
        'harsh direct flash with deep shadows',
        'warm firelight and late sun',
        'moody candlelight',
        'soft overcast coastal light',
        'golden evening sun',
      ],
      'palette': [
        'rich gold, black and deep red',
        'saturated emerald and gold',
        'ivory, black and night blue',
        'deep blue sky behind',
      ],
      'camera': [
        'a medium format fashion editorial photograph on film',
        'a 35mm film still from an epic fantasy movie',
        'a direct flash film photograph with high saturation',
        'a large format portrait on Kodak Portra 160',
      ],
      'composition': [
        'centered frontal full body shot',
        'tight frontal portrait at eye level',
        'perfectly symmetrical composition',
        'figure in the foreground, scene behind',
      ],
      'mood': [
        'regal and severe',
        'mythic and intimidating',
        'cinematic and quiet',
        'luxurious and timeless',
      ],
    },
  ),
  Scene(
    id: 'ruins',
    name: 'Ruiny a hrady',
    hint: 'Akvadukty, kolosea, katedrály ve skalách, mniši s pochodněmi',
    icon: Icons.fort,
    pools: {
      'subject': [
        'a colossal ruined Roman aqueduct with giant arches spanning a deep green gorge',
        'an endless wall of curved stone buttresses bending into a narrow canyon like a ribcage',
        'a giant colosseum built on top of a cliff, the grassy slope below terraced into wavy steps',
        'a vast baroque city carved into a canyon wall, a staircase full of tiny monks climbing it',
        'a medieval castle with many towers on top of a perfectly conical forested hill',
        'a castle on a rocky mound floating above a layer of low fog',
        'a towering gothic cathedral spire city growing out of a mountain summit like a crystal',
        'a sunlit gothic cathedral palace rising above a misty pine forest',
        'a broken triumphal arch hundreds of meters tall next to a dark mossy cliff',
        'a cathedral of countless arches carved into a red cliff with a black void between two rock walls',
        'a mirror glass skyscraper fused with an old Italian hill castle and aqueduct arches',
        'a giant terraced monastery city glowing with warm lights inside a cliff overhang at dusk',
        'an ancient monastery on top of a sheer rock pillar, a zigzag path full of pilgrims in white',
        'a ruined gothic nave whose vaulted arches curve down into the ground like a tunnel',
        'a white desert citadel with golden glass spires and a giant arched gate above a Roman bridge',
      ],
      'setting': [
        'a deep green gorge with a grassy valley floor',
        'a dry Mediterranean hillside with olive trees',
        'a quiet meadow at the edge of a dark forest',
        'a misty heath at dawn',
        'a narrow canyon of pale limestone',
        'a river valley with an old stone bridge',
      ],
      'figure': [
        'a line of robed monks carrying burning torches',
        'riders on horseback crossing the meadow',
        'a rider on a black horse galloping past in the foreground',
        'a monk in a rust orange robe walking across the grass',
        'a procession of tiny pilgrims in white robes',
        'a bride in white and a man in black standing far away',
        'a row of tiny guards with spears on a bridge',
        'no people',
      ],
      'light': [
        'low golden evening sun with very long shadows',
        'hard side light raking across the stone',
        'warm sunrise light with mist',
        'blue hour with warm lamp light inside the building',
      ],
      'palette': [
        'pale clear sky',
        'deep cobalt blue sky',
        'warm honey stone against dark green foliage',
        'soft hazy blue sky',
      ],
      'camera': [
        'a medium format film photograph on Kodak Portra 400',
        'a 35mm film still from a 1990s historical epic',
        'a large format film photograph with razor sharp detail',
        'a telephoto film photograph with heavy compression',
      ],
      'composition': [
        'telephoto compressed from a far hill',
        'framed by a dark cliff on one side',
        'perfectly centered symmetrical composition',
        'the human figure tiny in the frame to emphasize monumental scale',
        'low view from the meadow, structure filling the upper frame',
      ],
      'mood': [
        'mythic and timeless',
        'quiet, sacred and dreamlike',
        'cinematic and epic',
        'melancholic and grand',
      ],
    },
  ),
  Scene(
    id: 'megacity',
    name: 'Megaměsta',
    hint: 'Nekonečná města a fraktály, často z okna nebo jeskyně',
    icon: Icons.apartment,
    pools: {
      'subject': [
        'an endless fractal megacity of black spires branching like roots, seen through a huge round window',
        'Manhattan transformed into a dense tangle of floating platforms and satellite dishes',
        'a coastline lined with hundreds of identical needle thin concrete spires stretching to the horizon',
        'Paris rooftops with dozens of colossal curved gothic spires flaring out at the base',
        'a colossal pyramid megastructure of white lattice rising from an endless white city',
        'a huge ring shaped city structure curling up from the ground into the sky like a wave',
        'giant concentric arcs of dark buildings forming a spiral inside an endless city',
        'a gigantic circular crater cut into a plateau right next to a suburban town',
        'brutalist apartment towers stacked and bridged into an impossible lattice, seen from below',
        'an endless dense grey city at blue hour with streets warping in long waves, seen from a high office window',
        'a boundless sunset city with a giant sunken crater palace in its center, seen past tall velvet curtains',
        'a colossal baroque cathedral city melting into huge curved shell like arches, seen through an oval window',
        'a whole landscape of swirling marble like rock waves around a tiny domed city, seen through a palace window',
        'a giant cone shaped tower with rings of lit windows rising over a night city with a Stalinist skyscraper',
      ],
      'setting': [
        'seen from inside a dark room through a large window',
        'seen from a cave mouth high above the city',
        'seen from an aircraft window',
        'seen from a high mountain ledge',
        'seen from the street looking straight up',
      ],
      'figure': [
        'a monk in a dark robe sitting in silhouette at the window',
        'a man in silhouette sitting on a folding chair with a laptop',
        'a man in a robe sitting in an armchair among stacks of books and a chess table',
        'a man in a navy work jacket typing at a long desk full of old keyboards and cables',
        'an old man in a beige suit standing by a mahogany desk on a red Persian rug',
        'a monk in an orange robe sitting at a desk with a laptop',
        'a pianist in a white shirt in near darkness',
        'an empty study with stacked leather books, a globe, an open folio and a gold candelabra',
        'no people',
      ],
      'light': [
        'bright hazy daylight',
        'clear midday sun',
        'cold overcast light',
        'warm late afternoon sun',
      ],
      'palette': [
        'pale washed out blue sky',
        'muted grey and beige city tones',
        'cool blue haze',
      ],
      'camera': [
        'a 35mm film photograph on Kodak Portra 160',
        'a medium format film photograph with fine grain',
        'a telephoto film photograph',
      ],
      'composition': [
        'dark window frame in the foreground, city filling the rest',
        'silhouette in the lower third, vast view behind',
        'aerial view with compressed perspective',
        'extreme low angle looking up',
      ],
      'mood': [
        'overwhelming and silent',
        'contemplative and dystopian',
        'surreal and hypnotic',
      ],
    },
  ),
  Scene(
    id: 'machines',
    name: 'Stroje a UFO',
    hint: 'Talíře, obří tanky, letadla a lodě v obyčejné krajině',
    icon: Icons.flight,
    pools: {
      'subject': [
        'a giant brushed metal flying saucer hovering over sandstone rock pillars',
        'a flying saucer floating above a perfectly round concrete shaft with a walkway around it',
        'a colossal tank the size of a city block standing in a calm silver sea',
        'a stealth bomber flying very low over a straight desert road',
        'a glowing flying saucer with lightning above a suburban house at night',
        'a long black blade shaped spaceship gliding above a green valley',
        'a massive dark starship sitting on the sea just off a sandy coast at dusk',
        'a white disc shaped tower city floating above a reflecting lake',
      ],
      'setting': [
        'a desert plain with distant mountains',
        'an ordinary American suburb',
        'a calm grey sea under a white sky',
        'a sandstone canyon with green shrubs',
        'a misty green highland',
      ],
      'figure': [
        'a tiny lone figure standing on the shore',
        'two figures in long grey cloaks watching from a hill',
        'a man standing on the road',
        'a family standing on the porch',
        'no people',
      ],
      'light': [
        'flat overcast daylight',
        'hard midday sun',
        'stormy dusk light',
        'pale morning haze',
      ],
      'palette': [
        'washed out pale blue sky',
        'grey white sky',
        'dark storm clouds',
        'muted pastel tones',
      ],
      'camera': [
        'a 1990s 35mm film photograph with faded colors',
        'a medium format documentary film photograph',
        'a telephoto news photograph on film',
      ],
      'composition': [
        'wide shot with the object in the upper third',
        'telephoto compressed perspective',
        'centered composition, perfectly still',
      ],
      'mood': [
        'eerie and deadpan',
        'quiet and uncanny',
        'documentary realism',
      ],
    },
  ),
  Scene(
    id: 'giants',
    name: 'Obří zvířata a příroda',
    hint: 'Kočka na kopci, dinosaurus, mraky jako zeď, strom do nebe',
    icon: Icons.pets,
    pools: {
      'subject': [
        'a giant fluffy ginger cat lying asleep on top of a green hill',
        'a colossal dinosaur resting on its belly in a flowering meadow',
        'a giant bronze squirrel sculpture on a tree branch with a swirl of liquid light',
        'a wall of white clouds standing vertically on a meadow like a frozen wave',
        'a single giant tree with a trunk as wide as a building on a golden plain',
        'a giant cow with a mountain peak growing from its back walking out of colorful badlands',
        'a vertical wall of ocean waves rising from a green meadow',
        'a giant silver mask face standing in a green meadow between trees',
        'a flower bed field swirling into concentric rings around a small pond',
      ],
      'figure': [
        'a tiny man in a beige trench coat looking up at it',
        'a small boy running across the grass',
        'a lone figure in black standing in the meadow',
        'a man walking away on a dirt path',
        'no people',
      ],
      'composition': [
        'low wide angle from the meadow',
        'the human figure tiny in the frame to emphasize monumental scale',
        'perfectly centered composition',
      ],
      'mood': [
        'gentle, absurd and dreamlike',
        'calm and surreal',
        'playful but monumental',
      ],
    },
  ),
];

/// Scéna "Mix" spojí motivy ze všech ostatních scén.
final Scene mixScene = Scene(
  id: 'mix',
  name: 'Mix',
  hint: 'Motivy ze všech scén najednou',
  icon: Icons.shuffle,
  pools: {
    'subject': [
      for (final s in baseScenes) ...(s.pools['subject'] ?? const <String>[]),
    ],
  },
);

final List<Scene> scenes = [...baseScenes, mixScene];

Scene sceneById(String id) =>
    scenes.firstWhere((s) => s.id == id, orElse: () => scenes.first);

List<String> poolFor(Scene scene, String key) =>
    scene.pools[key] ?? basePools[key] ?? const <String>[];

const List<String> aspectRatios = ['3:4', '4:5', '2:3', '9:16', '1:1', '16:9'];
