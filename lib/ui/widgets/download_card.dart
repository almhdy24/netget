import '../../l10n/strings.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/download_status.dart';
import '../../models/download_task.dart';
import '../../services/download_manager.dart';
import '../../services/storage_service.dart';
import '../details/download_details_screen.dart';
import 'nearby_share_sheet.dart';
import 'thread_bar.dart';

class DownloadCard extends StatelessWidget {
  final DownloadTask task;
  final DownloadManager manager;
  final bool isDense;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onSelectChanged;

  const DownloadCard({
    super.key,
    required this.task,
    required this.manager,
    this.isDense = false,
    this.isSelected = false,
    this.isSelectionMode = false,
    this.onTap,
    this.onSelectChanged,
  });

  DownloadTask get _latestTask => manager.getTask(task.id) ?? task;

  void _openDetails(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            DownloadDetailsScreen(manager: manager, taskId: task.id),
      ),
    );
  }

  void _showContextMenu(BuildContext context, [Offset? globalPosition]) {
    final task = _latestTask;
    final strings = context.strings;
    final arabic = Directionality.of(context) == TextDirection.rtl;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    final position =
        globalPosition ??
        (context.findRenderObject() as RenderBox?)?.localToGlobal(
          Offset.zero,
        ) ??
        Offset.zero;

    showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(position.dx, position.dy, 40, 40),
        Offset.zero & (overlay?.size ?? const Size(800, 1200)),
      ),
      items: [
        if (task.status.isCompleted)
          const PopupMenuItem(
            value: 'open',
            child: Row(
              children: [
                Icon(Icons.open_in_new, size: 18),
                SizedBox(width: 10),
                Text('Open'),
              ],
            ),
          )
        else
          PopupMenuItem(
            value: task.status.isActive ? 'pause' : 'resume',
            child: Row(
              children: [
                Icon(
                  task.status.isActive ? Icons.pause : Icons.play_arrow,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Text(task.status.isActive ? strings.pause : strings.resume),
              ],
            ),
          ),
        PopupMenuItem(
          value: 'open_folder',
          child: Row(
            children: [
              const Icon(Icons.folder_open, size: 18),
              const SizedBox(width: 10),
              Text(strings.openFolder),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'copy_link',
          child: Row(
            children: [
              Icon(Icons.copy, size: 18),
              SizedBox(width: 10),
              Text('Copy link'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'refresh_link',
          child: Row(
            children: [
              Icon(Icons.refresh, size: 18),
              SizedBox(width: 10),
              Text('Refresh link'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'add_mirror',
          child: Row(
            children: [
              Icon(Icons.alt_route, size: 18),
              SizedBox(width: 10),
              Text('Add mirror'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'redownload',
          child: Row(
            children: [
              Icon(Icons.restart_alt, size: 18),
              SizedBox(width: 10),
              Text('Re-download'),
            ],
          ),
        ),
        if (task.status.isCompleted) ...[
          PopupMenuItem(
            value: 'rename',
            child: Text(arabic ? 'تغيير اسم الملف' : 'Rename file'),
          ),
          if (Platform.isAndroid)
            PopupMenuItem(
              value: 'export',
              child: Text(arabic ? 'حفظ نسخة في مجلد آخر' : 'Save a copy'),
            ),
          const PopupMenuItem(
            value: 'nearby_share',
            child: Row(
              children: [
                Icon(Icons.wifi_tethering, size: 18),
                SizedBox(width: 10),
                Text('شارك بالقرب (بدون نت)'),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'share',
            child: Row(
              children: [
                Icon(Icons.share, size: 18),
                SizedBox(width: 10),
                Text('Share file'),
              ],
            ),
          ),
        ],
        const PopupMenuItem(
          value: 'properties',
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 18),
              SizedBox(width: 10),
              Text('Properties'),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'remove_list',
          child: Row(
            children: [
              Icon(Icons.playlist_remove, size: 18),
              SizedBox(width: 10),
              Text('Remove from list'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete_file',
          child: Row(
            children: [
              Icon(
                Icons.delete_forever,
                size: 18,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(width: 10),
              Text(
                'Delete with file',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ),
        ),
      ],
    ).then((choice) {
      if (choice == null || !context.mounted) return;
      switch (choice) {
        case 'open':
          _openFile(context);
          break;
        case 'pause':
          manager.pauseDownload(task.id);
          break;
        case 'resume':
          manager.resumeDownload(task.id);
          break;
        case 'open_folder':
          _openFolder(context);
          break;
        case 'copy_link':
          _copyLink(context);
          break;
        case 'refresh_link':
          _showRefreshLinkDialog(context);
          break;
        case 'add_mirror':
          _showAddMirrorDialog(context);
          break;
        case 'redownload':
          manager.reDownload(task.id);
          break;
        case 'nearby_share':
          NearbyShareSheet.show(context, task);
          break;
        case 'rename':
          _renameFile(context);
          break;
        case 'export':
          _exportFile(context);
          break;
        case 'share':
          _shareFile(context);
          break;
        case 'properties':
          _openDetails(context);
          break;
        case 'remove_list':
          manager.deleteTask(task.id, deleteFile: false);
          break;
        case 'delete_file':
          _confirmDelete(context);
          break;
      }
    });
  }

  void _copyLink(BuildContext context) {
    Clipboard.setData(ClipboardData(text: task.url));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Download link copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openFolder(BuildContext context) async {
    final parentDir = File(task.savePath).parent.path;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Folder: $parentDir'),
        action: SnackBarAction(
          label: 'Copy',
          onPressed: () => Clipboard.setData(ClipboardData(text: parentDir)),
        ),
      ),
    );
  }

  Future<void> _showRefreshLinkDialog(BuildContext context) async {
    final controller = TextEditingController();
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.refresh, size: 20),
              SizedBox(width: 8),
              Text('Refresh Download Link'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter updated URL for "${task.fileName}".\nNetGet will verify file size and resume seamlessly.',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'New URL',
                  hintText: 'https://...',
                  errorText: errorMsg,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final url = controller.text.trim();
                if (url.isEmpty) return;
                try {
                  await manager.refreshTaskUrl(task.id, url);
                  if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Link refreshed successfully'),
                      ),
                    );
                  }
                } catch (e) {
                  setDialogState(() {
                    errorMsg = e.toString().replaceFirst('Exception: ', '');
                  });
                }
              },
              child: const Text('Verify & Update'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddMirrorDialog(BuildContext context) async {
    final controller = TextEditingController();
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.alt_route_rounded, size: 20),
              SizedBox(width: 8),
              Text('إضافة رابط بديل (Mirror)'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'أدخل رابطاً بديلاً لـ "${task.fileName}". سينتقل NetGet إليه تلقائياً عند انقطاع الرابط الأساسي.',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'رابط بديل',
                  hintText: 'https://...',
                  errorText: errorMsg,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                final url = controller.text.trim();
                if (url.isEmpty) return;
                try {
                  await manager.addMirror(task.id, url);
                  if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تمت إضافة الرابط البديل بنجاح'),
                      ),
                    );
                  }
                } catch (e) {
                  setDialogState(() {
                    errorMsg = e.toString().replaceFirst('Exception: ', '');
                  });
                }
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifier = manager.getTaskNotifier(task.id);
    if (notifier == null) {
      final content = isDense
          ? _buildDenseRow(context, task)
          : _buildCard(context, task);
      return Dismissible(
        key: ValueKey('dismiss_${task.id}'),
        direction: DismissDirection.endToStart,
        confirmDismiss: (direction) => _confirmDelete(context),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.error,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Icon(
            Icons.delete_outline,
            color: Colors.white,
            size: 22,
          ),
        ),
        child: content,
      );
    }

    return ValueListenableBuilder<DownloadTask>(
      valueListenable: notifier,
      builder: (context, currentTask, _) {
        final content = isDense
            ? _buildDenseRow(context, currentTask)
            : _buildCard(context, currentTask);

        return Dismissible(
          key: ValueKey('dismiss_${currentTask.id}'),
          direction: DismissDirection.endToStart,
          confirmDismiss: (direction) => _confirmDelete(context),
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.error,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.delete_outline,
              color: Colors.white,
              size: 22,
            ),
          ),
          child: content,
        );
      },
    );
  }

  // --- DENSE TABLE-LIKE LIST ROW ---
  Widget _buildDenseRow(BuildContext context, DownloadTask currentTask) {
    final theme = Theme.of(context);
    final statusColor = _getStatusColor(context, currentTask.status);
    final fileIcon = NetGetUtils.getFileTypeIcon(currentTask.fileName);

    final progressVal = currentTask.status.isCompleted
        ? 1.0
        : (currentTask.totalBytes > 0 ? (currentTask.progress ?? 0.0) : null);

    return InkWell(
      onTap: () {
        if (isSelectionMode) {
          onSelectChanged?.call(!isSelected);
        } else {
          _openDetails(context);
        }
      },
      onLongPress: onSelectChanged == null
          ? () => _showContextMenu(context)
          : () => onSelectChanged?.call(!isSelected),
      onSecondaryTapUp: (details) =>
          _showContextMenu(context, details.globalPosition),
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withValues(alpha: 0.08)
              : Colors.transparent,
          border: Border(
            bottom: BorderSide(
              color: theme.colorScheme.outlineVariant,
              width: 0.8,
            ),
          ),
        ),
        child: Row(
          children: [
            if (isSelectionMode)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Checkbox(
                  value: isSelected,
                  visualDensity: VisualDensity.compact,
                  onChanged: (val) => onSelectChanged?.call(val ?? false),
                ),
              )
            else
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Icon(fileIcon, color: statusColor, size: 18),
              ),

            // File Name + Progress mini-bar
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    NetGetUtils.middleEllipsis(
                      currentTask.fileName,
                      maxLength: 36,
                    ),
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: progressVal,
                      minHeight: 3,
                      backgroundColor: statusColor.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Size / Total with tabular figures
            Expanded(
              flex: 3,
              child: Text(
                currentTask.totalBytes > 0
                    ? '${NetGetUtils.formatBytes(currentTask.downloadedBytes)}/${NetGetUtils.formatBytes(currentTask.totalBytes)}'
                    : NetGetUtils.formatBytes(currentTask.downloadedBytes),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: NetGetUtils.tabularStyle(
                  theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Speed or Status
            Expanded(
              flex: 3,
              child: Text(
                currentTask.status == DownloadStatus.downloading
                    ? NetGetUtils.formatSpeed(currentTask.speedBytesPerSec)
                    : (currentTask.status.isCompleted
                          ? 'Done'
                          : _localizedStatus(context, currentTask.status)),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: NetGetUtils.tabularStyle(
                  TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: currentTask.status == DownloadStatus.downloading
                        ? theme.colorScheme.primary
                        : statusColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),

            // Mini Action Button
            IconButton(
              icon: Icon(
                currentTask.status.isActive
                    ? Icons.pause
                    : (currentTask.status.isCompleted
                          ? Icons.folder_open
                          : Icons.play_arrow),
                size: 16,
                color: statusColor,
              ),
              visualDensity: VisualDensity.compact,
              tooltip: currentTask.status.isActive
                  ? 'Pause'
                  : (currentTask.status.isCompleted ? 'Open' : 'Resume'),
              onPressed: () {
                if (currentTask.status.isActive) {
                  manager.pauseDownload(currentTask.id);
                } else if (currentTask.status.isCompleted) {
                  _openFile(context);
                } else {
                  manager.resumeDownload(currentTask.id);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // --- STANDARD CARD ROW (Clean desktop feel, radius 6dp max) ---
  Widget _buildCard(BuildContext context, DownloadTask currentTask) {
    final theme = Theme.of(context);
    final statusColor = _getStatusColor(context, currentTask.status);
    final fileIcon = NetGetUtils.getFileTypeIcon(currentTask.fileName);
    return Material(
      color: isSelected
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.surface,
      shape: Border(
        bottom: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () {
          if (isSelectionMode) {
            onSelectChanged?.call(!isSelected);
          } else {
            _openDetails(context);
          }
        },
        onLongPress: onSelectChanged == null
            ? () => _showContextMenu(context)
            : () => onSelectChanged?.call(!isSelected),
        onSecondaryTapUp: (details) =>
            _showContextMenu(context, details.globalPosition),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: File Icon + File Name & Domain + Status Badge & Action Button
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (isSelectionMode)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: Checkbox(
                        value: isSelected,
                        visualDensity: VisualDensity.compact,
                        onChanged: (val) => onSelectChanged?.call(val ?? false),
                      ),
                    ),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Icon(fileIcon, color: statusColor, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          NetGetUtils.middleEllipsis(
                            currentTask.fileName,
                            maxLength: 40,
                          ),
                          textDirection: TextDirection.ltr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        _buildStatusLabel(context, currentTask, statusColor),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!isSelectionMode) ...[
                    _buildQuickActionButton(context, currentTask, statusColor),
                    IconButton(
                      tooltip: context.strings.moreActions,
                      icon: const Icon(Icons.more_vert),
                      onPressed: () => _showContextMenu(context),
                    ),
                  ],
                ],
              ),

              if (!currentTask.status.isCompleted) ...[
                const SizedBox(height: 6),
                _buildProgressBar(context, currentTask, statusColor),
                const SizedBox(height: 5),
              ],

              // Progress info & stats row
              _buildStatsRow(context, currentTask, statusColor),

              // Error or special notice message if failed or paused with error
              if ((currentTask.status.isFailed ||
                      currentTask.status.isPaused) &&
                  currentTask.errorMessage != null &&
                  currentTask.errorMessage!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (currentTask.pauseReason == 'html_instead_of_file'
                                ? Colors.orange
                                : theme.colorScheme.error)
                            .withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color:
                          (currentTask.pauseReason == 'html_instead_of_file'
                                  ? Colors.orange
                                  : theme.colorScheme.error)
                              .withValues(alpha: 0.25),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        currentTask.pauseReason == 'html_instead_of_file'
                            ? Icons.warning_amber_rounded
                            : Icons.error_outline,
                        size: 13,
                        color: currentTask.pauseReason == 'html_instead_of_file'
                            ? Colors.orange.shade800
                            : theme.colorScheme.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _errorText(context, currentTask),
                          style: TextStyle(
                            fontSize: 10.5,
                            color:
                                currentTask.pauseReason ==
                                    'html_instead_of_file'
                                ? Colors.orange.shade800
                                : theme.colorScheme.error,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                if (currentTask.pauseReason == 'html_instead_of_file') ...[
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.open_in_browser, size: 13),
                        label: Text(
                          context.strings.browseFileLink,
                          style: const TextStyle(fontSize: 11),
                        ),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () => manager.openInBrowser(currentTask.url),
                      ),
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.refresh, size: 13),
                        label: Text(
                          context.strings.refreshFileLink,
                          style: const TextStyle(fontSize: 11),
                        ),
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () => _showRefreshLinkDialog(context),
                      ),
                    ],
                  ),
                ] else if (currentTask.pauseReason == 'urlExpired') ...[
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.refresh, size: 13),
                        label: Text(
                          context.strings.refreshFileLink,
                          style: const TextStyle(fontSize: 11),
                        ),
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () => _showRefreshLinkDialog(context),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.alt_route, size: 13),
                        label: const Text(
                          'إضافة رابط بديل',
                          style: TextStyle(fontSize: 11),
                        ),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () => _showAddMirrorDialog(context),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionButton(
    BuildContext context,
    DownloadTask currentTask,
    Color statusColor,
  ) {
    final IconData icon;
    final String tooltip;
    final VoidCallback onPressed;

    if (currentTask.status == DownloadStatus.downloading) {
      icon = Icons.pause;
      tooltip = context.strings.pause;
      onPressed = () => manager.pauseDownload(currentTask.id);
    } else if (currentTask.status == DownloadStatus.paused ||
        currentTask.status == DownloadStatus.queued) {
      icon = Icons.play_arrow;
      tooltip = context.strings.resume;
      onPressed = () => manager.resumeDownload(currentTask.id);
    } else if (currentTask.status.isFailed ||
        currentTask.status == DownloadStatus.cancelled) {
      icon = Icons.refresh;
      tooltip = context.strings.retry;
      onPressed = () => manager.retryDownload(currentTask.id);
    } else {
      icon = Icons.folder_open;
      tooltip = context.strings.open;
      onPressed = () => _openFile(context);
    }

    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 16),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    );
  }

  String _errorText(BuildContext context, DownloadTask task) {
    final arabic = Directionality.of(context) == TextDirection.rtl;
    return switch (task.pauseReason) {
      'html_instead_of_file' =>
        arabic
            ? 'فتح الرابط صفحة ويب. افتح الصفحة أو حدّث الرابط.'
            : 'The link returned a web page. Open it or update the link.',
      'urlExpired' =>
        arabic
            ? 'انتهت صلاحية الرابط. حدّثه لاستئناف التنزيل.'
            : 'Link expired. Update it to resume.',
      'storage' =>
        arabic
            ? 'حرّر مساحة تخزين، ثم استأنف التنزيل.'
            : 'Free up storage, then resume.',
      'checksumMismatch' =>
        arabic
            ? 'الملف لا يطابق البصمة المتوقعة. نزّله مجدداً.'
            : 'Checksum mismatch. Download the file again.',
      _ => task.errorMessage ?? '',
    };
  }

  String _localizedStatus(BuildContext context, DownloadStatus status) {
    final strings = context.strings;
    return switch (status) {
      DownloadStatus.downloading => strings.activeDownloads,
      DownloadStatus.paused => strings.pausedDownloads,
      DownloadStatus.queued => strings.queuedDownloads,
      DownloadStatus.completed => strings.completedDownloads,
      DownloadStatus.failed => strings.failedDownloads,
      DownloadStatus.cancelled => strings.cancelledDownloads,
    };
  }

  Widget _buildStatusLabel(
    BuildContext context,
    DownloadTask task,
    Color color,
  ) {
    final arabic = Directionality.of(context) == TextDirection.rtl;
    var label = switch (task.pauseReason) {
      'verifying' => arabic ? 'جارٍ التحقق' : 'Verifying',
      'charging' => arabic ? 'في انتظار الشحن' : 'Waiting for charging',
      'queueSchedule' => arabic ? 'في انتظار الموعد' : 'Waiting for schedule',
      'network' => context.strings.waitingForNetwork,
      'budget' => arabic ? 'بلغ حد البيانات' : 'Data limit reached',
      _ => _localizedStatus(context, task.status),
    };
    if (task.status.isFailed &&
        (task.errorMessage?.contains('waiting for network') == true ||
            task.errorMessage?.contains('في انتظار الشبكة') == true)) {
      label = context.strings.waitingForNetwork;
    }
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
    );
  }

  Widget _buildProgressBar(
    BuildContext context,
    DownloadTask currentTask,
    Color statusColor,
  ) {
    if (currentTask.segments.isNotEmpty &&
        currentTask.totalBytes > 0 &&
        (currentTask.status == DownloadStatus.downloading ||
            currentTask.status == DownloadStatus.paused)) {
      return ThreadBar(
        segments: currentTask.segments,
        totalBytes: currentTask.totalBytes,
        downloadedBytes: currentTask.downloadedBytes,
        isDownloading: currentTask.status == DownloadStatus.downloading,
        height: 4.0,
      );
    }

    final progress = currentTask.status.isCompleted
        ? 1.0
        : (currentTask.status.isFailed || currentTask.status.isCancelled)
        ? (currentTask.progress ?? 0.0)
        : currentTask.progress;

    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: LinearProgressIndicator(
        value: progress,
        backgroundColor: statusColor.withValues(alpha: 0.15),
        valueColor: AlwaysStoppedAnimation<Color>(statusColor),
        minHeight: 3.5,
      ),
    );
  }

  Widget _buildStatsRow(
    BuildContext context,
    DownloadTask currentTask,
    Color statusColor,
  ) {
    final theme = Theme.of(context);
    final downloadedStr = NetGetUtils.formatBytes(currentTask.downloadedBytes);
    final totalStr = currentTask.totalBytes > 0
        ? NetGetUtils.formatBytes(currentTask.totalBytes)
        : 'Unknown';

    final percentageStr = currentTask.progressPercentage;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            currentTask.status.isCompleted
                ? downloadedStr
                : currentTask.totalBytes > 0
                ? '$downloadedStr / $totalStr${percentageStr != null ? ' ($percentageStr)' : ''}'
                : downloadedStr,
            textDirection: TextDirection.ltr,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NetGetUtils.tabularStyle(
              theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
                fontSize: 10.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (currentTask.status == DownloadStatus.downloading) ...[
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    NetGetUtils.formatSpeed(currentTask.speedBytesPerSec),
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NetGetUtils.tabularStyle(
                      TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                if (currentTask.etaSeconds != null) ...[
                  const SizedBox(width: 4),
                  Text(
                    '• ${NetGetUtils.formatEta(currentTask.etaSeconds)}',
                    style: NetGetUtils.tabularStyle(
                      theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ] else if (currentTask.status == DownloadStatus.paused) ...[
          Text(
            currentTask.resumable
                ? (Directionality.of(context) == TextDirection.rtl
                      ? 'يمكن الاستئناف'
                      : 'Resumable')
                : (Directionality.of(context) == TextDirection.rtl
                      ? 'يبدأ من جديد'
                      : 'Restarts from zero'),
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 10.5,
              color: currentTask.resumable
                  ? statusColor
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _renameFile(BuildContext context) async {
    final task = _latestTask;
    final arabic = Directionality.of(context) == TextDirection.rtl;
    var name = task.fileName;
    final newName = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(arabic ? 'تغيير اسم الملف' : 'Rename file'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          onChanged: (value) => name = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(context.strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, name.trim()),
            child: Text(context.strings.save),
          ),
        ],
      ),
    );
    if (newName == null || newName.isEmpty) return;
    try {
      await manager.renameCompletedFile(task.id, newName);
    } on FileSystemException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              arabic
                  ? 'تعذّر تغيير الاسم. جرّب اسماً آخر.'
                  : 'Could not rename the file. Try another name.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _exportFile(BuildContext context) async {
    final arabic = Directionality.of(context) == TextDirection.rtl;
    try {
      final saved = await StorageService.instance.exportFile(
        _latestTask.savePath,
      );
      if (saved && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(arabic ? 'حُفظت النسخة' : 'Copy saved')),
        );
      }
    } on PlatformException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              arabic ? 'تعذّر حفظ النسخة' : 'Could not save a copy',
            ),
          ),
        );
      }
    }
  }

  Future<void> _openFile(BuildContext context) async {
    final task = _latestTask;
    final file = File(task.savePath);
    if (!await file.exists()) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File does not exist on device.')),
        );
      }
      return;
    }

    try {
      if (Platform.isAndroid) {
        final opened = await StorageService.instance.openFile(task.savePath);
        if (!opened && context.mounted) {
          final arabic = Directionality.of(context) == TextDirection.rtl;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                arabic
                    ? 'تعذّر فتح الملف. جرّب مشاركته مع تطبيق آخر.'
                    : 'Could not open the file. Try sharing it with another app.',
              ),
            ),
          );
        }
        return;
      }
      final result = await OpenFilex.open(task.savePath);
      if (result.type != ResultType.done && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.message.isNotEmpty
                  ? result.message
                  : 'No application found to open this file.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open file: $e')));
      }
    }
  }

  Future<void> _shareFile(BuildContext context) async {
    final task = _latestTask;
    final file = File(task.savePath);
    if (!await file.exists()) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File does not exist to share.')),
        );
      }
      return;
    }

    try {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(task.savePath)], text: task.fileName),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not share file: $e')));
      }
    }
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    var alsoDeleteFile = true;
    final fileExists = await File(task.savePath).exists();

    if (!context.mounted) return false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text('Delete Download'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Remove "${task.fileName}" from NetGet?',
                    style: const TextStyle(fontSize: 13),
                  ),
                  if (fileExists) ...[
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: alsoDeleteFile,
                      title: const Text(
                        'Also delete file from storage',
                        style: TextStyle(fontSize: 12.5),
                      ),
                      onChanged: (val) {
                        setState(() => alsoDeleteFile = val ?? true);
                      },
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                  child: const Text('Delete'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      await manager.deleteTask(
        task.id,
        deleteFile: alsoDeleteFile && fileExists,
      );
      return true;
    }
    return false;
  }

  Color _getStatusColor(BuildContext context, DownloadStatus status) {
    final colors = Theme.of(context).statusColors;
    switch (status) {
      case DownloadStatus.downloading:
        return colors.downloading;
      case DownloadStatus.paused:
        return colors.paused;
      case DownloadStatus.queued:
        return colors.queued;
      case DownloadStatus.completed:
        return colors.completed;
      case DownloadStatus.failed:
      case DownloadStatus.cancelled:
        return colors.failed;
    }
  }
}
