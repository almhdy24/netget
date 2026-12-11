import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'NetGet'**
  String get appName;

  /// No description provided for @appFullName.
  ///
  /// In en, this message translates to:
  /// **'NetGet Download Manager'**
  String get appFullName;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Download manager'**
  String get appSubtitle;

  /// No description provided for @addUrl.
  ///
  /// In en, this message translates to:
  /// **'Add URL'**
  String get addUrl;

  /// No description provided for @startNow.
  ///
  /// In en, this message translates to:
  /// **'Start now'**
  String get startNow;

  /// No description provided for @downloadLater.
  ///
  /// In en, this message translates to:
  /// **'Download later'**
  String get downloadLater;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @openFolder.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get openFolder;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @shareFile.
  ///
  /// In en, this message translates to:
  /// **'Share file'**
  String get shareFile;

  /// No description provided for @resumeAll.
  ///
  /// In en, this message translates to:
  /// **'Resume all'**
  String get resumeAll;

  /// No description provided for @pauseAll.
  ///
  /// In en, this message translates to:
  /// **'Pause all'**
  String get pauseAll;

  /// No description provided for @deleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get deleteSelected;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @clearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get clearSelection;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedCount(Object count);

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @systemTheme.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemTheme;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @anonymousAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Anonymous usage statistics'**
  String get anonymousAnalytics;

  /// No description provided for @anonymousAnalyticsDesc.
  ///
  /// In en, this message translates to:
  /// **'Shares anonymous crash and performance metrics to improve NetGet. URLs, filenames, and personal info are never collected.'**
  String get anonymousAnalyticsDesc;

  /// No description provided for @maxConcurrentDownloads.
  ///
  /// In en, this message translates to:
  /// **'Max concurrent downloads'**
  String get maxConcurrentDownloads;

  /// No description provided for @connectionsPerDownload.
  ///
  /// In en, this message translates to:
  /// **'Connections per download'**
  String get connectionsPerDownload;

  /// No description provided for @downloadOverWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Download over Wi-Fi only'**
  String get downloadOverWifiOnly;

  /// No description provided for @completionSoundEffects.
  ///
  /// In en, this message translates to:
  /// **'Completion sound effects'**
  String get completionSoundEffects;

  /// No description provided for @speedLimiter.
  ///
  /// In en, this message translates to:
  /// **'Speed limiter'**
  String get speedLimiter;

  /// No description provided for @unlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get unlimited;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @segments.
  ///
  /// In en, this message translates to:
  /// **'Segments'**
  String get segments;

  /// No description provided for @speedGraph.
  ///
  /// In en, this message translates to:
  /// **'Speed Graph'**
  String get speedGraph;

  /// No description provided for @log.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get log;

  /// No description provided for @connectionMap.
  ///
  /// In en, this message translates to:
  /// **'Connection Map'**
  String get connectionMap;

  /// No description provided for @segmentDetails.
  ///
  /// In en, this message translates to:
  /// **'Segment Details'**
  String get segmentDetails;

  /// No description provided for @copyLog.
  ///
  /// In en, this message translates to:
  /// **'Copy Log'**
  String get copyLog;

  /// No description provided for @noDownloads.
  ///
  /// In en, this message translates to:
  /// **'No downloads in this category'**
  String get noDownloads;

  /// No description provided for @noDownloadsDesc.
  ///
  /// In en, this message translates to:
  /// **'Add a file link to start a download.'**
  String get noDownloadsDesc;

  /// No description provided for @pasteFromClipboard.
  ///
  /// In en, this message translates to:
  /// **'Paste from clipboard'**
  String get pasteFromClipboard;

  /// No description provided for @categoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get categoryAll;

  /// No description provided for @categoryVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get categoryVideo;

  /// No description provided for @categoryAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get categoryAudio;

  /// No description provided for @categoryImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get categoryImages;

  /// No description provided for @categoryDocuments.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get categoryDocuments;

  /// No description provided for @categoryArchives.
  ///
  /// In en, this message translates to:
  /// **'Archives'**
  String get categoryArchives;

  /// No description provided for @categoryApps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get categoryApps;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @sloganNeverStartFromZero.
  ///
  /// In en, this message translates to:
  /// **'We never start from zero'**
  String get sloganNeverStartFromZero;

  /// No description provided for @dataBudget.
  ///
  /// In en, this message translates to:
  /// **'Data Budget'**
  String get dataBudget;

  /// No description provided for @freeWindows.
  ///
  /// In en, this message translates to:
  /// **'Free Windows'**
  String get freeWindows;

  /// No description provided for @nearbyShare.
  ///
  /// In en, this message translates to:
  /// **'Nearby Share'**
  String get nearbyShare;

  /// No description provided for @batchAdd.
  ///
  /// In en, this message translates to:
  /// **'Batch Add'**
  String get batchAdd;

  /// No description provided for @integrityVerification.
  ///
  /// In en, this message translates to:
  /// **'Integrity Verification'**
  String get integrityVerification;

  /// No description provided for @resilienceInsights.
  ///
  /// In en, this message translates to:
  /// **'Resilience Insights'**
  String get resilienceInsights;

  /// No description provided for @preservedData.
  ///
  /// In en, this message translates to:
  /// **'Preserved Data'**
  String get preservedData;

  /// No description provided for @recoveredDrops.
  ///
  /// In en, this message translates to:
  /// **'Recovered Drops'**
  String get recoveredDrops;

  /// No description provided for @mirrors.
  ///
  /// In en, this message translates to:
  /// **'Mirrors'**
  String get mirrors;

  /// No description provided for @threads.
  ///
  /// In en, this message translates to:
  /// **'Download Threads'**
  String get threads;

  /// No description provided for @easternDigits.
  ///
  /// In en, this message translates to:
  /// **'Eastern Arabic Digits (١، ٢، ٣)'**
  String get easternDigits;

  /// No description provided for @queueEmpty.
  ///
  /// In en, this message translates to:
  /// **'No downloads yet'**
  String get queueEmpty;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching downloads'**
  String get noMatches;

  /// No description provided for @filteredEmpty.
  ///
  /// In en, this message translates to:
  /// **'No downloads match these filters'**
  String get filteredEmpty;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or link'**
  String get searchHint;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sort;

  /// No description provided for @newest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get newest;

  /// No description provided for @oldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get oldest;

  /// No description provided for @byName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get byName;

  /// No description provided for @largest.
  ///
  /// In en, this message translates to:
  /// **'Largest first'**
  String get largest;

  /// No description provided for @fastest.
  ///
  /// In en, this message translates to:
  /// **'Fastest first'**
  String get fastest;

  /// No description provided for @queueScheduler.
  ///
  /// In en, this message translates to:
  /// **'Queue schedule'**
  String get queueScheduler;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About NetGet'**
  String get aboutApp;

  /// No description provided for @activeDownloads.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeDownloads;

  /// No description provided for @completedDownloads.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completedDownloads;

  /// No description provided for @queuedDownloads.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get queuedDownloads;

  /// No description provided for @pausedDownloads.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get pausedDownloads;

  /// No description provided for @failedDownloads.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failedDownloads;

  /// No description provided for @cancelledDownloads.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelledDownloads;

  /// No description provided for @waitingForNetwork.
  ///
  /// In en, this message translates to:
  /// **'Waiting for network'**
  String get waitingForNetwork;

  /// No description provided for @cardView.
  ///
  /// In en, this message translates to:
  /// **'Card view'**
  String get cardView;

  /// No description provided for @tableView.
  ///
  /// In en, this message translates to:
  /// **'Compact view'**
  String get tableView;

  /// No description provided for @fileType.
  ///
  /// In en, this message translates to:
  /// **'File type'**
  String get fileType;

  /// No description provided for @peakSpeed.
  ///
  /// In en, this message translates to:
  /// **'Peak'**
  String get peakSpeed;

  /// No description provided for @graphNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get graphNow;

  /// No description provided for @invalidClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy a valid download link first.'**
  String get invalidClipboard;

  /// No description provided for @browseFileLink.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get browseFileLink;

  /// No description provided for @refreshFileLink.
  ///
  /// In en, this message translates to:
  /// **'Update link'**
  String get refreshFileLink;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @downloadLink.
  ///
  /// In en, this message translates to:
  /// **'Download URL'**
  String get downloadLink;

  /// No description provided for @analyzingLink.
  ///
  /// In en, this message translates to:
  /// **'Checking link…'**
  String get analyzingLink;

  /// No description provided for @checkLink.
  ///
  /// In en, this message translates to:
  /// **'Check link again'**
  String get checkLink;

  /// No description provided for @scheduleEnabled.
  ///
  /// In en, this message translates to:
  /// **'Run on a schedule'**
  String get scheduleEnabled;

  /// No description provided for @queueName.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queueName;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get startTime;

  /// No description provided for @stopTime.
  ///
  /// In en, this message translates to:
  /// **'Stop time'**
  String get stopTime;

  /// No description provided for @statistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statistics;

  /// No description provided for @idle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get idle;

  /// No description provided for @speedLastMinute.
  ///
  /// In en, this message translates to:
  /// **'Transfer speed · Last 60 seconds'**
  String get speedLastMinute;

  /// No description provided for @currentSpeed.
  ///
  /// In en, this message translates to:
  /// **'Current speed'**
  String get currentSpeed;

  /// No description provided for @averageSpeed.
  ///
  /// In en, this message translates to:
  /// **'Average speed'**
  String get averageSpeed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
