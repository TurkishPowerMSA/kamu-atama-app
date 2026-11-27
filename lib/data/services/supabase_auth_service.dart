import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/config/app_config.dart';
import '../../core/logging/app_logger.dart';
import '../../domain/models/user_profile.dart';

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.email,
    this.role = 'user',
  });

  final String accessToken;
  final String refreshToken;
  final String userId;
  final String email;
  final String role;

  bool get isAdmin => role == 'admin';

  AuthSession copyWith({String? role, String? accessToken, String? refreshToken}) {
    return AuthSession(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      userId: userId,
      email: email,
      role: role ?? this.role,
    );
  }
}

/// Web, Android ve iOS arasında tek kimlik ve Admin CRUD sağlayan hafif Supabase REST servisi.
class SupabaseAuthService {
  SupabaseAuthService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _tokenKey = 'sb_session_v1';

  Map<String, String> _headers([String? bearer]) => {
        'apikey': AppConfig.supabaseAnonKey,
        'Content-Type': 'application/json',
        if (bearer != null) 'Authorization': 'Bearer $bearer',
      };

  Future<AuthSession?> restoreSession() async {
    if (!AppConfig.isSupabaseConfigured) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_tokenKey);
      if (raw == null || raw.isEmpty) return null;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final refresh = (data['refreshToken'] as String?) ?? '';
      if (refresh.isEmpty) return null;
      return await _refreshSession(refresh);
    } catch (e) {
      AppLogger.warn('SupabaseAuth', 'restoreSession', 'Oturum yenilenemedi: $e');
      return null;
    }
  }

  Future<AuthSession> signIn(String email, String password) async {
    final uri = Uri.parse('${AppConfig.supabaseUrl}/auth/v1/token?grant_type=password');
    final resp = await _client
        .post(
          uri,
          headers: _headers(),
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 12));
    return _handleAuthResponse(resp);
  }

  Future<AuthSession> signUp(String email, String password) async {
    final uri = Uri.parse('${AppConfig.supabaseUrl}/auth/v1/signup');
    final resp = await _client
        .post(
          uri,
          headers: _headers(),
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 12));
    return _handleAuthResponse(resp);
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    AppLogger.success('SupabaseAuth', 'signOut', 'Oturum kapatıldı');
  }

  Future<AuthSession?> _refreshSession(String refreshToken) async {
    final uri = Uri.parse('${AppConfig.supabaseUrl}/auth/v1/token?grant_type=refresh_token');
    final resp = await _client
        .post(
          uri,
          headers: _headers(),
          body: jsonEncode({'refresh_token': refreshToken}),
        )
        .timeout(const Duration(seconds: 12));
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return _handleAuthResponse(resp);
    }
    return null;
  }

  Future<AuthSession> _handleAuthResponse(http.Response resp) async {
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      final msg = (body['error_description'] ?? body['msg'] ?? body['message'] ?? 'Giriş başarısız').toString();
      throw Exception(msg);
    }
    final accessToken = body['access_token'] as String?;
    final refreshToken = body['refresh_token'] as String?;
    final user = (body['user'] as Map<String, dynamic>?) ?? {};
    final userId = (user['id'] ?? '').toString();
    final email = (user['email'] ?? '').toString();

    if (accessToken == null || userId.isEmpty) {
      throw Exception('E-posta doğrulaması bekleniyor; gelen kutunu kontrol et.');
    }

    var session = AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken ?? '',
      userId: userId,
      email: email,
    );
    final role = await _fetchUserRole(session);
    session = session.copyWith(role: role);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _tokenKey,
      jsonEncode({
        'refreshToken': session.refreshToken,
        'userId': session.userId,
        'email': session.email,
      }),
    );
    AppLogger.success('SupabaseAuth', '_handleAuthResponse', 'Giriş başarılı (rol: $role)');
    return session;
  }

  Future<String> _fetchUserRole(AuthSession session) async {
    try {
      final uri = Uri.parse(
        '${AppConfig.supabaseUrl}/rest/v1/profiles?id=eq.${session.userId}&select=role',
      );
      final resp = await _client
          .get(uri, headers: _headers(session.accessToken))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final rows = jsonDecode(resp.body) as List<dynamic>;
        if (rows.isNotEmpty) {
          return (rows.first['role'] as String?) ?? 'user';
        }
      }
    } catch (_) {}
    return 'user';
  }

  Future<UserProfile?> fetchRemoteProfile(AuthSession session) async {
    try {
      final uri = Uri.parse(
        '${AppConfig.supabaseUrl}/rest/v1/profiles?id=eq.${session.userId}&select=*',
      );
      final resp = await _client
          .get(uri, headers: _headers(session.accessToken))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return null;
      final rows = jsonDecode(resp.body) as List<dynamic>;
      if (rows.isEmpty) return null;
      final r = rows.first as Map<String, dynamic>;
      final rawEdus = (r['education_levels'] as List?) ?? ['lise'];
      final rawScores = (r['kpss_scores'] as Map?) ?? {};
      return UserProfile(
        nickname: (r['nickname'] as String?) ?? 'Aday',
        heightCm: r['height_cm'] as int?,
        weightKg: r['weight_kg'] as int?,
        gender: CandidateGender.fromKey(r['gender'] as String?),
        cityCode: r['city_code'] as int?,
        educationLevels:
            rawEdus.map((e) => EducationLevel.fromKey(e.toString())).toList(),
        kpssScores: rawScores.map(
          (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
        ),
        driverLicenses: List<String>.from((r['driver_licenses'] as List?) ?? []),
        isDisabled: (r['is_disabled'] as bool?) ?? false,
        hasSecurityCard: (r['has_security_card'] as bool?) ?? false,
        isActiveStudent: (r['is_active_student'] as bool?) ?? false,
        sgkDays: (r['sgk_days'] as int?) ?? 0,
        certificates: List<String>.from((r['certificates'] as List?) ?? []),
        onboardingDone: (r['onboarding_done'] as bool?) ?? true,
      );
    } catch (e) {
      AppLogger.warn('SupabaseAuth', 'fetchRemoteProfile', 'Uzak profil çekilemedi: $e');
      return null;
    }
  }

  Future<void> syncRemoteProfile(AuthSession session, UserProfile p) async {
    try {
      final uri = Uri.parse(
        '${AppConfig.supabaseUrl}/rest/v1/profiles?id=eq.${session.userId}',
      );
      final payload = {
        'nickname': p.nickname,
        'height_cm': p.heightCm,
        'weight_kg': p.weightKg,
        'gender': p.gender.name,
        'city_code': p.cityCode,
        'education_levels': p.educationLevels.map((e) => e.dbKey).toList(),
        'kpss_scores': p.kpssScores,
        'driver_licenses': p.driverLicenses,
        'is_disabled': p.isDisabled,
        'has_security_card': p.hasSecurityCard,
        'is_active_student': p.isActiveStudent,
        'sgk_days': p.sgkDays,
        'certificates': p.certificates,
        'onboarding_done': p.onboardingDone,
        'updated_at': DateTime.now().toIso8601String(),
      };
      await _client
          .patch(uri, headers: _headers(session.accessToken), body: jsonEncode(payload))
          .timeout(const Duration(seconds: 10));
      AppLogger.success('SupabaseAuth', 'syncRemoteProfile', 'Profil buluta senkronlandı');
    } catch (e) {
      AppLogger.warn('SupabaseAuth', 'syncRemoteProfile', 'Profil senkron hatası: $e');
    }
  }

  Future<void> adminUpsertJob(AuthSession session, Map<String, dynamic> jobPayload) async {
    final isEdit = jobPayload['id'] != null && (jobPayload['id'] as String).length == 36;
    final uri = isEdit
        ? Uri.parse('${AppConfig.supabaseUrl}/rest/v1/job_listings?id=eq.${jobPayload['id']}')
        : Uri.parse('${AppConfig.supabaseUrl}/rest/v1/job_listings');
    final body = Map<String, dynamic>.from(jobPayload);
    if (!isEdit) body.remove('id');

    final resp = isEdit
        ? await _client.patch(uri, headers: _headers(session.accessToken), body: jsonEncode(body))
        : await _client.post(uri, headers: _headers(session.accessToken), body: jsonEncode(body));

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('İlan kaydedilemedi (${resp.statusCode}): ${resp.body}');
    }
    AppLogger.success('SupabaseAuth', 'adminUpsertJob', 'İlan admin tarafından kaydedildi');
  }

  Future<void> adminDeleteJob(AuthSession session, String jobId) async {
    final uri = Uri.parse('${AppConfig.supabaseUrl}/rest/v1/job_listings?id=eq.$jobId');
    final resp = await _client.delete(uri, headers: _headers(session.accessToken));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('İlan silinemedi (${resp.statusCode})');
    }
    AppLogger.success('SupabaseAuth', 'adminDeleteJob', 'İlan silindi: $jobId');
  }

  void dispose() => _client.close();
}
