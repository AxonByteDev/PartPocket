import 'demo_server.dart';

/// Kategorie oder Lagerort der Demo.
class DemoEntity {
  DemoEntity(this.id, this.name, {this.parent});
  final int id;
  final String name;
  final DemoEntity? parent;

  String get fullPath => parent == null ? name : '${parent!.fullPath} → $name';

  bool isWithin(DemoEntity other) =>
      identical(this, other) || (parent?.isWithin(other) ?? false);
}

class DemoLot {
  DemoLot(
    this.id,
    this.part,
    this.location,
    this.amount, {
    this.unknown = false,
    this.needsRefill = false,
    this.lastStocktake,
  });
  final int id;
  final DemoPart part;
  DemoEntity? location;
  double amount;
  bool unknown;
  bool needsRefill;
  DateTime? lastStocktake;
  String description = '';
}

class DemoAttachment {
  DemoAttachment(this.id, this.name, this.file, {this.picture = false});
  final int id;
  final String name;

  /// Datei unter `/media/demo/` (Bild aus den Assets, PDF/ZIP generiert)
  /// oder vollständiger Pfad eines hochgeladenen Fotos.
  final String file;
  final bool picture;

  String get path => file.startsWith('/') ? file : '/media/demo/$file';
}

class DemoOrder {
  const DemoOrder(this.supplier, this.number, this.prices);
  final String supplier;
  final String number;

  /// (ab Menge, Preis je Stück in EUR)
  final List<(int, double)> prices;
}

class DemoPart {
  DemoPart(
    this.id,
    this.name,
    this.category, {
    this.description = '',
    this.manufacturer,
    this.mpn = '',
    this.footprint,
    this.minAmount = 0,
    this.ipn,
    this.params = const [],
    this.order,
    this.comment = '',
    this.favorite = false,
  });
  final int id;
  final String name;
  final DemoEntity category;
  final String description;
  final String? manufacturer;
  final String mpn;
  final String? footprint;
  final double minAmount;
  final String? ipn;

  /// (Name, Wert)
  final List<(String, String)> params;
  final DemoOrder? order;
  final String comment;
  final bool favorite;
  final attachments = <DemoAttachment>[];
  DemoAttachment? picture;
}

/// Angebot eines Beispiel-Anbieters („Info-Provider“) der Demo.
class DemoOffer {
  const DemoOffer({
    required this.provider,
    required this.id,
    required this.name,
    required this.description,
    required this.manufacturer,
    required this.mpn,
    required this.category,
    this.footprint,
    this.image,
    this.params = const [],
    this.price = 0.1,
  });
  final String provider;
  final String id;
  final String name;
  final String description;
  final String manufacturer;
  final String mpn;

  /// Wie bei echten Anbietern ein Text, ggf. mit „ -> “ als Pfad.
  final String category;
  final String? footprint;
  final String? image;
  final List<(String, String)> params;
  final double price;
}

class DemoBom {
  const DemoBom(
    this.id,
    this.quantity,
    this.mountnames, {
    this.part,
    this.name = '',
  });
  final int id;
  final double quantity;
  final String mountnames;
  final DemoPart? part;
  final String name;
}

class DemoProject {
  DemoProject(
    this.id,
    this.name,
    this.status,
    this.description,
    this.bom, {
    this.picture,
    this.attachments = const [],
  });
  final int id;
  final String name;
  final String status;
  final String description;
  final List<DemoBom> bom;
  final DemoAttachment? picture;
  final List<DemoAttachment> attachments;
}

/// Beispieldaten der Demo (deutsch oder englisch je nach Gerätesprache).
class DemoData {
  DemoData({required this.german}) {
    _build();
  }

  final bool german;
  String _t(String de, String en) => german ? de : en;

  final categories = <DemoEntity>[];
  final locations = <DemoEntity>[];
  final parts = <DemoPart>[];
  final lots = <DemoLot>[];
  final projects = <DemoProject>[];
  int _nextId = 1000;

  Map<String, dynamic> get info => {
    'version': '2.21.3',
    'title': 'PartPocket Demo',
    'base_currency': 'EUR',
  };

  Map<String, dynamic> get token => {
    'name': 'Demo',
    'level': 3,
    'user': {'id': 1, 'name': 'demo'},
  };

  List<Map<String, dynamic>> get attachmentTypes => [
    {'id': 1, 'name': _t('Bild', 'Image'), 'filetype_filter': 'image/*'},
    {
      'id': 2,
      'name': _t('Datenblatt', 'Datasheet'),
      'filetype_filter': 'application/pdf',
    },
  ];

  void _build() {
    DemoEntity cat(int id, String de, String en, [DemoEntity? parent]) {
      final e = DemoEntity(id, _t(de, en), parent: parent);
      categories.add(e);
      return e;
    }

    DemoEntity loc(int id, String de, String en, [DemoEntity? parent]) {
      final e = DemoEntity(id, _t(de, en), parent: parent);
      locations.add(e);
      return e;
    }

    final passive = cat(1, 'Passive Bauteile', 'Passive components');
    final resistors = cat(2, 'Widerstände', 'Resistors', passive);
    final caps = cat(3, 'Kondensatoren', 'Capacitors', passive);
    final semi = cat(4, 'Halbleiter', 'Semiconductors');
    final ics = cat(5, 'ICs', 'ICs', semi);
    final leds = cat(6, 'LEDs', 'LEDs', semi);
    final modules = cat(7, 'Module', 'Modules');
    final mech = cat(8, 'Mechanik', 'Mechanical');

    final workshop = loc(1, 'Werkstatt', 'Workshop');
    final shelf = loc(2, 'Regal A', 'Shelf A', workshop);
    final d1 = loc(3, 'Fach 1', 'Drawer 1', shelf);
    final d2 = loc(4, 'Fach 2', 'Drawer 2', shelf);
    final smd = loc(5, 'SMD-Box', 'SMD box', workshop);
    final box = loc(6, 'Kiste Module', 'Module box', workshop);

    var attId = 1;
    DemoAttachment att(String name, String file, {bool picture = false}) =>
        DemoAttachment(attId++, name, file, picture: picture);

    DemoPart part(DemoPart p, {String? image, String? datasheet}) {
      if (image != null) {
        p.picture = att(_t('Bild', 'Image'), image, picture: true);
        p.attachments.add(p.picture!);
      }
      if (datasheet != null) p.attachments.add(att(datasheet, datasheet));
      parts.add(p);
      return p;
    }

    final r10k = part(
      DemoPart(
        1,
        _t('Widerstand 10 kΩ 0805', 'Resistor 10 kΩ 0805'),
        resistors,
        description: _t(
          'Dickschicht-Widerstand, 1 %, 0,125 W',
          'Thick film resistor, 1 %, 0.125 W',
        ),
        manufacturer: 'YAGEO',
        mpn: 'RC0805FR-0710KL',
        footprint: '0805',
        minAmount: 100,
        ipn: 'R-10K-0805',
        params: [
          (_t('Widerstand', 'Resistance'), '10 kΩ'),
          (_t('Toleranz', 'Tolerance'), '1 %'),
          (_t('Leistung', 'Power'), '125 mW'),
        ],
        order: const DemoOrder('Mouser', '603-RC0805FR-0710KL', [
          (1, 0.09),
          (100, 0.012),
        ]),
      ),
      image: 'resistor.png',
      datasheet: 'RC0805_datasheet.pdf',
    );
    final r330 = part(
      DemoPart(
        2,
        _t('Widerstand 330 Ω bedrahtet', 'Resistor 330 Ω through-hole'),
        resistors,
        description: _t('Kohleschicht, 0,25 W', 'Carbon film, 0.25 W'),
        minAmount: 50,
        params: [(_t('Widerstand', 'Resistance'), '330 Ω')],
        order: const DemoOrder('Reichelt', '1/4W 330', [
          (1, 0.10),
          (100, 0.02),
        ]),
      ),
      image: 'resistor.png',
    );
    final c100u = part(
      DemoPart(
        3,
        _t('Elko 100 µF 25 V', 'Electrolytic capacitor 100 µF 25 V'),
        caps,
        manufacturer: 'Panasonic',
        mpn: 'EEU-FR1E101',
        params: [
          (_t('Kapazität', 'Capacitance'), '100 µF'),
          (_t('Spannung', 'Voltage'), '25 V'),
        ],
      ),
      image: 'capacitor.png',
    );
    final c100n = part(
      DemoPart(
        4,
        _t('Kondensator 100 nF 0805', 'Capacitor 100 nF 0805'),
        caps,
        description: 'X7R, 50 V',
        footprint: '0805',
        minAmount: 200,
        params: [(_t('Kapazität', 'Capacitance'), '100 nF')],
      ),
      image: 'capacitor.png',
    );
    final ne555 = part(
      DemoPart(
        5,
        'NE555 Timer',
        ics,
        description: _t(
          'Präzisions-Timer im DIP-8-Gehäuse',
          'Precision timer, DIP-8 package',
        ),
        manufacturer: 'Texas Instruments',
        mpn: 'NE555P',
        footprint: 'DIP-8',
        minAmount: 5,
        params: [(_t('Versorgung', 'Supply'), '4,5 … 16 V')],
        order: const DemoOrder('Mouser', '595-NE555P', [(1, 0.48), (10, 0.39)]),
      ),
      image: 'ic.png',
      datasheet: 'NE555_datasheet.pdf',
    );
    final led = part(
      DemoPart(
        6,
        _t('LED rot 5 mm', 'LED red 5 mm'),
        leds,
        params: [(_t('Farbe', 'Colour'), _t('rot', 'red'))],
      ),
      image: 'led.png',
    );
    final esp = part(
      DemoPart(
        7,
        'ESP32 DevKit',
        modules,
        description: _t(
          'WLAN-/Bluetooth-Entwicklungsboard',
          'Wi-Fi/Bluetooth development board',
        ),
        minAmount: 3,
        order: const DemoOrder('AZ-Delivery', 'ESP32-DEVKIT', [(1, 8.99)]),
      ),
      image: 'esp32.png',
    );
    final button = part(
      DemoPart(8, _t('Taster 6×6 mm', 'Push button 6×6 mm'), mech),
    );

    final old = DateTime.utc(2026, 1, 12);
    lots.addAll([
      DemoLot(1, r10k, d1, 480, lastStocktake: old),
      DemoLot(2, r330, d1, 35),
      DemoLot(3, c100u, d2, 22, lastStocktake: DateTime.utc(2026, 3, 2)),
      DemoLot(4, c100n, smd, 900),
      DemoLot(5, c100n, d2, 40),
      DemoLot(6, ne555, d2, 6),
      DemoLot(7, led, d1, 120),
      DemoLot(8, esp, box, 2, needsRefill: true),
      DemoLot(9, button, d2, 0, unknown: true),
    ]);

    projects.addAll([
      DemoProject(
        1,
        _t('Blinker mit NE555', 'NE555 blinker'),
        'in_production',
        _t(
          'Zwei LEDs blinken abwechselnd. Gut als Lötübung.',
          'Two LEDs blink alternately. A good soldering exercise.',
        ),
        [
          DemoBom(1, 1, 'IC1', part: ne555),
          DemoBom(2, 2, 'R1, R2', part: r10k),
          DemoBom(3, 2, 'R3, R4', part: r330),
          DemoBom(4, 1, 'C1', part: c100u),
          DemoBom(5, 1, 'C2', part: c100n),
          DemoBom(6, 2, 'D1, D2', part: led),
          DemoBom(
            7,
            1,
            '',
            name: _t('Lochrasterplatine 50×70', 'Perfboard 50×70'),
          ),
        ],
        picture: att(_t('Foto', 'Photo'), 'project.png', picture: true),
        attachments: [
          att(_t('Schaltplan', 'Schematic'), 'Schematic.pdf'),
          att(_t('Bauanleitung', 'Build guide'), 'Build_guide.pdf'),
          att('Gerber', 'Gerber.zip'),
        ],
      ),
      DemoProject(
        2,
        _t('WLAN-Sensor', 'Wi-Fi sensor'),
        'planning',
        _t('Temperatur per WLAN melden.', 'Report temperature via Wi-Fi.'),
        [
          DemoBom(8, 1, 'U1', part: esp),
          DemoBom(9, 2, 'C1, C2', part: c100n),
          DemoBom(10, 1, 'R1', part: r10k),
          DemoBom(11, 1, 'SW1', part: button),
        ],
      ),
    ]);
  }

  // ------------------------------------------------------------ Zugriff

  DemoPart part(int id) =>
      parts.where((p) => p.id == id).firstOrNull ??
      (throw const DemoNotFound());
  DemoLot lot(int id) =>
      lots.where((l) => l.id == id).firstOrNull ?? (throw const DemoNotFound());
  DemoEntity location(int id) =>
      locations.where((l) => l.id == id).firstOrNull ??
      (throw const DemoNotFound());
  DemoEntity category(int id) =>
      categories.where((l) => l.id == id).firstOrNull ??
      (throw const DemoNotFound());
  DemoProject project(int id) =>
      projects.where((p) => p.id == id).firstOrNull ??
      (throw const DemoNotFound());

  static int _iriId(Object? iri) {
    final m = RegExp(r'/(\d+)$').firstMatch('$iri');
    if (m == null) throw const FormatException('iri');
    return int.parse(m.group(1)!);
  }

  String documentTitle(String file) {
    for (final a in [
      for (final p in parts) ...p.attachments,
      for (final p in projects) ...p.attachments,
    ]) {
      if (a.file == file) return a.name;
    }
    return file;
  }

  // ------------------------------------------------------------- Suchen

  List<Map<String, dynamic>> findParts(Map<String, dynamic> q) {
    bool text(String field, String value) {
      final f = q[field];
      if (f == null) return true;
      final s = '$f'.toLowerCase();
      final v = value.toLowerCase();
      return s.startsWith('%') && s.endsWith('%')
          ? v.contains(s.substring(1, s.length - 1))
          : v == s;
    }

    bool entity(String key, DemoEntity? e, List<DemoEntity> all) {
      final f = q[key];
      if (f == null) return true;
      final s = '$f';
      final children = s.endsWith('++');
      final id = int.tryParse(s.replaceAll('+', ''));
      final target = all.where((x) => x.id == id).firstOrNull;
      if (e == null || target == null) return false;
      return children ? e.isWithin(target) : e.id == target.id;
    }

    final minGt = double.tryParse('${q['minamount[gt]'] ?? ''}');
    final result =
        parts.where((p) {
          final partLots = lots.where((l) => l.part == p);
          return text('name', p.name) &&
              text('description', p.description) &&
              text('manufacturer_product_number', p.mpn) &&
              text('ipn', p.ipn ?? '') &&
              entity('category', p.category, categories) &&
              (q['storage_location'] == null ||
                  partLots.any(
                    (l) => entity('storage_location', l.location, locations),
                  )) &&
              (minGt == null || p.minAmount > minGt);
        }).toList()..sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
    return result.map(partJson).toList();
  }

  List<Map<String, dynamic>> findLots(Map<String, dynamic> q) => lots
      .where(
        (l) =>
            (q['needs_refill'] == null || l.needsRefill) &&
            q['user_barcode'] == null,
      )
      .map((l) => lotJson(l, withPart: true))
      .toList();

  // ---------------------------------------------------------- Ändern

  DemoLot patchLot(int id, Map<String, dynamic> body) {
    final l = lot(id);
    if (body['amount'] case final num a) l.amount = a.toDouble();
    if (body['instock_unknown'] case final bool u) l.unknown = u;
    if (body['last_stocktake_at'] case final String t) {
      l.lastStocktake = DateTime.tryParse(t);
    }
    if (body.containsKey('storage_location')) {
      l.location = location(_iriId(body['storage_location']));
    }
    return l;
  }

  void deleteLot(int id) => lots.remove(lot(id));

  // ------------------------------------------- Info-Provider (Beispiele)

  List<Map<String, dynamic>> get infoProviders => [
    {'key': 'demo-dist', 'name': _t('Demo-Distributor', 'Demo distributor')},
    {'key': 'demo-catalog', 'name': _t('Demo-Katalog', 'Demo catalogue')},
  ];

  String _providerName(String key) =>
      infoProviders.firstWhere((p) => p['key'] == key)['name'] as String;

  /// Beispielangebote. Kategorien wie bei echten Anbietern auf Englisch:
  /// teils mit Pfad („A -> B“), teils nur die unterste Ebene.
  late final List<DemoOffer> offers = [
    DemoOffer(
      provider: 'demo-dist',
      id: 'DD-LM358P',
      name: 'LM358P',
      description: _t(
        'Doppelter Operationsverstärker, DIP-8',
        'Dual operational amplifier, DIP-8',
      ),
      manufacturer: 'Texas Instruments',
      mpn: 'LM358P',
      category: 'Amplifier ICs -> Operational Amplifiers',
      footprint: 'DIP-8',
      image: 'ic.png',
      params: [(_t('Versorgung', 'Supply'), '3 … 32 V')],
      price: 0.42,
    ),
    DemoOffer(
      provider: 'demo-dist',
      id: 'DD-1N4148',
      name: '1N4148',
      description: _t(
        'Kleinsignal-Schaltdiode, 100 V, 200 mA',
        'Small signal switching diode, 100 V, 200 mA',
      ),
      manufacturer: 'onsemi',
      mpn: '1N4148',
      category: 'Diodes -> Small Signal Diodes',
      footprint: 'DO-35',
      price: 0.05,
    ),
    DemoOffer(
      provider: 'demo-dist',
      id: 'DD-RC0805FR-0710KL',
      name: 'RC0805FR-0710KL',
      description: _t(
        'Dickschicht-Widerstand 10 kΩ, 1 %, 0805',
        'Thick film resistor 10 kΩ, 1 %, 0805',
      ),
      manufacturer: 'YAGEO',
      mpn: 'RC0805FR-0710KL',
      category: 'Resistors',
      footprint: '0805',
      image: 'resistor.png',
    ),
    DemoOffer(
      provider: 'demo-catalog',
      id: 'DC-BC547B',
      name: 'BC547B',
      description: _t(
        'NPN-Transistor, 45 V, 100 mA, TO-92',
        'NPN transistor, 45 V, 100 mA, TO-92',
      ),
      manufacturer: 'onsemi',
      mpn: 'BC547B',
      category: 'Bipolar Transistors - BJT',
      footprint: 'TO-92',
      price: 0.08,
    ),
    DemoOffer(
      provider: 'demo-catalog',
      id: 'DC-ESP32-C3-DEVKITM-1',
      name: 'ESP32-C3-DevKitM-1',
      description: _t(
        'Entwicklungsboard mit ESP32-C3, WLAN und Bluetooth LE',
        'Development board with ESP32-C3, Wi-Fi and Bluetooth LE',
      ),
      manufacturer: 'Espressif',
      mpn: 'ESP32-C3-DEVKITM-1',
      category: 'Modules',
      image: 'esp32.png',
      price: 7.9,
    ),
  ];

  Map<String, dynamic> offerJson(DemoOffer o) => {
    'provider_key': o.provider,
    'provider_id': o.id,
    'name': o.name,
    'description': o.description,
    'category': o.category,
    'manufacturer': o.manufacturer,
    'mpn': o.mpn,
    'footprint': o.footprint,
  };

  /// `POST /api/info_providers/search` über die Beispielangebote
  /// (Suchbegriffe z. B. „LM358“, „BC547“, „ESP32“).
  List<Map<String, dynamic>> searchOffers(Map<String, dynamic> body) {
    final keyword = '${body['keyword'] ?? ''}'.trim().toLowerCase();
    if (keyword.isEmpty) throw const FormatException('keyword');
    final keys = (body['providers'] as List?)?.whereType<String>().toSet();
    final pool = offers
        .where((o) => keys == null || keys.contains(o.provider))
        .toList();
    return pool
        .where(
          (o) => [
            o.name,
            o.mpn,
            o.description,
            o.manufacturer,
          ].any((s) => s.toLowerCase().contains(keyword)),
        )
        .map(offerJson)
        .toList();
  }

  /// `POST /api/info_providers/create_part`.
  Map<String, dynamic> createFromOffer(Map<String, dynamic> body) {
    final o =
        offers
            .where(
              (o) =>
                  o.provider == body['provider_key'] &&
                  o.id == body['provider_id'],
            )
            .firstOrNull ??
        (throw const DemoNotFound());
    final categoryId = body['category_id'];
    if (categoryId is! int) throw const FormatException('category_id');
    final p = DemoPart(
      _nextId++,
      o.name,
      category(categoryId),
      description: o.description,
      manufacturer: o.manufacturer,
      mpn: o.mpn,
      footprint: o.footprint,
      params: o.params,
      order: DemoOrder(_providerName(o.provider), o.id, [(1, o.price)]),
    );
    if (o.image case final image?) {
      p.picture = DemoAttachment(
        _nextId++,
        _t('Bild', 'Image'),
        image,
        picture: true,
      );
      p.attachments.add(p.picture!);
    }
    final datasheet = '${o.mpn}_datasheet.pdf';
    p.attachments.add(DemoAttachment(_nextId++, datasheet, datasheet));
    parts.add(p);
    return {
      'status': 'created',
      'dry_run': false,
      'changes': const [],
      'part_id': p.id,
    };
  }

  /// `POST /api/categories`.
  Map<String, dynamic> createCategory(Map<String, dynamic> body) {
    final name = '${body['name'] ?? ''}'.trim();
    if (name.isEmpty) throw const FormatException('name');
    final parentIri = body['parent'];
    final e = DemoEntity(
      _nextId++,
      name,
      parent: parentIri == null ? null : category(_iriId(parentIri)),
    );
    categories.add(e);
    return entityJson(e);
  }

  void deletePart(int id) {
    final p = part(id);
    lots.removeWhere((l) => l.part == p);
    parts.remove(p);
  }

  DemoLot createLot(Map<String, dynamic> body) {
    final l = DemoLot(
      _nextId++,
      part(_iriId(body['part'])),
      body['storage_location'] == null
          ? null
          : location(_iriId(body['storage_location'])),
      (body['amount'] as num?)?.toDouble() ?? 0,
    )..description = body['description'] as String? ?? '';
    lots.add(l);
    return l;
  }

  Map<String, dynamic> addPhoto({
    required String partIri,
    required String name,
    required String mediaPath,
    required bool becomePreview,
  }) {
    final p = part(_iriId(partIri));
    final a = DemoAttachment(_nextId++, name, mediaPath, picture: true);
    p.attachments.add(a);
    if (becomePreview && p.picture == null) p.picture = a;
    return attachmentJson(a);
  }

  // ------------------------------------------------------------- JSON

  Map<String, dynamic> entityJson(DemoEntity e) => {
    'id': e.id,
    'name': e.name,
    'full_path': e.fullPath,
    if (e.parent case final parent?)
      'parent':
          '/api/${categories.contains(e) ? 'categories' : 'storage_locations'}'
          '/${parent.id}',
  };

  Map<String, dynamic> attachmentJson(DemoAttachment a) => {
    'id': a.id,
    'name': a.name,
    'media_url': a.path,
    'internal_path': a.path,
    if (a.picture) 'thumbnail_url': a.path,
    'picture': a.picture,
  };

  Map<String, dynamic> lotJson(DemoLot l, {bool withPart = false}) => {
    'id': l.id,
    'amount': l.amount,
    'description': l.description,
    'comment': '',
    'instock_unknown': l.unknown,
    'needs_refill': l.needsRefill,
    'storage_location': l.location == null ? null : entityJson(l.location!),
    'last_stocktake_at': l.lastStocktake?.toIso8601String(),
    if (withPart) 'part': {'id': l.part.id, 'name': l.part.name},
  };

  Map<String, dynamic> partJson(DemoPart p) {
    final partLots = lots.where((l) => l.part == p).toList();
    var paramId = 1;
    return {
      'id': p.id,
      'name': p.name,
      'description': p.description,
      'comment': p.comment,
      'category': entityJson(p.category),
      if (p.footprint != null)
        'footprint': {
          'id': p.id,
          'name': p.footprint,
          'full_path': p.footprint,
        },
      if (p.manufacturer != null)
        'manufacturer': {
          'id': p.id,
          'name': p.manufacturer,
          'full_path': p.manufacturer,
        },
      'manufacturer_product_number': p.mpn,
      'ipn': p.ipn,
      'tags': '',
      'minamount': p.minAmount,
      'favorite': p.favorite,
      'needs_review': false,
      'total_instock': partLots
          .where((l) => !l.unknown)
          .fold<double>(0, (s, l) => s + l.amount),
      'partLots': [for (final l in partLots) lotJson(l)],
      'attachments': [for (final a in p.attachments) attachmentJson(a)],
      'master_picture_attachment': p.picture == null
          ? null
          : attachmentJson(p.picture!),
      'parameters': [
        for (final (name, value) in p.params)
          {'id': paramId++, 'name': name, 'formatted': value, 'group': ''},
      ],
      'orderdetails': [
        if (p.order case final o?)
          {
            'id': p.id,
            'supplier': {'id': p.id, 'name': o.supplier},
            'supplierpartnr': o.number,
            'obsolete': false,
            'pricedetails': [
              for (final (qty, price) in o.prices)
                {
                  'min_discount_quantity': qty,
                  'price_per_unit': price,
                  'currency_iso_code': 'EUR',
                },
            ],
          },
      ],
      'addedDate': '2026-01-05T10:00:00+00:00',
      'lastModified': '2026-03-01T10:00:00+00:00',
    };
  }

  Map<String, dynamic> projectJson(DemoProject p) => {
    'id': p.id,
    'name': p.name,
    'status': p.status,
    'description': p.description,
    'comment': '',
    'master_picture_attachment': p.picture == null
        ? null
        : attachmentJson(p.picture!),
    'attachments': [
      if (p.picture != null) attachmentJson(p.picture!),
      for (final a in p.attachments) attachmentJson(a),
    ],
  };

  List<Map<String, dynamic>> bomJson(int projectId) => [
    for (final b in project(projectId).bom)
      {
        'id': b.id,
        'quantity': b.quantity,
        'mountnames': b.mountnames,
        'name': b.name,
        'comment': '',
        'part': b.part == null
            ? null
            : {'id': b.part!.id, 'name': b.part!.name},
      },
  ];
}
