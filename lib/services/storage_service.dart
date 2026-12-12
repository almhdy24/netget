import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../core/constants.dart';
import '../core/utils.dart';

/// Manages the two-stage download storage architecture (ADR 002).
///
/// Stage 1 (In-progress): Random-access writes live in `<app external files>/parts/<taskId>.part`.
/// Stage 2 (Finalize): Verified files move to their category folder under app storage.
class StorageService {
  static StorageService? _instance;
  static StorageService get instance => _instance ??= StorageService();
  static set instance(StorageService s) => _instance = s;

  static const MethodChannel _platform = MethodChannel(
    'com.elmahdi.netget/engine',
  );

  final Future<Directory> Function()? _externalFilesResolver;
  final Future<Directory> Function()? _publicDownloadsResolver;

  StorageService({
    Future<Directory> Function()? externalFilesResolver,
    Future<Directory> Function()? publicDownloadsResolver,
  }) : _externalFilesResolver = externalFilesResolver,
       _publicDownloadsResolver = publicDownloadsResolver;

  /// Returns the base directory for in-progress .part files.
  Future<Directory> getPartsDirectory() async {
    final Directory base;
    if (_externalFilesResolver != null) {
      base = await _externalFilesResolver();
    } else {
      if (Platform.isAndroid) {
        final extDir = await getExternalStorageDirectory();
        base = extDir ?? await getApplicationSupportDirectory();
      } else {
        base = await getApplicationSupportDirectory();
      }
    }

    final partsDir = Directory(p.join(base.path, 'parts'));
    if (!await partsDir.exists()) {
      await partsDir.create(recursive: true);
    }
    return partsDir;
  }

  /// Returns the in-progress .part file path for a download task.
  Future<String> getPartFilePath(String taskId) async {
    final partsDir = await getPartsDirectory();
    return p.join(partsDir.path, '$taskId.part');
  }

  /// Resolves the public destination directory for completed downloads.
  Future<Directory> getPublicDownloadDirectory({
    required DownloadCategory category,
    String? customFolderPath,
    String? subFolder,
  }) async {
    if (customFolderPath != null && customFolderPath.trim().isNotEmpty) {
      final customDir = Directory(customFolderPath.trim());
      if (await customDir.exists()) {
        return customDir;
      }
    }

    Directory baseDownloads;
    if (_publicDownloadsResolver != null) {
      baseDownloads = await _publicDownloadsResolver();
    } else if (Platform.isAndroid) {
      final directories = await getExternalStorageDirectories(
        type: StorageDirectory.downloads,
      );
      baseDownloads = directories != null && directories.isNotEmpty
          ? directories.first
          : await getApplicationDocumentsDirectory();
    } else {
      baseDownloads =
          (await getDownloadsDirectory()) ??
          (await getApplicationDocumentsDirectory());
    }

    final categoryDirName = subFolder == null
        ? category.folderName
        : NetGetUtils.sanitizeFileName(subFolder);
    final targetDir = Directory(
      p.join(baseDownloads.path, 'NetGet', categoryDirName),
    );
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    return targetDir;
  }

  /// Resolves a collision-free target file path in the public directory.
  Future<String> resolveTargetFilePath({
    required String fileName,
    required DownloadCategory category,
    String? customFolderPath,
  }) async {
    final targetDir = await getPublicDownloadDirectory(
      category: category,
      customFolderPath: customFolderPath,
    );

    var candidate = p.join(targetDir.path, fileName);
    if (!await File(candidate).exists()) {
      return candidate;
    }

    final dotIndex = fileName.lastIndexOf('.');
    final base = dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
    final ext = dotIndex > 0 ? fileName.substring(dotIndex) : '';

    var counter = 1;
    while (await File(p.join(targetDir.path, '$base($counter)$ext')).exists()) {
      counter++;
    }
    return p.join(targetDir.path, '$base($counter)$ext');
  }

  /// Finalizes completed download: verifies size, moves from .part to final public path,
  /// and deletes .part only upon successful verification.
  Future<String> finalizeDownload({
    required String partFilePath,
    required String targetFilePath,
    required int expectedBytes,
    void Function(double progress)? onProgress,
  }) async {
    final partFile = File(partFilePath);
    if (!await partFile.exists()) {
      throw FileSystemException('Part file does not exist', partFilePath);
    }

    final partSize = await partFile.length();
    if (expectedBytes >= 0 && partSize != expectedBytes) {
      throw FileSystemException(
        'Incomplete part file: expected $expectedBytes bytes, found $partSize bytes',
        partFilePath,
      );
    }

    final targetFile = File(targetFilePath);
    final targetParent = targetFile.parent;
    if (!await targetParent.exists()) {
      await targetParent.create(recursive: true);
    }

    onProgress?.call(0.1);

    if (await FileSystemEntity.type(targetFilePath, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw FileSystemException(
        'The destination already exists',
        targetFilePath,
      );
    }
    try {
      await partFile.rename(targetFilePath);
    } on FileSystemException {
      // Copy to a private intermediate name before exposing a complete file.
      final temporary = File(
        p.join(targetParent.path, '.${p.basename(partFilePath)}.copy'),
      );
      try {
        final sink = temporary.openWrite();
        try {
          await sink.addStream(partFile.openRead());
          await sink.flush();
        } finally {
          await sink.close();
        }
        final copiedSize = await temporary.length();
        if (copiedSize != partSize ||
            await FileSystemEntity.type(targetFilePath, followLinks: false) !=
                FileSystemEntityType.notFound) {
          throw FileSystemException(
            'Unable to finalize the downloaded file',
            targetFilePath,
          );
        }
        await temporary.rename(targetFilePath);
        try {
          await partFile.delete();
        } on FileSystemException {
          // The completed target is already committed.
        }
      } finally {
        try {
          if (await temporary.exists()) await temporary.delete();
        } on FileSystemException {
          // A later attempt can replace the temporary copy.
        }
      }
    }
    onProgress?.call(1);
    return targetFilePath;
  }

  /// Saves a user-selected copy through Android's document picker.
  Future<bool> exportFile(String filePath) async {
    if (!Platform.isAndroid) return false;
    return await _platform.invokeMethod<bool>('exportFile', {
          'path': filePath,
        }) ??
        false;
  }

  Future<String?> importLinkText() => Platform.isAndroid
      ? _platform.invokeMethod<String>('importLinkText')
      : Future.value();

  /// Opens the file using the native Android intent and FileProvider.
  Future<bool> openFile(String filePath) async {
    if (Platform.isAndroid) {
      try {
        final result = await _platform.invokeMethod<bool>('openFile', {
          'path': filePath,
        });
        return result ?? false;
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  /// Shares the file using native Android ACTION_SEND intent and FileProvider.
  Future<bool> shareFile(String filePath) async {
    if (Platform.isAndroid) {
      try {
        final result = await _platform.invokeMethod<bool>('shareFile', {
          'path': filePath,
        });
        return result ?? false;
      } catch (_) {
        return false;
      }
    }
    return false;
  }
}
