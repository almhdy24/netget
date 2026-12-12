import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../models/data_budget.dart';
import '../../services/download_http_transport.dart';
import '../../services/download_manager.dart';
import '../../services/storage_service.dart';

class BatchAddDialog extends StatefulWidget {
  final DownloadManager manager;
  final String? initialText;

  const BatchAddDialog({super.key, required this.manager, this.initialText});

  static Future<void> show(
    BuildContext context, {
    required DownloadManager manager,
    String? initialText,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) =>
          BatchAddDialog(manager: manager, initialText: initialText),
    );
  }

  @override
  State<BatchAddDialog> createState() => _BatchAddDialogState();
}

class _BatchAddDialogState extends State<BatchAddDialog> {
  late final TextEditingController _urlsController;
  NetworkPolicy _selectedPolicy = NetworkPolicy.anyNetwork;
  String _selectedQueue = NetGetConstants.defaultQueueName;
  List<String> _parsedUrls = const [];
  int _skipped = 0;
  int _priority = 0;
  int _errors = 0;
  bool _startNow = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedPolicy = widget.manager.settings.defaultNetworkPolicy;
    _urlsController = TextEditingController(text: widget.initialText ?? '');
    _urlsController.addListener(_onTextChanged);
    _onTextChanged();
  }

  void _onTextChanged() {
    final existing = widget.manager.tasks.map((task) => task.url).toSet();
    final seen = <String>{};
    final urls = <String>[];
    var skipped = 0;
    for (final line in _urlsController.text.split(RegExp(r'[\r\n]+'))) {
      if (line.trim().isEmpty) continue;
      final value = DownloadHttpTransport.parseUrl(line)?.toString();
      if (value == null ||
          existing.contains(value) ||
          !seen.add(value) ||
          urls.length >= 2000) {
        skipped++;
      } else {
        urls.add(value);
      }
    }
    setState(() {
      _parsedUrls = urls;
      _skipped = skipped;
      _errors = 0;
    });
  }

  @override
  void dispose() {
    _urlsController.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    try {
      final text = await StorageService.instance.importLinkText();
      if (mounted && text != null) _urlsController.text = text;
    } on PlatformException {
      if (mounted) {
        final rtl = Directionality.of(context) == TextDirection.rtl;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              rtl
                  ? 'تعذّرت قراءة الملف. اختر ملفاً نصياً لا يتجاوز ٢٥٦ كيلوبايت.'
                  : 'Could not read the file. Choose a text file up to 256 KB.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _submit() async {
    final urls = _parsedUrls;
    if (urls.isEmpty) return;

    setState(() => _isSubmitting = true);

    int addedCount = 0;
    final failed = <String>[];
    for (final url in urls) {
      if (!mounted) return;
      try {
        final fileName = NetGetUtils.extractFileNameFromUrl(url);
        final category = NetGetUtils.classifyCategory(fileName);
        await widget.manager.addDownload(
          url: url,
          queueName: _selectedQueue,
          category: category,
          networkPolicy: _selectedPolicy,
          startNow: _startNow,
          source: 'batch',
          priority: _priority,
        );
        addedCount++;
      } catch (_) {
        failed.add(url);
      }
    }

    if (mounted && failed.isNotEmpty) {
      _urlsController.text = failed.join('\n');
      setState(() {
        _isSubmitting = false;
        _errors = failed.length;
      });
      return;
    }
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            Directionality.of(context) == TextDirection.rtl
                ? 'تمت إضافة $addedCount من الروابط إلى قائمة التنزيلات'
                : 'Added $addedCount downloads to queue',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final urls = _parsedUrls;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.playlist_add_rounded, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              isRtl ? 'إضافة دفعة روابط (Batch Add)' : 'Batch Add Downloads',
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isRtl
                    ? 'الصق روابط التنزيل (رابط في كل سطر):'
                    : 'Paste download links (one URL per line):',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 8),
              if (Platform.isAndroid)
                TextButton.icon(
                  onPressed: _isSubmitting ? null : _import,
                  icon: const Icon(Icons.file_open_outlined),
                  label: Text(
                    isRtl ? 'استورد ملفاً نصياً' : 'Import text file',
                  ),
                ),
              TextField(
                controller: _urlsController,
                enabled: !_isSubmitting,
                maxLength: 256 * 1024,
                textDirection: TextDirection.ltr,
                maxLines: 6,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText:
                      'https://example.com/file1.zip\nhttps://example.com/file2.mp4',
                  hintStyle: const TextStyle(fontSize: 12),
                  border: const OutlineInputBorder(),
                  helperText: isRtl
                      ? 'تم التعرف على ${urls.length} رابط صحيح'
                      : '${urls.length} valid URLs recognized',
                ),
              ),
              const SizedBox(height: 16),

              if (_skipped > 0)
                Text(
                  isRtl
                      ? 'رُفض $_skipped رابط غير صالح أو مكرر أو زائد'
                      : 'Skipped $_skipped invalid, duplicate, or excess links',
                ),
              if (_errors > 0)
                Text(
                  isRtl
                      ? 'تعذّرت إضافة $_errors من الروابط'
                      : 'Could not add $_errors links. Try again.',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              if (urls.isNotEmpty)
                ExpansionTile(
                  title: Text(isRtl ? 'معاينة الملفات' : 'Preview files'),
                  children: [
                    for (final url in urls.take(12))
                      ListTile(
                        dense: true,
                        title: Text(
                          NetGetUtils.extractFileNameFromUrl(url),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (urls.length > 12)
                      Text(
                        isRtl
                            ? '${urls.length - 12} ملفاً آخر'
                            : '${urls.length - 12} more files',
                      ),
                  ],
                ),
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: isRtl ? 'قائمة الانتظار' : 'Queue',
                ),
                initialValue: _selectedQueue,
                items: [
                  for (final name in widget.manager.namedQueues)
                    DropdownMenuItem(value: name, child: Text(name)),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _selectedQueue = value);
                        }
                      },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                decoration: InputDecoration(
                  labelText: isRtl ? 'الأولوية' : 'Priority',
                ),
                initialValue: _priority,
                items: [
                  DropdownMenuItem(
                    value: 0,
                    child: Text(isRtl ? 'عادية' : 'Normal'),
                  ),
                  DropdownMenuItem(
                    value: 1,
                    child: Text(isRtl ? 'عالية' : 'High'),
                  ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        if (value != null) setState(() => _priority = value);
                      },
              ),
              const SizedBox(height: 12),
              // Network Policy Selector
              Text(
                isRtl ? 'سياسة الشبكة:' : 'Network Policy:',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              SegmentedButton<NetworkPolicy>(
                segments: [
                  ButtonSegment(
                    value: NetworkPolicy.anyNetwork,
                    label: Text(isRtl ? 'أي شبكة' : 'Any Net'),
                  ),
                  ButtonSegment(
                    value: NetworkPolicy.wifiOnly,
                    label: Text(isRtl ? 'واي-فاي فقط' : 'Wi-Fi Only'),
                  ),
                  ButtonSegment(
                    value: NetworkPolicy.wifiOrFreeWindow,
                    label: Text(isRtl ? 'ليلي / مجاني' : 'Night/Free'),
                  ),
                ],
                selected: {_selectedPolicy},
                onSelectionChanged: (sel) {
                  setState(() => _selectedPolicy = sel.first);
                },
              ),
              const SizedBox(height: 14),

              // Start Now Checkbox
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  isRtl ? 'بدء التنزيل فوراً' : 'Start downloading immediately',
                  style: const TextStyle(fontSize: 13),
                ),
                value: _startNow,
                onChanged: (val) => setState(() => _startNow = val),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(isRtl ? 'إلغاء' : 'Cancel'),
        ),
        FilledButton.icon(
          icon: _isSubmitting
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.download_rounded, size: 18),
          label: Text(
            isRtl ? 'إضافة (${urls.length})' : 'Add (${urls.length})',
          ),
          onPressed: (_isSubmitting || urls.isEmpty) ? null : _submit,
        ),
      ],
    );
  }
}
