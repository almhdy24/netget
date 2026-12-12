import '../../l10n/strings.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants.dart';
import '../../core/design_tokens.dart';
import '../../core/utils.dart';
import '../../models/data_budget.dart';
import '../../models/download_task.dart';
import '../../services/download_http_transport.dart';
import '../../services/download_manager.dart';
import '../../services/notification_permission_service.dart';
import '../dialogs/batch_add_dialog.dart';
import 'category_sidebar.dart';

class AddDownloadSheet extends StatefulWidget {
  final DownloadManager manager;
  final String? initialUrl;
  final void Function(DownloadTask task)? onOpenExisting;
  final NotificationPermissionService? permissionService;

  const AddDownloadSheet({
    super.key,
    required this.manager,
    this.initialUrl,
    this.onOpenExisting,
    this.permissionService,
  });

  static Future<void> show(
    BuildContext context, {
    required DownloadManager manager,
    String? initialUrl,
    void Function(DownloadTask task)? onOpenExisting,
    NotificationPermissionService? permissionService,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddDownloadSheet(
        manager: manager,
        initialUrl: initialUrl,
        onOpenExisting: onOpenExisting,
        permissionService: permissionService,
      ),
    );
  }

  @override
  State<AddDownloadSheet> createState() => _AddDownloadSheetState();
}

class _AddDownloadSheetState extends State<AddDownloadSheet> {
  late final TextEditingController _url;
  final _name = TextEditingController();
  final _folder = TextEditingController();
  final _mirrors = TextEditingController();
  final _checksum = TextEditingController();
  final _referrer = TextEditingController();
  final _speed = TextEditingController();

  UrlAnalysisResult? _analysis;
  DownloadCategory _category = DownloadCategory.other;
  late int _connections;
  late NetworkPolicy _policy;
  late String _queue;
  int _priority = 0;
  bool _chargingOnly = false;
  bool _nameEdited = false;
  bool _inspecting = false;
  bool _saving = false;
  String? _error;
  int _inspection = 0;

  bool get _arabic => Directionality.of(context) == TextDirection.rtl;
  String _t(String english, String arabic) => _arabic ? arabic : english;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: widget.initialUrl?.trim() ?? '');
    _connections = widget.manager.settings.connectionsPerDownload;
    _policy = widget.manager.settings.defaultNetworkPolicy;
    _queue = widget.manager.namedQueues.first;
    if (_url.text.isNotEmpty) {
      _updateName(_url.text);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_inspect());
      });
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _url,
      _name,
      _folder,
      _mirrors,
      _checksum,
      _speed,
      _referrer,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _updateName(String value) {
    if (_nameEdited || value.isEmpty) return;
    _name.text = NetGetUtils.extractFileNameFromUrl(value);
    _category = NetGetUtils.classifyCategory(_name.text);
  }

  void _linkChanged(String value) {
    setState(() {
      _inspection++;
      _analysis = null;
      _inspecting = false;
      _error = null;
      _updateName(value.trim());
    });
  }

  Future<void> _paste() async {
    final value = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim();
    if (!mounted || value == null || value.isEmpty) return;
    _url.text = value;
    _linkChanged(value);
    if (DownloadHttpTransport.parseUrl(value) != null) await _inspect();
  }

  Future<void> _inspect() async {
    final uri = DownloadHttpTransport.parseUrl(_url.text);
    if (uri == null) {
      setState(
        () => _error = _t(
          'Enter a valid HTTP or HTTPS link.',
          'أدخل رابط HTTP أو HTTPS صالحاً.',
        ),
      );
      return;
    }
    final inspection = ++_inspection;
    setState(() {
      _inspecting = true;
      _error = null;
    });
    try {
      final analysis = await widget.manager.analyzeUrl(uri.toString());
      if (!mounted || inspection != _inspection) return;
      setState(() {
        _analysis = analysis;
        if (!_nameEdited) {
          _name.text = analysis.fileName;
          _category = analysis.category == DownloadCategory.all
              ? DownloadCategory.other
              : analysis.category;
        }
        if (!analysis.resumable) _connections = 1;
      });
    } catch (_) {
      if (!mounted || inspection != _inspection) return;
      setState(
        () => _error = _t(
          'Could not inspect this link. Check the connection or queue it for later.',
          'تعذّر فحص الرابط. تحقّق من الاتصال أو أضفه إلى قائمة الانتظار.',
        ),
      );
    } finally {
      if (mounted && inspection == _inspection) {
        setState(() => _inspecting = false);
      }
    }
  }

  Future<void> _submit({required bool startNow}) async {
    if (_saving) return;
    final uri = DownloadHttpTransport.parseUrl(_url.text);
    final speed = _speed.text.trim().isEmpty
        ? 0
        : int.tryParse(_speed.text.trim());
    final checksum = _checksum.text.trim();
    if (uri == null ||
        speed == null ||
        speed < 0 ||
        speed > 102400 ||
        (checksum.isNotEmpty &&
            !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(checksum))) {
      setState(
        () => _error = uri == null
            ? _t(
                'Enter a valid HTTP or HTTPS link.',
                'أدخل رابط HTTP أو HTTPS صالحاً.',
              )
            : _t(
                'Check the speed limit and SHA-256 checksum.',
                'تحقّق من حد السرعة وبصمة SHA-256.',
              ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final duplicate = widget.manager.findTaskByUrl(uri.toString());
      if (duplicate != null) {
        final proceed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(_t('Link already added', 'الرابط مضاف بالفعل')),
            content: Text(duplicate.fileName),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(context.strings.cancel),
              ),
              if (widget.onOpenExisting != null)
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, null),
                  child: Text(_t('Open existing', 'افتح التنزيل الموجود')),
                ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(_t('Add another copy', 'أضف نسخة أخرى')),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (proceed != true) {
          if (proceed == null && widget.onOpenExisting != null) {
            Navigator.pop(context);
            widget.onOpenExisting!(duplicate);
          }
          return;
        }
      }
      if (startNow && widget.permissionService != null) {
        await widget.permissionService!.maybePromptForDownload(context);
      }
      if (!mounted) return;
      final analysis = _analysis;
      final mirrors = _mirrors.text
          .split(RegExp(r'[\r\n]+'))
          .map(DownloadHttpTransport.parseUrl)
          .whereType<Uri>()
          .where((item) => item != uri)
          .map((item) => item.toString())
          .toSet()
          .toList();
      await widget.manager.addDownload(
        url: uri.toString(),
        customFileName: _name.text,
        category: _category,
        subFolder: _folder.text,
        queueName: _queue,
        startNow: startNow,
        resumable: analysis?.resumable,
        totalBytes: analysis?.totalBytes,
        etag: analysis?.etag,
        lastModified: analysis?.lastModified,
        connectionCount: _connections,
        networkPolicy: _policy,
        expectedSha256: checksum.isEmpty ? null : checksum,
        referrer: DownloadHttpTransport.parseUrl(_referrer.text)?.origin,
        speedLimit: speed * 1024,
        priority: _priority,
        chargingOnly: _chargingOnly,
        mirrors: mirrors,
        source: widget.initialUrl == null ? 'link' : 'clipboard',
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _t(
            'Could not add the download. Check the link and available storage.',
            'تعذّرت إضافة التنزيل. تحقّق من الرابط ومساحة التخزين.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _choice<T>(
    String label,
    T selected,
    Map<T, String> options,
    ValueChanged<T> changed,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ThreadTokens.space12),
      child: DropdownButtonFormField<T>(
        key: ValueKey((label, selected)),
        initialValue: selected,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final item in options.entries)
            DropdownMenuItem<T>(value: item.key, child: Text(item.value)),
        ],
        onChanged: _saving
            ? null
            : (value) {
                if (value != null) changed(value);
              },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final strings = context.strings;
    final analysis = _analysis;
    final bodyHeight =
        media.size.height - media.viewInsets.bottom - media.padding.top;
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(ThreadTokens.radiusMd),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: max(media.viewInsets.bottom, media.viewPadding.bottom),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: max(0.0, bodyHeight - media.viewPadding.bottom),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(ThreadTokens.space16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(strings.addUrl, style: theme.textTheme.titleLarge),
                      const SizedBox(height: ThreadTokens.space16),
                      TextField(
                        controller: _url,
                        enabled: !_saving,
                        onChanged: _linkChanged,
                        onSubmitted: (_) => _inspect(),
                        keyboardType: TextInputType.url,
                        textDirection: TextDirection.ltr,
                        decoration: InputDecoration(
                          labelText: strings.downloadLink,
                          hintText: 'https://example.com/file.zip',
                          suffixIcon: IconButton(
                            onPressed: _saving ? null : _paste,
                            tooltip: strings.pasteFromClipboard,
                            icon: const Icon(Icons.content_paste_outlined),
                          ),
                        ),
                      ),
                      if (_url.text.split(RegExp(r'[\r\n]+')).length > 1)
                        TextButton.icon(
                          onPressed: () {
                            final linkText = _url.text;
                            final navigator = Navigator.of(context);
                            navigator.pop();
                            BatchAddDialog.show(
                              navigator.context,
                              manager: widget.manager,
                              initialText: linkText,
                            );
                          },
                          icon: const Icon(Icons.playlist_add),
                          label: Text(strings.batchAdd),
                        )
                      else
                        TextButton.icon(
                          onPressed: _inspecting || _saving ? null : _inspect,
                          icon: _inspecting
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.info_outline),
                          label: Text(
                            _t('Check file details', 'افحص معلومات الملف'),
                          ),
                        ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: ThreadTokens.space8,
                          ),
                          child: Text(
                            _error!,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                      if (analysis != null) ...[
                        Wrap(
                          spacing: ThreadTokens.space12,
                          runSpacing: ThreadTokens.space4,
                          children: [
                            Text(
                              analysis.totalBytes >= 0
                                  ? NetGetUtils.formatBytes(analysis.totalBytes)
                                  : _t('Unknown size', 'الحجم غير معروف'),
                            ),
                            Text(
                              analysis.resumable
                                  ? _t('Can resume', 'يمكن الاستئناف')
                                  : _t(
                                      'Restarts after interruption',
                                      'يبدأ من جديد بعد الانقطاع',
                                    ),
                            ),
                          ],
                        ),
                        const SizedBox(height: ThreadTokens.space12),
                      ],
                      TextField(
                        controller: _name,
                        enabled: !_saving,
                        onChanged: (_) => setState(() => _nameEdited = true),
                        decoration: InputDecoration(labelText: strings.byName),
                      ),
                      const SizedBox(height: ThreadTokens.space12),
                      if (RegExp(
                        r'\.(apk|exe|msi|sh)$',
                        caseSensitive: false,
                      ).hasMatch(_name.text.trim()))
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: ThreadTokens.space12,
                          ),
                          child: Text(
                            _t(
                              'This is an installable or executable file. Open it only if you trust its source.',
                              'هذا ملف للتثبيت أو التشغيل. افتحه فقط إذا كنت تثق بمصدره.',
                            ),
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                      _choice(strings.fileType, _category, {
                        for (final category in DownloadCategory.values)
                          if (category != DownloadCategory.all)
                            category: localizedCategory(strings, category),
                      }, (category) => setState(() => _category = category)),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(_t('Transfer options', 'خيارات التنزيل')),
                        children: [
                          TextField(
                            controller: _folder,
                            decoration: InputDecoration(
                              labelText: _t(
                                'Subfolder in NetGet',
                                'مجلد فرعي في NetGet',
                              ),
                            ),
                          ),
                          const SizedBox(height: ThreadTokens.space12),
                          _choice(
                            strings.connectionsPerDownload,
                            _connections,
                            {
                              for (
                                var i = 1;
                                i <= NetGetConstants.maxConnections;
                                i++
                              )
                                i: '$i',
                            },
                            (count) => setState(() => _connections = count),
                          ),
                          _choice(
                            _t('Network policy', 'سياسة الشبكة'),
                            _policy,
                            {
                              NetworkPolicy.anyNetwork: _t(
                                'Any network',
                                'أي شبكة',
                              ),
                              NetworkPolicy.wifiOnly: _t(
                                'Wi-Fi only',
                                'واي فاي فقط',
                              ),
                              NetworkPolicy.wifiOrFreeWindow: _t(
                                'Wi-Fi or configured hours',
                                'واي فاي أو الساعات المحددة',
                              ),
                            },
                            (policy) => setState(() => _policy = policy),
                          ),
                          _choice(strings.queueName, _queue, {
                            for (final item in widget.manager.namedQueues)
                              item: item,
                          }, (queue) => setState(() => _queue = queue)),
                          _choice(_t('Priority', 'الأولوية'), _priority, {
                            0: _t('Normal', 'عادية'),
                            1: _t('High', 'عالية'),
                            2: _t('First', 'عاجلة'),
                          }, (value) => setState(() => _priority = value)),
                          TextField(
                            controller: _speed,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: _t(
                                'Speed limit in KB/s',
                                'حد السرعة بالكيلوبايت/ث',
                              ),
                              hintText: _t(
                                '0 uses the global limit',
                                '٠ يستخدم الحد العام',
                              ),
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              _t('Only while charging', 'أثناء الشحن فقط'),
                            ),
                            value: _chargingOnly,
                            onChanged: (value) =>
                                setState(() => _chargingOnly = value),
                          ),
                          TextField(
                            controller: _mirrors,
                            maxLines: 3,
                            textDirection: TextDirection.ltr,
                            decoration: InputDecoration(
                              labelText: strings.mirrors,
                            ),
                          ),
                          const SizedBox(height: ThreadTokens.space12),
                          TextField(
                            controller: _checksum,
                            textDirection: TextDirection.ltr,
                            decoration: InputDecoration(
                              labelText: _t(
                                'Expected SHA-256',
                                'بصمة SHA-256 المتوقعة',
                              ),
                            ),
                          ),
                          const SizedBox(height: ThreadTokens.space12),
                          TextField(
                            controller: _referrer,
                            keyboardType: TextInputType.url,
                            textDirection: TextDirection.ltr,
                            decoration: InputDecoration(
                              labelText: _t(
                                'Referrer website (optional)',
                                'الموقع المُحيل (اختياري)',
                              ),
                              helperText: _t(
                                'Only the website origin is sent.',
                                'يُرسل عنوان الموقع الأساسي فقط.',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.all(ThreadTokens.space12),
                child: OverflowBar(
                  spacing: ThreadTokens.space8,
                  overflowSpacing: ThreadTokens.space4,
                  alignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () => _submit(startNow: false),
                      child: Text(strings.downloadLater),
                    ),
                    FilledButton(
                      onPressed: _saving ? null : () => _submit(startNow: true),
                      child: Text(strings.startNow),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
