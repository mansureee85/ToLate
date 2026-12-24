import 'package:flutter/material.dart';
import 'app/app.dart';
import 'app/routes/app_routes.dart';
import 'core/config/app_config_notifier.dart';
import 'core/services/dynamic_ai_rules_service.dart';
import 'data/repositories/finance_repository_impl.dart';

/// Embeds the complete Paribarik Khoroch app directly inside ToLate's
/// "খরচ হিসাব" tab with all 400+ files, screens, voice parsers,
/// receipt/statement AI, charts, PDF/Excel reports, wallets, credit cards & loans.
class ParibarikKhorochEmbeddedHost extends StatefulWidget {
  const ParibarikKhorochEmbeddedHost({super.key});

  @override
  State<ParibarikKhorochEmbeddedHost> createState() => _ParibarikKhorochEmbeddedHostState();
}

class _ParibarikKhorochEmbeddedHostState extends State<ParibarikKhorochEmbeddedHost> {
  late final FinanceRepositoryImpl _repository;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _repository = FinanceRepositoryImpl();
    _initModule();
  }

  Future<void> _initModule() async {
    try {
      await _repository.init();
    } catch (_) {}
    try {
      await AppConfigNotifier.instance.init();
    } catch (_) {}
    try {
      await DynamicAiRulesService.instance.init();
    } catch (_) {}
    if (mounted) {
      setState(() => _initialized = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return ParibarikKhorochApp(
      repository: _repository,
      initialRoute: AppRoutes.home,
    );
  }
}
