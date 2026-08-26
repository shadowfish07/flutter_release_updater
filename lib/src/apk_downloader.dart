import 'package:flutter/services.dart';

enum ApkDownloadState { running, successful, failed }

final class ApkDownloadTask {
  const ApkDownloadTask({
    required this.id,
    required this.state,
    required this.progress,
    required this.path,
  });
  final int id;
  final ApkDownloadState state;
  final double? progress;
  final String path;
}

abstract interface class ApkDownloader {
  Future<ApkDownloadTask> enqueueOrRecover({
    required String url,
    required String fileName,
    required String userAgent,
  });
  Future<ApkDownloadTask?> query(int id);
  Future<ApkDownloadTask?> recover({
    required String url,
    required String fileName,
  });
  Future<void> remove(int id);
}

final class ApkDownloadException implements Exception {
  const ApkDownloadException(this.code);
  final String code;
}

/// Uses Android's DownloadManager, which survives backgrounding and process recreation.
final class MethodChannelApkDownloader implements ApkDownloader {
  MethodChannelApkDownloader({MethodChannel? channel})
    : _channel = channel ?? _defaultChannel;
  static const _defaultChannel = MethodChannel(
    'me.zqydev.flutter_release_updater/app_updater',
  );
  final MethodChannel _channel;

  @override
  Future<ApkDownloadTask> enqueueOrRecover({
    required String url,
    required String fileName,
    required String userAgent,
  }) => _invokeTask('enqueueDownload', {
    'url': url,
    'fileName': fileName,
    'userAgent': userAgent,
  });

  @override
  Future<ApkDownloadTask?> query(int id) async {
    try {
      final value = await _channel.invokeMapMethod<String, Object?>(
        'queryDownload',
        {'id': id},
      );
      return value == null ? null : _taskFromMap(value);
    } on PlatformException catch (error) {
      throw ApkDownloadException(error.code);
    } on MissingPluginException {
      throw const ApkDownloadException('missing_plugin');
    }
  }

  @override
  Future<ApkDownloadTask?> recover({
    required String url,
    required String fileName,
  }) async {
    try {
      final value = await _channel.invokeMapMethod<String, Object?>(
        'recoverDownload',
        {'url': url, 'fileName': fileName},
      );
      return value == null ? null : _taskFromMap(value);
    } on PlatformException catch (error) {
      throw ApkDownloadException(error.code);
    } on MissingPluginException {
      throw const ApkDownloadException('missing_plugin');
    }
  }

  @override
  Future<void> remove(int id) async {
    try {
      await _channel.invokeMethod<void>('removeDownload', {'id': id});
    } on PlatformException catch (error) {
      throw ApkDownloadException(error.code);
    } on MissingPluginException {
      throw const ApkDownloadException('missing_plugin');
    }
  }

  Future<ApkDownloadTask> _invokeTask(
    String method,
    Map<String, Object> arguments,
  ) async {
    try {
      final value = await _channel.invokeMapMethod<String, Object?>(
        method,
        arguments,
      );
      if (value == null) throw const ApkDownloadException('invalid_response');
      return _taskFromMap(value);
    } on PlatformException catch (error) {
      throw ApkDownloadException(error.code);
    } on MissingPluginException {
      throw const ApkDownloadException('missing_plugin');
    }
  }

  ApkDownloadTask _taskFromMap(Map<String, Object?> value) {
    final id = value['id'];
    final state = value['state'];
    final progress = value['progress'];
    final path = value['path'];
    if (id is! int || state is! String || path is! String) {
      throw const ApkDownloadException('invalid_response');
    }
    return ApkDownloadTask(
      id: id,
      state: switch (state) {
        'running' => ApkDownloadState.running,
        'successful' => ApkDownloadState.successful,
        'failed' => ApkDownloadState.failed,
        _ => throw const ApkDownloadException('invalid_response'),
      },
      progress: progress is num ? progress.toDouble().clamp(0, 1) : null,
      path: path,
    );
  }
}
