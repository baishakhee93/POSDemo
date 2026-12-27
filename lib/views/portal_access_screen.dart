import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../repositories/portal_accounts.dart';
import '../market_theme.dart';
import '../res/assets_res.dart';

class PortalAccessScreen extends StatefulWidget {
  const PortalAccessScreen(
      {super.key, required this.role, required this.portal});
  final PortalRole role;
  final Widget Function(VoidCallback signOut) portal;

  @override
  State<PortalAccessScreen> createState() => _PortalAccessScreenState();
}

class _PortalAccessScreenState extends State<PortalAccessScreen> {
  final _form = GlobalKey<FormState>();
  final _fields = <String, TextEditingController>{};
  bool _register = false;
  bool _signedIn = false;
  bool _busy = false;
  bool _obscure = true;
  bool _submitted = false;
  String? _error;
  String? _pickedImagePath;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile =
          await picker.pickImage(source: source, imageQuality: 80);
      if (pickedFile != null) {
        setState(() {
          _pickedImagePath = pickedFile.path;
        });
      }
    } catch (_) {}
  }

  void _showImageSourceDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Image Source'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  TextEditingController _controller(String key) =>
      _fields.putIfAbsent(key, TextEditingController.new);

  String _text(String key) => _controller(key).text.trim();

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _submitted = false;
    });
    final email = _text('email').toLowerCase();
    final password = _controller('password').text;
    try {
      if (_register) {
        await PortalAccounts.instance.register(widget.role, {
          'name': _text('name'),
          'email': email,
          'password': password,
          'phone': _text('phone'),
          'address': _text('address'),
          'location': _text('location'),
          if (_pickedImagePath != null) ...{
            'logoUrl': _pickedImagePath,
            'imageUrl': _pickedImagePath,
            'avatarUrl': _pickedImagePath,
          },
          if (widget.role == PortalRole.vendor) ...{
            'storeName': _text('name'),
            'ownerName': _text('ownerName'),
            'category': _text('category'),
          },
        });
        if (!mounted) return;
        setState(() {
          _register = false;
          _submitted = true;
        });
      } else {
        await PortalAccounts.instance.signIn(widget.role, email, password);
        if (mounted) setState(() => _signedIn = true);
      }
      if (mounted) _controller('password').clear();
    } catch (error) {
      if (mounted)
        setState(() => _error =
            error is StateError ? error.message.toString() : error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    await PortalAccounts.instance.signOut();
    if (mounted)
      setState(() {
        _signedIn = false;
        _error = null;
      });
  }

  Widget _field(String key, String label, {TextInputType? type}) {
    IconData icon = switch (key) {
      'name' => widget.role == PortalRole.vendor
          ? Icons.storefront
          : Icons.person_outline,
      'ownerName' => Icons.person_outline,
      'category' => Icons.grid_view,
      'phone' => Icons.phone_outlined,
      'location' => Icons.location_on_outlined,
      'address' => Icons.home_outlined,
      'email' => Icons.mail_outline,
      'password' => Icons.lock_outline,
      _ => Icons.edit_outlined,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: _controller(key),
        keyboardType: type,
        obscureText: key == 'password' && _obscure,
        enabled: !_busy,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: marketPrimary),
          suffixIcon: key == 'password'
              ? IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off,
                      color: Colors.grey),
                )
              : (key == 'category'
                  ? const Icon(Icons.keyboard_arrow_down, color: Colors.grey)
                  : null),
        ),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (text.isEmpty) return 'Enter $label';
          if (key == 'email' &&
              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
            return 'Enter a valid email address';
          }
          if (_register && key == 'password' && text.length < 12)
            return 'Use at least 12 characters';
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_signedIn) return widget.portal(_signOut);
    final role = widget.role;
    final canRegister = role != PortalRole.admin;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              AssetsRes.PLUM_B_SHOPPING_BAG_ICON_WITH_SPARKLE,
              width: 32,
              height: 32,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: marketAccent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.shopping_bag,
                    color: Colors.white, size: 18),
              ),
            ),
            const SizedBox(width: 10),
            const Text('BaishakheeMarket',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
              child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Card(
                child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                          role == PortalRole.admin
                              ? 'Super Admin sign in'
                              : (role == PortalRole.vendor
                                      ? 'Vendor'
                                      : 'User') +
                                  (_register ? ' registration' : ' sign in'),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: marketInk,
                              ),
                          textAlign: TextAlign.center),
                      if (_register) ...[
                        const SizedBox(height: 6),
                        const Text(
                          'Your account opens after Super Admin approval.',
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (!PortalAccounts.live)
                        const Text(
                            'Local demo. Use sample account details only.'),
                      if (_submitted)
                        const ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.hourglass_top),
                            title: Text('Registration submitted'),
                            subtitle:
                                Text('Sign in after Super Admin approval.')),
                      const SizedBox(height: 12),
                      if (_register) ...[
                        Center(
                          child: GestureDetector(
                            onTap: _showImageSourceDialog,
                            child: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 40,
                                  backgroundColor:
                                      marketAccent.withValues(alpha: 0.2),
                                  backgroundImage:
                                      _pickedImagePath != null && !kIsWeb
                                          ? FileImage(File(_pickedImagePath!))
                                              as ImageProvider
                                          : (_pickedImagePath != null
                                              ? NetworkImage(_pickedImagePath!)
                                              : null),
                                  child: _pickedImagePath == null
                                      ? Icon(
                                          role == PortalRole.vendor
                                              ? Icons.storefront
                                              : Icons.person,
                                          size: 40,
                                          color: marketPrimary,
                                        )
                                      : null,
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(
                                      color: marketPrimary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: TextButton.icon(
                            onPressed: _showImageSourceDialog,
                            icon: const Icon(Icons.upload_file),
                            label: Text(role == PortalRole.vendor
                                ? 'Upload Store Photo / Logo'
                                : 'Upload Profile Photo'),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _field(
                            'name',
                            role == PortalRole.vendor
                                ? 'Store name'
                                : 'Full name'),
                        if (role == PortalRole.vendor) ...[
                          _field('ownerName', 'Owner name'),
                          _field('category', 'Business category'),
                        ],
                        _field('phone', 'Phone', type: TextInputType.phone),
                        _field('location', 'City and state'),
                        _field(
                            'address',
                            role == PortalRole.vendor
                                ? 'Business address'
                                : 'Address'),
                      ],
                      _field('email', 'Email',
                          type: TextInputType.emailAddress),
                      _field('password', 'Password'),
                      if (_error != null)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(_error!,
                                style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.error))),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: Text(_busy
                            ? 'Please wait…'
                            : _register
                                ? 'Submit for approval'
                                : 'Sign in'),
                      ),
                      if (!PortalAccounts.live && !_register)
                        TextButton(
                            onPressed: _busy
                                ? null
                                : () {
                                    _controller('email').text = role.demoEmail;
                                    _controller('password').text =
                                        role.demoPassword;
                                  },
                            child: const Text('Fill demo credentials')),
                      if (canRegister)
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                    _register = !_register;
                                    _submitted = false;
                                    _error = null;
                                    _controller('password').clear();
                                  }),
                          child: Text(_register
                              ? 'Already registered? Sign in'
                              : 'Create an account'),
                        ),
                    ],
                  )),
            )),
          )),
        ],
      ),
    );
  }
}
