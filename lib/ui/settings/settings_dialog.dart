import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants.dart';
import '../../core/design_tokens.dart';
import '../../data/settings_repository.dart';
import '../../l10n/strings.dart';
import '../../models/app_settings.dart';
import '../../services/analytics_service.dart';
import '../../services/download_manager.dart';
import '../../services/notification_permission_service.dart';
import '../dialogs/about_dialog.dart';
import '../dialogs/queue_scheduler_dialog.dart';
import 'budget_screen.dart';
import 'keep_alive_screen.dart';

enum _Section {
  downloads(Icons.download_outlined, 'Downloads', 'التنزيلات'),
  network(Icons.network_check, 'Network and connections', 'الشبكة والاتصالات'),
  storage(Icons.folder_outlined, 'Storage', 'التخزين'),
  schedule(Icons.schedule, 'Scheduling', 'الجدولة'),
  budget(Icons.data_usage, 'Data budget', 'ميزانية البيانات'),
  notifications(Icons.notifications_outlined, 'Notifications', 'الإشعارات'),
  background(Icons.battery_std, 'Background downloads', 'التنزيل في الخلفية'),
  appearance(Icons.brightness_6_outlined, 'Appearance', 'المظهر'),
  language(Icons.language, 'Language', 'اللغة'),
  privacy(Icons.privacy_tip_outlined, 'Privacy', 'الخصوصية'),
  diagnostics(Icons.monitor_heart_outlined, 'Diagnostics', 'التشخيص'),
  about(Icons.info_outline, 'About NetGet', 'عن NetGet');

  const _Section(this.icon, this.english, this.arabic);
  final IconData icon;
  final String english;
  final String arabic;
}

/// Settings routes share one repository and apply runtime changes immediately.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settingsRepository,
    required this.themeModeNotifier,
    this.manager,
    this.onLanguageChanged,
  });

  final SettingsRepository settingsRepository;
  final ValueNotifier<ThemeMode> themeModeNotifier;
  final DownloadManager? manager;
  final ValueChanged<String>? onLanguageChanged;

  static Future<void> show(
    BuildContext context, {
    SettingsRepository? settingsRepository,
    required ValueNotifier<ThemeMode> themeModeNotifier,
    DownloadManager? manager,
    ValueChanged<String>? onLanguageChanged,
  }) {
    AnalyticsService.screenView('settings');
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          settingsRepository: settingsRepository ?? SettingsRepository(),
          themeModeNotifier: themeModeNotifier,
          manager: manager,
          onLanguageChanged: onLanguageChanged,
        ),
      ),
    );
  }

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppSettings? _settings;
  _Section? _section;

  bool get _arabic => Directionality.of(context) == TextDirection.rtl;
  String _label(String english, String arabic) => _arabic ? arabic : english;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await widget.settingsRepository.load();
    if (mounted) setState(() => _settings = settings);
  }

  Future<void> _update(AppSettings value) async {
    setState(() => _settings = value);
    await widget.settingsRepository.save(value);
    widget.manager?.updateSettings(value);
  }

  Future<void> _open(_Section section) async {
    final manager = widget.manager;
    switch (section) {
      case _Section.budget:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DataBudgetScreen(
              manager: manager,
              settingsRepository: widget.settingsRepository,
            ),
          ),
        );
        await _load();
      case _Section.background:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const KeepAliveScreen()),
        );
      case _Section.about:
        await showNetGetAboutDialog(context);
      default:
        setState(() => _section = section);
    }
  }

  @override
  Widget build(BuildContext context) {
    final section = _section;
    final settings = _settings;
    return PopScope<void>(
      canPop: section == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _section != null) setState(() => _section = null);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: section == null
              ? null
              : BackButton(onPressed: () => setState(() => _section = null)),
          title: Text(
            section == null
                ? context.strings.settings
                : _label(section.english, section.arabic),
          ),
        ),
        body: SafeArea(
          top: false,
          child: settings == null
              ? const Center(child: CircularProgressIndicator())
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView(
                      key: ValueKey(section),
                      padding: const EdgeInsets.symmetric(
                        horizontal: ThreadTokens.space12,
                        vertical: ThreadTokens.space8,
                      ),
                      children: section == null
                          ? [
                              for (final item in _Section.values)
                                ListTile(
                                  leading: Icon(item.icon),
                                  title: Text(
                                    _label(item.english, item.arabic),
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => _open(item),
                                ),
                            ]
                          : _contents(section, settings),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  List<Widget> _contents(_Section section, AppSettings settings) {
    final strings = context.strings;
    final manager = widget.manager;
    switch (section) {
      case _Section.downloads:
        return [
          _choice<int>(
            strings.maxConcurrentDownloads,
            settings.maxConcurrent,
            [for (var i = 1; i <= 8; i++) i],
            (value) => '$value',
            (value) => _update(settings.copyWith(maxConcurrent: value)),
          ),
          SwitchListTile(
            title: Text(
              _label(
                'Resume interrupted downloads',
                'استئناف التنزيلات المنقطعة',
              ),
            ),
            subtitle: Text(
              _label(
                'Resume when NetGet opens again',
                'استأنف عند فتح التطبيق مجدداً',
              ),
            ),
            value: settings.autoResumeInterrupted,
            onChanged: (value) =>
                _update(settings.copyWith(autoResumeInterrupted: value)),
          ),
        ];
      case _Section.network:
        return [
          SwitchListTile(
            title: Text(strings.downloadOverWifiOnly),
            value: settings.wifiOnly,
            onChanged: (value) => _update(settings.copyWith(wifiOnly: value)),
          ),
          _choice<int>(
            strings.connectionsPerDownload,
            settings.connectionsPerDownload,
            [for (var i = 1; i <= NetGetConstants.maxConnections; i++) i],
            (value) => '$value',
            (value) =>
                _update(settings.copyWith(connectionsPerDownload: value)),
          ),
          _choice<int>(
            _label('Automatic retries', 'محاولات الإعادة التلقائية'),
            settings.retryLimit,
            [for (var i = 0; i <= 8; i++) i],
            (value) => '$value',
            (value) => _update(settings.copyWith(retryLimit: value)),
          ),
          _choice<SpeedMode>(
            strings.speedLimiter,
            settings.speedMode,
            SpeedMode.values,
            (value) => value == SpeedMode.unlimited
                ? strings.unlimited
                : '${value.bytesPerSec ~/ 1024} KB/s',
            (value) => _update(settings.copyWith(speedMode: value)),
          ),
        ];
      case _Section.storage:
        return [
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(
              _label('NetGet download folder', 'مجلد تنزيلات NetGet'),
            ),
            subtitle: Text(
              _label(
                'Finished files stay in NetGet storage. Open a file menu to save a copy to another folder.',
                'تبقى الملفات المكتملة في مساحة NetGet. افتح قائمة الملف لحفظ نسخة في مجلد آخر.',
              ),
            ),
          ),
        ];
      case _Section.schedule:
        return [
          ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(strings.queueScheduler),
            subtitle: Text(
              _label(
                'Set the start and stop times for a queue.',
                'حدّد وقت بدء قائمة الانتظار ووقت إيقافها.',
              ),
            ),
            onTap: manager == null
                ? null
                : () => showQueueSchedulerDialog(context, manager),
          ),
        ];
      case _Section.notifications:
        return [
          SwitchListTile(
            title: Text(strings.completionSoundEffects),
            value: settings.soundsEnabled,
            onChanged: (value) =>
                _update(settings.copyWith(soundsEnabled: value)),
          ),
          ListTile(
            title: Text(
              _label(
                'Android notification settings',
                'إعدادات إشعارات أندرويد',
              ),
            ),
            onTap: NotificationPermissionService().openSettings,
          ),
        ];
      case _Section.appearance:
        return [
          _choice<ThemeMode>(
            strings.theme,
            settings.themeMode,
            ThemeMode.values,
            (value) => switch (value) {
              ThemeMode.system => strings.systemTheme,
              ThemeMode.light => strings.lightTheme,
              ThemeMode.dark => strings.darkTheme,
            },
            (value) {
              widget.themeModeNotifier.value = value;
              _update(settings.copyWith(themeMode: value));
            },
          ),
        ];
      case _Section.language:
        return [
          _choice<String>(
            _label('App language', 'لغة التطبيق'),
            settings.language,
            const ['system', 'en', 'ar'],
            (value) => switch (value) {
              'ar' => 'العربية',
              'en' => 'English',
              _ => strings.systemTheme,
            },
            (value) {
              _update(settings.copyWith(language: value));
              widget.onLanguageChanged?.call(value);
              AnalyticsService.trackSettingChanged(
                settingName: 'language',
                settingValue: value,
              );
            },
          ),
        ];
      case _Section.privacy:
        return [
          SwitchListTile(
            title: Text(
              _label('Optional usage analytics', 'إحصاءات استخدام اختيارية'),
            ),
            subtitle: Text(
              _label(
                'Sends usage, performance, and diagnostic events to AlmHdy Analytics using generated installation and session IDs. Download links and filenames are excluded.',
                'يرسل أحداث الاستخدام والأداء والتشخيص إلى خدمة AlmHdy Analytics مع معرّفات للتثبيت والجلسة. لا تُرسل روابط التنزيل أو أسماء الملفات.',
              ),
            ),
            value: settings.analyticsEnabled,
            onChanged: (value) async {
              await _update(settings.copyWith(analyticsEnabled: value));
              await AnalyticsService.setEnabled(value);
            },
          ),
          if (manager != null)
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(_label('Privacy policy', 'سياسة الخصوصية')),
              onTap: () => manager.openInBrowser(
                'https://almhdy24.com/products/netget/privacy.html',
              ),
            ),
        ];
      case _Section.diagnostics:
        return [
          if (manager != null)
            ListenableBuilder(
              listenable: manager,
              builder: (context, _) => ListTile(
                title: Text(_label('Transfer engine', 'محرك التنزيل')),
                subtitle: Text(
                  _label(
                    '${manager.activeTasks.length} active · ${manager.queuedCount} queued',
                    '${manager.activeTasks.length} نشطة · ${manager.queuedCount} في الانتظار',
                  ),
                ),
              ),
            ),
          ListTile(
            title: const Text('NetGet ${NetGetConstants.appVersion}'),
            subtitle: Text(
              _label('Copy version information', 'انسخ معلومات الإصدار'),
            ),
            onTap: () => Clipboard.setData(
              const ClipboardData(text: NetGetConstants.appVersion),
            ),
          ),
        ];
      default:
        return const [];
    }
  }

  Widget _choice<T>(
    String label,
    T value,
    List<T> choices,
    String Function(T) itemLabel,
    ValueChanged<T> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.all(ThreadTokens.space12),
      child: DropdownButtonFormField<T>(
        initialValue: choices.contains(value) ? value : choices.first,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final choice in choices)
            DropdownMenuItem<T>(value: choice, child: Text(itemLabel(choice))),
        ],
        onChanged: (value) {
          if (value != null) onChanged(value);
        },
      ),
    );
  }
}
