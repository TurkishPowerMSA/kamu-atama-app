import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/logging/app_logger.dart';
import '../../domain/models/job_listing.dart';
import '../services/sample_jobs_data.dart';

/// İlanları Supabase REST API'den sayfalı çeker; yapılandırılmamışsa demo veriye düşer.
class JobRepository {
  JobRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<JobListing>> fetchJobs({
    int page = 0,
    int pageSize = AppConfig.pageSize,
  }) async {
    if (!AppConfig.isSupabaseConfigured) {
      AppLogger.warn('JobRepository', 'fetchJobs', 'Supabase env yok, örnek ilanlar yükleniyor');
      return buildSampleJobs();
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
            .map((e) => JobListing.fromSupabase(e as Map<String, dynamic>))
            .toList();
        AppLogger.success('JobRepository', 'fetchJobs', '${jobs.length} ilan çekildi (sayfa $page)');
        return jobs;
      }

      AppLogger.warn('JobRepository', 'fetchJobs', 'HTTP ${resp.statusCode}, örnek veriye dönüldü');
      return buildSampleJobs();
    } catch (e, st) {
      AppLogger.error('JobRepository', 'fetchJobs', 'Ağ hatası, örnek veriye dönüldü', e, st);
      return buildSampleJobs();
    }
  }

  void dispose() {
    _client.close();
  }
}
