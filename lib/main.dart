import 'package:material_ui/material_ui.dart';
import 'core/config/app_config.dart';
import 'data/repositories/job_repository.dart';
import 'data/services/local_storage_service.dart';
import 'ui/core/app_shell.dart';
import 'ui/core/app_state.dart';
import 'ui/core/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController(
    LocalStorageService(),
    JobRepository(),
  )..init();

  runApp(KamuAtamaApp(controller: controller));
}

class KamuAtamaApp extends StatefulWidget {
  const KamuAtamaApp({super.key, required this.controller});
  final AppController controller;

  @override
  State<KamuAtamaApp> createState() => _KamuAtamaAppState();
}

class _KamuAtamaAppState extends State<KamuAtamaApp> {
  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: widget.controller.themeMode,
          home: AppShell(controller: widget.controller),
        );
      },
    );
  }
}
