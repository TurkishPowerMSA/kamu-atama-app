import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/logging/app_logger.dart';
import '../../data/repositories/job_repository.dart';
import '../../data/services/local_storage_service.dart';
import '../../data/services/supabase_auth_service.dart';
import '../../domain/models/job_listing.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/use_cases/eligibility_matcher.dart';

/// Uygulamanın tek merkezi durum yöneticisi (Web, Android, iOS ortak controller + Auth).
class AppController extends ChangeNotifier {
  AppController(
    this._storage,
    this._jobRepository, [
    SupabaseAuthService? authService,
  ]) : _authService = authService ?? SupabaseAuthService();

  final LocalStorageService _storage;
  final JobRepository _jobRepository;
  final SupabaseAuthService _authService;

  AuthSession? _session;
  AuthSession? get session => _session;
  bool get isSignedIn => _session != null;

  UserProfile _profile = const UserProfile();
  UserProfile get profile => _profile;

  List<JobListing> _jobs = const [];
  List<JobListing> get jobs => _jobs;

  List<MatchResult> _matchResults = const [];
  List<MatchResult> get matchResults => _matchResults;

  Map<String, SavedJobStatus> _savedJobs = {};
  Map<String, SavedJobStatus> get savedJobs => _savedJobs;

  List<String> _filterAlerts = const [];
  List<String> get filterAlerts => _filterAlerts;

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _currentTab = kIsWeb ? 1 : 0;
  int get currentTab => _currentTab;

  void setTab(int index) {
    if (_currentTab == index) return;
    _currentTab = index;
    notifyListeners();
  }

  Future<void> init() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _storage.loadProfile(),
        _storage.loadSavedJobs(),
        _storage.loadThemeMode(),
        _storage.loadFilterAlerts(),
        _jobRepository.fetchJobs(),
        _authService.restoreSession(),
      ]);

      _profile = results[0] as UserProfile;
      if (kIsWeb && !_profile.onboardingDone) {
        _profile = _profile.copyWith(onboardingDone: true);
      }
      _savedJobs = results[1] as Map<String, SavedJobStatus>;
      _themeMode = _parseThemeMode(results[2] as String);
      _filterAlerts = results[3] as List<String>;
      _jobs = results[4] as List<JobListing>;
      _session = results[5] as AuthSession?;

      if (_session != null) {
        final remote = await _authService.fetchRemoteProfile(_session!);
        if (remote != null) {
          _profile = remote;
          await _storage.saveProfile(remote);
        }
      }

      _recomputeMatches();
      AppLogger.success('AppController', 'init', '${_jobs.length} ilan ile başlatıldı');
    } catch (e, st) {
      _errorMessage = 'Veriler yüklenirken bir sorun oluştu.';
      AppLogger.error('AppController', 'init', 'Başlatma hatası', e, st);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signInWithGoogle() async {
    await _authService.launchGoogleSignIn();
  }

  Future<void> signIn(String email, String password) async {
    _session = await _authService.signIn(email, password);
    final remote = await _authService.fetchRemoteProfile(_session!);
    if (remote != null) {
      _profile = remote;
      await _storage.saveProfile(remote);
    } else {
      await _authService.syncRemoteProfile(_session!, _profile);
    }
    _recomputeMatches();
    notifyListeners();
  }

  Future<void> signUp(String email, String password) async {
    _session = await _authService.signUp(email, password);
    await _authService.syncRemoteProfile(_session!, _profile);
    notifyListeners();
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _session = null;
    if (_currentTab > 3) _currentTab = kIsWeb ? 1 : 0;
    notifyListeners();
  }

  Future<void> adminSaveJob(Map<String, dynamic> payload) async {
    if (_session == null || !_session!.isAdmin) {
      throw Exception('Bu işlem için Yönetici yetkisi gerekiyor.');
    }
    await _authService.adminUpsertJob(_session!, payload);
    await refreshJobs();
  }

  Future<void> adminDeleteJob(String jobId) async {
    if (_session == null || !_session!.isAdmin) {
      throw Exception('Bu işlem için Yönetici yetkisi gerekiyor.');
    }
    await _authService.adminDeleteJob(_session!, jobId);
    await refreshJobs();
  }

  Future<void> completeOnboarding({required int targetTab}) async {
    _currentTab = targetTab;
    final updated = _profile.copyWith(onboardingDone: true);
    _profile = updated;
    notifyListeners();
    await _storage.saveProfile(updated);
    if (_session != null) {
      await _authService.syncRemoteProfile(_session!, updated);
    }
  }

  Future<void> refreshJobs() async {
    try {
      _jobs = await _jobRepository.fetchJobs();
      _recomputeMatches();
      _errorMessage = null;
      notifyListeners();
    } catch (e, st) {
      _errorMessage = 'İlanlar yenilenemedi.';
      AppLogger.error('AppController', 'refreshJobs', 'Yenileme hatası', e, st);
      notifyListeners();
    }
  }

  Future<void> updateProfile(UserProfile updated) async {
    final withFlag = updated.copyWith(onboardingDone: true);
    _profile = withFlag;
    _recomputeMatches();
    notifyListeners();
    await _storage.saveProfile(withFlag);
    if (_session != null) {
      await _authService.syncRemoteProfile(_session!, withFlag);
    }
  }

  Future<void> toggleSaveJob(String jobId) async {
    final next = Map<String, SavedJobStatus>.from(_savedJobs);
    final removed = next.containsKey(jobId);
    if (removed) {
      next.remove(jobId);
    } else {
      next[jobId] = SavedJobStatus.saved;
    }
    _savedJobs = next;
    notifyListeners();
    await _storage.saveSavedJobs(next);
    if (_session != null) {
      await _authService.syncSavedJob(_session!, jobId, removed ? null : SavedJobStatus.saved);
    }
  }

  Future<void> updateSavedStatus(String jobId, SavedJobStatus status) async {
    final next = Map<String, SavedJobStatus>.from(_savedJobs);
    next[jobId] = status;
    _savedJobs = next;
    notifyListeners();
    await _storage.saveSavedJobs(next);
    if (_session != null) {
      await _authService.syncSavedJob(_session!, jobId, status);
    }
  }

  Future<void> addFilterAlert(String label) async {
    if (_filterAlerts.contains(label)) return;
    _filterAlerts = [..._filterAlerts, label];
    notifyListeners();
    await _storage.saveFilterAlerts(_filterAlerts);
    AppLogger.success('AppController', 'addFilterAlert', 'Filtre alarmı eklendi: $label');
  }

  Future<void> removeFilterAlert(String label) async {
    _filterAlerts = _filterAlerts.where((e) => e != label).toList();
    notifyListeners();
    await _storage.saveFilterAlerts(_filterAlerts);
  }

  Future<void> toggleDarkMode(Brightness currentBrightness) async {
    final next = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    _themeMode = next;
    notifyListeners();
    await _storage.saveThemeMode(next.name);
  }

  void _recomputeMatches() {
    _matchResults =
        _jobs.map((job) => EligibilityMatcher.evaluate(_profile, job)).toList();
  }

  ThemeMode _parseThemeMode(String raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  @override
  void dispose() {
    _jobRepository.dispose();
    _authService.dispose();
    super.dispose();
  }
}
