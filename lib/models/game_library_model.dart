class GameLibraryModel {
  final int id;
  final int genreId;
  final String? genreName;
  final String title;
  final String? thumbnail;
  final String platform;
  final String status;
  final String? notes;

  GameLibraryModel({
    required this.id,
    required this.genreId,
    this.genreName,
    required this.title,
    this.thumbnail,
    required this.platform,
    required this.status,
    this.notes,
  });

  factory GameLibraryModel.fromJson(Map<String, dynamic> json) {
    final genreMap = json['genre'] as Map<String, dynamic>?;
    return GameLibraryModel(
      id: json['id'] as int,
      genreId: json['genre_id'] as int,
      genreName: genreMap?['name'] as String?,
      title: json['title'] as String? ?? '',
      thumbnail: json['thumbnail'] as String?,
      platform: json['platform'] as String? ?? 'PC (Windows)',
      status: json['status'] as String? ?? 'Backlog',
      notes: json['notes'] as String?,
    );
  }
}