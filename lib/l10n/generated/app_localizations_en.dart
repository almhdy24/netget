// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'NetGet';

  @override
  String get appFullName => 'NetGet Download Manager';

  @override
  String get appSubtitle => 'Download manager';

  @override
  String get addUrl => 'Add URL';

  @override
  String get startNow => 'Start now';

  @override
  String get downloadLater => 'Download later';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get retry => 'Retry';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get open => 'Open';

  @override
  String get openFolder => 'Open folder';

  @override
  String get copyLink => 'Copy link';

  @override
  String get shareFile => 'Share file';

  @override
  String get resumeAll => 'Resume all';

  @override
  String get pauseAll => 'Pause all';

  @override
  String get deleteSelected => 'Delete selected';

  @override
  String get selectAll => 'Select all';

  @override
  String get clearSelection => 'Clear selection';

  @override
  String selectedCount(Object count) {
    return '$count selected';
  }

  @override
  String get settings => 'Settings';

  @override
  String get theme => 'Theme';

  @override
  String get appearance => 'Appearance';

  @override
  String get systemTheme => 'System default';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get privacy => 'Privacy';

  @override
  String get anonymousAnalytics => 'Anonymous usage statistics';

  @override
  String get anonymousAnalyticsDesc =>
      'Shares anonymous crash and performance metrics to improve NetGet. URLs, filenames, and personal info are never collected.';

  @override
  String get maxConcurrentDownloads => 'Max concurrent downloads';

  @override
  String get connectionsPerDownload => 'Connections per download';

  @override
  String get downloadOverWifiOnly => 'Download over Wi-Fi only';

  @override
  String get completionSoundEffects => 'Completion sound effects';

  @override
  String get speedLimiter => 'Speed limiter';

  @override
  String get unlimited => 'Unlimited';

  @override
  String get general => 'General';

  @override
  String get segments => 'Segments';

  @override
  String get speedGraph => 'Speed Graph';

  @override
  String get log => 'Log';

  @override
  String get connectionMap => 'Connection Map';

  @override
  String get segmentDetails => 'Segment Details';

  @override
  String get copyLog => 'Copy Log';

  @override
  String get noDownloads => 'No downloads in this category';

  @override
  String get noDownloadsDesc => 'Add a file link to start a download.';

  @override
  String get pasteFromClipboard => 'Paste from clipboard';

  @override
  String get categoryAll => 'All';

  @override
  String get categoryVideo => 'Video';

  @override
  String get categoryAudio => 'Audio';

  @override
  String get categoryImages => 'Images';

  @override
  String get categoryDocuments => 'Documents';

  @override
  String get categoryArchives => 'Archives';

  @override
  String get categoryApps => 'Apps';

  @override
  String get categoryOther => 'Other';

  @override
  String get sloganNeverStartFromZero => 'We never start from zero';

  @override
  String get dataBudget => 'Data Budget';

  @override
  String get freeWindows => 'Free Windows';

  @override
  String get nearbyShare => 'Nearby Share';

  @override
  String get batchAdd => 'Batch Add';

  @override
  String get integrityVerification => 'Integrity Verification';

  @override
  String get resilienceInsights => 'Resilience Insights';

  @override
  String get preservedData => 'Preserved Data';

  @override
  String get recoveredDrops => 'Recovered Drops';

  @override
  String get mirrors => 'Mirrors';

  @override
  String get threads => 'Download Threads';

  @override
  String get easternDigits => 'Eastern Arabic Digits (١، ٢، ٣)';

  @override
  String get queueEmpty => 'No downloads yet';

  @override
  String get noMatches => 'No matching downloads';

  @override
  String get filteredEmpty => 'No downloads match these filters';

  @override
  String get searchHint => 'Search by name or link';

  @override
  String get search => 'Search';

  @override
  String get sort => 'Sort by';

  @override
  String get newest => 'Newest first';

  @override
  String get oldest => 'Oldest first';

  @override
  String get byName => 'File name';

  @override
  String get largest => 'Largest first';

  @override
  String get fastest => 'Fastest first';

  @override
  String get queueScheduler => 'Queue schedule';

  @override
  String get aboutApp => 'About NetGet';

  @override
  String get activeDownloads => 'Active';

  @override
  String get completedDownloads => 'Completed';

  @override
  String get queuedDownloads => 'Queued';

  @override
  String get pausedDownloads => 'Paused';

  @override
  String get failedDownloads => 'Failed';

  @override
  String get cancelledDownloads => 'Cancelled';

  @override
  String get waitingForNetwork => 'Waiting for network';

  @override
  String get cardView => 'Card view';

  @override
  String get tableView => 'Compact view';

  @override
  String get fileType => 'File type';

  @override
  String get peakSpeed => 'Peak';

  @override
  String get graphNow => 'Now';

  @override
  String get invalidClipboard => 'Copy a valid download link first.';

  @override
  String get browseFileLink => 'Open in browser';

  @override
  String get refreshFileLink => 'Update link';

  @override
  String get moreActions => 'More actions';

  @override
  String get downloadLink => 'Download URL';

  @override
  String get analyzingLink => 'Checking link…';

  @override
  String get checkLink => 'Check link again';

  @override
  String get scheduleEnabled => 'Run on a schedule';

  @override
  String get queueName => 'Queue';

  @override
  String get startTime => 'Start time';

  @override
  String get stopTime => 'Stop time';

  @override
  String get statistics => 'Statistics';

  @override
  String get idle => 'Idle';

  @override
  String get speedLastMinute => 'Transfer speed · Last 60 seconds';

  @override
  String get currentSpeed => 'Current speed';

  @override
  String get averageSpeed => 'Average speed';
}
