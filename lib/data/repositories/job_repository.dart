import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/logging/app_logger.dart';
import '../../domain/models/job_listing.dart';

/// İlanları yalnızca canlı Supabase İlan DB'sinden (DB1) çeker; hazır yedek veri kullanmaz.
class JobRepository {
  JobRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<JobListing>> fetchJobs({
    int page = 0,
    int pageSize = AppConfig.pageSize,
  }) async {
    if (!AppConfig.isJobsDbConfigured) {
      AppLogger.warn('JobRepository', 'fetchJobs', 'İlan veritabanı yapılandırılmamış');
      return const [];
    }

    final from = page * pageSize;
    final to = from + pageSize - 1;
    final uri = Uri.parse(
      '${AppConfig.jobsSupabaseUrl}/rest/v1/job_listings?is_active=eq.true&order=application_end.asc',
    );

    final resp = await _client.get(
      uri,
      headers: {
        'apikey': AppConfig.jobsSupabaseAnonKey,
        'Range': '$from-$to',
      },
    ).timeout(const Duration(seconds: 12));

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      final list = jsonDecode(resp.body) as List<dynamic>;
      final jobs = list
          .map((e) => JobListing.fromJson(e as Map<String, dynamic>))
          .toList();
      AppLogger.success('JobRepository', 'fetchJobs', '${jobs.length} canlı ilan DB1 üzerinden çekildi');
      return jobs;
    }

    throw Exception('Canlı ilanlar alınamadı (HTTP ${resp.statusCode})');
  }

  void dispose() {
    _client.close();
  }
}
