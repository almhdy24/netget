import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants.dart';
import '../core/design_tokens.dart';
import '../l10n/strings.dart';
import '../core/utils.dart';
import '../data/settings_repository.dart';
import '../models/download_status.dart';
import '../models/download_task.dart';
import '../services/analytics_service.dart';
import '../services/download_manager.dart';
import '../services/notification_permission_service.dart';
import 'details/download_details_screen.dart';
import 'dialogs/about_dialog.dart';
import 'dialogs/analytics_prompt_dialog.dart';
import 'dialogs/batch_add_dialog.dart';
import 'dialogs/queue_scheduler_dialog.dart';
import 'dialogs/theme_dialog.dart';
import 'settings/settings_dialog.dart';
import 'shortcuts/app_shortcuts.dart';
import 'widgets/add_download_sheet.dart';
import 'widgets/category_sidebar.dart';
import 'widgets/desktop_toolbar.dart';
import 'widgets/download_card.dart';
import 'widgets/download_status_footer.dart';
import 'widgets/empty_state_view.dart';
import 'widgets/notification_permission_banner.dart';
import 'widgets/selection_action_bar.dart';
import 'widgets/brand_mark.dart';
import 'widgets/thread_empty_state.dart';

enum _FilterTab { all, active, completed, queued, paused, failed }

enum _SortOption { dateDesc, dateAsc, nameAsc, sizeDesc, speedDesc }

class HomeScreen extends StatefulWidget {
  final DownloadManager manager;
  final ValueNotifier<ThemeMode> themeModeNotifier;
  final NotificationPermissionService? permissionService;
  final SettingsRepository? settingsRepository;
  final ValueChanged<String>? onLanguageChanged;

  const HomeScreen({
    super.key,
    required this.manager,
    required this.themeModeNotifier,
    this.permissionService,
    this.settingsRepository,
    this.onLanguageChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  _FilterTab _selectedTab = _FilterTab.all;
  DownloadCategory _selectedCategory = DownloadCategory.all;
  _SortOption _sortOption = _SortOption.dateDesc;
  bool _isDense = false;
  bool _isSearchOpen = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final Set<String> _selectedTaskIds = {};
  bool get _isSelectionMode => _selectedTaskIds.isNotEmpty;

  String? _selectedTaskId;
  late final NotificationPermissionService _permissionService;
  String? _lastCheckedClipboard;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AnalyticsService.screenView('home');
    _permissionService =
        widget.permissionService ?? NotificationPermissionService();
    _permissionService.addListener(_onPermissionChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.settingsRepository != null) {
        showFirstRunAnalyticsPrompt(context, widget.settingsRepository!);
      }
      _checkClipboard();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkClipboard();
    }
  }

  void _onPermissionChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _permissionService.removeListener(_onPermissionChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim();
      if (text == null || text.isEmpty) return;
      if (text == _lastCheckedClipboard) return;
      _lastCheckedClipboard = text;

      final lines = text
          .split(RegExp(r'[\r\n]+'))
          .map((l) => l.trim())
          .where((l) => l.startsWith('http://') || l.startsWith('https://'))
          .toList();

      if (lines.length > 1) {
        if (!mounted) return;
        final isRtl = Directionality.of(context) == TextDirection.rtl;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isRtl
                  ? 'روابط متعددة في الحافظة (${lines.length} رابط)'
                  : 'Multiple links in clipboard (${lines.length} URLs)',
            ),
            action: SnackBarAction(
              label: isRtl ? 'إضافة دفعة' : 'Batch Add',
              onPressed: () => _showBatchAddDialog(initialText: text),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      } else if (lines.length == 1) {
        final url = lines.first;
        final fileName = NetGetUtils.extractFileNameFromUrl(url);
        if (!mounted) return;
        final isRtl = Directionality.of(context) == TextDirection.rtl;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isRtl
                  ? 'رابط في الحافظة: ${NetGetUtils.middleEllipsis(fileName, maxLength: 25)}'
                  : 'Link in clipboard: ${NetGetUtils.middleEllipsis(fileName, maxLength: 25)}',
            ),
            action: SnackBarAction(
              label: isRtl ? 'تحميل' : 'Download',
              onPressed: () => _showAddSheet(initialUrl: url),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (_) {}
  }

  void _showBatchAddDialog({String? initialText}) {
    BatchAddDialog.show(
      context,
      manager: widget.manager,
      initialText: initialText,
    );
  }

  void _showAddSheet({String? initialUrl}) {
    AddDownloadSheet.show(
      context,
      manager: widget.manager,
      permissionService: _permissionService,
      initialUrl: initialUrl,
      onOpenExisting: (task) {
        setState(() => _selectedTaskId = task.id);
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                DownloadDetailsScreen(manager: widget.manager, taskId: task.id),
          ),
        );
      },
    );
  }

  List<DownloadTask> _getFilteredTasks() {
    var list = List<DownloadTask>.from(widget.manager.tasks);

    // Filter by tab
    switch (_selectedTab) {
      case _FilterTab.all:
        break;
      case _FilterTab.active:
        list = list
            .where((t) => t.status == DownloadStatus.downloading)
            .toList();
        break;
      case _FilterTab.completed:
        list = list.where((t) => t.status.isCompleted).toList();
        break;
      case _FilterTab.queued:
        list = list.where((t) => t.status == DownloadStatus.queued).toList();
        break;
      case _FilterTab.paused:
        list = list.where((t) => t.status == DownloadStatus.paused).toList();
        break;
      case _FilterTab.failed:
        list = list
            .where(
              (t) =>
                  t.status == DownloadStatus.failed ||
                  t.status == DownloadStatus.cancelled,
            )
            .toList();
        break;
    }

    // Filter by category
    if (_selectedCategory != DownloadCategory.all) {
      list = list.where((t) => t.category == _selectedCategory).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((t) {
        return t.fileName.toLowerCase().contains(q) ||
            t.url.toLowerCase().contains(q);
      }).toList();
    }

    // Sort
    switch (_sortOption) {
      case _SortOption.dateDesc:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case _SortOption.dateAsc:
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case _SortOption.nameAsc:
        list.sort(
          (a, b) =>
              a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase()),
        );
        break;
      case _SortOption.sizeDesc:
        list.sort((a, b) => b.totalBytes.compareTo(a.totalBytes));
        break;
      case _SortOption.speedDesc:
        list.sort((a, b) => b.speedBytesPerSec.compareTo(a.speedBytesPerSec));
        break;
    }

    return list;
  }

  Map<DownloadCategory, int> _getCategoryCounts() {
    final counts = <DownloadCategory, int>{};
    for (final task in widget.manager.tasks) {
      counts[task.category] = (counts[task.category] ?? 0) + 1;
    }
    counts[DownloadCategory.all] = widget.manager.tasks.length;
    return counts;
  }

  void _toggleSelectAll(List<DownloadTask> visibleTasks) {
    setState(() {
      if (_selectedTaskIds.length == visibleTasks.length) {
        _selectedTaskIds.clear();
      } else {
        _selectedTaskIds.clear();
        _selectedTaskIds.addAll(visibleTasks.map((t) => t.id));
      }
    });
  }

  void _bulkResume() {
    for (final id in _selectedTaskIds) {
      widget.manager.resumeDownload(id);
    }
  }

  void _bulkPause() {
    for (final id in _selectedTaskIds) {
      widget.manager.pauseDownload(id);
    }
  }

  Future<void> _bulkDelete() async {
    final count = _selectedTaskIds.length;
    var alsoDeleteFiles = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Delete Downloads'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Remove $count selected downloads?'),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: alsoDeleteFiles,
                title: const Text(
                  'Also delete downloaded files from disk',
                  style: TextStyle(fontSize: 12.5),
                ),
                onChanged: (val) {
                  setDialogState(() => alsoDeleteFiles = val ?? false);
                },
              ),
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
        ),
      ),
    );

    if (confirmed == true) {
      for (final id in _selectedTaskIds.toList()) {
        await widget.manager.deleteTask(id, deleteFile: alsoDeleteFiles);
      }
      setState(() {
        _selectedTaskIds.clear();
        _selectedTaskId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: AppShortcuts.shortcuts,
      child: Actions(
        actions: {
          AddNewDownloadIntent: CallbackAction<AddNewDownloadIntent>(
            onInvoke: (_) {
              _showAddSheet();
              return null;
            },
          ),
          TogglePauseResumeIntent: CallbackAction<TogglePauseResumeIntent>(
            onInvoke: (_) {
              if (widget.manager.activeTasks.isNotEmpty) {
                widget.manager.pauseAll();
              } else {
                widget.manager.resumeAll();
              }
              return null;
            },
          ),
          DeleteSelectedIntent: CallbackAction<DeleteSelectedIntent>(
            onInvoke: (_) {
              if (_isSelectionMode) {
                _bulkDelete();
              }
              return null;
            },
          ),
          SelectAllIntent: CallbackAction<SelectAllIntent>(
            onInvoke: (_) {
              _toggleSelectAll(_getFilteredTasks());
              return null;
            },
          ),
          EscapeIntent: CallbackAction<EscapeIntent>(
            onInvoke: (_) {
              setState(() {
                _selectedTaskIds.clear();
              });
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWideScreen = constraints.maxWidth >= 768;
              final filteredTasks = _getFilteredTasks();

              return Scaffold(
                appBar: _isSelectionMode
                    ? SelectionActionBar(
                        selectedCount: _selectedTaskIds.length,
                        onClearSelection: () =>
                            setState(() => _selectedTaskIds.clear()),
                        onSelectAll: () => _toggleSelectAll(filteredTasks),
                        onResumeSelected: _bulkResume,
                        onPauseSelected: _bulkPause,
                        onDeleteSelected: _bulkDelete,
                      )
                    : _buildStandardAppBar(context),
                bottomNavigationBar: isWideScreen || _isSelectionMode
                    ? null
                    : _buildMobileActions(context),
                body: Column(
                  children: [
                    if (isWideScreen)
                      DesktopToolbar(
                        manager: widget.manager,
                        onAddLink: () => _showAddSheet(),
                        onBatchAdd: () => _showBatchAddDialog(),
                        onOpenSettings: () => _openSettings(context),
                        isSelectionMode: _isSelectionMode,
                        onDeleteSelected: _bulkDelete,
                        isDense: _isDense,
                        onToggleDense: () =>
                            setState(() => _isDense = !_isDense),
                      ),

                    // Notification banner if permission missing
                    NotificationPermissionBanner(
                      permissionService: _permissionService,
                    ),

                    // Main view (Wide screen layout vs Mobile layout)
                    Expanded(
                      child: isWideScreen
                          ? _buildWideScreenLayout(context)
                          : _buildMobileLayout(context),
                    ),

                    // Compact status footer
                    SafeArea(
                      top: false,
                      bottom: isWideScreen || _isSelectionMode,
                      child: DownloadStatusFooter(manager: widget.manager),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openSettings(BuildContext context) => SettingsScreen.show(
    context,
    settingsRepository: widget.settingsRepository,
    themeModeNotifier: widget.themeModeNotifier,
    manager: widget.manager,
    onLanguageChanged: widget.onLanguageChanged,
  );

  Widget _buildMobileActions(BuildContext context) {
    final strings = context.strings;
    final color = Theme.of(context).colorScheme;
    return Material(
      color: color.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ThreadTokens.space12,
            vertical: ThreadTokens.space4,
          ),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _showAddSheet,
                  icon: const Icon(Icons.add),
                  label: Text(strings.addUrl),
                ),
              ),
              PopupMenuButton<VoidCallback>(
                tooltip: strings.moreActions,
                icon: const Icon(Icons.playlist_play),
                onSelected: (action) => action(),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _showBatchAddDialog,
                    child: Text(strings.batchAdd),
                  ),
                  PopupMenuItem(
                    enabled: widget.manager.activeTasks.isNotEmpty,
                    value: () => widget.manager.pauseAll(),
                    child: Text(strings.pauseAll),
                  ),
                  PopupMenuItem(
                    enabled:
                        widget.manager.pausedTasks.isNotEmpty ||
                        widget.manager.failedTasks.isNotEmpty,
                    value: () => widget.manager.resumeAll(),
                    child: Text(strings.resumeAll),
                  ),
                  PopupMenuItem(
                    value: () => setState(() => _isDense = !_isDense),
                    child: Text(
                      _isDense ? strings.cardView : strings.tableView,
                    ),
                  ),
                ],
              ),
              IconButton(
                tooltip: strings.settings,
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => _openSettings(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildStandardAppBar(BuildContext context) {
    final strings = context.strings;
    if (_isSearchOpen) {
      return AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 20),
          onPressed: () {
            setState(() {
              _isSearchOpen = false;
              _searchQuery = '';
              _searchController.clear();
            });
          },
        ),
        title: TextField(
          controller: _searchController,
          autofocus: true,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: strings.searchHint,
            border: InputBorder.none,
          ),
          onChanged: (q) => setState(() => _searchQuery = q.trim()),
        ),
        actions: [
          if (_searchQuery.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear, size: 18),
              onPressed: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
            ),
        ],
      );
    }

    return AppBar(
      titleSpacing: ThreadTokens.space12,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const NetGetMark(),
          const SizedBox(width: ThreadTokens.space8),
          Flexible(
            child: Text(
              strings.appName,
              textDirection: TextDirection.ltr,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search, size: 20),
          tooltip: strings.search,
          onPressed: () => setState(() => _isSearchOpen = true),
        ),
        PopupMenuButton<_SortOption>(
          icon: const Icon(Icons.sort, size: 20),
          tooltip: strings.sort,
          initialValue: _sortOption,
          onSelected: (opt) => setState(() => _sortOption = opt),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: _SortOption.dateDesc,
              child: Text(strings.newest),
            ),
            PopupMenuItem(
              value: _SortOption.dateAsc,
              child: Text(strings.oldest),
            ),
            PopupMenuItem(
              value: _SortOption.nameAsc,
              child: Text(strings.byName),
            ),
            PopupMenuItem(
              value: _SortOption.sizeDesc,
              child: Text(strings.largest),
            ),
            PopupMenuItem(
              value: _SortOption.speedDesc,
              child: Text(strings.fastest),
            ),
          ],
        ),
        PopupMenuButton<DownloadCategory>(
          icon: const Icon(Icons.filter_list),
          tooltip: strings.fileType,
          initialValue: _selectedCategory,
          onSelected: (category) =>
              setState(() => _selectedCategory = category),
          itemBuilder: (context) => [
            for (final category in DownloadCategory.values)
              PopupMenuItem(
                value: category,
                child: Text(localizedCategory(strings, category)),
              ),
          ],
        ),
        PopupMenuButton<VoidCallback>(
          tooltip: strings.moreActions,
          onSelected: (action) => action(),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: () => showQueueSchedulerDialog(context, widget.manager),
              child: Text(strings.queueScheduler),
            ),
            PopupMenuItem(
              value: () =>
                  showThemeSelectionDialog(context, widget.themeModeNotifier),
              child: Text(strings.theme),
            ),
            PopupMenuItem(
              value: () => showNetGetAboutDialog(context),
              child: Text(strings.aboutApp),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWideScreenLayout(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.manager,
      builder: (context, _) {
        final filteredTasks = _getFilteredTasks();
        final counts = _getCategoryCounts();

        return Row(
          children: [
            // Left category navigation rail
            CategorySidebar(
              isRail: true,
              selectedCategory: _selectedCategory,
              categoryCounts: counts,
              onCategorySelected: (cat) =>
                  setState(() => _selectedCategory = cat),
            ),

            // Middle: Task list
            Expanded(
              flex: 5,
              child: Column(
                children: [
                  _buildFilterTabBar(context),
                  Expanded(child: _buildTaskList(context, filteredTasks)),
                ],
              ),
            ),

            // Right: Detail pane if a task is selected
            if (_selectedTaskId != null) ...[
              const VerticalDivider(width: 1),
              Expanded(
                flex: 4,
                child: DownloadDetailsScreen(
                  manager: widget.manager,
                  taskId: _selectedTaskId!,
                  isPaneMode: true,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.manager,
      builder: (context, _) {
        final filteredTasks = _getFilteredTasks();
        return Column(
          children: [
            _buildFilterTabBar(context),
            // Download list
            Expanded(child: _buildTaskList(context, filteredTasks)),
          ],
        );
      },
    );
  }

  Widget _buildFilterTabBar(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final strings = context.strings;
    final labels = {
      _FilterTab.all: strings.categoryAll,
      _FilterTab.active: strings.activeDownloads,
      _FilterTab.completed: strings.completedDownloads,
      _FilterTab.queued: strings.queuedDownloads,
      _FilterTab.paused: strings.pausedDownloads,
      _FilterTab.failed: strings.failedDownloads,
    };
    return ColoredBox(
      color: colors.surface,
      child: SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: ThreadTokens.space8),
          children: [
            for (final tab in _FilterTab.values)
              Semantics(
                selected: _selectedTab == tab,
                child: InkWell(
                  onTap: () => setState(() => _selectedTab = tab),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: ThreadTokens.space12,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 2,
                          color: _selectedTab == tab
                              ? colors.primary
                              : colors.outlineVariant,
                        ),
                      ),
                    ),
                    child: Text(
                      labels[tab]!,
                      style: TextStyle(
                        color: _selectedTab == tab
                            ? colors.primary
                            : colors.onSurfaceVariant,
                        fontWeight: _selectedTab == tab
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskList(
    BuildContext context,
    List<DownloadTask> filteredTasks,
  ) {
    final strings = context.strings;
    if (filteredTasks.isEmpty) {
      if (_searchQuery.isEmpty && widget.manager.tasks.isEmpty) {
        return ThreadEmptyState(
          onPasteUrl: (url) => _showAddSheet(initialUrl: url),
        );
      }
      return EmptyStateView(
        icon: Icons.inbox_outlined,
        title: _searchQuery.isNotEmpty
            ? strings.noMatches
            : strings.filteredEmpty,
        message: localizedCategory(strings, _selectedCategory),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: filteredTasks.length,
      itemBuilder: (context, index) {
        final task = filteredTasks[index];
        final isCurrent = task.id == _selectedTaskId;

        return DownloadCard(
          key: ValueKey(task.id),
          task: task,
          manager: widget.manager,
          isDense: _isDense,
          isSelected: _isSelectionMode
              ? _selectedTaskIds.contains(task.id)
              : isCurrent,
          isSelectionMode: _isSelectionMode,
          onTap: () {
            setState(() => _selectedTaskId = task.id);
            final isWideScreen = MediaQuery.sizeOf(context).width >= 768;
            if (!isWideScreen) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DownloadDetailsScreen(
                    manager: widget.manager,
                    taskId: task.id,
                  ),
                ),
              );
            }
          },
          onSelectChanged: (sel) {
            setState(() {
              if (sel) {
                _selectedTaskIds.add(task.id);
              } else {
                _selectedTaskIds.remove(task.id);
              }
            });
          },
        );
      },
    );
  }
}
