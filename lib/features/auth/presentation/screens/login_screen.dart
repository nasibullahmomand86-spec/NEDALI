import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/theme/app_colors.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final phoneController = TextEditingController();
  final otpController = TextEditingController();

  String countryCode = '+93';
  String verificationId = '';
  bool codeSent = false;
  bool loading = false;

  Future<void> sendCode() async {
    final phone = phoneController.text.trim();

    if (phone.length < 7) {
      showMessage('شماره تلفن را درست وارد کن');
      return;
    }

    setState(() => loading = true);

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '$countryCode$phone',
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
        },
        verificationFailed: (error) {
          showMessage(error.message ?? 'ارسال کد ناموفق بود');
        },
        codeSent: (id, token) {
          if (!mounted) return;
          setState(() {
            verificationId = id;
            codeSent = true;
          });
          showMessage('کد تأیید ارسال شد');
        },
        codeAutoRetrievalTimeout: (id) {
          verificationId = id;
        },
      );
    } catch (e) {
      showMessage('خطا: $e');
    }

    if (mounted) setState(() => loading = false);
  }

  Future<void> verifyCode() async {
    if (otpController.text.trim().length != 6) {
      showMessage('کد شش‌رقمی را وارد کن');
      return;
    }

    setState(() => loading = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otpController.text.trim(),
      );

      await FirebaseAuth.instance.signInWithCredential(credential);

      if (mounted) {
        showMessage('ورود موفقیت‌آمیز بود');
      }
    } on FirebaseAuthException catch (e) {
      showMessage(e.message ?? 'کد تأیید نادرست است');
    } catch (e) {
      showMessage('خطا در تأیید کد');
    }

    if (mounted) setState(() => loading = false);
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    phoneController.dispose();
    otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF230B27),
              Color(0xFF491044),
              Color(0xFF251044),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(25),
              child: Column(
                children: [
                  const Icon(
                    Icons.forum_rounded,
                    size: 75,
                    color: AppColors.raspberry,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'NEDALI',
                    style: TextStyle(
                      fontSize: 35,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'ارتباط بدون مرز',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 45),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      codeSent ? 'کد تأیید را وارد کن' : 'به NEDALI خوش آمدی',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (!codeSent)
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: DropdownButton<String>(
                            value: countryCode,
                            dropdownColor: AppColors.surface,
                            underline: const SizedBox(),
                            style: const TextStyle(color: AppColors.text),
                            items: const [
                              DropdownMenuItem(value: '+93', child: Text('+93')),
                              DropdownMenuItem(value: '+98', child: Text('+98')),
                              DropdownMenuItem(value: '+1', child: Text('+1')),
                              DropdownMenuItem(value: '+44', child: Text('+44')),
                              DropdownMenuItem(value: '+49', child: Text('+49')),
                              DropdownMenuItem(value: '+90', child: Text('+90')),
                              DropdownMenuItem(value: '+971', child: Text('+971')),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => countryCode = value);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: phoneController,
                            keyboardType: TextInputType.phone,
                            style: const TextStyle(color: AppColors.text),
                            decoration: const InputDecoration(
                              hintText: 'شماره تلفن',
                              prefixIcon: Icon(Icons.phone),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    TextField(
                      controller: otpController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 25,
                        letterSpacing: 10,
                      ),
                      decoration: const InputDecoration(
                        hintText: '------',
                        counterText: '',
                      ),
                    ),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.cherry,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: loading
                          ? null
                          : codeSent
                              ? verifyCode
                              : sendCode,
                      child: loading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              codeSent ? 'تأیید و ورود' : 'ارسال کد تأیید',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  if (codeSent)
                    TextButton(
                      onPressed: loading
                          ? null
                          : () => setState(() {
                                codeSent = false;
                                otpController.clear();
                              }),
                      child: const Text('تغییر شماره تلفن'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
