import 'dart:io';

import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:get/get.dart';
import 'package:mime/mime.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as path;
import 'package:share_plus/share_plus.dart';

import '../../../../../../../core/errors/app_confirmationAlert.dart';
import '../../../../../../../core/errors/app_snackbar.dart';
import '../../../../../../../core/errors/app_toast.dart';
import '../../../../../../../core/widget/ads/interstitial_ad_service.dart';
import '../../../../../../../localization/locale_keys.dart';
import '../../../../../../data/local/isar/models/berkas_model.dart';
import '../../../../../../data/local/isar/models/riwayat_berkas_model.dart';
import '../../../../../../data/local/isar/repository/berkas_repository.dart';
import '../../../../../../data/local/isar/repository/riwayat_berkas_repository.dart';
import '../../../../../../data/services/PBE_encryption/layanan_penyimpanan.dart';

class DetailBerkasController extends GetxController {
  final InterstitialAdService interstitialAdService = InterstitialAdService();
  final RepositoriBerkas repositoriBerkas = RepositoriBerkas();
  final RepositoriRiwayatBerkas repositoriRiwayat = RepositoriRiwayatBerkas();

  final LayananPenyimpanan layananPenyimpanan = LayananPenyimpanan();
  final isLoading = true.obs;
  final berkas = Rxn<BerkasModel>();
  final daftarRiwayat = <RiwayatBerkasModel>[].obs;
  late final int idBerkas;
  File? berkasAktif;

  @override
  Future<void> onInit() async {
    super.onInit();

    idBerkas = Get.arguments as int;

    interstitialAdService.load();

    await memuatData();
  }

  Future<void> _showAdThen(Future<void> Function() action) async {
    await interstitialAdService.show(onFinished: action);
  }

  Future<void> memuatData() async {
    try {
      isLoading.value = true;

      final data = await repositoriBerkas.berdasarkanId(idBerkas);

      if (data == null) {
        AppSnackbar.gagal(
          title: LocaleKeys.dataNotFound.tr,
          message: LocaleKeys.dataNotFoundDesc.tr,
        );

        Get.back();

        return;
      }

      berkas.value = data;

      daftarRiwayat.assignAll(
        await repositoriRiwayat.berdasarkanBerkas(idBerkas),
      );

      await _cekLokasiBerkas();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _cekLokasiBerkas() async {
    if (berkas.value == null) return;

    final folder = berkas.value!.statusBerkas == StatusBerkas.terkunci
        ? await layananPenyimpanan.enkripsiDirektori()
        : await layananPenyimpanan.dekripsiDirektori();

    final namaFile = berkas.value!.statusBerkas == StatusBerkas.terkunci
        ? berkas.value!.namaBerkasEnkripsi
        : berkas.value!.namaBerkasAsli;

    final file = File("${folder.path}/$namaFile");

    berkasAktif = await file.exists() ? file : null;
  }

  bool get tersedia => berkasAktif != null;

  Future<void> bukaBerkas() async {
    try {
      final file = berkasAktif;

      if (file == null || !await file.exists()) {
        AppSnackbar.gagal(
          title: LocaleKeys.anError.tr,
          message: LocaleKeys.anErrorDesc.tr,
        );

        await _cekLokasiBerkas();
        return;
      }

      final fileName = path.basename(file.path);

      final mimeType =
          lookupMimeType(fileName) ??
          lookupMimeType(file.path) ??
          'application/octet-stream';

      final result = await OpenFilex.open(file.path, type: mimeType);

      if (result.type != ResultType.done) {
        AppSnackbar.gagal(
          title: LocaleKeys.anError.tr,
          message: LocaleKeys.anErrorDesc.tr,
        );
      }
    } catch (_) {
      AppSnackbar.gagal(title: LocaleKeys.anError.tr, message: LocaleKeys.anErrorDesc.tr);
    }
  }

  Future<void> bagikanBerkas() async {
    try {
      final file = berkasAktif;

      if (file == null || !await file.exists()) {
        AppSnackbar.gagal(
          title: LocaleKeys.dataNotFound.tr,
          message: LocaleKeys.dataNotFoundDesc.tr,
        );

        await _cekLokasiBerkas();
        return;
      }

      final fileName = path.basename(file.path);

      final mimeType =
          lookupMimeType(fileName) ??
          lookupMimeType(file.path) ??
          'application/octet-stream';

      // ignore: deprecated_member_use
      await Share.shareXFiles([
        XFile(file.path, name: fileName, mimeType: mimeType),
      ]);
    } catch (_) {
      AppSnackbar.gagal(
        title: LocaleKeys.anError.tr,
        message: LocaleKeys.anErrorDesc.tr,
      );
    }
  }

  Future<void> unduhBerkas() async {
    final file = berkasAktif;

    if (file == null || !await file.exists()) {
      AppSnackbar.gagal(
        title: "Berkas Tidak Ditemukan",
        message: "File tidak ditemukan.",
      );

      await _cekLokasiBerkas();
      return;
    }

    await _showAdThen(() async {
      try {
        final fileName = path.basename(file.path);

        final mimeType =
            lookupMimeType(fileName) ??
            lookupMimeType(file.path) ??
            'application/octet-stream';

        final params = SaveFileDialogParams(
          sourceFilePath: file.path,
          fileName: fileName,
          mimeTypesFilter: [mimeType],
          localOnly: true,
        );

        final hasil = await FlutterFileDialog.saveFile(params: params);

        if (hasil == null) {
          return;
        }

        AppToast.sukses(title: LocaleKeys.fileStored.tr);
      } catch (_) {
        AppSnackbar.gagal(
          title: LocaleKeys.anError.tr,
          message: LocaleKeys.anErrorDesc.tr,
        );
      }
    });
  }

  final isDeleting = false.obs;

  Future<void> hapusBerkas() async {
    if (berkas.value == null) return;

    final konfirmasi = await ShowConfirmationDialog.show(
      context: Get.context!,
      title: LocaleKeys.deleteFile.tr,
      subtitle: LocaleKeys.deleteFileConfirmation.tr,
      confirmText: LocaleKeys.confirmDelete.tr,
      cancelText: LocaleKeys.cancel.tr,
      type: ConfirmationDialogType.danger,
    );

    if (!konfirmasi) return;

    await _showAdThen(() async {
      try {
        isDeleting.value = true;

        if (berkasAktif != null && await berkasAktif!.exists()) {
          await berkasAktif!.delete();
        }

        await repositoriBerkas.hapusLengkap(berkas.value!.id);

        Get.back(result: true);
      } catch (_) {
        AppSnackbar.gagal(
          title: LocaleKeys.anError.tr,
          message: LocaleKeys.anErrorDesc.tr,
        );
      } finally {
        isDeleting.value = false;
      }
    });
  }

  String get ukuran {
    if (berkas.value == null) return "-";

    return formatUkuran(berkas.value!.ukuranBerkas);
  }

  String formatUkuran(int bytes) {
    const units = ["B", "KB", "MB", "GB", "TB"];

    double size = bytes.toDouble();

    int index = 0;

    while (size >= 1024 && index < units.length - 1) {
      size /= 1024;
      index++;
    }

    return "${size.toStringAsFixed(2)} ${units[index]}";
  }

  String get lokasi {
    if (berkasAktif == null) {
      return "-";
    }

    return path.dirname(berkasAktif!.path);
  }

  String get namaFile {
    return berkas.value?.namaBerkasAsli ?? "-";
  }

  String get namaEnkripsi {
    return berkas.value?.namaBerkasEnkripsi ?? "-";
  }

  String get ekstensi {
    return berkas.value?.ekstensiBerkas ?? "-";
  }

  String get status {
    if (berkas.value == null) return "-";

    return berkas.value!.statusBerkas == StatusBerkas.terkunci
        ? LocaleKeys.locked.tr
        : LocaleKeys.unlocked.tr;
  }

  DateTime? get waktuTerkunci => berkas.value?.waktuTerkunci;

  DateTime? get waktuTerbuka => berkas.value?.waktuTerbuka;

  @override
  void onClose() {
    interstitialAdService.dispose();
    super.onClose();
  }
}
