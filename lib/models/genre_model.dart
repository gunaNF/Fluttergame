class GenreModel {
  final int id;
  final String name;
  final int gameLibrariesCount;

  GenreModel({
    required this.id,
    required this.name,
    this.gameLibrariesCount = 0,
  });

  factory GenreModel.fromJson(Map<String, dynamic> json) {
    return GenreModel(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      gameLibrariesCount: json['game_libraries_count'] as int? ?? 0,
    );
  }
}