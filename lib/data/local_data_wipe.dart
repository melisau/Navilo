import 'dart:io';

import '../features/skin_test/skin_test_service.dart';
import 'app_settings.dart';
import 'community_session.dart';
import 'local_product_store.dart';

/// Deletes everything the app keeps on this device. Contributions already sent
/// to the shared catalogue stay on the server.
///
/// Every step runs even if an earlier one fails, so one locked file does not
/// leave the rest behind. The first failure is rethrown at the end.
Future<void> wipeLocalData({
  required LocalProductStore products,
  required AppSettingsStore settings,
  required CommunitySession session,
  required List<Directory> temporaryDirectories,
}) async {
  Object? failure;
  StackTrace? trace;
  Future<void> attempt(Future<void> Function() step) async {
    try {
      await step();
    } catch (error, stack) {
      failure ??= error;
      trace ??= stack;
    }
  }

  await attempt(products.clear);
  await attempt(settings.clear);
  await attempt(SkinTestStorage.clear);
  await attempt(session.forget);
  // Camera, gallery and cropper copies of photos. The directory itself
  // belongs to the system and stays.
  for (final directory in temporaryDirectories) {
    await attempt(() async {
      if (!await directory.exists()) return;
      await for (final entity in directory.list(followLinks: false)) {
        await attempt(() => entity.delete(recursive: true));
      }
    });
  }
  if (failure != null) Error.throwWithStackTrace(failure!, trace!);
}
