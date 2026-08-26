import 'package:flutter/services.dart';
import 'package:flutter_release_updater/flutter_release_updater.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(
    'me.zqydev.flutter_release_updater/app_updater',
  );
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('starts a system download and maps its persisted progress', () async {
    MethodCall? recorded;
    messenger.setMockMethodCallHandler(channel, (call) async {
      recorded = call;
      return {
        'id': 42,
        'state': 'running',
        'progress': 0.25,
        'path': '/private/update.apk',
      };
    });

    final task = await MethodChannelApkDownloader().enqueueOrRecover(
      url: 'https://downloads.example/update.apk',
      fileName: 'update.apk',
      userAgent: 'Example-update-download',
    );

    expect(recorded?.method, 'enqueueDownload');
    expect(task.id, 42);
    expect(task.state, ApkDownloadState.running);
    expect(task.progress, 0.25);
  });

  test(
    'returns no task when Android has no matching pending download',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'recoverDownload');
        return null;
      });

      expect(
        await MethodChannelApkDownloader().recover(
          url: 'https://downloads.example/update.apk',
          fileName: 'update.apk',
        ),
        isNull,
      );
    },
  );
}
