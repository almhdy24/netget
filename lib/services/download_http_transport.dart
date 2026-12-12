import 'dart:io';
import '../core/constants.dart';

/// Shared URL and redirect rules for download probes, transfers, and sidecars.
class DownloadHttpTransport {
  static Uri? parseUrl(String input) {
    final uri = Uri.tryParse(input.trim());
    if (uri == null ||
        !(uri.isScheme('http') || uri.isScheme('https')) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri.removeFragment();
  }

  static bool sameOrigin(Uri a, Uri b) =>
      a.scheme == b.scheme && a.host == b.host && a.port == b.port;

  static Future<({HttpClientResponse response, Uri url})> get(
    HttpClient client,
    Uri url, {
    Map<String, String> headers = const {},
    Future<void> Function(Uri)? beforeRequest,
  }) async {
    const redirectStatuses = {301, 302, 303, 307, 308};
    final initial = parseUrl(url.toString());
    if (initial == null) throw const FormatException('Invalid download link');

    var target = initial;
    var allowOriginHeaders = true;
    for (var redirects = 0; ; redirects++) {
      await beforeRequest?.call(target);
      final request = await client
          .getUrl(target)
          .timeout(NetGetConstants.connectTimeout);
      request.followRedirects = false;
      request.headers.set(
        HttpHeaders.userAgentHeader,
        NetGetConstants.userAgent,
      );
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      for (final entry in headers.entries) {
        final name = entry.key.toLowerCase();
        if (name == HttpHeaders.hostHeader ||
            name == HttpHeaders.acceptEncodingHeader ||
            name == HttpHeaders.contentLengthHeader ||
            name == HttpHeaders.transferEncodingHeader ||
            name == HttpHeaders.connectionHeader) {
          continue;
        }
        if (allowOriginHeaders ||
            name == HttpHeaders.rangeHeader ||
            name == HttpHeaders.ifRangeHeader) {
          request.headers.set(name, entry.value);
        }
      }
      final response = await request.close().timeout(
        NetGetConstants.connectTimeout,
      );
      if (!redirectStatuses.contains(response.statusCode)) {
        return (response: response, url: target);
      }

      final location = response.headers.value(HttpHeaders.locationHeader);
      await response.listen(null).cancel();
      if (location == null || redirects >= 5) {
        throw const FormatException('Invalid or excessive redirects');
      }
      final next = parseUrl(target.resolve(location).toString());
      if (next == null ||
          (target.isScheme('https') && !next.isScheme('https'))) {
        throw const FormatException('Unsafe redirect destination');
      }
      // Once left behind, credentials never reappear later in the chain.
      allowOriginHeaders = allowOriginHeaders && sameOrigin(initial, next);
      target = next;
    }
  }
}
