import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'login.dart';
import 'student_dashboard.dart';
import 'free_trial.dart';
import 'storage/local_storage_service.dart';
import 'services/student_service.dart';
import 'activate_continue_page.dart';
import 'profile.dart';
import 'package:lottie/lottie.dart';
import 'services/app_update_service.dart';
import 'mandatory_update_page.dart';

class SplashScreen extends StatefulWidget {
  final bool isLoggedIn;
  const SplashScreen({super.key, required this.isLoggedIn});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _startAppFlow();
  }

  Future<void> _startAppFlow() async {
    // 1. Minimum splash delay
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    // 2. CHECK APP VERSION BEFORE LOGIN OR STUDENT NAVIGATION
    try {
      debugPrint("Checking EdMaster app version...");

      final update = await AppUpdateService.checkUpdate();

      debugPrint("CURRENT VERSION: ${update['current_version']}");
      debugPrint("LATEST VERSION: ${update['latest_version']}");
      debugPrint("MINIMUM VERSION: ${update['minimum_version']}");

      if (update['update_required'] == true) {
        debugPrint("MANDATORY UPDATE REQUIRED");

        _goTo(
          MandatoryUpdatePage(
            storeUrl: update['store_url'],
            latestVersion: update['latest_version'],
            releaseNotes: update['release_notes'],
          ),
        );

        return;
      }

      debugPrint("APP VERSION IS UP TO DATE");
    } catch (e) {
      debugPrint("App version check failed: $e");

      // If the server is temporarily unavailable,
      // continue using the existing app flow.
    }

    if (!mounted) return;

    // 3. Existing login navigation
    if (!widget.isLoggedIn) {
      _goTo(const MyHomePage());
      return;
    }

    // 4. Existing profile synchronization
    setState(() => _isSyncing = true);

    try {
      await StudentService.syncStudentProfile();
    } catch (e) {
      debugPrint("Sync failed, using last known local data: $e");
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }

    if (!mounted) return;

    // 5. Existing student data
    final student = await LocalStorageService.getStudent();

    if (!mounted) return;

    debugPrint("===== SPLASH STUDENT =====");
    debugPrint("KEY: ${student?['key']}");
    debugPrint("CREATED: ${student?['account_created_on']}");
    debugPrint("TRIAL TIME: ${student?['trail_time']}");
    debugPrint("CLASS ID: ${student?['class_id']}");
    debugPrint("==========================");

    final LicenseStatus status = await LocalStorageService.getLicenseStatus();

    if (!mounted) return;

    debugPrint("LICENSE STATUS: $status");

    if (student == null) {
      _goTo(const MyHomePage());
      return;
    }

    // 6. Existing license navigation
    switch (status) {
      case LicenseStatus.needProfileUpdate:
        _goTo(const ProfilePage());
        break;

      case LicenseStatus.activated:
        _goTo(const StudentDashboardPage());
        break;

      case LicenseStatus.trialing:
        _goTo(const FreeTrialPage());
        break;

      default:
        _goTo(const ActivateContinuePage());
        break;
    }
  }

  void _goTo(Widget page) {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2563EB), Color(0xFF3B82F6), Color(0xFF60A5FA)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),

              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.15),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(3, 3, 3, 6),
                    child: Image.asset(
                      "assets/images/logo.png",
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                "EdMaster",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                "Your Digital Knowledge Space",
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),

              const SizedBox(height: 40),

              Lottie.asset("assets/animations/loading.json", height: 180),

              const SizedBox(height: 15),

              AnimatedOpacity(
                opacity: _isSyncing ? 1 : 0.8,
                duration: const Duration(milliseconds: 500),
                child: Text(
                  _isSyncing ? "Preparing your lessons..." : "Welcome Back",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const Spacer(),

              const Padding(
                padding: EdgeInsets.only(bottom: 25),
                child: Text(
                  "Powered by Glapod Tech",
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
