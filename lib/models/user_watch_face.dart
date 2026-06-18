class WidgetLayer {
  String id;
  String type; // 'time', 'date', 'battery', 'custom_text'
  String text;
  double x;
  double y;
  double fontSize;
  String fontWeight; // 'normal', 'bold'
  String color; // hex string e.g. '#FFFFFF'
  bool italic;
  String? fontFamily;

  WidgetLayer({
    required this.id,
    required this.type,
    required this.text,
    required this.x,
    required this.y,
    this.fontSize = 24,
    this.fontWeight = 'bold',
    this.color = '#FFFFFF',
    this.italic = false,
    this.fontFamily,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type,
        'text': text,
        'x': x,
        'y': y,
        'fontSize': fontSize,
        'fontWeight': fontWeight,
        'color': color,
        'italic': italic,
        'fontFamily': fontFamily,
      };

  factory WidgetLayer.fromMap(Map<String, dynamic> map) => WidgetLayer(
        id: map['id'] as String,
        type: map['type'] as String,
        text: map['text'] as String,
        x: (map['x'] as num).toDouble(),
        y: (map['y'] as num).toDouble(),
        fontSize: (map['fontSize'] as num?)?.toDouble() ?? 24,
        fontWeight: map['fontWeight'] as String? ?? 'bold',
        color: map['color'] as String? ?? '#FFFFFF',
        italic: map['italic'] as bool? ?? false,
        fontFamily: map['fontFamily'] as String?,
      );

  WidgetLayer copyWith({
    String? text,
    double? x,
    double? y,
    double? fontSize,
    String? fontWeight,
    String? color,
    bool? italic,
    String? fontFamily,
  }) =>
      WidgetLayer(
        id: id,
        type: type,
        text: text ?? this.text,
        x: x ?? this.x,
        y: y ?? this.y,
        fontSize: fontSize ?? this.fontSize,
        fontWeight: fontWeight ?? this.fontWeight,
        color: color ?? this.color,
        italic: italic ?? this.italic,
        fontFamily: fontFamily ?? this.fontFamily,
      );
}

class UserWatchFace {
  final String id;
  String title;
  String designer;
  String category;
  String? localImagePath; // path to saved image file
  String? networkImageUrl; // for web platform
  List<WidgetLayer> layers;
  final DateTime createdAt;
  bool isFavorite;
  double rating;
  int downloads;
  String description;

  UserWatchFace({
    required this.id,
    required this.title,
    required this.designer,
    required this.category,
    this.localImagePath,
    this.networkImageUrl,
    List<WidgetLayer>? layers,
    DateTime? createdAt,
    this.isFavorite = false,
    this.rating = 5.0,
    this.downloads = 0,
    this.description = '',
  })  : layers = layers ?? [],
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'designer': designer,
        'category': category,
        'localImagePath': localImagePath,
        'networkImageUrl': networkImageUrl,
        'layers': layers.map((l) => l.toMap()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'isFavorite': isFavorite,
        'rating': rating,
        'downloads': downloads,
        'description': description,
      };

  factory UserWatchFace.fromMap(Map<String, dynamic> map) => UserWatchFace(
        id: map['id'] as String,
        title: map['title'] as String,
        designer: map['designer'] as String,
        category: map['category'] as String,
        localImagePath: map['localImagePath'] as String?,
        networkImageUrl: map['networkImageUrl'] as String?,
        layers: (map['layers'] as List<dynamic>?)
                ?.map((l) =>
                    WidgetLayer.fromMap(Map<String, dynamic>.from(l as Map)))
                .toList() ??
            [],
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
        isFavorite: map['isFavorite'] as bool? ?? false,
        rating: (map['rating'] as num?)?.toDouble() ?? 5.0,
        downloads: map['downloads'] as int? ?? 0,
        description: map['description'] as String? ?? '',
      );
}
