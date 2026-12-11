import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_file/open_file.dart';
import 'core/theme/app_theme.dart';
import 'core/routing/app_router.dart';
import 'core/database/database_helper.dart';
import 'core/widgets/app_lock_screen.dart';
import 'core/widgets/banner_ad_widget.dart';
import 'core/services/ad_service.dart';
import 'core/services/purchase_service.dart';

import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await DatabaseHelper.instance.database;
  await PurchaseService.instance.initialize();
  await AdService.instance.initialize();
  runApp(const ProviderScope(child: ScanProApp()));
}

class ScanProApp extends StatefulWidget {
  const ScanProApp({super.key});

  @override
  State<ScanProApp> createState() => _ScanProAppState();
}

class _ScanProAppState extends State<ScanProApp> with WidgetsBindingObserver {
  static const platform = MethodChannel('app.channel.shared.data');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _getSharedData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _getSharedData();
      AdService.instance.showInterstitialAd();
    }
  }

  Future<void> _getSharedData() async {
    try {
      final String? sharedData = await platform.invokeMethod('getSharedData');
      if (sharedData != null && sharedData.isNotEmpty) {
        if (sharedData.toLowerCase().endsWith('.pdf')) {
          AppRouter.router.push('/pdf_viewer', extra: sharedData);
        } else if (sharedData.toLowerCase().endsWith('.docx') || sharedData.toLowerCase().endsWith('.doc')) {
          AppRouter.router.push('/docx_viewer', extra: sharedData);
        }
      }
    } on PlatformException catch (e) {
      debugPrint("Failed to get shared data: '${e.message}'.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'PDF Master: Scan, Edit & Merge',
      theme: AppTheme.lightTheme,
      routerConfig: AppRouter.router,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return AppLockScreen(
          child: Column(
            children: [
              Expanded(child: child!),
              const Material(
                color: Colors.transparent,
                child: SafeArea(
                  top: false,
                  child: BannerAdWidget(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
