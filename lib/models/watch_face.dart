class WatchFace {
  final String id;
  final String name;
  final String designer;
  final String category;
  final String imageUrl;
  final String previewUrl;
  final double rating;
  final int downloads;
  final List<String> tags;
  final String description;
  bool isFavorite;

  WatchFace({
    required this.id,
    required this.name,
    required this.designer,
    required this.category,
    required this.imageUrl,
    required this.previewUrl,
    required this.rating,
    required this.downloads,
    required this.tags,
    required this.description,
    this.isFavorite = false,
  });

  WatchFace copyWith({bool? isFavorite}) {
    return WatchFace(
      id: id,
      name: name,
      designer: designer,
      category: category,
      imageUrl: imageUrl,
      previewUrl: previewUrl,
      rating: rating,
      downloads: downloads,
      tags: tags,
      description: description,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
