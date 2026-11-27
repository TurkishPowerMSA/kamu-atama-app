import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kamu_atama_app/data/repositories/job_repository.dart';
import 'package:kamu_atama_app/data/services/local_storage_service.dart';
import 'package:kamu_atama_app/main.dart';
import 'package:kamu_atama_app/ui/core/app_state.dart';

void main() {
  testWidgets('KamuAtamaApp shows onboarding then navigates tabs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = AppController(
      LocalStorageService(),
      JobRepository(),
    );
    await tester.runAsync(() => controller.init());

    await tester.pumpWidget(KamuAtamaApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Atla'), findsOneWidget);
    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();

    expect(find.text('Sana Özel İlanlar'), findsOneWidget);

    await tester.tap(find.text('İlanlar'));
    await tester.pumpAndSettle();

    expect(find.text('Tüm İlanlar'), findsOneWidget);
  });
}
