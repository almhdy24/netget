import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netget/core/theme.dart';
import 'package:netget/l10n/generated/app_localizations.dart';
import 'package:netget/models/download_status.dart';
import 'package:netget/models/download_task.dart';
import 'package:netget/services/download_manager.dart';
import 'package:netget/ui/home_screen.dart';
import 'widget_test.dart' show TestDownloadRepository;

void main() {
  for (final scene in ['empty', 'queue', 'rtl']) {
    testWidgets('Phone workspace — $scene', (tester) async {
      final rtl = scene == 'rtl';
      final output = Platform.environment['NETGET_CAPTURE'];
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(rtl ? 320 : 393, 852);
      addTearDown(tester.view.reset);

      var theme = rtl ? NetGetTheme.darkTheme() : NetGetTheme.lightTheme();
      if (output != null) {
        await tester.runAsync(() async {
          final fonts = Platform.environment['NETGET_CAPTURE_FONTS']!;
          for (final entry in {
            'Capture UI': '$fonts/Roboto-Regular.ttf',
            'Capture Arabic':
                Platform.environment['NETGET_CAPTURE_ARABIC_FONT'] ??
                '/system/fonts/NotoNaskhArabicUI-Regular.ttf',
            'MaterialIcons': '$fonts/MaterialIcons-Regular.otf',
          }.entries) {
            final loader = FontLoader(entry.key);
            loader.addFont(
              File(entry.value).readAsBytes().then(ByteData.sublistView),
            );
            await loader.load();
          }
        });
        const family = 'Capture UI';
        const fallback = ['Capture Arabic'];
        theme = theme.copyWith(
          textTheme: theme.textTheme.apply(
            fontFamily: family,
            fontFamilyFallback: fallback,
          ),
          primaryTextTheme: theme.primaryTextTheme.apply(
            fontFamily: family,
            fontFamilyFallback: fallback,
          ),
        );
      }

      final repository = TestDownloadRepository();
      if (scene != 'empty') {
        repository.tasks = [
          for (final (name, status, received, total) in [
            ('offline-maps.zip', DownloadStatus.paused, 31666995, 73400320),
            ('study-notes.pdf', DownloadStatus.completed, 14680064, 14680064),
            ('lesson-audio.m4a', DownloadStatus.queued, 0, 5242880),
          ])
            DownloadTask(
              id: name,
              url: 'https://example.com/$name',
              fileName: name,
              savePath: '/tmp/$name',
              status: status,
              downloadedBytes: received,
              totalBytes: total,
              createdAt: DateTime.utc(2026),
            ),
        ];
      }
      final manager = DownloadManager(
        repository: repository,
        autoResumeInterrupted: false,
      );
      await manager.init();
      addTearDown(manager.dispose);
      final mode = ValueNotifier(rtl ? ThemeMode.dark : ThemeMode.light);
      addTearDown(mode.dispose);
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            theme: theme,
            locale: Locale(rtl ? 'ar' : 'en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            debugShowCheckedModeBanner: false,
            home: HomeScreen(manager: manager, themeModeNotifier: mode),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      if (output == null) return;
      await tester.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '$output-$scene.png',
        ).writeAsBytes(png!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
