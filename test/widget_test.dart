import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kamu_atama_app/data/repositories/job_repository.dart';
import 'package:kamu_atama_app/data/services/local_storage_service.dart';
import 'package:kamu_atama_app/main.dart';
import 'package:kamu_atama_app/ui/core/app_state.dart';

void main() {
  testWidgets('KamuAtamaApp shows onboarding then live DB state', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final mockHttp = MockClient((req) async {
      if (req.url.path.contains('/rest/v1/job_listings')) {
        return http.Response(jsonEncode([]), 200);
      }
      return http.Response('{}', 200);
    });
    final controller = AppController(
      LocalStorageService(),
      JobRepository(client: mockHttp),
    );
    await tester.runAsync(() => controller.init());

    await tester.pumpWidget(KamuAtamaApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Atla'), findsOneWidget);
    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();

    expect(find.text('Sana Özel İlanlar'), findsOneWidget);
    expect(find.text('Toplam 0 aktif ilan'), findsOneWidget);

    await tester.tap(find.text('İlanlar'));
    await tester.pumpAndSettle();

    expect(find.text('Henüz aktif ilan bulunmuyor.'), findsOneWidget);
  });
}
