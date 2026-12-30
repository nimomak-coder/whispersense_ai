import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/copilot_provider.dart';
import '../localization/app_strings.dart';

class ConsentScreen extends ConsumerWidget {
  const ConsentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(copilotProvider);
    final ctrl = ref.read(copilotProvider.notifier);
    final lang = state.languageCode;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.t(lang, 'app_title'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  DropdownButton<String>(
                    value: lang,
                    underline: const SizedBox.shrink(),
                    dropdownColor: AppTheme.bgCard,
                    items: AppStrings.languageNames.entries
                        .map((e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) ctrl.setLanguage(v);
                    },
                  ),
                ],
              ),
              const Spacer(),
              const Icon(
                Icons.shield_outlined,
                size: 64,
                color: AppTheme.accentCyan,
              ),
              const SizedBox(height: 20),
              Text(
                AppStrings.t(lang, 'consent_title'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.bgCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.accentCyan.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  AppStrings.t(lang, 'disclaimer'),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Audio and video are processed transiently via encrypted HTTPS to Google AI infrastructure. Nothing is intentionally recorded or stored by this app.',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.accentCyan,
                  foregroundColor: AppTheme.bgPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: ctrl.acceptConsent,
                child: Text(
                  AppStrings.t(lang, 'consent_agree'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
