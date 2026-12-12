import '../../l10n/strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/analytics_service.dart';
import '../../services/download_manager.dart';
import '../reports/statistics_screen.dart';

/// Compact desktop-style status footer (IDM / FDM status bar).
/// Shows active/queued counts, total transfer speed, and free disk space.
class DownloadStatusFooter extends StatefulWidget {
  final DownloadManager manager;

  const DownloadStatusFooter({super.key, required this.manager});

  @override
  State<DownloadStatusFooter> createState() => _DownloadStatusFooterState();
}

class _DownloadStatusFooterState extends State<DownloadStatusFooter> {
  int? _freeDiskBytes;
  Timer? _diskSpaceTimer;

  @override
  void initState() {
    super.initState();
    _checkDiskSpace();
    // Refresh free space every 30 seconds
    _diskSpaceTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _checkDiskSpace(),
    );
  }

  @override
  void dispose() {
    _diskSpaceTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkDiskSpace() async {
    try {
      final dir = await NetGetConstants.getDownloadsDirectory();
      final free = await NetGetUtils.getFreeDiskSpace(dir.path);
      if (mounted) {
        setState(() => _freeDiskBytes = free);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final countLabelWidth = MediaQuery.sizeOf(context).width * 0.25;
    final statusColors = theme.statusColors;

    return ListenableBuilder(
      listenable: widget.manager,
      builder: (context, _) {
        final queuedCount = widget.manager.queuedCount;
        final activeCount = widget.manager.activeTasks.length - queuedCount;
        final totalSpeed = widget.manager.currentTotalSpeed;
        final isDownloading = totalSpeed > 0;

        return Container(
          height: 48,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border(
              top: BorderSide(color: colorScheme.outlineVariant, width: 0.8),
            ),
          ),
          child: Row(
            children: [
              // Active count indicator
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDownloading
                          ? statusColors.downloading
                          : colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: countLabelWidth),
                    child: Text(
                      rtl ? 'نشطة: $activeCount' : 'Active: $activeCount',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: NetGetUtils.tabularStyle(
                        theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(width: 10),
              _buildDivider(colorScheme),
              const SizedBox(width: 10),

              // Queued count
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: countLabelWidth),
                child: Text(
                  rtl ? 'في الانتظار: $queuedCount' : 'Queued: $queuedCount',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NetGetUtils.tabularStyle(
                    theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 10),
              _buildDivider(colorScheme),
              const SizedBox(width: 10),

              // Total Speed
              Expanded(
                child: Text(
                  isDownloading
                      ? NetGetUtils.formatSpeed(totalSpeed)
                      : strings.idle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NetGetUtils.tabularStyle(
                    TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDownloading
                          ? theme.colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),

              // Free Disk Space
              if (_freeDiskBytes != null &&
                  MediaQuery.sizeOf(context).width >= 600) ...[
                Text(
                  '${rtl ? 'المتاح' : 'Free'}: ${NetGetUtils.formatBytes(_freeDiskBytes!)}',
                  style: NetGetUtils.tabularStyle(
                    theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _buildDivider(colorScheme),
                const SizedBox(width: 4),
              ],

              // Reports button
              IconButton(
                icon: const Icon(Icons.bar_chart_outlined, size: 16),
                tooltip: strings.statistics,
                onPressed: () {
                  AnalyticsService.trackStatsViewed(view: 'status_footer');
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => StatisticsScreen(manager: widget.manager),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDivider(ColorScheme colorScheme) {
    return Container(width: 1, height: 12, color: colorScheme.outlineVariant);
  }
}
