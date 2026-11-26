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

    // Menggunakan proxy weserv untuk mengatasi blokir CORS gambar di browser
    return 'https://images.weserv.nl/?url=${Uri.encodeComponent(rawThumb.replaceFirst('https://', '').replaceFirst('http://', ''))}';
  }

  Future _saveToLibrary() async {
    if (!_isLoggedIn) {
      Navigator.pushNamed(context, AppRouting.login);
      return;
    }
    if (_selectedGenreId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Buat genre terlebih dahulu di tab Genres.')),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tersimpan ke PC Backlog.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dihapus dari backlog.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dev = (widget.catalogGame?['developer'] ?? 'PC Studio').toString();
    final pub = (widget.catalogGame?['publisher'] ?? '').toString();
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
            // Banner Latar Belakang & Info Utama ala Backloggd
            Stack(
              children: [
                Container(
                  height: 280,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Color(0xFF141820),
                  ),
                  child: thumbUrl != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              thumbUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(color: const Color(0xFF141820)),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withOpacity(0.3),
                                    const Color(0xFF111317).withOpacity(0.95),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : null,
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: CircleAvatar(
                      backgroundColor: Colors.black54,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 160, 20, 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        width: 130,
                        height: 175,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black45,
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: thumbUrl != null
                              ? Image.network(
                                  thumbUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _fallbackBox(130, 175),
                                )
                              : _fallbackBox(130, 175),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _title,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.4,
                                shadows: [
                                  Shadow(color: Colors.black87, blurRadius: 4),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              pub.isNotEmpty && pub != dev ? 'by $dev • $pub' : 'by $dev',
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.6),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: AppTheme.borderSubtle),
                              ),
                              child: Text(
                                'Released: $releaseDate',
                                style: const TextStyle(fontSize: 11.5, color: AppTheme.accentGold),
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
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Overview',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.accentGold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      height: 1.5,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'GENRE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      _tagBadge(apiGenre),
                      const SizedBox(width: 8),
                      const Text(
                        'PLATFORM',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      _tagBadge(_selectedPlatform),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildStatStrip(),
                  const SizedBox(height: 24),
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
      color: AppTheme.bgInput,
      alignment: Alignment.center,
      child: const Icon(Icons.sports_esports, size: 36, color: AppTheme.textSecondary),
    );
  }

  Widget _tagBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildStatStrip() {
    final activeGenreLabel = _genres
            .where((g) => g.id == _selectedGenreId)
            .map((g) => g.name)
            .firstOrNull ??
        widget.savedGame?.genreName ??
        '-';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statCell('STATUS', _selectedStatus),
          _statCell('GENRE', activeGenreLabel),
          _statCell('PLATFORM', _selectedPlatform),
        ],
      ),
    );
  }

  Widget _statCell(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildBacklogEditor() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.savedGame != null ? 'Update Backlog Entry' : 'Save to My Backlog',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          if (!_isLoggedIn)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Masuk terlebih dahulu untuk menyimpan game ini ke backlog.',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentGold,
                    foregroundColor: const Color(0xFF111317),
                  ),
                  onPressed: () => Navigator.pushNamed(context, AppRouting.login),
                  child: const Text('Log In'),
                ),
              ],
            )
          else if (_loadingGenres)
            const CircularProgressIndicator(color: AppTheme.accentGold)
          else ...[
            DropdownButtonFormField<int>(
              value: _selectedGenreId,
              dropdownColor: AppTheme.bgInput,
              decoration: const InputDecoration(labelText: 'Genre'),
              items: _genres
                  .map((g) => DropdownMenuItem<int>(value: g.id, child: Text(g.name)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedGenreId = val),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedStatus,
                    dropdownColor: AppTheme.bgInput,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: _statuses
                        .map((s) => DropdownMenuItem<String>(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedStatus = val);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedPlatform,
                    dropdownColor: AppTheme.bgInput,
                    decoration: const InputDecoration(labelText: 'Platform'),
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
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Personal Notes (opsional)',
                hintText: 'Tulis target jam main, build, atau catatan progres...',
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentGold,
                      foregroundColor: const Color(0xFF111317),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: _saving ? null : _saveToLibrary,
                    child: _saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            widget.savedGame != null ? 'Update Backlog' : 'Add to Backlog',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
                if (widget.savedGame != null) ...[
                  const SizedBox(width: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: _saving ? null : _deleteFromLibrary,
                    child: const Text('Remove'),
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