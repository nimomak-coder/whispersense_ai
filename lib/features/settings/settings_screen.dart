import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/copilot_provider.dart';
import '../localization/app_strings.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(copilotProvider);
    final ctrl = ref.read(copilotProvider.notifier);
    final lang = state.languageCode;
    final usage = state.usage;

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.t(lang, 'settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(AppStrings.t(lang, 'language')),
            trailing: DropdownButton<String>(
              value: lang,
              underline: const SizedBox.shrink(),
              dropdownColor: AppTheme.bgCard,
              items: AppStrings.languageNames.entries
                  .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                  .toList(),
              onChanged: (v) {
                if (v != null) ctrl.setLanguage(v);
              },
            ),
          ),
          SwitchListTile.adaptive(
            secondary: const Icon(Icons.volume_down_outlined),
            title: Text(AppStrings.t(lang, 'whisper_mode')),
            value: state.whisperMode,
            onChanged: ctrl.toggleWhisper,
          ),
          SwitchListTile.adaptive(
            secondary: const Icon(Icons.vibration),
            title: Text(AppStrings.t(lang, 'haptic_alerts')),
            value: state.hapticEnabled,
            onChanged: ctrl.toggleHaptic,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.bar_chart_outlined),
            title: Text(AppStrings.t(lang, 'daily_usage')),
            subtitle: Text(
              usage == null
                  ? AppStrings.t(lang, 'free_limit_note')
                  : '${usage.sessionsUsed}/${usage.sessionsLimit + usage.bonusSessions} sessions • ${usage.secondsUsed}s/${usage.secondsLimit}s',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.workspace_premium_outlined),
            title: Text(AppStrings.t(lang, 'subscription')),
            subtitle: Text(usage?.isPremium == true
                ? 'Premium Active'
                : AppStrings.t(lang, 'upgrade_premium')),
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: Text(AppStrings.t(lang, 'restore_purchases')),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Configure store product IDs to restore purchases.'),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.gavel_outlined),
            title: Text(AppStrings.t(lang, 'legal_disclaimer')),
            subtitle: Text(AppStrings.t(lang, 'disclaimer')),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppTheme.levelCritical),
            title: Text(
              AppStrings.t(lang, 'delete_data'),
              style: const TextStyle(color: AppTheme.levelCritical),
            ),
            onTap: () async {
              await ctrl.deleteLocalData();
              if (context.mounted) {
                Navigator.of(context).popUntil((r) => r.isFirst);
              }
            },
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('App Version'),
            subtitle: Text(AppConfig.appVersion),
          ),
        ],
      ),
    );
  }
}
