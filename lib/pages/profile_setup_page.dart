// lib/pages/profile_setup_page.dart

import 'package:flutter/material.dart';
import 'package:room/widgets/custom_button.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

class ProfileSetupPage extends StatefulWidget {
  static const String routeName = '/profile_setup_page';

  const ProfileSetupPage({super.key});

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  File? _imageFile;
  final _usernameCtrl = TextEditingController();

  Future _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _imageFile = File(picked.path));
    }
  }

  void _submitProfile() {
    // TODO: upload image to Firebase Storage, save username & photoURL in Firestore
    Navigator.pushReplacementNamed(context, '/home_page');
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map?;
    final fullName = args?['fullName'] ?? '';
   // final age = args?['age']?.toString() ?? '';

    final size = MediaQuery.of(context).size;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile Setup')),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: size.width * 0.08),
          child: Column(
            children: [
              SizedBox(height: size.height * 0.04),
              Text(
                'Hi, ${fullName.split(' ').first}!',
                style: TextStyle(
                  fontSize: size.width * 0.08,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: size.height * 0.01),
              Text(
                'Let’s create your username & profile photo.',
                style: TextStyle(color: Colors.grey[600]),
              ),
              SizedBox(height: size.height * 0.04),
              GestureDetector(
                onTap: _pickImage,
                child: CircleAvatar(
                  radius: size.width * 0.15,
                  backgroundColor: Colors.grey[300],
                  backgroundImage:
                      _imageFile != null ? FileImage(_imageFile!) : null,
                  child: _imageFile == null
                      ? Icon(Icons.camera_alt, size: size.width * 0.1)
                      : null,
                ),
              ),
              SizedBox(height: size.height * 0.03),
              TextFormField(
                controller: _usernameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const Spacer(),
              CustomButton(
                label: 'Finish Setup',
                onPressed: _submitProfile,
                backgroundColor: Theme.of(context).colorScheme.primary,
                textColor: Theme.of(context).colorScheme.onPrimary,
                borderRadius: 30,
                padding: EdgeInsets.symmetric(vertical: size.height * 0.022),
              ),
              SizedBox(height: size.height * 0.04),
            ],
          ),
        ),
      ),
    );
  }
}
