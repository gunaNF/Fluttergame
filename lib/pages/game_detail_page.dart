import 'package:flutter/material.dart';
import '../main.dart';
import '../models/game_library_model.dart';
import '../models/genre_model.dart';
import '../routes/app_routing.dart';
import '../services/auth_service.dart';
import '../services/game_service.dart';

class GameDetailPage extends StatefulWidget {
  final Map? catalogGame;
  final GameLibraryModel? savedGame;

  const GameDetailPage({
    super.key,
    this.catalogGame,
    this.savedGame,
  });

  @override
  State<GameDetailPage> createState() => _GameDetailPageState();
}

class _GameDetailPageState extends State<GameDetailPage> {
  final AuthService _authService = AuthService();
  final GameService _gameService = GameService();
  final TextEditingController _notesController = TextEditingController();

  bool _isLoggedIn = false;
  bool _loadingGenres = true;
  bool _saving = false;

  List<GenreModel> _genres = [];
  int? _selectedGenreId;
  String _selectedStatus = 'Backlog';
  String _selectedPlatform = 'PC (Windows)';

  final List<String> _statuses = ['Backlog', 'Playing', 'Completed', 'Dropped'];
  final List<String> _platforms = ['PC (Windows)', 'Steam', 'Epic Games', 'GOG'];

  @override
  void initState() {
    super.initState();
    if (widget.savedGame != null) {
      _selectedGenreId = widget.savedGame!.genreId;
      _selectedStatus = widget.savedGame!.status;
      if (_platforms.contains(widget.savedGame!.platform)) {
        _selectedPlatform = widget.savedGame!.platform;
      }
      _notesController.text = widget.savedGame!.notes ?? '';
    }
    _initData();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future _initData() async {
    final user = await _authService.getCurrentUser();
    if (user == null) {
      if (mounted) {
        setState(() {
          _isLoggedIn = false;
          _loadingGenres = false;
        });
      }
      return;
    }

    if (mounted) setState(() => _isLoggedIn = true);
    try {
      final res = await _gameService.getGenres();
      final list = (res as List).cast<GenreModel>();
      if (!mounted) return;
      setState(() {
        _genres = list;
        _selectedGenreId ??= list.isNotEmpty ? list.first.id : null;
        _loadingGenres = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingGenres = false);
    }
  }

  String get _title {
    if (widget.savedGame != null) return widget.savedGame!.title;
    return (widget.catalogGame?['title'] ?? 'Game Detail').toString();
  }

  String? get _thumbnail {
    final rawThumb = widget.savedGame != null 
        ? widget.savedGame!.thumbnail 
        : (widget.catalogGame?['thumbnail'] as String?);

    if (rawThumb == null || rawThumb.isEmpty) return null;

    return 'https://images.weserv.nl/?url=${Uri.encodeComponent(rawThumb.replaceFirst('https://', '').replaceFirst('http://', ''))}';
  }

  Future _saveToLibrary() async {
    if (!_isLoggedIn) {
      Navigator.pushNamed(context, AppRouting.login);
      return;
    }
    if (_selectedGenreId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Buat genre terlebih dahulu di tab Genres.',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF1F1A1A),
          behavior: SnackBarBehavior.floating,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Colors.redAccent.withOpacity(0.4), width: 1),
          ),
          margin: const EdgeInsets.all(20),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final originalThumb = widget.savedGame != null 
          ? widget.savedGame!.thumbnail 
          : (widget.catalogGame?['thumbnail'] as String?);

      if (widget.savedGame != null) {
        await _gameService.updateGameLibrary(
          id: widget.savedGame!.id,
          genreId: _selectedGenreId!,
          title: _title,
          thumbnail: originalThumb,
          platform: _selectedPlatform,
          status: _selectedStatus,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
      } else {
        await _gameService.addGameLibrary(
          genreId: _selectedGenreId!,
          title: _title,
          thumbnail: originalThumb,
          platform: _selectedPlatform,
          status: _selectedStatus,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
      }
      if (!mounted) return;
      
      // Notifikasi Sukses Kustom Melayang
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_outline_rounded, color: Color(0xFFEF4444), size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tersimpan ke PC Backlog.',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF1F1A1A),
          behavior: SnackBarBehavior.floating,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFEF4444), width: 1),
          ),
          margin: const EdgeInsets.all(20),
          duration: const Duration(seconds: 3),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  e.toString().replaceFirst('Exception: ', ''),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF1F1A1A),
          behavior: SnackBarBehavior.floating,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Colors.redAccent.withOpacity(0.4), width: 1),
          ),
          margin: const EdgeInsets.all(20),
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future _deleteFromLibrary() async {
    if (widget.savedGame == null) return;
    setState(() => _saving = true);
    try {
      await _gameService.deleteGameLibrary(widget.savedGame!.id);
      if (!mounted) return;
      
      // Notifikasi Sukses Hapus Kustom Melayang
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_outline_rounded, color: Color(0xFFEF4444), size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Dihapus dari backlog.',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF1F1A1A),
          behavior: SnackBarBehavior.floating,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFEF4444), width: 1),
          ),
          margin: const EdgeInsets.all(20),
          duration: const Duration(seconds: 3),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  e.toString().replaceFirst('Exception: ', ''),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF1F1A1A),
          behavior: SnackBarBehavior.floating,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Colors.redAccent.withOpacity(0.4), width: 1),
          ),
          margin: const EdgeInsets.all(20),
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dev = (widget.catalogGame?['developer'] ?? 'PC Studio').toString();
    final releaseDate = (widget.catalogGame?['release_date'] ?? 'PC Release').toString();
    final description = (widget.catalogGame?['short_description'] ??
            widget.savedGame?.notes ??
            'Catatan dan progres game dalam backlog PC pribadimu.')
        .toString();
    final apiGenre = (widget.catalogGame?['genre'] ??
            widget.savedGame?.genreName ??
            'PC Game')
        .toString();

    final thumbUrl = _thumbnail;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bagian Banner Latar Belakang Sinematik dengan Cover & Informasi Utama ala Backloggd
            Stack(
              children: [
                // 1. Gambar Banner Latar Belakang
                Container(
                  height: 340,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0F1318),
                  ),
                  child: thumbUrl != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              thumbUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0F1318)),
                            ),
                            // Gradasi Hitam Sinematik Menyeluruh
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withOpacity(0.6),
                                    const Color(0xFF0B0E14).withOpacity(0.98),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : null,
                ),

                // 2. Tombol Kembali di Pojok Kiri Atas
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: CircleAvatar(
                      backgroundColor: Colors.black54,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                ),

                // 3. Tata Letak Poster Vertikal di Kiri & Detail Judul/Tanggal di Kanan
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 100, 24, 24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Poster Kotak Vertikal Kiri
                      Container(
                        width: 150,
                        height: 215,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black54,
                              blurRadius: 12,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: thumbUrl != null
                              ? Image.network(
                                  thumbUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _fallbackBox(150, 215),
                                )
                              : _fallbackBox(150, 215),
                        ),
                      ),
                      const SizedBox(width: 24),

                      // Informasi Judul, Studio, & Badge Tanggal Rilis di Kanan
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _title,
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: -0.8,
                                shadows: [
                                  Shadow(color: Colors.black87, blurRadius: 6),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'by $dev',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Badge Tanggal Rilis (Gaya Backloggd)
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF141922),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.white.withOpacity(0.08)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E2633),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'Released',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Text(
                                      releaseDate,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Bagian Konten Bawah (Sinopsis, Genre, Platform, & Form Backlog)
            Container(
              color: const Color(0xFF0B0E14),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Deskripsi / Sinopsis Panjang
                  Text(
                    description,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      height: 1.6,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Bagian Genre
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(
                        width: 90,
                        child: Text(
                          'GENRES',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white54,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: apiGenre.split(',').map((g) => _tagBadge(g.trim())).toList(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Bagian Platform
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(
                        width: 90,
                        child: Text(
                          'PLATFORMS',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white54,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [_tagBadge(_selectedPlatform)],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Form & Aksi Backlog Saya
                  _buildBacklogEditor(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackBox(double w, double h) {
    return Container(
      width: w,
      height: h,
      color: const Color(0xFF161C26),
      alignment: Alignment.center,
      child: const Icon(Icons.sports_esports, size: 40, color: Colors.white30),
    );
  }

  Widget _tagBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF141922),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildBacklogEditor() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF11151D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.savedGame != null ? 'Update Backlog Entry' : 'Save to My Backlog',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          if (!_isLoggedIn)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Create an account or log in to access tracking features',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  onPressed: () => Navigator.pushNamed(context, AppRouting.login),
                  child: const Text('Log In', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            )
          else if (_loadingGenres)
            const Center(child: CircularProgressIndicator(color: Color(0xFFEF4444)))
          else ...[
            DropdownButtonFormField<int>(
              value: _selectedGenreId,
              dropdownColor: const Color(0xFF161C26),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'GENRE',
                labelStyle: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11),
                filled: true,
                fillColor: Colors.black.withOpacity(0.3),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
              ),
              items: _genres
                  .map((g) => DropdownMenuItem<int>(value: g.id, child: Text(g.name)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedGenreId = val),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedStatus,
                    dropdownColor: const Color(0xFF161C26),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'STATUS',
                      labelStyle: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11),
                      filled: true,
                      fillColor: Colors.black.withOpacity(0.3),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    items: _statuses
                        .map((s) => DropdownMenuItem<String>(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedStatus = val);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedPlatform,
                    dropdownColor: const Color(0xFF161C26),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'PLATFORM',
                      labelStyle: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11),
                      filled: true,
                      fillColor: Colors.black.withOpacity(0.3),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    items: _platforms
                        .map((p) => DropdownMenuItem<String>(value: p, child: Text(p)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedPlatform = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'PERSONAL NOTES (OPSIONAL)',
                labelStyle: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11),
                hintText: 'Tulis target jam main, build, atau catatan progres...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.25)),
                filled: true,
                fillColor: Colors.black.withOpacity(0.3),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: _saving ? null : _saveToLibrary,
                    child: _saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            widget.savedGame != null ? 'Update Backlog' : 'Add to Backlog',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
                if (widget.savedGame != null) ...[
                  const SizedBox(width: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: _saving ? null : _deleteFromLibrary,
                    child: const Text('Remove', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}