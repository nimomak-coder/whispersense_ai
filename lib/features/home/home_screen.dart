import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/advice_model.dart';
import '../../providers/copilot_provider.dart';
import '../localization/app_strings.dart';
import '../settings/settings_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _formatTimer(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Color _levelColor(WarningLevel level) {
    switch (level) {
      case WarningLevel.critical:
        return AppTheme.levelCritical;
      case WarningLevel.high:
        return AppTheme.levelHigh;
      case WarningLevel.caution:
        return AppTheme.levelCaution;
      case WarningLevel.info:
        return AppTheme.levelSafe;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(copilotProvider);
    final ctrl = ref.read(copilotProvider.notifier);
    final lang = state.languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.t(lang, 'app_title'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            Text(
              AppStrings.t(lang, 'subtitle'),
              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
            ),
          ],
        ),
        actions: [
          DropdownButton<String>(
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
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              // Context selection pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _ModeChip(
                      label: AppStrings.t(lang, 'mode_negotiation'),
                      icon: Icons.forum_outlined,
                      selected: state.selectedMode == CopilotMode.negotiation,
                      onTap: () => ctrl.setMode(CopilotMode.negotiation),
                    ),
                    const SizedBox(width: 8),
                    _ModeChip(
                      label: AppStrings.t(lang, 'mode_scam'),
                      icon: Icons.shield_outlined,
                      selected: state.selectedMode == CopilotMode.scamAlert,
                      onTap: () => ctrl.setMode(CopilotMode.scamAlert),
                    ),
                    const SizedBox(width: 8),
                    _ModeChip(
                      label: AppStrings.t(lang, 'mode_camera'),
                      icon: Icons.center_focus_strong_outlined,
                      selected: state.selectedMode == CopilotMode.scanSituation,
                      onTap: () => ctrl.setMode(CopilotMode.scanSituation),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Glowing Start/Stop Live Co-Pilot button
              GestureDetector(
                onTap: () =>
                    state.isActive ? ctrl.stopSession() : ctrl.startSession(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  width: 152,
                  height: 152,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: state.isActive
                          ? [AppTheme.levelCritical, const Color(0xFF991B1B)]
                          : [AppTheme.accentCyan, AppTheme.accentIndigo],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (state.isActive
                                ? AppTheme.levelCritical
                                : AppTheme.accentCyan)
                            .withValues(alpha: 0.45),
                        blurRadius: 32,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          state.isActive ? Icons.stop_rounded : Icons.mic_rounded,
                          size: 36,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.t(
                            lang,
                            state.isActive ? 'stop_copilot' : 'start_copilot',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Status & timer row
              Wrap(
                spacing: 12,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _StatusBadge(
                    icon: state.micActive ? Icons.mic : Icons.mic_off,
                    label: AppStrings.t(lang, state.micActive ? 'mic_on' : 'mic_off'),
                    active: state.micActive,
                  ),
                  _StatusBadge(
                    icon: state.cameraActive ? Icons.videocam : Icons.videocam_off,
                    label:
                        AppStrings.t(lang, state.cameraActive ? 'cam_on' : 'cam_off'),
                    active: state.cameraActive,
                  ),
                  _StatusBadge(
                    icon: Icons.timer_outlined,
                    label: _formatTimer(state.elapsedSeconds),
                    active: state.isActive,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Quick toggles
              Row(
                children: [
                  Expanded(
                    child: SwitchListTile.adaptive(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      title: Text(AppStrings.t(lang, 'whisper_mode'),
                          style: const TextStyle(fontSize: 13)),
                      value: state.whisperMode,
                      onChanged: ctrl.toggleWhisper,
                    ),
                  ),
                  Expanded(
                    child: SwitchListTile.adaptive(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      title: Text(AppStrings.t(lang, 'haptic_alerts'),
                          style: const TextStyle(fontSize: 13)),
                      value: state.hapticEnabled,
                      onChanged: ctrl.toggleHaptic,
                    ),
                  ),
                ],
              ),

              if (state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    state.errorMessage!,
                    style: const TextStyle(
                      color: AppTheme.levelCaution,
                      fontSize: 12,
                    ),
                  ),
                ),

              // Live advice section
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Row(
                  children: [
                    Text(
                      AppStrings.t(lang, 'live_advice'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (state.isAnalyzing) ...[
                      const SizedBox(width: 8),
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: state.advice.isEmpty
                    ? Center(
                        child: Text(
                          AppStrings.t(lang, 'no_advice_yet'),
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.separated(
                        itemCount: state.advice.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final item = state.advice[i];
                          final color = _levelColor(item.level);
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.bgCard,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: color.withValues(alpha: 0.6),
                                width: 1.3,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      item.level.apiValue.toUpperCase(),
                                      style: TextStyle(
                                        color: color,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      DateFormat('HH:mm:ss')
                                          .format(item.timestamp),
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.text,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (item.isUncertain) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    AppStrings.t(lang, 'uncertain'),
                                    style: const TextStyle(
                                      color: AppTheme.levelCaution,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      selected: selected,
      selectedColor: AppTheme.accentCyan.withValues(alpha: 0.25),
      onSelected: (_) => onTap(),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    required this.active,
  });

  final IconData icon;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppTheme.accentCyan : AppTheme.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }
}
