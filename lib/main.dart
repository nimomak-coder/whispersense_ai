import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';
import 'features/localization/app_strings.dart';
import 'features/onboarding/consent_screen.dart';
import 'providers/copilot_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: WhisperSenseApp()));
}

class WhisperSenseApp extends ConsumerWidget {
  const WhisperSenseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(copilotProvider);
    final isRtl = AppStrings.isRtl(state.languageCode);

    return MaterialApp(
      title: 'WhisperSense AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      locale: Locale(state.languageCode),
      supportedLocales: const [
        Locale('en'),
        Locale('bn'),
        Locale('hi'),
        Locale('ar'),
        Locale('es'),
        Locale('fr'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: !state.initialized
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : state.consentAccepted
              ? const HomeScreen()
              : const ConsentScreen(),
    );
  }
}
