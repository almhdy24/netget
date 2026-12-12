# NetGet 1.0.1

Android build 7 · Package `com.elmahdi.netget` · Target Android 16 (API 36)

## English

- A more compact download queue with clearer states, larger controls, and Arabic right-to-left and dark layouts.
- Downloads validate byte ranges before writing. Interrupted transfers resume from the last saved checkpoint when the server still offers the same file.
- The speed limit applies across concurrent downloads. Link checks avoid fetching the file when the host ignores byte-range requests.
- New files are saved in NetGet’s app storage and can be opened or shared from the queue.
- Updated recovery when reopening NetGet after Android stops the app. The ongoing download notification remains available while background transfers are active.

## العربية

- قائمة تنزيلات أكثر اختصاراً، بحالات واضحة وأزرار أكبر، مع واجهة عربية من اليمين إلى اليسار ووضع داكن.
- يتحقق التطبيق من نطاق البايتات قبل الكتابة. عند انقطاع التنزيل، يستأنف من آخر نقطة محفوظة إذا ظلّ الملف نفسه متاحاً على الخادم.
- يشمل حد السرعة التنزيلات المتزامنة مجتمعة. يتوقف فحص الرابط بعد قراءة معلومات الملف إذا تجاهل الخادم طلب النطاق.
- تُحفظ الملفات الجديدة في مساحة تخزين NetGet، ويمكن فتحها أو مشاركتها من القائمة.
- تحسّن استئناف التنزيلات عند فتح NetGet مجدداً بعد إيقاف التطبيق. يظهر إشعار التقدّم أثناء التنزيل في الخلفية.
