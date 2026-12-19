import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class MandatoryUpdatePage extends StatelessWidget {
  final String storeUrl;
  final String latestVersion;
  final String releaseNotes;

  const MandatoryUpdatePage({
    super.key,
    required this.storeUrl,
    required this.latestVersion,
    required this.releaseNotes,
  });

  Future<void> _openStore() async {
    final uri = Uri.tryParse(storeUrl);

    if (uri == null ||
        !uri.isScheme('https') ||
        uri.host != 'play.google.com') {
      debugPrint('Invalid Play Store URL: $storeUrl');
      return;
    }

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!launched) {
      debugPrint('Unable to open Play Store');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // APP LOGO - SAME AS LOGIN PAGE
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
                          'assets/images/logo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // APP NAME
                  const Text(
                    'EdMaster',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF020202),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // TAGLINE
                  const Text(
                    'Your Digital Knowledge Space',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Color(0xFF777777)),
                  ),

                  const SizedBox(height: 45),

                  // UPDATE CARD
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 30,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(.08),
                          blurRadius: 25,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // UPDATE ICON
                        Container(
                          width: 85,
                          height: 85,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1E6),
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: const Icon(
                            Icons.system_update_rounded,
                            size: 48,
                            color: Color(0xFFFF8A00),
                          ),
                        ),

                        const SizedBox(height: 25),

                        const Text(
                          'Update Required!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),

                        const SizedBox(height: 14),

                        const Text(
                          'A new version of EdMaster is available. '
                          'Please update the application to continue '
                          'using your learning materials.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: Colors.black54,
                          ),
                        ),

                        const SizedBox(height: 22),

                        Text(
                          'Version $latestVersion',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFF8A00),
                          ),
                        ),

                        if (releaseNotes.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            releaseNotes,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: Colors.black54,
                            ),
                          ),
                        ],

                        const SizedBox(height: 30),

                        // ORANGE UPDATE BUTTON
                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: _openStore,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF8A00),
                              foregroundColor: Colors.white,
                              elevation: 3,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: const Text(
                              'UPDATE NOW',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: .5,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        const Text(
                          'Please install the latest version to continue.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Colors.black45),
                        ),
                      ],
                    ),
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
