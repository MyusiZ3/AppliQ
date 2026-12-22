import '../../../core/localization/app_strings.dart';
import '../../../services/google_drive_service.dart';
import '../../../utils/language_manager.dart';
import '../../../utils/ui_helper.dart';

/// Only called after Supabase has confirmed the old CV is detached.
Future<void> deleteDetachedCv(String url, {required String expectedEmail}) async {
  try {
    if (await GoogleDriveService.deleteDocument(url, expectedEmail: expectedEmail)) {
      UIHelper.showGlobalSuccessToast(AppStrings.fileDeletedDrive);
      return;
    }
  } catch (_) {
    // The application was saved. Retrying the PATCH cannot fix Drive access.
  }
  UIHelper.showGlobalErrorToast(LanguageManager.isEnglish
      ? 'Changes saved. The old CV could not be deleted from Google Drive.'
      : 'Perubahan tersimpan. CV lama gagal dihapus dari Google Drive.');
}
