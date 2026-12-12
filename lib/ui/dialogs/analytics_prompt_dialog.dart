import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../data/settings_repository.dart';
import '../../services/analytics_service.dart';

Future<void> showFirstRunAnalyticsPrompt(
  BuildContext context,
  SettingsRepository repository,
) async {
  final settings = await repository.loadSettings();
  if (settings.analyticsPromptShown || !context.mounted) return;

  final theme = Theme.of(context);
  final isArabic = Directionality.of(context) == TextDirection.rtl;

  final choice = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          Icon(
            Icons.shield_outlined,
            color: theme.colorScheme.primary,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(isArabic ? 'الخصوصية والتحليلات' : 'Privacy & Telemetry'),
        ],
      ),
      content: Text(
        isArabic
            ? 'تساعد إحصاءات الاستخدام الاختيارية في تحسين ${NetGetConstants.appName} وإصلاح الأخطاء وسرعة التنزيل.\n\nتُربط مقاييس الأداء بمعرّف تثبيت يُنشأ على الجهاز. لا تُرسل روابط التنزيل أو أسماء الملفات أو مساراتها.'
            : 'Optional usage statistics help us improve ${NetGetConstants.appName} and fix download performance issues.\n\nMetrics use an installation ID generated on this device. Download links, filenames, and file paths are excluded.',
        style: const TextStyle(fontSize: 12.5),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(isArabic ? 'تعطيل' : 'No thanks'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            visualDensity: VisualDensity.compact,
            minimumSize: const Size(80, 32),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          child: Text(isArabic ? 'موافق وتفعيل' : 'Allow usage stats'),
        ),
      ],
    ),
  );

  final enabled = choice ?? false;
  final updated = settings.copyWith(
    analyticsPromptShown: true,
    analyticsEnabled: enabled,
  );
  await repository.saveSettings(updated);
  await AnalyticsService.setEnabled(enabled);
}
