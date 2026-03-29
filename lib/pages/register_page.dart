// lib/pages/register_page.dart

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'package:room/widgets/customTextField.dart';
import 'package:room/widgets/custom_button.dart';
import 'package:room/pages/login_page.dart';
import 'package:room/pages/navigation_page.dart'; // ✅ ajouté

class RegisterPage extends StatefulWidget {
  static const String routeName = '/register_page';

  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  int _step = 0;

  // Controllers / keys
  final _scrollCtrl = ScrollController();
  final _formStep1 = GlobalKey<FormState>();
  final _formStep2 = GlobalKey<FormState>();

  // Step 1
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();

  // Step 2
  final _usernameCtrl = TextEditingController();
  final _usernameFocus = FocusNode();
  File? _imageFile;

  bool _isLoading = false;
  String? _uidCreated;

  // ---- helpers ----
  static const _netTimeout = Duration(seconds: 15);

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _ageCtrl.dispose();
    _usernameCtrl.dispose();
    _usernameFocus.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) setState(() => _imageFile = File(picked.path));
  }

  /// Step 1 → create Auth user + base Firestore doc then jump to step 2
  Future<void> _goNext() async {
    if (!_formStep1.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      debugPrint('[STEP1] createUserWithEmailAndPassword…');
      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailCtrl.text.trim(),
            password: _passCtrl.text,
          )
          .timeout(_netTimeout);
      _uidCreated = cred.user!.uid;

      debugPrint('[STEP1] write base profile to Firestore…');
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_uidCreated)
          .set({
            'fullName': _nameCtrl.text.trim(),
            'age': int.parse(_ageCtrl.text.trim()),
            'email': _emailCtrl.text.trim(),
            'createdAt': FieldValue.serverTimestamp(),
          })
          .timeout(_netTimeout);

      await cred.user!.updateDisplayName(_nameCtrl.text.trim());

      if (!mounted) return;

      setState(() => _step = 1);
      _toast('Account created — finish your profile.');

      await Future.delayed(const Duration(milliseconds: 60));
      _usernameFocus.requestFocus();
      _scrollCtrl.animateTo(0,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } on TimeoutException {
      debugPrint('[STEP1] TIMEOUT while writing to Firestore/Auth.');
      _toast('Network timeout. Check your connection or ad-block and retry.');
    } on FirebaseAuthException catch (e) {
      String msg = 'Registration failed. Please try again.';
      switch (e.code) {
        case 'email-already-in-use':
          msg = 'This email is already registered.';
          break;
        case 'invalid-email':
          msg = 'That email address is invalid.';
          break;
        case 'weak-password':
          msg = 'Your password is too weak.';
          break;
      }
      _toast(msg);
    } catch (e, st) {
      debugPrint('[STEP1] ERROR: $e\n$st');
      _toast('An error occurred.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Step 2 → username + (optional) photo upload + profile update
  Future<void> _finish() async {
    if (!_formStep2.currentState!.validate()) return;
    if (_uidCreated == null) {
      _toast('Session expired. Please restart sign up.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final uid = _uidCreated!;
      final username = _usernameCtrl.text.trim();

      // 1) Check username uniqueness
      debugPrint('[STEP2] check username uniqueness…');
      final exists = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: username)
          .limit(1)
          .get()
          .timeout(_netTimeout);
      if (exists.docs.isNotEmpty) {
        throw Exception('Username already taken');
      }

      // 2) Upload photo (optional). If it fails, continue without photo.
      String? photoURL;
      if (_imageFile != null) {
        try {
          debugPrint('[STEP2] uploading avatar…');
          final ref =
              FirebaseStorage.instance.ref().child('users/$uid/avatar.jpg');
          final task = await ref
              .putFile(
                _imageFile!,
                SettableMetadata(contentType: 'image/jpeg'),
              )
              .timeout(_netTimeout);
          photoURL = await task.ref.getDownloadURL().timeout(_netTimeout);
        } on TimeoutException {
          debugPrint('[STEP2] TIMEOUT during upload.');
          _toast('Photo upload timeout — continuing without photo.');
        } catch (e, st) {
          debugPrint('[STEP2] Upload image error: $e\n$st');
          _toast('Photo upload failed — continuing without photo.');
        }
      }

      // 3) Update Firestore with username/photo
      debugPrint('[STEP2] updating Firestore profile…');
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({
            'username': username,
            'photoURL': photoURL,
            'updatedAt': FieldValue.serverTimestamp(),
          })
          .timeout(_netTimeout);

      // 4) Update Auth profile (non-blocking if it fails)
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await user.updateDisplayName(username);
          if (photoURL != null) await user.updatePhotoURL(photoURL);
        }
      } catch (e, st) {
        debugPrint('[STEP2] Auth profile update error: $e\n$st');
      }

      if (!mounted) return;

      // ✅ Aller vers NavigationPage
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const NavigationPage()),
        (route) => false,
      );
    } on TimeoutException {
      debugPrint('[STEP2] TIMEOUT (probably network/ad-block).');
      _toast('Network timeout. Check your connection or ad-block and retry.');
    } catch (e) {
      debugPrint('[STEP2] ERROR: $e');
      String msg = 'Could not complete profile.';
      if (e.toString().contains('Username already taken')) {
        msg = 'This username is already taken.';
      } else if (e.toString().contains('permission-denied')) {
        msg = 'Permission denied: check Firestore/Storage security rules.';
      }
      _toast(msg);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_step == 0 ? 'Create your account' : 'Complete your profile'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            controller: _scrollCtrl,
            padding: EdgeInsets.symmetric(horizontal: size.width * 0.08),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header illustration
                SizedBox(
                  height: size.height * 0.23,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Image.asset(
                      'assets/images/RegisterPage.png',
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
                SizedBox(height: size.height * 0.02),

                // Step dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _Dot(active: _step == 0),
                    const SizedBox(width: 8),
                    _Dot(active: _step == 1),
                  ],
                ),
                SizedBox(height: size.height * 0.03),

                if (_step == 0) _buildStep1(size, theme) else _buildStep2(size, theme),

                SizedBox(height: size.height * 0.02),

                // Link to Login
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Already have an account? '),
                    GestureDetector(
                      onTap: _isLoading
                          ? null
                          : () => Navigator.pushNamed(context, LoginPage.routeName),
                      child: Text(
                        'Log In',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: size.height * 0.02),

                if (_isLoading) const Center(child: CircularProgressIndicator()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // UI STEP 1
  Widget _buildStep1(Size size, ThemeData theme) {
    return Form(
      key: _formStep1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomTextField(
            controller: _nameCtrl,
            labelText: 'Full Name',
            prefixIcon: Icons.person_outline,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Please enter your full name' : null,
          ),
          SizedBox(height: size.height * 0.018),

          CustomTextField(
            controller: _emailCtrl,
            labelText: 'Email',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Please enter your email';
              final regex = RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$');
              if (!regex.hasMatch(v.trim())) return 'Invalid email address';
              return null;
            },
          ),
          SizedBox(height: size.height * 0.018),

          CustomTextField(
            controller: _passCtrl,
            labelText: 'Password',
            prefixIcon: Icons.lock_outline,
            isPassword: true,
            validator: (v) {
              if (v == null || v.isEmpty) return 'Please enter a password';
              if (v.length < 6) return 'At least 6 characters required';
              return null;
            },
          ),
          SizedBox(height: size.height * 0.018),

          CustomTextField(
            controller: _confirmCtrl,
            labelText: 'Confirm Password',
            prefixIcon: Icons.lock_outline,
            isPassword: true,
            validator: (v) {
              if (v == null || v.isEmpty) return 'Please confirm your password';
              if (v != _passCtrl.text) return 'Passwords do not match';
              return null;
            },
          ),
          SizedBox(height: size.height * 0.018),

          CustomTextField(
            controller: _ageCtrl,
            labelText: 'Age',
            prefixIcon: Icons.cake_outlined,
            keyboardType: TextInputType.number,
            validator: (v) {
              if (v == null || v.isEmpty) return 'Please enter your age';
              final age = int.tryParse(v);
              if (age == null || age < 13) return 'You must be at least 13 years old';
              return null;
            },
          ),

          SizedBox(height: size.height * 0.030),

          CustomButton(
            label: 'Continue',
            onPressed: _isLoading ? null : _goNext,
            isLoading: _isLoading,
            backgroundColor: theme.colorScheme.primary,
            textColor: theme.colorScheme.onPrimary,
            borderRadius: 30,
            padding: EdgeInsets.symmetric(vertical: size.height * 0.022),
          ),
        ],
      ),
    );
  }

  // UI STEP 2
  Widget _buildStep2(Size size, ThemeData theme) {
    return Form(
      key: _formStep2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomTextField(
            controller: _usernameCtrl,
            labelText: 'Username',
            prefixIcon: Icons.alternate_email,
            validator: (v) {
              final t = v?.trim() ?? '';
              if (t.isEmpty) return 'Please choose a username';
              if (t.length < 3) return 'Minimum 3 characters';
              if (!RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(t)) {
                return 'Letters, numbers, dot, underscore, dash only';
              }
              return null;
            },
          ),
          SizedBox(height: size.height * 0.02),

          Text(
            'Profile photo',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: size.width * 0.042,
            ),
          ),
          SizedBox(height: size.height * 0.01),

          GestureDetector(
            onTap: _isLoading ? null : _pickImage,
            child: Row(
              children: [
                CircleAvatar(
                  radius: size.width * 0.10,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: _imageFile != null ? FileImage(_imageFile!) : null,
                  child: _imageFile == null
                      ? Icon(Icons.camera_alt_outlined, size: size.width * 0.08, color: Colors.grey[700])
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    _imageFile == null ? 'Tap to choose a photo' : 'Photo selected',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: size.height * 0.030),

          Row(
            children: [
              Expanded(
                child: CustomButton(
                  label: 'Back',
                  onPressed: _isLoading ? null : () => setState(() => _step = 0),
                  backgroundColor: theme.colorScheme.secondaryContainer.withOpacity(.25),
                  textColor: theme.colorScheme.primary,
                  borderRadius: 30,
                  padding: EdgeInsets.symmetric(vertical: size.height * 0.018),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CustomButton(
                  label: 'Finish',
                  onPressed: _isLoading ? null : _finish,
                  isLoading: _isLoading,
                  backgroundColor: theme.colorScheme.primary,
                  textColor: theme.colorScheme.onPrimary,
                  borderRadius: 30,
                  padding: EdgeInsets.symmetric(vertical: size.height * 0.018),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final bool active;
  const _Dot({required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: active ? 22 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: active ? Theme.of(context).colorScheme.primary : Colors.grey[300],
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}
