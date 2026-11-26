class ApiConstant {
  // Pakai 'http://10.0.2.2:8000/api' jika run di Android Emulator
  // Pakai 'http://127.0.0.1:8000/api' jika run di Chrome / Windows Desktop
  static const String baseUrl = 'http://10.134.151.212:8000/api';

  // Laravel Sanctum Auth
  static const String register = '$baseUrl/register';
  static const String login = '$baseUrl/login';
  static const String user = '$baseUrl/user';
  static const String logout = '$baseUrl/logout';

  // CRUD Master & Child
  static const String genres = '$baseUrl/genres';
  static const String gameLibraries = '$baseUrl/game-libraries';

  // Public API FreeToGame (PC)
  static const String freeToGamePc =
      'https://www.freetogame.com/api/games?platform=pc';
}