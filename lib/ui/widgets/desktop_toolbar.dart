import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../l10n/strings.dart';
import '../../services/download_manager.dart';

/// Classic utilitarian toolbar (IDM / FDM style) with standard download actions:
/// Add URL, Resume All, Pause All, Delete Completed, Settings.
class DesktopToolbar extends StatelessWidget {
  final DownloadManager manager;
  final VoidCallback onAddLink;
  final VoidCallback? onBatchAdd;
  final VoidCallback onOpenSettings;
  final VoidCallback? onDeleteSelected;
  final bool isSelectionMode;
  final bool isDense;
  final VoidCallback onToggleDense;

  const DesktopToolbar({
    super.key,
    required this.manager,
    required this.onAddLink,
    this.onBatchAdd,
    required this.onOpenSettings,
    this.onDeleteSelected,
    this.isSelectionMode = false,
    this.isDense = false,
    required this.onToggleDense,
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: manager,
    builder: (context, _) => _buildToolbar(context),
  );

  Widget _buildToolbar(BuildContext context) {
    final strings = context.strings;
    final narrow = MediaQuery.sizeOf(context).width < 768;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasActive = manager.activeTasks.isNotEmpty;
    final hasPaused = manager.pausedTasks.isNotEmpty;

    return Container(
      height: 56,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant, width: 0.8),
        ),
      ),
      child: Row(
        children: [
          if (!isSelectionMode)
            Flexible(
              flex: 3,
              child: FilledButton(
                onPressed: onAddLink,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: Text(
                  strings.addUrl,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          if (!narrow && onBatchAdd != null) ...[
            const SizedBox(width: 4),
            _ToolbarButton(
              icon: Icons.playlist_add_rounded,
              tooltip: strings.batchAdd,
              label: strings.batchAdd,
              onPressed: onBatchAdd,
            ),
          ],
          const SizedBox(width: 4),
          _buildDivider(colorScheme),
          const SizedBox(width: 4),

          // Resume All
          _ToolbarButton(
            icon: Icons.play_arrow,
            tooltip: strings.resumeAll,
            label: strings.resumeAll,
            enabled: hasPaused,
            onPressed: hasPaused ? () => manager.resumeAll() : null,
          ),

          // Pause All
          _ToolbarButton(
            icon: Icons.pause,
            tooltip: strings.pauseAll,
            label: strings.pauseAll,
            enabled: hasActive,
            onPressed: hasActive ? () => manager.pauseAll() : null,
          ),

          // Delete
          if (!narrow && isSelectionMode && onDeleteSelected != null) ...[
            _ToolbarButton(
              icon: Icons.delete_outline,
              tooltip: strings.deleteSelected,
              label: strings.delete,
              iconColor: colorScheme.error,
              onPressed: onDeleteSelected,
            ),
          ],

          if (!narrow || isSelectionMode) const Spacer(),

          if (narrow)
            PopupMenuButton<VoidCallback>(
              tooltip: strings.moreActions,
              icon: const Icon(Icons.tune),
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                if (onBatchAdd != null)
                  PopupMenuItem(
                    value: onBatchAdd,
                    child: Text(strings.batchAdd),
                  ),
                PopupMenuItem(
                  value: onToggleDense,
                  child: Text(isDense ? strings.cardView : strings.tableView),
                ),
                for (final mode in SpeedMode.values)
                  CheckedPopupMenuItem(
                    checked: manager.speedMode == mode,
                    value: () => manager.setSpeedMode(mode),
                    child: Text(
                      mode == SpeedMode.unlimited
                          ? strings.unlimited
                          : mode.label,
                    ),
                  ),
              ],
            )
          else ...[
            // Toggle dense / normal list view
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(
                isDense
                    ? Icons.view_agenda_outlined
                    : Icons.table_rows_outlined,
                size: 18,
              ),
              tooltip: isDense ? strings.cardView : strings.tableView,
              onPressed: onToggleDense,
            ),

            // Speed limit mode dropdown
            _buildSpeedModeMenu(context),
          ],

          // Settings
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.settings_outlined, size: 18),
            tooltip: strings.settings,
            onPressed: onOpenSettings,
          ),
        ],
      ),
    );
  }

  Widget _buildSpeedModeMenu(BuildContext context) {
    return PopupMenuButton<SpeedMode>(
      tooltip: context.strings.speedLimiter,
      initialValue: manager.speedMode,
      icon: const Icon(Icons.speed_outlined, size: 18),
      onSelected: (mode) => manager.setSpeedMode(mode),
      itemBuilder: (context) => [
        for (final mode in SpeedMode.values)
          PopupMenuItem<SpeedMode>(value: mode, child: Text(mode.label)),
      ],
    );
  }

  Widget _buildDivider(ColorScheme colorScheme) {
    return Container(width: 1, height: 18, color: colorScheme.outlineVariant);
  }
}

class _ToolbarButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final String? label;
  final VoidCallback? onPressed;
  final bool enabled;
  final Color? iconColor;

  const _ToolbarButton({
    required this.icon,
    required this.tooltip,
    this.label,
    this.onPressed,
    this.enabled = true,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDesktop = MediaQuery.sizeOf(context).width >= 980;

    final color = enabled
        ? (iconColor ?? colorScheme.onSurface)
        : colorScheme.onSurfaceVariant.withValues(alpha: 0.38);

    if (isDesktop && label != null) {
      return TextButton.icon(
        onPressed: enabled ? onPressed : null,
        icon: Icon(icon, size: 16, color: color),
        label: Text(
          label!,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(0, 32),
        ),
      );
    }

    return IconButton(
      icon: Icon(icon, size: 20, color: color),
      tooltip: tooltip,
      onPressed: enabled ? onPressed : null,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    );
  }
}
