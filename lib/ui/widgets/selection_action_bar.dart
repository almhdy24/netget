import '../../l10n/strings.dart';
import 'package:flutter/material.dart';

class SelectionActionBar extends StatelessWidget
    implements PreferredSizeWidget {
  final int selectedCount;
  final VoidCallback onClearSelection;
  final VoidCallback onSelectAll;
  final VoidCallback onResumeSelected;
  final VoidCallback onPauseSelected;
  final VoidCallback onDeleteSelected;

  const SelectionActionBar({
    super.key,
    required this.selectedCount,
    required this.onClearSelection,
    required this.onSelectAll,
    required this.onResumeSelected,
    required this.onPauseSelected,
    required this.onDeleteSelected,
  });

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final strings = context.strings;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return AppBar(
      toolbarHeight: 48,
      leading: IconButton(
        icon: const Icon(Icons.close, size: 20),
        tooltip: strings.clearSelection,
        onPressed: onClearSelection,
      ),
      title: Text(
        strings.selectedCount(selectedCount),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.select_all, size: 20),
          tooltip: strings.selectAll,
          onPressed: onSelectAll,
        ),
        IconButton(
          icon: const Icon(Icons.play_arrow, size: 20),
          tooltip: rtl ? 'استئناف المحدد' : 'Resume selected',
          onPressed: onResumeSelected,
        ),
        IconButton(
          icon: const Icon(Icons.pause, size: 20),
          tooltip: rtl ? 'إيقاف المحدد مؤقتاً' : 'Pause selected',
          onPressed: onPauseSelected,
        ),
        IconButton(
          icon: Icon(Icons.delete_outline, size: 20, color: colorScheme.error),
          tooltip: strings.deleteSelected,
          onPressed: onDeleteSelected,
        ),
      ],
    );
  }
}
