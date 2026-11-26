import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/api_constant.dart';
import '../models/game_library_model.dart';
import '../models/genre_model.dart';
import 'auth_service.dart';

class GameService {
  final AuthService _authService = AuthService();

  Future _headers() async {
    final token = await _authService.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Silakan login terlebih dahulu.');
    }
    return _authService.authHeaders(token);
  }

  // 1. Public API FreeToGame (PC)
  Future fetchPublicPcGames() async {
    final res = await http.get(Uri.parse(ApiConstant.freeToGamePc));
    if (res.statusCode == 200) {
      final list = jsonDecode(res.body) as List<dynamic>;
      return list.map((e) => e as Map<String, dynamic>).toList();
    }
    throw Exception('Gagal memuat katalog game PC.');
  }

  // 2. CRUD GENRES (Tabel Induk)
  Future getGenres() async {
    final res = await http.get(
      Uri.parse(ApiConstant.genres),
      headers: await _headers(),
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final list = body['data'] as List<dynamic>;
      return list
          .map((e) => GenreModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Gagal mengambil data genre.');
  }

  Future createGenre(String name) async {
    final res = await http.post(
      Uri.parse(ApiConstant.genres),
      headers: await _headers(),
      body: jsonEncode({'name': name}),
    );
    if (res.statusCode != 201) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Gagal menambah genre.');
    }
  }

  Future updateGenre(int id, String name) async {
    final res = await http.put(
      Uri.parse('${ApiConstant.genres}/$id'),
      headers: await _headers(),
      body: jsonEncode({'name': name}),
    );
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Gagal mengubah genre.');
    }
  }

  Future deleteGenre(int id) async {
    final res = await http.delete(
      Uri.parse('${ApiConstant.genres}/$id'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Gagal menghapus genre.');
    }
  }

  // 3. CRUD GAME LIBRARIES (Tabel Anak)
  Future getGameLibraries({int? genreId}) async {
    final uri = genreId != null
        ? Uri.parse('${ApiConstant.gameLibraries}?genre_id=$genreId')
        : Uri.parse(ApiConstant.gameLibraries);

    final res = await http.get(uri, headers: await _headers());
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final list = body['data'] as List<dynamic>;
      return list
          .map((e) => GameLibraryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Gagal mengambil koleksi game.');
  }

  Future addGameLibrary({
    required int genreId,
    required String title,
    String? thumbnail,
    String platform = 'PC (Windows)',
    String status = 'Backlog',
    String? notes,
  }) async {
    final res = await http.post(
      Uri.parse(ApiConstant.gameLibraries),
      headers: await _headers(),
      body: jsonEncode({
        'genre_id': genreId,
        'title': title,
        'thumbnail': thumbnail,
        'platform': platform,
        'status': status,
        'notes': notes,
      }),
    );
    if (res.statusCode != 201) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Gagal menambahkan game ke backlog.');
    }
  }

  Future updateGameLibrary({
    required int id,
    required int genreId,
    required String title,
    String? thumbnail,
    required String platform,
    required String status,
    String? notes,
  }) async {
    final res = await http.put(
      Uri.parse('${ApiConstant.gameLibraries}/$id'),
      headers: await _headers(),
      body: jsonEncode({
        'genre_id': genreId,
        'title': title,
        'thumbnail': thumbnail,
        'platform': platform,
        'status': status,
        'notes': notes,
      }),
    );
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Gagal memperbarui game.');
    }
  }

  Future deleteGameLibrary(int id) async {
    final res = await http.delete(
      Uri.parse('${ApiConstant.gameLibraries}/$id'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Gagal menghapus game dari backlog.');
    }
  }
} 