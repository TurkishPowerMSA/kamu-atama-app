import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/logging/app_logger.dart';
import '../../domain/models/job_listing.dart';
import '../services/sample_jobs_data.dart';

/// İlanları Supabase REST API'den çeker; yapılandırılmamışsa gömülü gerçek SBB snapshot'ına döner.
class JobRepository {
  JobRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<JobListing>> fetchJobs({
    int page = 0,
    int pageSize = 150,
  }) async {
    if (!AppConfig.isSupabaseConfigured) {
      return _loadBundledSnapshot();
    }

    final from = page * pageSize;
    final to = from + pageSize - 1;
    final uri = Uri.parse(
      '${AppConfig.supabaseUrl}/rest/v1/job_listings?is_active=eq.true&order=application_end.asc',
    );

    try {
      final resp = await _client.get(
        uri,
        headers: {
          'apikey': AppConfig.supabaseAnonKey,
          'Authorization': 'Bearer ${AppConfig.supabaseAnonKey}',
          'Range': '$from-$to',
        },
      ).timeout(const Duration(seconds: 12));

      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final list = jsonDecode(resp.body) as List<dynamic>;
        final jobs = list
            .map((e) => JobListing.fromJson(e as Map<String, dynamic>))
            .toList();
        if (jobs.isNotEmpty) {
          AppLogger.success('JobRepository', 'fetchJobs', '${jobs.length} ilan Supabase üzerinden çekildi');
          return jobs;
        }
        AppLogger.warn('JobRepository', 'fetchJobs', 'Supabase tablosu boş, yerel snapshot yükleniyor');
        return await _loadBundledSnapshot();
      }

      AppLogger.warn('JobRepository', 'fetchJobs', 'HTTP ${resp.statusCode}, yerel snapshot kullanılıyor');
      return await _loadBundledSnapshot();
    } catch (e, st) {
      AppLogger.error('JobRepository', 'fetchJobs', 'Ağ hatası, yerel snapshot kullanılıyor', e, st);
      return _loadBundledSnapshot();
    }
  }

  Future<List<JobListing>> _loadBundledSnapshot() async {
    try {
      final raw = await rootBundle.loadString('assets/data/jobs_snapshot.json');
      final list = jsonDecode(raw) as List<dynamic>;
      final jobs = list
          .map((e) => JobListing.fromJson(e as Map<String, dynamic>))
          .toList();
      if (jobs.isNotEmpty) {
        AppLogger.success('JobRepository', '_loadBundledSnapshot', '${jobs.length} gerçek SBB ilanı yüklendi');
        return jobs;
      }
    } catch (e) {
      AppLogger.warn('JobRepository', '_loadBundledSnapshot', 'Snapshot okunamadı, örnek veriye dönüldü: $e');
    }
    return buildSampleJobs();
  }

  void dispose() {
    _client.close();
  }
}
