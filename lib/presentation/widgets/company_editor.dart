import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/localization/app_strings.dart';
import '../../data/models/job_application.dart';
import '../../data/repositories/job_repository.dart';
import '../../services/company_logo_service.dart';
import '../../services/public_download.dart';
import '../../utils/language_manager.dart';
import '../../utils/ui_helper.dart';
import 'sheet_header.dart';

class CompanyAvatar extends StatelessWidget {
  final JobApplication app;
  final double size;
  const CompanyAvatar(this.app, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final name = app.companyName.trim();
    final initial = Center(
        child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: size * .4,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface)));
    return ClipRRect(
        borderRadius: BorderRadius.circular(size * .31),
        child: Container(
            width: size,
            height: size,
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: .06),
            child: ValueListenableBuilder<int>(
                valueListenable: CompanyLogoService.revision,
                builder: (context, version, _) => FutureBuilder<Uint8List?>(
                    key: ValueKey((app.userId, companyKey(name))),
                    future: CompanyLogoService.load(app.userId, name),
                    builder: (context, result) => result.data == null
                        ? initial
                        : ColoredBox(
                            color: Colors.white,
                            child: Image.memory(result.data!,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => initial))))));
  }
}

class CompanyLogoPicker {
  static Future<Uint8List?> fromFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['webp', 'png', 'jpeg', 'jpg', 'gif', 'bmp'],
      allowMultiple: false,
    );
    if (result == null) return null;
    final file = result.files.single;
    if (file.size > CompanyLogoService.maxBytes) {
      throw const FormatException('tooLarge');
    }
    final path = file.path;
    final bytes =
        file.bytes ?? (path == null ? null : await File(path).readAsBytes());
    if (bytes == null) throw const FormatException('invalidImage');
    return _preview(bytes);
  }

  static Future<Uint8List> fromLink(String input) async =>
      _preview(await PublicDownload.getSharedImage(input));

  static Future<Uint8List> _preview(Uint8List bytes) async {
    try {
      return await CompanyLogoService.thumbnail(bytes);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('invalidImage');
    }
  }

  static String errorMessage(Object error, bool id) {
    return switch (error is FormatException ? error.message : '') {
      'tooLarge' =>
        id ? 'Ukuran gambar maksimal 5 MB.' : 'Images must be 5 MB or smaller.',
      'dimensions' => id
          ? 'Resolusi terlalu besar. Pilih gambar yang lebih kecil.'
          : 'Image resolution is too high. Choose a smaller file.',
      'invalidLink' =>
        id ? 'Tempel tautan HTTPS yang valid.' : 'Paste a valid HTTPS link.',
      'missingImage' => id
          ? 'Gambar tidak ditemukan. Coba link gambar langsung atau link Drive publik yang mengizinkan unduhan.'
          : 'No image found. Try a direct image link or a public Drive link that allows downloads.',
      'invalidImage' => id
          ? 'Gambar tidak bisa dibuka. Coba WebP, PNG, JPEG, atau JPG.'
          : 'Could not open the image. Try WebP, PNG, JPEG, or JPG.',
      _ => id
          ? 'Gagal memuat gambar. Periksa koneksi atau coba file dari perangkat.'
          : 'Could not load the image. Check your connection or choose a file.',
    };
  }

  static Future<Uint8List?> show(BuildContext context) =>
      showModalBottomSheet<Uint8List>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (_) => const _LogoPickerSheet(),
      );
}

class _LogoPickerSheet extends StatefulWidget {
  const _LogoPickerSheet();

  @override
  State<_LogoPickerSheet> createState() => _LogoPickerSheetState();
}

class _LogoPickerSheetState extends State<_LogoPickerSheet> {
  final _link = TextEditingController();
  bool _busy = false;
  String? _error;
  bool get _id => LanguageManager.isIndonesian;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool fromLink}) async {
    if (_busy || (fromLink && _link.text.trim().isEmpty)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = fromLink
          ? await CompanyLogoPicker.fromLink(_link.text)
          : await CompanyLogoPicker.fromFile();
      if (mounted && bytes != null) Navigator.pop(context, bytes);
    } catch (error) {
      _error = CompanyLogoPicker.errorMessage(error, _id);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeader(_id ? 'Logo perusahaan' : 'Company logo', busy: _busy),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _pick(fromLink: false),
                    icon: const Icon(CupertinoIcons.photo),
                    label:
                        Text(_id ? 'Pilih file gambar' : 'Choose image file'),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _id
                        ? 'WebP, PNG, JPEG, JPG · Maks. 5 MB'
                        : 'WebP, PNG, JPEG, JPG · Up to 5 MB',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _link,
                    enabled: !_busy,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    onSubmitted: (_) => _pick(fromLink: true),
                    decoration: InputDecoration(
                      labelText: _id
                          ? 'Link gambar atau link berbagi'
                          : 'Image or share link',
                      hintText: 'https://…',
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context).brightness ==
                                      Brightness.light
                                  ? const Color(0xFFB42318)
                                  : Theme.of(context).colorScheme.error)),
                    ),
                  const SizedBox(height: 12),
                  ValueListenableBuilder(
                    valueListenable: _link,
                    builder: (context, value, _) => ElevatedButton(
                      onPressed: _busy || value.text.trim().isEmpty
                          ? null
                          : () => _pick(fromLink: true),
                      child: _busy
                          ? const CupertinoActivityIndicator()
                          : Text(_id ? 'Gunakan link' : 'Use link'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CompanyEditor extends StatefulWidget {
  final JobRepository repository;
  final List<JobApplication> roles;
  const CompanyEditor(
      {super.key, required this.repository, required this.roles});

  static Future<void> show(BuildContext context, JobRepository repo,
          List<JobApplication> roles) =>
      showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
          isDismissible: false,
          enableDrag: false,
          builder: (_) => CompanyEditor(repository: repo, roles: roles));

  @override
  State<CompanyEditor> createState() => _CompanyEditorState();
}

class _CompanyEditorState extends State<CompanyEditor> {
  late final app = widget.roles.first;
  late final name = TextEditingController(text: app.companyName);
  final link = TextEditingController();
  final about = TextEditingController();
  late var savedName = app.companyName;
  late var logoName = app.companyName;
  String? savedAbout;
  bool loadingAbout = true;
  bool failedAbout = false;
  Uint8List? logo;
  bool changed = false, busy = false;
  String? error;
  bool get id => LanguageManager.isIndonesian;

  @override
  void initState() {
    super.initState();
    _load();
    _loadAbout();
  }

  Future<void> _load() async {
    try {
      final bytes = await CompanyLogoService.load(app.userId, app.companyName);
      if (mounted && !changed) setState(() => logo = bytes);
    } catch (_) {}
  }

  Future<void> _loadAbout() async {
    setState(() {
      loadingAbout = true;
      failedAbout = false;
    });
    try {
      final value = await widget.repository.getCompanyAbout(app);
      if (!mounted) return;
      savedAbout = value;
      about.text = value ?? '';
    } catch (_) {
      failedAbout = true;
    } finally {
      if (mounted) setState(() => loadingAbout = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    link.dispose();
    about.dispose();
    super.dispose();
  }

  Future<void> _choose(bool fromLink) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final preview = fromLink
          ? await CompanyLogoPicker.fromLink(link.text)
          : await CompanyLogoPicker.fromFile();
      if (!mounted || preview == null) return;
      logo = preview;
      changed = true;
      link.clear();
    } catch (reason) {
      error = CompanyLogoPicker.errorMessage(reason, id);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save() async {
    final next = name.text.trim();
    if (next.isEmpty) {
      setState(() => error = AppStrings.companyNameRequired);
      return;
    }
    if (about.text.trim().runes.length > 2000) {
      setState(() => error = AppStrings.companyAboutTooLong);
      return;
    }
    if (link.text.trim().isNotEmpty) {
      await _choose(true);
      if (!mounted || error != null) return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final repo = widget.repository;
    final description = about.text.trim();
    final nextAbout = description.isEmpty ? null : description;
    final updateAbout = !failedAbout && nextAbout != savedAbout;
    var savingLogo = false;
    try {
      final user = await repo.getCurrentUserProfile();
      if (user == null || user.id != app.userId) {
        throw StateError('Account changed');
      }
      if (next != savedName || updateAbout) {
        await repo.editCompany(
          [for (final role in widget.roles) role.copyWith(companyName: savedName)],
          next,
          about: nextAbout,
          updateAbout: updateAbout,
        );
        savedName = next;
        if (updateAbout) savedAbout = nextAbout;
      }
      if (changed || (companyKey(next) != companyKey(logoName) && logo != null)) {
        savingLogo = true;
        await CompanyLogoService.save(user, logoName, next, logo);
        logoName = next;
        changed = false;
      }
      if (mounted) Navigator.pop(context);
    } on ApplicationWriteException catch (e) {
      if (e.code == '23505') {
        error = id ? 'Nama perusahaan sudah ada.' : 'Company name already exists.';
      } else if (mounted) {
        await UIHelper.showApplicationWriteError(context, e);
      }
    } catch (_) {
      if (savingLogo) {
        error = id
            ? 'Detail tersimpan. Logo gagal disimpan ke Google Drive.'
            : 'Details saved. The logo could not be saved to Google Drive.';
      } else {
        error = id ? 'Gagal menyimpan perusahaan.' : 'Could not save company.';
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final text = theme.textTheme;
    final dark = theme.brightness == Brightness.dark;
    final muted = dark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B);
    final preview = logo;
    final count = widget.roles.length;
    return PopScope(
      canPop: !busy,
      child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom + 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SheetHeader(id ? 'Edit perusahaan' : 'Edit company',
                  busy: busy, draggable: false),
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                width: 64,
                                height: 64,
                                color: preview == null
                                    ? ink.withValues(alpha: .06)
                                    : Colors.white,
                                alignment: Alignment.center,
                                child: preview != null
                                    ? Image.memory(preview, fit: BoxFit.contain)
                                    : ValueListenableBuilder<TextEditingValue>(
                                        valueListenable: name,
                                        builder: (context, value, _) {
                                          final label = value.text.trim();
                                          return Text(
                                              label.isEmpty
                                                  ? '?'
                                                  : label.characters.first
                                                      .toUpperCase(),
                                              style: text.titleLarge?.copyWith(
                                                  fontSize: 24, color: ink));
                                        }),
                              )),
                          const SizedBox(width: 16),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                      foregroundColor: ink,
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(0, 36),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap),
                                  onPressed: busy ? null : () => _choose(false),
                                  icon: Icon(CupertinoIcons.photo,
                                      size: 18, color: ink),
                                  label: Text(id
                                      ? (preview == null
                                          ? 'Pilih logo'
                                          : 'Ganti logo')
                                      : (preview == null
                                          ? 'Choose logo'
                                          : 'Change logo')),
                                ),
                                Text(
                                    id
                                        ? 'WebP, PNG, JPEG, JPG · Maks. 5 MB'
                                        : 'WebP, PNG, JPEG, JPG · Up to 5 MB',
                                    style:
                                        text.bodySmall?.copyWith(color: muted)),
                              ])),
                          if (preview != null)
                            IconButton(
                              tooltip: id ? 'Gunakan inisial' : 'Use initials',
                              icon: Icon(CupertinoIcons.trash,
                                  size: 19, color: ink),
                              onPressed: busy
                                  ? null
                                  : () => setState(() {
                                        logo = null;
                                        changed = true;
                                        error = null;
                                        link.clear();
                                      }),
                            ),
                        ]),
                        const SizedBox(height: 22),
                        TextField(
                          controller: name,
                          enabled: !busy,
                          textInputAction: TextInputAction.next,
                          style: text.bodyMedium?.copyWith(color: ink),
                          decoration: InputDecoration(
                              labelText: AppStrings.companyNameLabel),
                        ),
                        const SizedBox(height: 14),
                        if (loadingAbout)
                          const Center(child: CupertinoActivityIndicator())
                        else if (failedAbout)
                          TextButton(
                            onPressed: busy ? null : _loadAbout,
                            child: Text(AppStrings.companyAboutReload),
                          )
                        else
                          TextField(
                            controller: about,
                            enabled: !busy,
                            minLines: 3,
                            maxLines: 6,
                            maxLength: 2000,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              labelText: AppStrings.aboutCompany,
                              hintText: AppStrings.companyAboutHint,
                              alignLabelWithHint: true,
                            ),
                          ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: link,
                          enabled: !busy,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          style: text.bodyMedium?.copyWith(color: ink),
                          onSubmitted: (value) {
                            if (value.trim().isNotEmpty) _choose(true);
                          },
                          decoration: InputDecoration(
                            labelText: id
                                ? 'Link gambar atau link berbagi'
                                : 'Image or share link',
                            hintText: 'https://…',
                            suffixIcon:
                                ValueListenableBuilder<TextEditingValue>(
                                    valueListenable: link,
                                    builder: (context, value, _) => TextButton(
                                          onPressed:
                                              busy || value.text.trim().isEmpty
                                                  ? null
                                                  : () => _choose(true),
                                          child: Text(id ? 'Muat' : 'Load'),
                                        )),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                            id
                                ? 'Logo disimpan di Google Drive. Perubahan berlaku untuk $count lamaran.'
                                : 'Logos are saved to Google Drive. Changes apply to $count application${count == 1 ? '' : 's'}.',
                            style: text.bodySmall
                                ?.copyWith(color: muted, height: 1.4)),
                        if (error != null)
                          Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(error!,
                                  style: text.bodyMedium?.copyWith(
                                      color: dark
                                          ? theme.colorScheme.error
                                          : const Color(0xFFB42318)))),
                        const SizedBox(height: 20),
                        ElevatedButton(
                            onPressed: busy || loadingAbout ? null : _save,
                            child: busy
                                ? const CupertinoActivityIndicator()
                                : Text(AppStrings.save)),
                      ])),
            ]),
          )),
    );
  }
}
