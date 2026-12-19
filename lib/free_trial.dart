import 'package:flutter/material.dart';
import 'package:Edmaster/storage/local_storage_service.dart';

import 'student_dashboard.dart';
import 'widgets.dart/gradient_button.dart';
import 'activate_continue_page.dart';
import 'profile.dart';

class FreeTrialPage extends StatelessWidget {
  const FreeTrialPage({super.key});

  Future<Map<String, dynamic>> _getTrialInfo() async {
    final studentData = await LocalStorageService.getStudent();
    final days = await LocalStorageService.getTrialDays();

    return {'name': studentData?['name'] ?? 'Student', 'days': days};
  }

  Future<void> _continueToApp(BuildContext context) async {
    final studentData = await LocalStorageService.getStudent();
    final String? classId = studentData?['class_id']?.toString();

    if (!context.mounted) return;

    if (classId == null || classId.isEmpty || classId == '0') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfilePage()),
      );
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const StudentDashboardPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);

    final double screenWidth = screenSize.width;
    final double screenHeight = screenSize.height;

    // Responsive screen measurements
    final bool isSmallWidth = screenWidth < 380;
    final bool isSmallHeight = screenHeight < 750;
    final bool isVerySmallHeight = screenHeight < 650;

    final double horizontalPadding = isSmallWidth ? 14 : 22;

    final double logoSize = isSmallHeight ? 80 : 105;

    final double cardPadding = isSmallWidth ? 18 : (isSmallHeight ? 20 : 24);

    final double topSpacing = isVerySmallHeight ? 6 : (isSmallHeight ? 12 : 24);

    final double sectionSpacing = isVerySmallHeight
        ? 12
        : (isSmallHeight ? 17 : 28);

    final double headingSize = isSmallWidth ? 26 : 30;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),

      body: Stack(
        children: [
          /// BACKGROUND IMAGE
          Positioned.fill(
            child: Image.asset('assets/images/LBG.png', fit: BoxFit.cover),
          ),

          /// LIGHT OVERLAY
          Positioned.fill(
            child: Container(color: Colors.white.withOpacity(0.22)),
          ),

          SafeArea(
            child: FutureBuilder<Map<String, dynamic>>(
              future: _getTrialInfo(),
              builder: (context, snapshot) {
                final String name =
                    snapshot.data?['name']?.toString() ?? 'Student';

                final int days = snapshot.data?['days'] is int
                    ? snapshot.data!['days']
                    : 0;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),

                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        topSpacing,
                        horizontalPadding,
                        25,
                      ),

                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),

                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              /// LOGO
                              Container(
                                width: logoSize,
                                height: logoSize,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 4,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.12),
                                      blurRadius: 20,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(5),
                                  child: Image.asset(
                                    'assets/images/logo.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),

                              SizedBox(height: isSmallHeight ? 8 : 14),

                              /// EDMASTER TITLE
                              Text(
                                'EdMaster',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: headingSize,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF151515),
                                  letterSpacing: .3,
                                ),
                              ),

                              const SizedBox(height: 5),

                              Text(
                                'Your Digital Knowledge Space',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: isSmallWidth ? 12 : 14,
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),

                              SizedBox(height: sectionSpacing),

                              /// MAIN TRIAL CARD
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.all(cardPadding),

                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 25,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),

                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    /// TRIAL ICON
                                    Container(
                                      width: isSmallHeight ? 58 : 72,
                                      height: isSmallHeight ? 58 : 72,

                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFF9800),
                                            Color(0xFFFF6D00),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(22),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(
                                              0xFFFF9800,
                                            ).withOpacity(0.28),
                                            blurRadius: 18,
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),

                                      child: Icon(
                                        Icons.celebration_rounded,
                                        color: Colors.white,
                                        size: isSmallHeight ? 30 : 38,
                                      ),
                                    ),

                                    SizedBox(height: isSmallHeight ? 14 : 20),

                                    /// WELCOME MESSAGE
                                    Text(
                                      'Welcome, $name! 🎉',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: const Color(0xFF202124),
                                        fontSize: isSmallWidth ? 19 : 24,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),

                                    SizedBox(height: isSmallHeight ? 16 : 22),

                                    /// DAYS REMAINING CARD
                                    Container(
                                      width: double.infinity,

                                      padding: EdgeInsets.symmetric(
                                        horizontal: isSmallWidth ? 12 : 18,
                                        vertical: isSmallHeight ? 12 : 17,
                                      ),

                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFFF3E5),
                                            Color(0xFFFFF8F0),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: const Color(0xFFFFB55C),
                                          width: 1.2,
                                        ),
                                      ),

                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.workspace_premium_rounded,
                                            color: const Color(0xFFF57C00),
                                            size: isSmallWidth ? 25 : 30,
                                          ),

                                          const SizedBox(width: 10),

                                          Flexible(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  '$days days remaining',
                                                  softWrap: true,
                                                  style: TextStyle(
                                                    fontSize: isSmallWidth
                                                        ? 15
                                                        : 18,
                                                    fontWeight: FontWeight.w800,
                                                    color: const Color(
                                                      0xFFF57C00,
                                                    ),
                                                  ),
                                                ),

                                                const SizedBox(height: 2),

                                                Text(
                                                  '15-Day Free Trial',
                                                  style: TextStyle(
                                                    fontSize: isSmallWidth
                                                        ? 13
                                                        : 15,
                                                    fontWeight: FontWeight.w700,
                                                    color: const Color(
                                                      0xFF333333,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    SizedBox(height: isSmallHeight ? 16 : 22),

                                    /// REGISTRATION MESSAGE
                                    Text(
                                      'Your registration with EdMaster is complete, and your '
                                      '15-day Free Trial is now active. Explore a world of '
                                      'knowledge, fun, and learning.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize: isSmallWidth ? 13 : 14.5,
                                        height: 1.55,
                                      ),
                                    ),

                                    SizedBox(height: isSmallHeight ? 12 : 16),

                                    /// DIGITAL KNOWLEDGE SPACE
                                    Text(
                                      'Enjoy your Digital Knowledge Space! 🚀',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: const Color(0xFF202124),
                                        fontSize: isSmallWidth ? 14 : 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),

                                    SizedBox(height: isSmallHeight ? 9 : 12),

                                    /// DESCRIPTION
                                    Text(
                                      'Step into a world where knowledge meets fun and learning '
                                      'never stops. Explore, discover, play, and grow at your own pace.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize: isSmallWidth ? 13 : 14.5,
                                        height: 1.55,
                                      ),
                                    ),

                                    SizedBox(height: isSmallHeight ? 18 : 28),

                                    /// CONTINUE BUTTON
                                    SizedBox(
                                      width: double.infinity,
                                      height: isSmallHeight ? 50 : 56,

                                      child: GradientButton(
                                        text: 'Continue to App',
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF1688D4),
                                            Color(0xFF55D62C),
                                          ],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                        ),
                                        onPressed: () =>
                                            _continueToApp(context),
                                      ),
                                    ),

                                    SizedBox(height: isSmallHeight ? 12 : 16),

                                    /// ACTIVATE PREMIUM BUTTON
                                    SizedBox(
                                      width: double.infinity,
                                      height: isSmallHeight ? 48 : 54,

                                      child: OutlinedButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const ActivateContinuePage(),
                                            ),
                                          );
                                        },

                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: const Color(
                                            0xFFFF7A00,
                                          ),

                                          side: const BorderSide(
                                            color: Color(0xFFFF8C32),
                                            width: 1.5,
                                          ),

                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                        ),

                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.workspace_premium_outlined,
                                              size: isSmallWidth ? 19 : 21,
                                            ),

                                            const SizedBox(width: 8),

                                            Flexible(
                                              child: Text(
                                                'Activate Premium Now',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: isSmallWidth
                                                      ? 13
                                                      : 15,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: isSmallHeight ? 14 : 20),

                              /// TRIAL FOOTER
                              Text(
                                'Your trial starts from your registration date.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: isSmallWidth ? 11 : 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
