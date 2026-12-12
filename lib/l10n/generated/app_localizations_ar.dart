// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'NetGet';

  @override
  String get appFullName => 'NetGet لإدارة التنزيلات';

  @override
  String get appSubtitle => 'مدير التنزيلات';

  @override
  String get addUrl => 'إضافة رابط';

  @override
  String get startNow => 'ابدأ الآن';

  @override
  String get downloadLater => 'تنزيل لاحقاً';

  @override
  String get cancel => 'إلغاء';

  @override
  String get close => 'إغلاق';

  @override
  String get save => 'حفظ';

  @override
  String get delete => 'حذف';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get pause => 'إيقاف مؤقت';

  @override
  String get resume => 'استئناف';

  @override
  String get open => 'فتح';

  @override
  String get openFolder => 'فتح المجلد';

  @override
  String get copyLink => 'نسخ الرابط';

  @override
  String get shareFile => 'مشاركة الملف';

  @override
  String get resumeAll => 'استئناف الكل';

  @override
  String get pauseAll => 'إيقاف الكل';

  @override
  String get deleteSelected => 'حذف المحدد';

  @override
  String get selectAll => 'تحديد الكل';

  @override
  String get clearSelection => 'إلغاء التحديد';

  @override
  String selectedCount(Object count) {
    return 'تم تحديد $count';
  }

  @override
  String get settings => 'الإعدادات';

  @override
  String get theme => 'المظهر';

  @override
  String get appearance => 'المظهر والسمة';

  @override
  String get systemTheme => 'تلقائي (حسب النظام)';

  @override
  String get lightTheme => 'فاتح';

  @override
  String get darkTheme => 'داكن';

  @override
  String get privacy => 'الخصوصية';

  @override
  String get anonymousAnalytics => 'إحصائيات الاستخدام المجهولة';

  @override
  String get anonymousAnalyticsDesc =>
      'تساعد في تحسين التطبيق بإرسال مقاييس الأداء والأخطاء فقط. لا يتم إرسال روابط أو أسماء ملفات أو بيانات خاصة إطلاقاً.';

  @override
  String get maxConcurrentDownloads => 'التحميلات المتزامنة القصوى';

  @override
  String get connectionsPerDownload => 'أجزاء الاتصال لكل تحميل';

  @override
  String get downloadOverWifiOnly => 'التحميل عبر واي-فاي فقط';

  @override
  String get completionSoundEffects => 'أصوات إشعار الاكتمال';

  @override
  String get speedLimiter => 'محدد السرعة';

  @override
  String get unlimited => 'غير محدود';

  @override
  String get general => 'عام';

  @override
  String get segments => 'الأجزاء';

  @override
  String get speedGraph => 'رسم السرعة';

  @override
  String get log => 'السجل';

  @override
  String get connectionMap => 'خريطة الاتصالات';

  @override
  String get segmentDetails => 'تفاصيل الأجزاء';

  @override
  String get copyLog => 'نسخ السجل';

  @override
  String get noDownloads => 'لا توجد تنزيلات في هذا القسم';

  @override
  String get noDownloadsDesc => 'أضف رابط ملف لبدء التنزيل.';

  @override
  String get pasteFromClipboard => 'لصق من الحافظة';

  @override
  String get categoryAll => 'الكل';

  @override
  String get categoryVideo => 'فيديو';

  @override
  String get categoryAudio => 'صوتيات';

  @override
  String get categoryImages => 'صور';

  @override
  String get categoryDocuments => 'مستندات';

  @override
  String get categoryArchives => 'أرشيف';

  @override
  String get categoryApps => 'تطبيقات';

  @override
  String get categoryOther => 'أخرى';

  @override
  String get sloganNeverStartFromZero => 'ما بنبدأ من الصفر';

  @override
  String get dataBudget => 'ميزانية البيانات';

  @override
  String get freeWindows => 'الساعات المجانية';

  @override
  String get nearbyShare => 'شارك بالقرب';

  @override
  String get batchAdd => 'إضافة دفعة روابط';

  @override
  String get integrityVerification => 'فحص سلامة الملف';

  @override
  String get resilienceInsights => 'رؤى الصمود';

  @override
  String get preservedData => 'بيانات تم إنقاذها';

  @override
  String get recoveredDrops => 'انقطاعات تم تجاوزها';

  @override
  String get mirrors => 'روابط بديلة (Mirrors)';

  @override
  String get threads => 'خيوط التحميل';

  @override
  String get easternDigits => 'الأرقام المشرقية (١، ٢، ٣)';

  @override
  String get queueEmpty => 'لا توجد تنزيلات بعد';

  @override
  String get noMatches => 'لا توجد تنزيلات مطابقة';

  @override
  String get filteredEmpty => 'لا توجد تنزيلات مطابقة لهذه الفلاتر';

  @override
  String get searchHint => 'ابحث بالاسم أو الرابط';

  @override
  String get search => 'بحث';

  @override
  String get sort => 'ترتيب حسب';

  @override
  String get newest => 'الأحدث أولاً';

  @override
  String get oldest => 'الأقدم أولاً';

  @override
  String get byName => 'اسم الملف';

  @override
  String get largest => 'الأكبر أولاً';

  @override
  String get fastest => 'الأسرع أولاً';

  @override
  String get queueScheduler => 'جدولة التنزيلات';

  @override
  String get aboutApp => 'عن NetGet';

  @override
  String get activeDownloads => 'جارٍ التنزيل';

  @override
  String get completedDownloads => 'مكتملة';

  @override
  String get queuedDownloads => 'في الانتظار';

  @override
  String get pausedDownloads => 'متوقفة مؤقتاً';

  @override
  String get failedDownloads => 'فشلت';

  @override
  String get cancelledDownloads => 'أُلغيت';

  @override
  String get waitingForNetwork => 'في انتظار الشبكة';

  @override
  String get cardView => 'عرض مفصّل';

  @override
  String get tableView => 'عرض مختصر';

  @override
  String get fileType => 'نوع الملف';

  @override
  String get peakSpeed => 'الذروة';

  @override
  String get graphNow => 'الآن';

  @override
  String get invalidClipboard => 'انسخ رابط تنزيل صالح أولاً.';

  @override
  String get browseFileLink => 'فتح في المتصفح';

  @override
  String get refreshFileLink => 'تحديث الرابط';

  @override
  String get moreActions => 'المزيد من الإجراءات';

  @override
  String get downloadLink => 'رابط التنزيل';

  @override
  String get analyzingLink => 'جارٍ فحص الرابط…';

  @override
  String get checkLink => 'إعادة فحص الرابط';

  @override
  String get scheduleEnabled => 'التنزيل وفق جدول';

  @override
  String get queueName => 'قائمة الانتظار';

  @override
  String get startTime => 'وقت البدء';

  @override
  String get stopTime => 'وقت التوقف';

  @override
  String get statistics => 'الإحصاءات';

  @override
  String get idle => 'لا تنزيل نشط';

  @override
  String get speedLastMinute => 'سرعة التنزيل · آخر ٦٠ ثانية';

  @override
  String get currentSpeed => 'السرعة الحالية';

  @override
  String get averageSpeed => 'متوسط السرعة';
}
