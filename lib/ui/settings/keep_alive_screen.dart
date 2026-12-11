import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Screen explaining OEM battery optimization and providing direct deep links.
class KeepAliveScreen extends StatefulWidget {
  const KeepAliveScreen({super.key});

  @override
  State<KeepAliveScreen> createState() => _KeepAliveScreenState();
}

class _KeepAliveScreenState extends State<KeepAliveScreen> {
  static const MethodChannel _platform = MethodChannel(
    'com.elmahdi.netget/engine',
  );

  bool _loading = true;
  String _manufacturer = '';
  String _brand = '';
  String _model = '';
  bool _isBatteryOptimizationIgnored = false;

  @override
  void initState() {
    super.initState();
    _loadDeviceOemInfo();
  }

  Future<void> _loadDeviceOemInfo() async {
    try {
      final info = await _platform.invokeMapMethod<String, dynamic>(
        'getDeviceOemInfo',
      );
      if (info != null && mounted) {
        setState(() {
          _manufacturer = (info['manufacturer'] as String? ?? '').toLowerCase();
          _brand = (info['brand'] as String? ?? '').toLowerCase();
          _model = info['model'] as String? ?? '';
          _isBatteryOptimizationIgnored =
              info['isBatteryOptimizationIgnored'] as bool? ?? false;
          _loading = false;
        });
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _requestIgnoreBatteryOptimizations() async {
    try {
      await _platform.invokeMethod('requestIgnoreBatteryOptimizations');
      await Future<void>.delayed(const Duration(seconds: 1));
      await _loadDeviceOemInfo();
    } catch (_) {}
  }

  Future<void> _openOemBatterySettings() async {
    try {
      await _platform.invokeMethod('openOemBatterySettings');
    } catch (_) {}
  }

  String _getOemDisplayName() {
    if (_manufacturer.contains('transsion') ||
        _manufacturer.contains('tecno') ||
        _brand.contains('tecno')) {
      return 'Tecno';
    }
    if (_manufacturer.contains('infinix') || _brand.contains('infinix')) {
      return 'Infinix';
    }
    if (_manufacturer.contains('itel') || _brand.contains('itel')) {
      return 'itel';
    }
    if (_manufacturer.contains('xiaomi') ||
        _manufacturer.contains('redmi') ||
        _manufacturer.contains('poco')) {
      return 'Xiaomi / Redmi';
    }
    if (_manufacturer.contains('samsung')) {
      return 'Samsung';
    }
    if (_manufacturer.contains('huawei') || _manufacturer.contains('honor')) {
      return 'Huawei';
    }
    if (_manufacturer.contains('oppo') || _manufacturer.contains('realme')) {
      return 'Oppo / Realme';
    }
    if (_manufacturer.contains('vivo')) {
      return 'Vivo';
    }
    return _manufacturer.isNotEmpty ? _manufacturer.toUpperCase() : 'Android';
  }

  List<String> _getOemInstructions(bool arabic) {
    final mfr = _manufacturer.isNotEmpty ? _manufacturer : _brand;
    if (mfr.contains('tecno') ||
        mfr.contains('infinix') ||
        mfr.contains('itel') ||
        mfr.contains('transsion')) {
      return arabic
          ? const [
              'افتح تطبيق إدارة الهاتف (Phone Master).',
              'اختر "إدارة التشغيل التلقائي" (Auto-start) وفعل NetGet.',
              'في "حماية البطارية"، اختر السماح للتشغيل في الخلفية بلا قيود.',
            ]
          : const [
              'Open Phone Master.',
              'In Auto-start management, allow NetGet to start automatically.',
              'In battery protection, allow NetGet to run in the background.',
            ];
    }
    if (mfr.contains('xiaomi') ||
        mfr.contains('redmi') ||
        mfr.contains('poco')) {
      return arabic
          ? const [
              'افتح تطبيق "الحماية" (Security) > الأذونات > التشغيل التلقائي (Autostart) وفعل NetGet.',
              'في توفير البطارية (Battery Saver)، اختر "لا توجد قيود" (No restrictions).',
            ]
          : const [
              'Open Security, then Permissions, then Autostart. Enable NetGet.',
              'In Battery Saver, choose No restrictions for NetGet.',
            ];
    }
    if (mfr.contains('samsung')) {
      return arabic
          ? const [
              'من إعدادات البطارية > حد الاستخدام في الخلفية.',
              'أضف NetGet إلى قائمة "التطبيقات التي لا يتم وضعها في السكون أبدًا" (Never sleeping apps).',
            ]
          : const [
              'In Battery settings, open Background usage limits.',
              'Add NetGet to Never sleeping apps.',
            ];
    }
    if (mfr.contains('huawei') || mfr.contains('honor')) {
      return arabic
          ? const [
              'افتح إدارة الهاتف (Optimizer) > بدء تشغيل التطبيقات (App Launch).',
              'عطّل الإدارة التلقائية لـ NetGet، وفعّل "التشغيل في الخلفية".',
            ]
          : const [
              'Open Optimizer, then App Launch.',
              'Turn off automatic management for NetGet and allow it to run in the background.',
            ];
    }
    return arabic
        ? const [
            'عطّل تحسين استهلاك البطارية لـ NetGet من القائمة أدناه.',
            'اسمح للتطبيق بالعمل في الخلفية لإكمال التحميلات حتى عند إغلاق الشاشة.',
          ]
        : const [
            "Open NetGet's battery settings below.",
            'Allow background activity if downloads stop when you lock the screen.',
          ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final arabic = Directionality.of(context) == TextDirection.rtl;
    final device = [
      _getOemDisplayName(),
      if (_model.isNotEmpty) _model,
    ].join(' ');
    final instructions = _getOemInstructions(arabic);

    return Scaffold(
      appBar: AppBar(
        title: Text(arabic ? 'التنزيل في الخلفية' : 'Background downloads'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(device, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    _isBatteryOptimizationIgnored
                        ? (arabic
                              ? 'تحسين البطارية متوقف لـ NetGet'
                              : 'Battery optimization is off for NetGet')
                        : (arabic
                              ? 'تحسين البطارية مفعّل لـ NetGet'
                              : 'Battery optimization is on for NetGet'),
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (!_isBatteryOptimizationIgnored) ...[
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _requestIgnoreBatteryOptimizations,
                      child: Text(
                        arabic
                            ? 'تعديل تحسين البطارية'
                            : 'Change battery optimization',
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  Text(
                    arabic ? 'إعدادات هذا الجهاز' : 'Settings for this device',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  for (final (index, instruction) in instructions.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${index + 1}.'),
                          const SizedBox(width: 8),
                          Expanded(child: Text(instruction)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _openOemBatterySettings,
                    child: Text(
                      arabic ? 'فتح إعدادات الجهاز' : 'Open device settings',
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
