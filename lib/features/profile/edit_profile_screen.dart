import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/api/rider_api.dart';
import '../../core/storage/secure_token_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../models/user_model.dart';
import '../../providers/app_provider.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController name, email, phone, otp;
  bool _saving = false;
  bool _otpSent = false;
  bool _emailVerified = true;
  String? _photoUrl;
  File? _localPhoto;
  String? _originalEmail;

  @override
  void initState() {
    super.initState();
    final u = context.read<AppProvider>().user;
    name = TextEditingController(text: u?.fullName ?? '');
    email = TextEditingController(text: u?.email ?? '');
    phone = TextEditingController(text: u?.phone ?? '');
    otp = TextEditingController();
    _photoUrl = u?.photoUrl;
    _originalEmail = (u?.email ?? '').trim().toLowerCase();
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    otp.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto({required ImageSource source}) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: source, maxWidth: 1200, imageQuality: 85);
    if (file == null) return;
    setState(() => _localPhoto = File(file.path));
  }

  Future<void> _previewPhoto() async {
    final url = _localPhoto?.path ?? _photoUrl;
    if (url == null || url.isEmpty) return;
    final look = ZenjiTheme.of(context);
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: look.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: _localPhoto != null
                  ? Image.file(_localPhoto!, fit: BoxFit.cover)
                  : Image.network(
                      _photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => SizedBox(
                        height: 200,
                        child: Center(child: ZIcon(ZenjiIcons.person, size: 80, color: look.mist)),
                      ),
                    ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.read<AppProvider>().t('Close', 'Funga')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _removePhoto() async {
    setState(() {
      _localPhoto = null;
      _photoUrl = null;
    });
  }

  Future<String?> _uploadPhoto() async {
    if (_localPhoto == null) return _photoUrl;
    final token = await SecureTokenStore.accessToken;
    final uri = Uri.parse('${ApiClient.baseUrl}/upload');
    final req = http.MultipartRequest('POST', uri);
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    req.files.add(await http.MultipartFile.fromPath('file', _localPhoto!.path));
    final streamed = await req.send().timeout(const Duration(seconds: 90));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception('We could not upload your photo. Check your connection and try again.');
    }
    final decoded = jsonDecode(body);
    final data = decoded is Map ? (decoded['data'] ?? decoded) : {};
    return (data['url'] ?? data['secure_url'] ?? data['path'] ?? '').toString();
  }

  Future<void> _sendEmailOtp() async {
    final app = context.read<AppProvider>();
    final mail = email.text.trim().toLowerCase();
    if (mail.isEmpty || !mail.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t('Enter a valid email', 'Weka barua pepe sahihi'))),
      );
      return;
    }
    try {
      await RiderApi.sendEmailChangeOtp(mail);
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _emailVerified = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t('OTP sent to your email', 'OTP imetumwa kwa barua pepe yako'))),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _verifyEmailOtp() async {
    final app = context.read<AppProvider>();
    try {
      final data = await RiderApi.verifyEmailChangeOtp(email.text.trim(), otp.text.trim());
      if (!mounted) return;
      setState(() {
        _emailVerified = true;
        _otpSent = false;
        _originalEmail = email.text.trim().toLowerCase();
      });
      if (data.isNotEmpty) {
        try {
          final user = UserModel.fromJson(Map<String, dynamic>.from(data));
          await app.login(user);
        } catch (_) {}
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t('Email verified', 'Barua pepe imethibitishwa'))),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> save() async {
    final app = context.read<AppProvider>();
    final u = app.user;
    if (u == null || _saving) return;

    final newEmail = email.text.trim().toLowerCase();
    final emailChanged = newEmail.isNotEmpty && newEmail != (_originalEmail ?? '');
    if (emailChanged && !_emailVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(app.t(
            'Verify the new email with OTP before saving.',
            'Thibitisha barua pepe mpya kwa OTP kabla ya kuhifadhi.',
          )),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      String? photo = _photoUrl;
      if (_localPhoto != null) {
        photo = await _uploadPhoto();
      }
      final body = <String, dynamic>{
        'fullName': name.text.trim().isEmpty ? u.fullName : name.text.trim(),
        if (photo != null) 'photoUrl': photo,
        if (photo == null && _photoUrl == null) 'photoUrl': null,
      };
      // Email already applied via verify endpoint when changed
      if (!emailChanged && newEmail.isNotEmpty) {
        body['email'] = newEmail;
      }
      final data = await RiderApi.updateMe(body);
      final raw = data['id'] != null ? data : (data['user'] ?? data);
      final user = UserModel.fromJson(Map<String, dynamic>.from(raw as Map));
      await app.login(user);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t('Profile updated', 'Wasifu umesasishwa'))),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _fieldDecoration({
    required ZenjiTheme look,
    required String label,
    required ZenjiIconData icon,
    String? helperText,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      helperText: helperText,
      helperStyle: ZenjiType.meta(look.mist),
      filled: true,
      fillColor: look.subtle,
      prefixIcon: Padding(
        padding: const EdgeInsets.only(left: 12, right: 8),
        child: ZIcon.field(icon, color: look.ink),
      ),
      prefixIconConstraints: ZIcon.fieldConstraints,
      suffixIcon: suffix,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: look.action, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);
    final hasPhoto = _localPhoto != null || (_photoUrl != null && _photoUrl!.isNotEmpty);

    return Scaffold(
      backgroundColor: look.paper,
      appBar: AppBar(
        backgroundColor: look.paper,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: ZIcon(ZenjiIcons.arrowBack, color: look.ink),
        ),
        title: Text(
          app.t('Personal info', 'Taarifa binafsi'),
          style: ZenjiType.text(size: 17, weight: FontWeight.w600, color: look.ink),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Center(
            child: Stack(
              children: [
                GestureDetector(
                  onTap: _previewPhoto,
                  child: Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: look.subtle,
                      image: _localPhoto != null
                          ? DecorationImage(image: FileImage(_localPhoto!), fit: BoxFit.cover)
                          : (_photoUrl != null && _photoUrl!.isNotEmpty
                              ? DecorationImage(image: NetworkImage(_photoUrl!), fit: BoxFit.cover)
                              : null),
                    ),
                    child: hasPhoto
                        ? null
                        : Center(child: ZIcon(ZenjiIcons.person, size: 44, color: look.mist)),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'camera') _pickPhoto(source: ImageSource.camera);
                      if (v == 'gallery') _pickPhoto(source: ImageSource.gallery);
                      if (v == 'remove') _removePhoto();
                      if (v == 'preview') _previewPhoto();
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'preview', child: Text(app.t('Preview', 'Angalia'))),
                      PopupMenuItem(value: 'camera', child: Text(app.t('Take photo', 'Piga picha'))),
                      PopupMenuItem(value: 'gallery', child: Text(app.t('Choose from gallery', 'Chagua kutoka gallery'))),
                      PopupMenuItem(value: 'remove', child: Text(app.t('Remove photo', 'Ondoa picha'))),
                    ],
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: look.action,
                        shape: BoxShape.circle,
                        border: Border.all(color: look.paper, width: 3),
                      ),
                      child: const Center(
                        child: ZIcon(ZenjiIcons.edit, size: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              app.t('Tap photo to preview · use edit to change', 'Gusa picha kuona · hariri kubadilisha'),
              style: ZenjiType.meta(look.mist),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 28),
          Text(
            app.t('Details', 'Maelezo'),
            style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.mist),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: name,
            style: ZenjiType.text(size: 15, weight: FontWeight.w500, color: look.ink),
            decoration: _fieldDecoration(
              look: look,
              label: app.t('Full name', 'Jina kamili'),
              icon: ZenjiIcons.personOutlined,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phone,
            enabled: false,
            style: ZenjiType.text(size: 15, weight: FontWeight.w500, color: look.mist),
            decoration: _fieldDecoration(
              look: look,
              label: app.t('Phone', 'Simu'),
              icon: ZenjiIcons.phone,
              helperText: app.t('Phone cannot be changed here', 'Nambari ya simu haiwezi kubadilishwa hapa'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            style: ZenjiType.text(size: 15, weight: FontWeight.w500, color: look.ink),
            onChanged: (v) {
              final changed = v.trim().toLowerCase() != (_originalEmail ?? '');
              setState(() {
                _emailVerified = !changed;
                if (changed) _otpSent = false;
              });
            },
            decoration: _fieldDecoration(
              look: look,
              label: app.t('Email', 'Barua pepe'),
              icon: ZenjiIcons.emailOutlined,
              suffix: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ZIcon(
                  _emailVerified ? ZenjiIcons.verified : ZenjiIcons.emailUnread,
                  color: _emailVerified ? AppColors.success : AppColors.warning,
                  size: 22,
                ),
              ),
            ),
          ),
          if (!_emailVerified) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _sendEmailOtp,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: look.action,
                side: BorderSide(color: look.action, width: 1.4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(
                _otpSent ? app.t('Resend OTP', 'Tuma OTP tena') : app.t('Send OTP', 'Tuma OTP'),
                style: ZenjiType.text(size: 15, weight: FontWeight.w700, color: look.action),
              ),
            ),
            if (_otpSent) ...[
              const SizedBox(height: 12),
              TextField(
                controller: otp,
                keyboardType: TextInputType.number,
                style: ZenjiType.text(size: 15, weight: FontWeight.w500, color: look.ink),
                decoration: _fieldDecoration(
                  look: look,
                  label: app.t('Email OTP', 'OTP ya barua pepe'),
                  icon: ZenjiIcons.lockOutline,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _verifyEmailOtp,
                style: FilledButton.styleFrom(
                  backgroundColor: look.action,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: Text(
                  app.t('Verify email', 'Thibitisha barua pepe'),
                  style: ZenjiType.text(size: 15, weight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ],
          ],
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _saving ? null : save,
            style: FilledButton.styleFrom(
              backgroundColor: look.action,
              foregroundColor: Colors.white,
              disabledBackgroundColor: look.action.withValues(alpha: 0.5),
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: _saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(
                    app.t('Save', 'Hifadhi'),
                    style: ZenjiType.text(size: 16, weight: FontWeight.w700, color: Colors.white),
                  ),
          ),
        ],
      ),
    );
  }
}
