import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:netget/services/download_http_transport.dart';

void main() {
  test('Cross-origin redirects strip credentials and preserve Range', () async {
    final origin = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final destination = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final client = HttpClient();
    addTearDown(() => origin.close(force: true));
    addTearDown(() => destination.close(force: true));
    addTearDown(() => client.close(force: true));

    origin.listen((request) async {
      expect(
        request.headers.value(HttpHeaders.authorizationHeader),
        'Bearer fixture',
      );
      await request.response.redirect(
        Uri.http('127.0.0.1:${destination.port}', '/file'),
      );
    });
    destination.listen((request) async {
      expect(request.headers.value(HttpHeaders.authorizationHeader), isNull);
      expect(request.headers.value(HttpHeaders.cookieHeader), isNull);
      expect(request.headers.value(HttpHeaders.rangeHeader), 'bytes=0-0');
      request.response.write('x');
      await request.response.close();
    });

    final result = await DownloadHttpTransport.get(
      client,
      Uri.http('127.0.0.1:${origin.port}', '/redirect'),
      headers: {
        HttpHeaders.authorizationHeader: 'Bearer fixture',
        HttpHeaders.cookieHeader: 'test=fixture',
        HttpHeaders.rangeHeader: 'bytes=0-0',
      },
    );
    expect(result.url.port, destination.port);
    expect(await result.response.expand((bytes) => bytes).toList(), [120]);
  });

  test('Rejects embedded credentials and non-HTTP transports', () {
    expect(
      DownloadHttpTransport.parseUrl('https://name:pass@example.com'),
      isNull,
    );
    expect(DownloadHttpTransport.parseUrl('file:///sdcard/file.zip'), isNull);
    expect(
      DownloadHttpTransport.parseUrl(
        'https://example.com/file#view',
      )!.hasFragment,
      isFalse,
    );
  });
}
