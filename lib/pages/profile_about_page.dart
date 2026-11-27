import 'package:flutter/material.dart';
import '../main.dart';
import '../routes/app_routing.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart'; // Import model user Anda

class ProfileAboutPage extends StatefulWidget {
  const ProfileAboutPage({super.key});

  @override
  State<ProfileAboutPage> createState() => _ProfileAboutPageState();
}

class _ProfileAboutPageState extends State<ProfileAboutPage> {
  final AuthService _authService = AuthService();
  
  bool _isLoading = true;
  UserModel? _userData; // Tipe data disesuaikan menjadi UserModel?
  String _errorMessage = '';

  // IDENTITAS SISWA PEMBUAT APLIKASI (Silakan sesuaikan data Anda di sini)
  final String creatorName = 'Rudy Gunawan';
  final String creatorClass = 'XII RPL 1';
  final String creatorAbsen = '21';
  final String publicApiUrl = 'https://www.freetogame.com/api/games';

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future _fetchUserData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Mengambil data user yang sedang login secara otomatis dari /api/user
      final user = await _authService.getCurrentUser();
      
      if (!mounted) return;
      setState(() {
        _userData = user;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future _handleLogout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRouting.login, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    // Mengambil nama dan email secara otomatis dari objek UserModel
    final String displayName = _userData?.name ?? 'Memuat Nama...';
    final String displayEmail = _userData?.email ?? 'Memuat Email...';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Tentang Pembuat', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: AppTheme.bgCard,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFEF4444)))
          : RefreshIndicator(
              color: const Color(0xFFEF4444),
              onRefresh: _fetchUserData,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // BAGIAN 1: DATA USER LOGIN OTOMATIS DARI /api/user
                  const Text(
                    'Akun yang Sedang Login',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCard,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: _errorMessage.isNotEmpty
                        ? Text('Gagal memuat data user: $_errorMessage', style: const TextStyle(color: Colors.redAccent))
                        : Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444).withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.person, color: Color(0xFFEF4444), size: 24),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayName,
                                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      displayEmail,
                                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 24),

                  // BAGIAN 2: IDENTITAS SISWA PEMBUAT APLIKASI
                  const Text(
                    'Identitas Pembuat Aplikasi',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCard,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Column(
                      children: [
                        _buildInfoRow('Nama Pembuat', creatorName),
                        const Divider(color: AppTheme.borderSubtle, height: 20),
                        _buildInfoRow('Kelas', creatorClass),
                        const Divider(color: AppTheme.borderSubtle, height: 20),
                        _buildInfoRow('No. Absen', creatorAbsen),
                        const Divider(color: AppTheme.borderSubtle, height: 20),
                        _buildInfoRow('URL Public API', publicApiUrl),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),

                  // BAGIAN 3: TOMBOL LOGOUT
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: _handleLogout,
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Logout / Keluar Akun', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13.5)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
        ),
      ],
    );
  }
}