import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/services.dart';
import '../core/segment_planner.dart';
import '../core/utils.dart';
import 'download_http_transport.dart';
import 'token_bucket.dart';

/// Global pool that restricts concurrent HTTP connections per host across all active downloads.
/// The default limit of 6 connections per host follows the standard modern browser convention
/// (RFC 2616 § 8.1.4 historically recommended 2 connections per host).
class HostConnectionPool {
  static final HostConnectionPool defaultPool = HostConnectionPool();

  final int maxConnectionsPerHost;
  final Map<String, int> _activePerHost = {};
  final Map<String, Completer<void>> _slotFreed = {};

  Future<void Function()?> waitForSlot(
    String host,
    Future<void> stopped,
  ) async {
    while (availableSlots(host) == 0) {
      final signal = _slotFreed.putIfAbsent(host, Completer<void>.new);
      final freed = await Future.any([
        signal.future.then((_) => true),
        stopped.then((_) => false),
      ]);
      if (!freed) return null;
    }
    return acquire(host);
  }

  HostConnectionPool({this.maxConnectionsPerHost = 6});

  /// Active connections currently open to [host].
  int activeCount(String host) => _activePerHost[host] ?? 0;

  /// Returns remaining available connection slots for [host].
  int availableSlots(String host) {
    final active = activeCount(host);
    final remaining = maxConnectionsPerHost - active;
    return remaining > 0 ? remaining : 0;
  }

  /// Acquires a connection slot for [host].
  /// Returns a release callback to be invoked when the connection closes.
  void Function() acquire(String host) {
    _activePerHost[host] = activeCount(host) + 1;
    bool released = false;
    return () {
      if (!released) {
        released = true;
        final current = _activePerHost[host] ?? 1;
        if (current <= 1) {
          _activePerHost.remove(host);
        } else {
          _activePerHost[host] = current - 1;
        }
        _slotFreed.remove(host)?.complete();
      }
    };
  }

  /// Clamps requested connections to available slots for [host].
  int clampConnections(String host, int requested) {
    final available = availableSlots(host);
    return requested.clamp(1, max(1, min(available, maxConnectionsPerHost)));
  }

  void reset() {
    _activePerHost.clear();
  }
}

/// Thrown when disk space is exhausted (ENOSPC errno 28 or out of storage).
class DiskSpaceException implements Exception {
  final String message;
  final OSError? osError;

  DiskSpaceException(this.message, {this.osError});

  @override
  String toString() => 'DiskSpaceException: $message';
}

bool _isEnospc(Object error) {
  if (error is FileSystemException) {
    if (error.osError?.errorCode == 28) return true;
    final msg = '${error.message} ${error.osError?.message ?? ''}'
        .toLowerCase();
    if (msg.contains('no space left') ||
        msg.contains('enospc') ||
        msg.contains('disk full')) {
      return true;
    }
  }
  if (error is OSError && error.errorCode == 28) return true;
  return false;
}

/// Thread-safe concurrent file writer ensuring serialized, non-overlapping writes.
class ConcurrentFileWriter {
  final RandomAccessFile _raf;
  Future<void> _writeQueue = Future.value();
  bool _isClosed = false;
  int flushCount = 0;
  int writeCount = 0;
  int _bytesSinceFlush = 0;

  ConcurrentFileWriter(this._raf);

  /// Extends file size to [totalBytes] (sparse file on POSIX) to prepare for random-access writes.
  Future<void> preallocate(int totalBytes) async {
    if (totalBytes > 0) {
      try {
        await _raf.truncate(totalBytes);
      } catch (e) {
        if (_isEnospc(e)) {
          throw DiskSpaceException(
            'No space left on device: unable to preallocate $totalBytes bytes',
            osError: e is FileSystemException ? e.osError : null,
          );
        }
        rethrow;
      }
    }
  }

  /// Atomically seeks to [offset] and writes [bytes] without concurrency races.
  /// Flushes to disk automatically every 256 KB to reduce flash wear on eMMC storage.
  Future<void> writeAt(int offset, List<int> bytes) {
    if (_isClosed) return Future.value();
    final completer = Completer<void>();
    _writeQueue = _writeQueue.then((_) async {
      if (_isClosed) {
        completer.complete();
        return;
      }
      try {
        await _raf.setPosition(offset);
        await _raf.writeFrom(bytes);
        writeCount++;
        _bytesSinceFlush += bytes.length;
        if (_bytesSinceFlush >= 256 * 1024) {
          await _raf.flush();
          flushCount++;
          _bytesSinceFlush = 0;
        }
        completer.complete();
      } catch (e, st) {
        if (_isEnospc(e)) {
          completer.completeError(
            DiskSpaceException(
              'No space left on device: write failed at offset $offset',
              osError: e is FileSystemException ? e.osError : null,
            ),
            st,
          );
        } else {
          completer.completeError(e, st);
        }
      }
    });
    return completer.future;
  }

  Future<void> flush() {
    if (_isClosed) return Future.value();
    final completer = Completer<void>();
    _writeQueue = _writeQueue.then((_) async {
      if (_isClosed) {
        completer.complete();
        return;
      }
      try {
        await _raf.flush();
        flushCount++;
        _bytesSinceFlush = 0;
        completer.complete();
      } catch (e, st) {
        if (_isEnospc(e)) {
          completer.completeError(
            DiskSpaceException(
              'No space left on device during disk flush',
              osError: e is FileSystemException ? e.osError : null,
            ),
            st,
          );
        } else {
          completer.completeError(e, st);
        }
      }
    });
    return completer.future;
  }

  Future<void> close() {
    if (_isClosed) return Future.value();
    _isClosed = true;
    final completer = Completer<void>();
    _writeQueue = _writeQueue.then((_) async {
      try {
        await _raf.close();
      } catch (_) {}
      completer.complete();
    });
    return completer.future;
  }
}

class HtmlServedInsteadOfFileException implements Exception {
  final String message;
  final String? contentType;
  HtmlServedInsteadOfFileException(this.message, {this.contentType});

  @override
  String toString() => message;
}

/// Result metadata returned after link probe.
class LinkProbeResult {
  final bool isRangeSupported;
  final int totalBytes;
  final String? etag;
  final String? lastModified;
  final String? suggestedFileName;
  final String? contentType;

  LinkProbeResult({
    required this.isRangeSupported,
    required this.totalBytes,
    this.etag,
    this.lastModified,
    this.suggestedFileName,
    this.contentType,
  });
}

typedef DiskSpaceChecker = Future<int?> Function(String directoryPath);

Future<int?> defaultDiskSpaceChecker(String directoryPath) async {
  if (Platform.isAndroid) {
    try {
      const platform = MethodChannel('com.elmahdi.netget/engine');
      final availableBytes = await platform.invokeMethod<int>(
        'getFreeDiskSpace',
        {'path': directoryPath},
      );
      if (availableBytes != null && availableBytes > 0) {
        return availableBytes;
      }
    } catch (_) {}
  }
  if (!Platform.isWindows && !Platform.isAndroid) {
    try {
      final result = await Process.run('df', ['-Pk', directoryPath]);
      if (result.exitCode == 0) {
        final lines = (result.stdout as String).trim().split('\n');
        if (lines.length >= 2) {
          final parts = lines[1].split(RegExp(r'\s+'));
          if (parts.length >= 4) {
            final availKb = int.tryParse(parts[3]);
            if (availKb != null) {
              return availKb * 1024;
            }
          }
        }
      }
    } catch (_) {}
  }
  return null;
}

/// Real Multi-Connection Parallel Range Download Engine.
class MultiConnectionDownloader {
  final String id;
  final Uri uri;
  final String savePath;
  final int connectionCount;
  final int maxConnectionsPerHost;
  final HostConnectionPool hostPool;
  final HttpClient Function() clientFactory;
  final void Function(
    int downloadedBytes,
    int totalBytes,
    double speedBytesPerSec,
    List<DownloadSegment> segments,
  )?
  onProgress;
  final Future<void> Function(List<DownloadSegment> segments)? onCheckpoint;
  final void Function(String level, String message)? onLog;
  final DiskSpaceChecker? diskSpaceChecker;
  final Future<ConcurrentFileWriter> Function(File file)? writerFactory;
  final int speedLimitBytesPerSec;
  final TokenBucket? tokenBucket;
  final TokenBucket? taskTokenBucket;
  final String? expectedFileName;
  final Map<String, String> requestHeaders;
  final void Function(int bytes)? onBytesReceived;
  final int maxRetries;

  bool _isPaused = false;
  bool _abortingWorkers = false;
  Future<List<DownloadSegment>>? _checkpointInFlight;
  var _stopRetrying = Completer<void>();
  static final _contentRange = RegExp(r'^bytes (\d+)-(\d+)/(\d+|\*)$');

  bool _isCancelled = false;
  ConcurrentFileWriter? _writer;
  final List<HttpClient> _activeClients = [];
  Uri? _probedUrl;

  List<DownloadSegment> segments = [];
  int totalBytes = -1;
  String? etag;
  String? lastModified;
  String? suggestedFileName;
  bool isRangeSupported = false;

  MultiConnectionDownloader({
    required this.id,
    required this.uri,
    required this.savePath,
    this.connectionCount = 4,
    this.maxConnectionsPerHost = 6,
    HostConnectionPool? hostPool,
    required this.clientFactory,
    this.onProgress,
    this.onCheckpoint,
    this.onLog,
    this.etag,
    this.lastModified,
    this.diskSpaceChecker,
    this.writerFactory,
    this.speedLimitBytesPerSec = 0,
    TokenBucket? tokenBucket,
    this.taskTokenBucket,
    this.expectedFileName,
    this.requestHeaders = const {},
    this.onBytesReceived,
    this.maxRetries = 3,
    List<DownloadSegment>? initialSegments,
  }) : hostPool = hostPool ?? HostConnectionPool.defaultPool,
       tokenBucket =
           tokenBucket ??
           (speedLimitBytesPerSec > 0
               ? TokenBucket(targetBytesPerSec: speedLimitBytesPerSec)
               : null) {
    if (initialSegments != null && initialSegments.isNotEmpty) {
      segments = List.from(initialSegments);
    }
  }

  bool get isPaused => _isPaused;
  bool get isCancelled => _isCancelled;
  ConcurrentFileWriter? get writer => _writer;

  /// Flushes in-flight bytes to disk and triggers an immutable checkpoint.
  Future<List<DownloadSegment>> checkpoint() async {
    final pending = _checkpointInFlight;
    if (pending != null) await pending;
    final operation = _writeCheckpoint();
    _checkpointInFlight = operation;
    try {
      return await operation;
    } finally {
      if (identical(_checkpointInFlight, operation)) _checkpointInFlight = null;
    }
  }

  Future<List<DownloadSegment>> _writeCheckpoint() async {
    // Snapshot before enqueuing the flush. Workers may write again while it runs.
    final snapshot = List<DownloadSegment>.unmodifiable(segments);
    await _writer?.flush();
    await onCheckpoint?.call(snapshot);
    return snapshot;
  }

  bool get _stopped => _isPaused || _isCancelled || _abortingWorkers;

  void _closeConnections() {
    for (final client in _activeClients.toList()) {
      client.close(force: true);
    }
  }

  Future<void> _waitToRetry(Duration delay) {
    return Future.any([Future<void>.delayed(delay), _stopRetrying.future]);
  }

  static Duration? _retryAfter(String? header) {
    if (header == null) return null;
    final seconds = int.tryParse(header.trim());
    if (seconds != null && seconds >= 0) return Duration(seconds: seconds);
    try {
      final wait = HttpDate.parse(header).difference(DateTime.now());
      return wait.isNegative ? Duration.zero : wait;
    } on HttpException {
      return null;
    }
  }

  static bool _retryableStatus(int code) =>
      code == HttpStatus.tooManyRequests ||
      code == HttpStatus.requestTimeout ||
      (code >= 500 && code <= 599 && code != HttpStatus.notImplemented);

  Duration _responseDelay(int code, String? header, int attempt) {
    final requested = _retryAfter(header);
    if (requested != null && requested > const Duration(seconds: 60)) {
      throw DownloadHttpException(
        code,
        message: 'Server requested a longer retry delay',
      );
    }
    return _calculateRetryDelay(code, header, attempt);
  }

  bool _validCheckpoint(int fileLength) {
    if (segments.isEmpty) return false;
    final ordered = segments.toList()
      ..sort((a, b) => a.startByte.compareTo(b.startByte));
    var nextStart = 0;
    for (final segment in ordered) {
      if (segment.index < 0 ||
          segment.index >= segments.length ||
          !identical(segments[segment.index], segment) ||
          segment.startByte != nextStart ||
          segment.segmentLength <= 0 ||
          segment.downloadedBytes < 0 ||
          segment.downloadedBytes > segment.segmentLength ||
          (segment.downloadedBytes > 0 && segment.currentOffset > fileLength) ||
          (segment.isCompleted &&
              segment.downloadedBytes != segment.segmentLength)) {
        return false;
      }
      nextStart = segment.endByte + 1;
    }
    return nextStart == totalBytes;
  }

  bool get canResume =>
      isRangeSupported &&
      (NetGetUtils.isStrongEtag(etag) || (lastModified?.isNotEmpty ?? false));

  void _log(String level, String msg) {
    onLog?.call(level, msg);
  }

  Duration calculateRetryDelayForTesting(
    int statusCode,
    String? retryAfterHeader,
    int attempt,
  ) {
    return _calculateRetryDelay(statusCode, retryAfterHeader, attempt);
  }

  Duration _calculateRetryDelay(
    int statusCode,
    String? retryAfterHeader,
    int attempt,
  ) {
    if (retryAfterHeader != null) {
      final seconds = int.tryParse(retryAfterHeader);
      if (seconds != null) {
        return Duration(seconds: seconds.clamp(0, 60));
      }
      try {
        final date = HttpDate.parse(retryAfterHeader);
        final diff = date.difference(DateTime.now());
        if (!diff.isNegative) {
          return diff > const Duration(seconds: 60)
              ? const Duration(seconds: 60)
              : diff;
        }
      } catch (_) {}
    }
    // Exponential backoff: 300ms, 600ms, 1200ms... capped at 10s (strictly <= 60s)
    final ms = (300 * pow(2, attempt)).toInt().clamp(100, 10000);
    return Duration(milliseconds: ms);
  }

  /// Probes server headers to determine range support, content length, and ETags.
  Future<LinkProbeResult> probeServer({int maxRetries = 3}) async {
    int attempt = 0;
    while (!_stopped) {
      final client = clientFactory();
      _activeClients.add(client);
      void Function()? releaseHostSlot;
      try {
        final validator = NetGetUtils.isStrongEtag(etag) ? etag : lastModified;
        final result = await DownloadHttpTransport.get(
          client,
          uri,
          headers: {
            ...requestHeaders,
            HttpHeaders.rangeHeader: 'bytes=0-0',
            if (validator != null && validator.isNotEmpty)
              HttpHeaders.ifRangeHeader: validator,
          },
          beforeRequest: (url) async {
            releaseHostSlot?.call();
            releaseHostSlot = await hostPool.waitForSlot(
              url.host,
              _stopRetrying.future,
            );
            if (_stopped) throw const HttpException('Download stopped');
          },
        );
        final response = result.response;
        _probedUrl = result.url;
        final statusCode = response.statusCode;

        if (_isPaused || _isCancelled) {
          return LinkProbeResult(isRangeSupported: false, totalBytes: -1);
        }

        if (_retryableStatus(statusCode)) {
          if (attempt >= maxRetries) {
            throw HttpException(
              'Server returned HTTP $statusCode after $maxRetries retries',
              uri: uri,
            );
          }
          final retryAfter = response.headers.value(
            HttpHeaders.retryAfterHeader,
          );
          final delay = _responseDelay(statusCode, retryAfter, attempt);
          _log(
            'WARN',
            'Probe returned HTTP $statusCode. Retrying in ${delay.inMilliseconds}ms (attempt ${attempt + 1}/$maxRetries)...',
          );
          attempt++;
          client.close(force: true);
          releaseHostSlot?.call();
          await _waitToRetry(delay);
          continue;
        }

        if (statusCode == HttpStatus.requestedRangeNotSatisfiable &&
            response.headers.value(HttpHeaders.contentRangeHeader) ==
                'bytes */0') {
          return LinkProbeResult(isRangeSupported: false, totalBytes: 0);
        }
        if (statusCode >= 400) {
          throw HttpException('Server returned HTTP $statusCode', uri: uri);
        }

        final hasRange = statusCode == HttpStatus.partialContent;
        var length = response.contentLength;
        if (hasRange) {
          final range = _contentRange.firstMatch(
            response.headers.value(HttpHeaders.contentRangeHeader) ?? '',
          );
          final size = int.tryParse(range?.group(3) ?? '');
          if (range != null && range.group(1) != '0') {
            throw HttpException(
              'Server returned unexpected Content-Range start on probe',
              uri: uri,
            );
          }
          if (range?.group(2) != '0' ||
              size == null ||
              size <= 0 ||
              (length >= 0 && length != 1)) {
            throw HttpException('Invalid Content-Range on probe', uri: uri);
          }
          length = size;
        } else if (statusCode != HttpStatus.ok) {
          throw HttpException('Unexpected HTTP $statusCode on probe', uri: uri);
        }

        final serverEtag = response.headers.value(HttpHeaders.etagHeader);
        final serverLastModified = response.headers.value(
          HttpHeaders.lastModifiedHeader,
        );
        final contentDisp = response.headers.value('content-disposition');
        String? parsedFileName;
        if (contentDisp != null) {
          final parsed = NetGetUtils.parseContentDisposition(contentDisp);
          if (parsed != null && parsed.isNotEmpty) {
            parsedFileName = NetGetUtils.sanitizeFileName(parsed);
          }
        }

        final contentType = response.headers.contentType?.value.toLowerCase();
        final effectiveName =
            parsedFileName ??
            expectedFileName ??
            (uri.pathSegments.isNotEmpty ? uri.pathSegments.last : '');
        final isHtml =
            contentType != null &&
            (contentType.contains('text/html') ||
                contentType.contains('application/xhtml+xml'));
        if (isHtml &&
            (NetGetUtils.isBinaryFileName(effectiveName) ||
                NetGetUtils.isBinaryFileName(expectedFileName ?? ''))) {
          throw HtmlServedInsteadOfFileException(
            'Server returned HTML page ($contentType) instead of expected binary file ($effectiveName)',
            contentType: contentType,
          );
        }

        return LinkProbeResult(
          isRangeSupported: hasRange,
          totalBytes: length,
          etag: serverEtag,
          lastModified: serverLastModified,
          suggestedFileName: parsedFileName,
          contentType: contentType,
        );
      } catch (e) {
        if (_isPaused || _isCancelled) {
          return LinkProbeResult(isRangeSupported: false, totalBytes: -1);
        }
        if (e is HttpException &&
            (e.message.contains('405') || e.message.contains('501'))) {
          _log(
            'WARN',
            'Probe returned HTTP 405/501, falling back to standard stream',
          );
          return LinkProbeResult(isRangeSupported: false, totalBytes: -1);
        }
        if ((e is SocketException || e is TimeoutException) &&
            attempt < maxRetries) {
          client.close(force: true);
          releaseHostSlot?.call();
          await _waitToRetry(_calculateRetryDelay(0, null, attempt++));
          continue;
        }
        rethrow;
      } finally {
        releaseHostSlot?.call();
        client.close(force: true);
        _activeClients.remove(client);
      }
    }
    return LinkProbeResult(isRangeSupported: false, totalBytes: -1);
  }

  /// Starts or resumes multi-connection downloading.
  Future<void> start() => _start(allowRestart: true);

  Future<void> _start({required bool allowRestart}) async {
    final file = File(savePath);
    await file.parent.create(recursive: true);

    Timer? checkpointTimer;
    try {
      // Step 1: Probe server if capabilities/size not known
      if (totalBytes <= 0 || !isRangeSupported) {
        _log('INFO', 'Probing server capabilities...');
        final probe = await probeServer(maxRetries: maxRetries);
        if (_isPaused || _isCancelled) return;

        if (etag != null && probe.etag != null && probe.etag != etag) {
          throw _ServerResetToZeroException(
            'Server file changed (ETag mismatch: ${probe.etag} vs $etag)',
            newEtag: probe.etag,
            newLastModified: probe.lastModified,
            newTotalBytes: probe.totalBytes,
          );
        }

        isRangeSupported = probe.isRangeSupported;
        totalBytes = probe.totalBytes;
        final oldValidator = NetGetUtils.isStrongEtag(etag)
            ? etag
            : lastModified;
        if (segments.isNotEmpty &&
            (oldValidator == null ||
                (NetGetUtils.isStrongEtag(etag)
                        ? probe.etag
                        : probe.lastModified) !=
                    oldValidator)) {
          segments.clear();
          await checkpoint();
        }
        etag = probe.etag;
        lastModified = probe.lastModified;
        if (probe.suggestedFileName != null) {
          suggestedFileName = probe.suggestedFileName;
        }
        _log(
          'INFO',
          'Server Range: ${isRangeSupported ? "Supported" : "Unsupported"}, Size: $totalBytes',
        );
      }

      if (_isPaused || _isCancelled) return;

      final fileLength = await file.exists() ? await file.length() : 0;
      if (segments.isNotEmpty &&
          (!canResume ||
              !_validCheckpoint(fileLength) ||
              (segments.length > 1 && !NetGetUtils.isStrongEtag(etag)))) {
        segments.clear();
        await checkpoint();
      }
      if (_stopped) return;
      if (fileLength > 0 && segments.isEmpty) {
        final handle = await file.open(mode: FileMode.write);
        await handle.close();
      }

      // Verify sufficient free disk space before allocating
      if (totalBytes > 0) {
        final alreadyDownloaded = segments.fold<int>(
          0,
          (sum, s) => sum + s.downloadedBytes,
        );
        final remainingBytes = totalBytes - alreadyDownloaded;
        if (remainingBytes > 0) {
          final checker = diskSpaceChecker ?? defaultDiskSpaceChecker;
          final freeBytes = await checker(file.parent.path);
          if (freeBytes == null) {
            _log(
              'WARN',
              'Free disk space check returned unknown/null; proceeding with download',
            );
          } else if (freeBytes < remainingBytes) {
            throw FileSystemException(
              'Insufficient disk space: need $remainingBytes bytes, but only $freeBytes bytes available',
              savePath,
            );
          }
        }
      }

      // Step 2: Open file and preallocate
      if (writerFactory != null) {
        _writer = await writerFactory!(file);
      } else {
        final raf = await file.open(mode: FileMode.append);
        _writer = ConcurrentFileWriter(raf);
      }
      if (totalBytes > 0) {
        await _writer!.preallocate(totalBytes);
      }

      // Step 3: Segment Planning with strict validator rules
      // 1. Strong ETag ("..."): can multi-connect, can resume mid-file with If-Range: <etag>
      // 2. Weak ETag (W/"..."): must NEVER use Range across multiple connections. Fall back to 1 connection.
      // 3. No ETag, only Last-Modified: 1 connection. Resume with If-Range: <last-modified>; if 200, restart from 0.
      // 4. No ETag, no Last-Modified: 1 connection, no resume.
      // 5. Chunked / unknown length (totalBytes <= 0): 1 stream.
      final isStrong = NetGetUtils.isStrongEtag(etag);
      final hasLastMod =
          lastModified != null && lastModified!.trim().isNotEmpty;
      final canMultiConnect =
          allowRestart &&
          isRangeSupported &&
          isStrong &&
          totalBytes > 256 * 1024;

      final int effectiveConnections;
      if (canMultiConnect) {
        final availableSlots = hostPool.availableSlots(uri.host);
        final hostCap = min(
          maxConnectionsPerHost,
          hostPool.maxConnectionsPerHost,
        );
        effectiveConnections = connectionCount
            .clamp(1, max(1, min(availableSlots, hostCap)))
            .toInt();
      } else {
        effectiveConnections = 1;
        if (etag != null && !isStrong) {
          _log(
            'WARN',
            'Weak ETag ($etag) detected. Strictly restricting to 1 connection per RFC 7232/7233.',
          );
        } else if (etag == null && hasLastMod) {
          _log(
            'INFO',
            'Last-Modified only validator ($lastModified); using 1 connection.',
          );
        } else if (etag == null && !hasLastMod) {
          _log(
            'WARN',
            'No ETag or Last-Modified validator; server does not support safe resumption. Using 1 connection.',
          );
        }
      }

      if (segments.isEmpty) {
        segments = SegmentPlanner.planInitialSegments(
          totalBytes: totalBytes,
          connectionCount: effectiveConnections,
          resumable: isRangeSupported && (isStrong || hasLastMod),
        );
      }

      _log('INFO', 'Launching download with ${segments.length} segment(s)');

      // Step 4: Launch worker tasks
      final stopwatch = Stopwatch()..start();
      var lastEmitTime = DateTime.now();
      var bytesSinceTick = 0;

      void notifyProgressTick(int chunkBytes) {
        bytesSinceTick += chunkBytes;
        final now = DateTime.now();
        final diff = now.difference(lastEmitTime).inMilliseconds;
        if (diff >= 250) {
          final sec = stopwatch.elapsedMicroseconds / 1000000.0;
          final speed = sec > 0 ? (bytesSinceTick / sec) : 0.0;
          stopwatch.reset();
          bytesSinceTick = 0;
          lastEmitTime = now;

          final totalDownloaded = segments.fold<int>(
            0,
            (sum, s) => sum + s.downloadedBytes,
          );
          onProgress?.call(totalDownloaded, totalBytes, speed, segments);
        }
      }

      // Bound workers even when resuming an older checkpoint with many segments.
      final pending = segments.where((segment) => !segment.isFinished).iterator;
      Future<void> runWorker() async {
        while (!_stopped && pending.moveNext()) {
          try {
            await _runSegmentWorker(pending.current, notifyProgressTick);
          } catch (_) {
            _abortingWorkers = true;
            if (!_stopRetrying.isCompleted) _stopRetrying.complete();
            _closeConnections();
            rethrow;
          }
        }
      }

      final workerFutures = List.generate(
        effectiveConnections,
        (_) => runWorker(),
      );

      // Periodic checkpoint timer: guarantees onCheckpoint is invoked during normal progress,
      // strictly preceded by _writer.flush()
      checkpointTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
        if (!_stopped && _checkpointInFlight == null) {
          try {
            await checkpoint();
          } catch (_) {}
        }
      });

      await Future.wait(workerFutures);
      checkpointTimer.cancel();
      await checkpoint();
      if (totalBytes <= 0) {
        totalBytes = segments.fold<int>(0, (sum, s) => sum + s.downloadedBytes);
      }
    } on _ServerResetToZeroException catch (resetEx) {
      checkpointTimer?.cancel();
      if (!allowRestart || _isPaused || _isCancelled) rethrow;
      _log('INFO', '${resetEx.message}; restarting from byte 0');
      await _checkpointInFlight;
      await _writer?.close();
      _writer = null;
      segments.clear();
      etag = resetEx.newEtag;
      lastModified = resetEx.newLastModified;
      totalBytes = resetEx.newTotalBytes ?? -1;
      isRangeSupported = false;
      await checkpoint();
      final handle = await file.open(mode: FileMode.write);
      await handle.close();
      _abortingWorkers = false;
      if (_isPaused || _isCancelled) return;
      _stopRetrying = Completer<void>();
      return _start(allowRestart: false);
    } finally {
      checkpointTimer?.cancel();
      try {
        await _checkpointInFlight;
      } finally {
        await _writer?.close();
      }
    }

    if (!_isPaused && !_isCancelled) {
      final totalDownloaded = segments.fold<int>(
        0,
        (sum, s) => sum + s.downloadedBytes,
      );
      onProgress?.call(totalDownloaded, totalBytes, 0.0, segments);
      _log('INFO', 'All segments completed successfully.');
    }
  }

  /// Worker task downloading a single byte-range segment.
  Future<void> _runSegmentWorker(
    DownloadSegment segment,
    void Function(int chunkLength) onChunk,
  ) async {
    int retryCount = 0;
    final segIdx = segment.index;

    while (!_stopped) {
      final currentSeg = segments[segIdx];
      if (currentSeg.isFinished) break;

      final client = clientFactory();
      _activeClients.add(client);
      void Function()? releaseHostSlot;
      try {
        final startOffset = currentSeg.currentOffset;
        final endOffset = currentSeg.endByte;

        // RFC 7232 § 2.3 & RFC 7233 § 3.2: Only strong ETag or Last-Modified
        String? ifRangeValidator;
        if (NetGetUtils.isStrongEtag(etag)) {
          ifRangeValidator = etag!;
        } else if (lastModified != null && lastModified!.trim().isNotEmpty) {
          ifRangeValidator = lastModified!;
        }

        // Rule 4: No ETag, no Last-Modified -> cannot resume, must restart from byte 0
        if (startOffset > 0 && !canResume) {
          throw _ServerResetToZeroException(
            'Cannot resume from offset $startOffset without validator. Restarting from byte 0.',
          );
        }

        final requestedRange =
            isRangeSupported && (startOffset > 0 || segments.length > 1);
        final result = await DownloadHttpTransport.get(
          client,
          uri,
          headers: {
            ...requestHeaders,
            if (requestedRange)
              HttpHeaders.rangeHeader: endOffset >= 0
                  ? 'bytes=$startOffset-$endOffset'
                  : 'bytes=$startOffset-',
            if (requestedRange && ifRangeValidator != null)
              HttpHeaders.ifRangeHeader: ifRangeValidator,
          },
          beforeRequest: (url) async {
            releaseHostSlot?.call();
            releaseHostSlot = await hostPool.waitForSlot(
              url.host,
              _stopRetrying.future,
            );
            if (_stopped) throw const HttpException('Download stopped');
          },
        );
        final response = result.response;
        final probe = _probedUrl;
        if (requestedRange &&
            probe != null &&
            (!DownloadHttpTransport.sameOrigin(probe, result.url) ||
                probe.path != result.url.path)) {
          throw const FormatException(
            'The redirect destination changed during a ranged transfer',
          );
        }
        final statusCode = response.statusCode;

        if (_retryableStatus(statusCode)) {
          if (retryCount >= maxRetries) {
            throw HttpException(
              'HTTP $statusCode after $maxRetries retries',
              uri: uri,
            );
          }
          final retryAfter = response.headers.value(
            HttpHeaders.retryAfterHeader,
          );
          final delay = _responseDelay(statusCode, retryAfter, retryCount);
          _log(
            'WARN',
            'Worker received HTTP $statusCode. Retrying in ${delay.inMilliseconds}ms (attempt ${retryCount + 1}/$maxRetries)...',
          );
          retryCount++;
          client.close(force: true);
          releaseHostSlot?.call();
          await _waitToRetry(delay);
          continue;
        }

        if (statusCode != HttpStatus.partialContent &&
            statusCode != HttpStatus.ok) {
          if (statusCode < 500 && statusCode != HttpStatus.requestTimeout) {
            throw DownloadHttpException(statusCode);
          }
          throw HttpException('HTTP $statusCode', uri: uri);
        }

        final responseEtag = response.headers.value(HttpHeaders.etagHeader);
        final responseModified = response.headers.value(
          HttpHeaders.lastModifiedHeader,
        );
        final encoding = response.headers.value(
          HttpHeaders.contentEncodingHeader,
        );
        if (encoding != null && encoding.toLowerCase() != 'identity') {
          throw HttpException(
            'Unexpected Content-Encoding: $encoding',
            uri: uri,
          );
        }
        if (statusCode == HttpStatus.ok && requestedRange) {
          throw _ServerResetToZeroException(
            'Server ignored a byte range',
            newEtag: responseEtag,
            newLastModified: responseModified,
            newTotalBytes: response.contentLength,
          );
        }

        int expectedBytes = endOffset < 0 ? -1 : endOffset - startOffset + 1;
        if (statusCode == HttpStatus.partialContent) {
          final range = _contentRange.firstMatch(
            response.headers.value(HttpHeaders.contentRangeHeader) ?? '',
          );
          final total = int.tryParse(range?.group(3) ?? '');
          final end = int.tryParse(range?.group(2) ?? '');
          if (!requestedRange ||
              range?.group(1) != '$startOffset' ||
              end == null ||
              end < startOffset ||
              total == null ||
              total <= end ||
              (totalBytes > 0 && total != totalBytes) ||
              (endOffset >= 0 && end != endOffset) ||
              (NetGetUtils.isStrongEtag(etag) &&
                  responseEtag != null &&
                  responseEtag != etag) ||
              (!NetGetUtils.isStrongEtag(etag) &&
                  lastModified != null &&
                  responseModified != null &&
                  responseModified != lastModified)) {
            throw HttpException('Invalid Content-Range or validator', uri: uri);
          }
          expectedBytes = end - startOffset + 1;
        } else if (!requestedRange) {
          if ((NetGetUtils.isStrongEtag(etag) &&
                  responseEtag != null &&
                  responseEtag != etag) ||
              (expectedBytes >= 0 &&
                  response.contentLength >= 0 &&
                  response.contentLength != expectedBytes)) {
            throw _ServerResetToZeroException(
              'File changed after the initial probe',
              newEtag: responseEtag,
              newLastModified: responseModified,
              newTotalBytes: response.contentLength,
            );
          }
        }
        if (expectedBytes >= 0 &&
            response.contentLength >= 0 &&
            response.contentLength != expectedBytes) {
          throw HttpException('Invalid response length', uri: uri);
        }

        final contentType = response.headers.contentType?.value.toLowerCase();
        final effectiveName =
            expectedFileName ??
            (uri.pathSegments.isNotEmpty ? uri.pathSegments.last : '');
        final isHtml =
            contentType != null &&
            (contentType.contains('text/html') ||
                contentType.contains('application/xhtml+xml'));
        if (isHtml && NetGetUtils.isBinaryFileName(effectiveName)) {
          throw HtmlServedInsteadOfFileException(
            'Server returned HTML page ($contentType) instead of expected binary file ($effectiveName)',
            contentType: contentType,
          );
        }

        Future<void> writeChunk(List<int> chunk) async {
          if (taskTokenBucket != null || !(tokenBucket?.isUnlimited ?? true)) {
            await Future.any<void>([
              Future.wait<void>([
                if (taskTokenBucket != null)
                  taskTokenBucket!.consume(chunk.length),
                if (tokenBucket != null) tokenBucket!.consume(chunk.length),
              ]).then((_) {}),
              _stopRetrying.future,
            ]);
          }
          if (_stopped) return;
          final segNow = segments[segIdx];
          await _writer!.writeAt(segNow.currentOffset, chunk);
          segments[segIdx] = segNow.copyWith(
            downloadedBytes: segNow.downloadedBytes + chunk.length,
          );
          onChunk(chunk.length);
        }

        var received = 0;
        List<int>? finalChunk;
        await for (final chunk in response.timeout(
          const Duration(seconds: 45),
        )) {
          if (_stopped) return;
          received += chunk.length;
          onBytesReceived?.call(chunk.length);
          if (expectedBytes >= 0 && received > expectedBytes) {
            throw const FormatException(
              'Response exceeds requested byte range',
            );
          }
          if (expectedBytes >= 0 && received == expectedBytes) {
            // A complete offset is only durable after the body ends cleanly.
            finalChunk = chunk;
          } else {
            await writeChunk(chunk);
          }
        }
        if (_stopped) return;
        if (expectedBytes >= 0 && received != expectedBytes) {
          throw HttpException('Incomplete transfer body', uri: uri);
        }
        if (finalChunk != null) await writeChunk(finalChunk);
        if (_stopped) return;
        final finalSeg = segments[segIdx];
        segments[segIdx] = finalSeg.copyWith(isCompleted: true);
        if (totalBytes <= 0) totalBytes = finalSeg.downloadedBytes;
      } catch (e) {
        if (_stopped) return;
        if (e is _ServerResetToZeroException ||
            e is DownloadHttpException ||
            e is HtmlServedInsteadOfFileException ||
            e is DiskSpaceException ||
            e is FileSystemException ||
            e is FormatException) {
          rethrow;
        }

        if (retryCount < maxRetries) {
          retryCount++;
          // Exponential backoff: 300ms, 600ms, 1200ms... with ±20% jitter
          final baseMs = (300 * pow(2, retryCount - 1)).toInt().clamp(
            200,
            5000,
          );
          final jitter = (Random().nextDouble() * 0.4 - 0.2); // -20% to +20%
          final delayMs = (baseMs * (1.0 + jitter)).round();
          final delay = Duration(milliseconds: delayMs);

          _log(
            'WARN',
            'Segment $segIdx error ($e) at offset ${segments[segIdx].currentOffset}. Retrying in ${delay.inMilliseconds}ms (attempt $retryCount/$maxRetries)...',
          );
          client.close(force: true);
          releaseHostSlot?.call();
          await _waitToRetry(delay);
          continue;
        }

        rethrow;
      } finally {
        releaseHostSlot?.call();
        client.close(force: true);
        _activeClients.remove(client);
      }
    }
  }

  /// Gracefully pauses transfer, aborting in-flight sockets and flushing file writes.
  Future<void> pause() async {
    _isPaused = true;
    if (!_stopRetrying.isCompleted) _stopRetrying.complete();
    for (final client in _activeClients) {
      try {
        client.close(force: true);
      } catch (_) {}
    }
    try {
      await checkpoint();
    } finally {
      await _writer?.close();
    }
    _log('INFO', 'Download paused');
  }

  /// Cancels transfer and closes all resources.
  Future<void> cancel() async {
    _isCancelled = true;
    if (!_stopRetrying.isCompleted) _stopRetrying.complete();
    for (final client in _activeClients) {
      try {
        client.close(force: true);
      } catch (_) {}
    }
    await _writer?.close();
    _log('INFO', 'Download cancelled');
  }
}

class _ServerResetToZeroException implements Exception {
  final String message;
  final String? newEtag;
  final String? newLastModified;
  final int? newTotalBytes;

  _ServerResetToZeroException(
    this.message, {
    this.newEtag,
    this.newLastModified,
    this.newTotalBytes,
  });

  @override
  String toString() => '_ServerResetToZeroException: $message';
}

class DownloadHttpException extends HttpException {
  final int statusCode;

  DownloadHttpException(this.statusCode, {String? message})
    : super(message ?? 'HTTP $statusCode');
}
