import 'package:flutter/material.dart';
import '../main.dart';
import '../models/game_library_model.dart';
import '../models/genre_model.dart';
import '../routes/app_routing.dart';
import '../services/auth_service.dart';
import '../services/game_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final AuthService _authService = AuthService();
  final GameService _gameService = GameService();
  final TextEditingController _searchController = TextEditingController();

  bool _isLoggedIn = false;
  bool _loadingCatalog = true;
  bool _loadingUserData = false;
  bool _seedingGenres = false;
  String _searchQuery = '';
  int _selectedSection = 0; // 0: Katalog, 1: Backlog Saya, 2: Genre
  int? _filterGenreId;

  List _publicGames = [];
  List<GameLibraryModel> _myGames = [];
  List<GenreModel> _genres = [];

  final List<String> _starterGenres = [
    'Action',
    'RPG',
    'Shooter',
    'Strategy',
    'Indie',
    'Sports',
  ];

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future _loadInitial() async {
    final user = await _authService.getCurrentUser();
    if (mounted) {
      setState(() => _isLoggedIn = user != null);
    }
    await _fetchCatalog();
    if (user != null) {
      await _fetchUserLibraries();
    }
  }

  Future _fetchCatalog() async {
    setState(() => _loadingCatalog = true);
    try {
      final games = await _gameService.fetchPublicPcGames();
      if (!mounted) return;
      setState(() {
        _publicGames = games is List ? games : [];
        _loadingCatalog = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingCatalog = false);
    }
  }

  Future _fetchUserLibraries() async {
    setState(() => _loadingUserData = true);
    try {
      final genresRes = await _gameService.getGenres();
      final libsRes = await _gameService.getGameLibraries(genreId: _filterGenreId);
      if (!mounted) return;
      setState(() {
        _genres = (genresRes as List).cast<GenreModel>();
        _myGames = (libsRes as List).cast<GameLibraryModel>();
        _loadingUserData = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingUserData = false);
    }
  }

  Future _seedDefaultGenres() async {
    if (_seedingGenres) return;
    setState(() => _seedingGenres = true);

    final existingNames = _genres.map((g) => g.name.toLowerCase()).toSet();
    int added = 0;

    try {
      for (final name in _starterGenres) {
        if (!existingNames.contains(name.toLowerCase())) {
          await _gameService.createGenre(name);
          added++;
        }
      }
      await _fetchUserLibraries();
      if (!mounted) return;
      
      // Notifikasi Sukses Kustom Melayang
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline_rounded, color: Color(0xFFEF4444), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  added > 0
                      ? '$added genre baru berhasil ditambahkan.'
                      : 'Semua genre bawaan sudah tersedia.',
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
            side: const BorderSide(color: Color(0xFFEF4444), width: 1),
          ),
          margin: const EdgeInsets.all(20),
          duration: const Duration(seconds: 3),
        ),
      );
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
      if (mounted) setState(() => _seedingGenres = false);
    }
  }

  Future _handleLogout() async {
    await _authService.logout();
    if (!mounted) return;
    setState(() {
      _isLoggedIn = false;
      _myGames = [];
      _genres = [];
      _selectedSection = 0;
    });
  }

  void _openGenreForm({GenreModel? existing}) {
    final controller = TextEditingController(text: existing?.name ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        title: Text(existing == null ? 'Genre Baru' : 'Edit Genre'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Contoh: Soulslike, RPG'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              try {
                if (existing == null) {
                  await _gameService.createGenre(name);
                } else {
                  await _gameService.updateGenre(existing.id, name);
                }
                await _fetchUserLibraries();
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
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future _deleteGenre(GenreModel genre) async {
    try {
      await _gameService.deleteGenre(genre.id);
      if (_filterGenreId == genre.id) _filterGenreId = null;
      await _fetchUserLibraries();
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
    }
  }

  Future _deleteSavedGame(GameLibraryModel item) async {
    try {
      await _gameService.deleteGameLibrary(item.id);
      await _fetchUserLibraries();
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredCatalog = _publicGames.where((g) {
      if (_searchQuery.isEmpty) return true;
      final map = g as Map;
      final title = (map['title'] ?? '').toString().toLowerCase();
      final genre = (map['genre'] ?? '').toString().toLowerCase();
      final q = _searchQuery.toLowerCase();
      return title.contains(q) || genre.contains(q);
    }).toList();

    return Scaffold(
      body: RefreshIndicator(
        color: const Color(0xFFEF4444),
        onRefresh: _loadInitial,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 36),
          children: [
            _buildBackloggdHeroHeader(),
            if (_isLoggedIn) _buildGamingInsightsCard(), // WIDGET STATISTIK PERSONAL
            _buildSearchAndTabs(),
            if (_selectedSection == 0) _buildCatalogSection(filteredCatalog),
            if (_selectedSection == 1) _buildBacklogSection(),
            if (_selectedSection == 2) _buildGenresSection(),
          ],
        ),
      ),
    );
  }

  // WIDGET STATISTIK / GAMING INSIGHTS MINIMALIS
  Widget _buildGamingInsightsCard() {
    final totalGames = _myGames.length;
    final completedCount = _myGames.where((g) => g.status == 'Completed').length;
    final playingCount = _myGames.where((g) => g.status == 'Playing').length;
    final backlogCount = _myGames.where((g) => g.status == 'Backlog').length;

    double completionRate = totalGames > 0 ? (completedCount / totalGames) : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Gaming Insights',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white70,
                  ),
                ),
                Text(
                  '${(completionRate * 100).toStringAsFixed(0)}% Tamat',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFEF4444),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: completionRate,
                backgroundColor: AppTheme.bgInput,
                color: const Color(0xFFEF4444),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _insightItem('Total', '$totalGames', Icons.videogame_asset),
                _insightItem('Playing', '$playingCount', Icons.play_arrow_rounded),
                _insightItem('Backlog', '$backlogCount', Icons.bookmark_outline),
                _insightItem('Completed', '$completedCount', Icons.check_circle_outline),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _insightItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppTheme.textSecondary),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildBackloggdHeroHeader() {
    final sampleThumbnails = _publicGames
        .take(16)
        .map((g) {
          final raw = (g as Map)['thumbnail'] as String?;
          if (raw == null || raw.isEmpty) return null;
          return 'https://images.weserv.nl/?url=${Uri.encodeComponent(raw.replaceFirst('https://', '').replaceFirst('http://', ''))}';
        })
        .whereType<String>()
        .toList();

    return Container(
      height: 250,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF140909),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (sampleThumbnails.isNotEmpty)
            Opacity(
              opacity: 0.15,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: sampleThumbnails.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 8,
                  childAspectRatio: 1.4,
                ),
                itemBuilder: (context, index) {
                  return Image.network(
                    sampleThumbnails[index],
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  );
                },
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.5),
                  const Color(0xFF0F1318).withOpacity(0.95),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: const Color(0xFFEF4444).withOpacity(0.4),
                            ),
                          ),
                          child: const Icon(
                            Icons.sports_esports,
                            color: Color(0xFFEF4444),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'PcGameBlok',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        if (!_isLoggedIn) ...[
                          TextButton(
                            onPressed: () => Navigator.pushNamed(context, AppRouting.login),
                            child: const Text('Log In', style: TextStyle(color: Colors.white70)),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(context, AppRouting.register),
                            child: const Text('Register', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ] else ...[
                          IconButton(
                            tooltip: 'Profil & Tentang Pembuat',
                            icon: const Icon(Icons.account_circle, size: 24, color: Colors.white70),
                            onPressed: () {
                              Navigator.pushNamed(context, AppRouting.profileAbout);
                            },
                          ),
                          IconButton(
                            tooltip: 'Muat Ulang',
                            icon: const Icon(Icons.refresh, size: 20, color: Colors.white70),
                            onPressed: _fetchUserLibraries,
                          ),
                          TextButton.icon(
                            onPressed: _handleLogout,
                            icon: const Icon(Icons.logout, size: 16, color: Colors.white70),
                            label: const Text('Keluar', style: TextStyle(color: Colors.white70)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PcGameBlok',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -1.2,
                    shadows: [
                      Shadow(color: Colors.black87, blurRadius: 6),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                if (!_isLoggedIn)
                  const Text(
                    'Katalog game PC gratis dari FreeToGame, disusun rapi ke backlog dan genre pribadimu.',
                    style: TextStyle(color: Colors.white70, fontSize: 13.5),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Cari game PC atau genre...',
              prefixIcon: const Icon(Icons.search, color: AppTheme.textSecondary, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _navChip(0, 'Katalog PC'),
              const SizedBox(width: 8),
              _navChip(1, 'Backlog Saya (${_myGames.length})'),
              const SizedBox(width: 8),
              _navChip(2, 'Genre (${_genres.length})'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _navChip(int index, String label) {
    final active = _selectedSection == index;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      selectedColor: const Color(0xFFEF4444),
      backgroundColor: AppTheme.bgCard,
      labelStyle: TextStyle(
        color: active ? Colors.white : AppTheme.textSecondary,
        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
        fontSize: 13,
      ),
      side: BorderSide(
        color: active ? const Color(0xFFEF4444) : AppTheme.borderSubtle,
      ),
      onSelected: (_) async {
        setState(() => _selectedSection = index);
        if ((index == 1 || index == 2) && _isLoggedIn) {
          await _fetchUserLibraries();
        }
      },
    );
  }

  Widget _buildCatalogSection(List games) {
    if (_loadingCatalog) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFFEF4444)),
        ),
      );
    }

    if (games.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(36),
        child: Center(
          child: Text('Game tidak ditemukan.', style: TextStyle(color: AppTheme.textSecondary)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Sedang populer di PC',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              Text(
                '${games.length} judul',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: games.length > 36 ? 36 : games.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 210,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, index) {
              final game = games[index] as Map;
              final rawThumb = game['thumbnail'] as String?;
              final title = (game['title'] ?? 'Tanpa Judul').toString();
              final genre = (game['genre'] ?? 'PC').toString();

              final thumb = (rawThumb != null && rawThumb.isNotEmpty)
                  ? 'https://images.weserv.nl/?url=${Uri.encodeComponent(rawThumb.replaceFirst('https://', '').replaceFirst('http://', ''))}'
                  : null;

              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () async {
                  await Navigator.pushNamed(
                    context,
                    AppRouting.gameDetail,
                    arguments: {'catalogGame': game},
                  );
                  if (_isLoggedIn) _fetchUserLibraries();
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.bgCard,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: thumb != null
                            ? Image.network(
                                thumb,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => _posterFallback(),
                              )
                            : _posterFallback(),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              genre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _posterFallback() {
    return Container(
      color: AppTheme.bgInput,
      alignment: Alignment.center,
      child: const Icon(Icons.sports_esports, color: AppTheme.textSecondary, size: 32),
    );
  }

  Widget _buildBacklogSection() {
    if (!_isLoggedIn) {
      return _needLoginBox('Masuk terlebih dahulu untuk melihat dan mengelola backlog game kamu.');
    }
    if (_loadingUserData) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFFEF4444)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_genres.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Semua Genre'),
                    selected: _filterGenreId == null,
                    selectedColor: const Color(0xFFEF4444),
                    backgroundColor: AppTheme.bgCard,
                    labelStyle: TextStyle(
                      color: _filterGenreId == null
                          ? Colors.white
                          : AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                    onSelected: (_) async {
                      setState(() => _filterGenreId = null);
                      await _fetchUserLibraries();
                    },
                  ),
                  ..._genres.map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text(g.name),
                        selected: _filterGenreId == g.id,
                        selectedColor: const Color(0xFFEF4444),
                        backgroundColor: AppTheme.bgCard,
                        labelStyle: TextStyle(
                          color: _filterGenreId == g.id
                              ? Colors.white
                              : AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                        onSelected: (_) async {
                          setState(() => _filterGenreId = g.id);
                          await _fetchUserLibraries();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          if (_myGames.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: const Text(
                'Belum ada game di backlog. Buka game di Katalog PC lalu simpan ke backlog.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            )
          else
            ..._myGames.map((item) {
              final rawThumb = item.thumbnail;
              final thumb = (rawThumb != null && rawThumb.isNotEmpty)
                  ? 'https://images.weserv.nl/?url=${Uri.encodeComponent(rawThumb.replaceFirst('https://', '').replaceFirst('http://', ''))}'
                  : null;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: AppTheme.bgCard,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: thumb != null
                        ? Image.network(
                            thumb,
                            width: 72,
                            height: 48,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 72,
                              height: 48,
                              color: AppTheme.bgInput,
                              child: const Icon(Icons.videogame_asset, size: 20),
                            ),
                          )
                        : Container(
                            width: 72,
                            height: 48,
                            color: AppTheme.bgInput,
                            child: const Icon(Icons.videogame_asset, size: 20),
                          ),
                  ),
                  title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${item.status} • ${item.genreName ?? 'Genre #${item.genreId}'} • ${item.platform}',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                  ),
                  onTap: () async {
                    await Navigator.pushNamed(
                      context,
                      AppRouting.gameDetail,
                      arguments: {'savedGame': item},
                    );
                    _fetchUserLibraries();
                  },
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => _deleteSavedGame(item),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildGenresSection() {
    if (!_isLoggedIn) {
      return _needLoginBox('Masuk terlebih dahulu untuk mengelola data genre kamu.');
    }
    if (_loadingUserData) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFFEF4444)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Genre Kamu',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.borderSubtle),
                      foregroundColor: AppTheme.textPrimary,
                    ),
                    onPressed: _seedingGenres ? null : _seedDefaultGenres,
                    icon: _seedingGenres
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFEF4444),
                            ),
                          )
                        : const Icon(Icons.playlist_add, size: 18),
                    label: const Text('Genre Bawaan'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _openGenreForm(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Tambah Genre', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_genres.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada genre. Klik Genre Bawaan atau Tambah Genre dulu sebelum menyimpan game ke backlog.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            )
          else
            ..._genres.map(
              (g) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: AppTheme.bgCard,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: ListTile(
                  title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    '${g.gameLibrariesCount} game',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: () => _openGenreForm(existing: g),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                        onPressed: () => _deleteGenre(g),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _needLoginBox(String message) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          children: [
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 14),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pushNamed(context, AppRouting.login),
              child: const Text('Log In Sekarang'),
            ),
          ],
        ),
      ),
    );
  }
}