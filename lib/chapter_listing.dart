import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';
import 'chapter_question_bank_page.dart';
import '../services/student_service.dart';

import '../providers/textbook_provider.dart';
import 'pdf_view_page.dart';
import 'widgets.dart/appbar_page.dart';
import 'video_listing.dart';
import 'notes_listing.dart';
import 'chapter_solutions_page.dart';
import 'widgets.dart/empty_state_widget.dart';
import 'textbook_listing_page.dart';

class SubjectDetailPage extends StatelessWidget {
  final String subjectName;
  final String subjectId;
  final List<dynamic> chapters;
  final String className;

  // Modern theme colors
  final List<Color> themeColors = const [
    Color(0xFF4F46E5), // Indigo
    Color(0xFF10B981), // Emerald
    Color(0xFFF43F5E), // Rose
    Color(0xFF8B5CF6), // Purple
    Color(0xFF06B6D4), // Cyan
    Color(0xFFF59E0B), // Amber
    Color(0xFF3B82F6), // Blue
    Color(0xFFEC4899), // Pink
    Color(0xFF14B8A6), // Teal
    Color(0xFFEF4444), // Red
    Color(0xFF84CC16), // Lime
    Color(0xFFA855F7), // Violet
    Color(0xFFF97316), // Orange
    Color(0xFF0EA5E9), // Sky Blue
    Color(0xFF22C55E), // Green
    Color(0xFFD946EF), // Fuchsia
    Color(0xFF6366F1), // Indigo Light
    Color(0xFF0891B2), // Dark Cyan
    Color(0xFFCA8A04), // Yellow
    Color(0xFFDB2777), // Dark Pink
    Color(0xFF059669), // Dark Emerald
    Color(0xFF7C3AED), // Deep Purple
    Color(0xFFEA580C), // Deep Orange
    Color(0xFF2563EB), // Royal Blue
    Color(0xFF65A30D), // Olive Green
  ];

  const SubjectDetailPage({
    super.key,
    required this.subjectName,
    required this.subjectId,
    required this.chapters,
    this.className = '',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: CustomAppBar(
        height: 70,
        title: subjectName,
        autoScrollTitle: true,
      ),
      body: chapters.isEmpty
          ? const EmptyStateWidget(msg: "No chapters available!")
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              itemCount: chapters.length,
              itemBuilder: (context, index) {
                final selectedColor = themeColors[index % themeColors.length];

                return ChapterAccordionItem(
                  chapter: chapters[index],
                  subjectId: subjectId,
                  subjectName: subjectName,
                  className: className,
                  activeColor: selectedColor,
                );
              },
            ),
    );
  }
}

class ChapterAccordionItem extends StatefulWidget {
  final dynamic chapter;
  final String subjectId;
  final String subjectName;
  final Color activeColor;
  final String className;

  const ChapterAccordionItem({
    super.key,
    required this.chapter,
    required this.subjectId,
    required this.subjectName,
    required this.activeColor,
    this.className = '',
  });

  @override
  State<ChapterAccordionItem> createState() => _ChapterAccordionItemState();
}

class _ChapterAccordionItemState extends State<ChapterAccordionItem> {
  // Shared lock: only one textbook operation can run across all chapters.
  static bool _isAnyTextbookOperationActive = false;

  bool _isExpanded = false;

  // Load Chapter Question Bank separately from the chapter-list response.
  bool _isLoadingChapterQuestionBank = false;
  bool _chapterQuestionBankLoaded = false;
  Map<String, dynamic>? _chapterQuestionBank;

  // Prevent repeated textbook opening
  bool _isOpeningTextbook = false;
  bool _isTextbookDialogVisible = false;

  Future<void> _loadChapterQuestionBank() async {
    if (_chapterQuestionBankLoaded || _isLoadingChapterQuestionBank) {
      return;
    }

    setState(() {
      _isLoadingChapterQuestionBank = true;
    });

    try {
      final result = await StudentService.fetchChapterQuestionBank(
        widget.chapter['id'],
      ).timeout(const Duration(seconds: 10));

      if (!mounted) return;

      final dynamic bank = result['question_bank'];

      final String questionFile = (bank is Map ? bank['question_file'] : '')
          .toString()
          .trim();

      final String answerFile = (bank is Map ? bank['answer_file'] : '')
          .toString()
          .trim();

      final bool hasQuestionBank =
          result['status'] == true &&
          questionFile.isNotEmpty &&
          questionFile != 'null' &&
          answerFile.isNotEmpty &&
          answerFile != 'null';

      setState(() {
        _chapterQuestionBank = hasQuestionBank
            ? Map<String, dynamic>.from(bank)
            : null;

        _chapterQuestionBankLoaded = true;
        _isLoadingChapterQuestionBank = false;
      });
    } catch (error) {
      debugPrint('CHAPTER QUESTION BANK LOAD ERROR: $error');

      if (!mounted) return;

      setState(() {
        _chapterQuestionBank = null;
        _chapterQuestionBankLoaded = false;
        _isLoadingChapterQuestionBank = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool showVideos = widget.chapter['videos'] == true;
    final dynamic rawMenus = widget.chapter['menus'];
    final List<dynamic> menus = rawMenus is List ? rawMenus : <dynamic>[];

    final String chapterTitle = (widget.chapter['title'] ?? 'Untitled Chapter')
        .toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: widget.activeColor.withOpacity(0.28),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.activeColor.withOpacity(0.07),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () async {
              // Try to load the existing Question Bank, but do not let that
              // separate API request prevent the existing menus from opening.
              try {
                await _loadChapterQuestionBank();
              } catch (error) {
                debugPrint('QUESTION BANK MENU LOAD ERROR: $error');
              }

              if (!mounted) return;

              // Keep the API-provided menus unchanged.
              final List<dynamic> menuItems = List<dynamic>.from(menus);

              // Add Question Bank only if both PDFs were returned by its API.
              final bool questionBankAlreadyAdded = menuItems.any((item) {
                if (item is! Map) return false;
                return (item['type'] ?? '').toString() ==
                    'chapter_question_bank';
              });

              if (_chapterQuestionBank != null && !questionBankAlreadyAdded) {
                menuItems.add({
                  'id': 'chapter_question_bank',
                  'name': 'QUESTION BANK',
                  'type': 'chapter_question_bank',
                });
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChapterMenusPage(
                    chapterId: widget.chapter['id'].toString(),
                    chapterTitle: chapterTitle,
                    menus: menuItems,
                    subjectName: widget.subjectName,
                    hasVideos: showVideos,
                    onOpenNcertTextbook: (url) => _openTextbook(context, url),
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child:
                        widget.chapter['image'] != null &&
                            widget.chapter['image'].toString().trim().isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: widget.chapter['image'].toString(),
                            fit: BoxFit.cover,
                            height: 76,
                            width: 76,
                            placeholder: (_, __) => Container(
                              height: 76,
                              width: 76,
                              color: Colors.grey.shade100,
                              child: const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              height: 76,
                              width: 76,
                              color: widget.activeColor.withOpacity(0.08),
                              child: Icon(
                                Icons.menu_book_rounded,
                                color: widget.activeColor,
                              ),
                            ),
                          )
                        : Container(
                            height: 76,
                            width: 76,
                            color: widget.activeColor.withOpacity(0.08),
                            child: Icon(
                              Icons.auto_stories_rounded,
                              color: widget.activeColor,
                              size: 30,
                            ),
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chapterTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1F2937),
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.folder_open_rounded,
                              size: 15,
                              color: widget.activeColor,
                            ),
                            const SizedBox(width: 5),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: widget.activeColor.withOpacity(0.10),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: widget.activeColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // TEXTBOOK CARD
  // =========================================================

  Widget _buildTextbookCard(BuildContext context, String textbookUrl) {
    return Container(
      width: 165,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF8B5CF6).withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF8B5CF6).withOpacity(0.15),
          width: 1.5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: _isOpeningTextbook
            ? null
            : () => _openTextbook(context, textbookUrl),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF8B5CF6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: _isOpeningTextbook
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.menu_book_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _isOpeningTextbook ? "Opening..." : "NCERT Textbook",
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      height: 1.15,
                      color: Color(0xFF8B5CF6),
                    ),
                  ),

                  const SizedBox(height: 1),

                  Text(
                    _isOpeningTextbook ? "Please wait" : "Read chapter",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Colors.grey.shade500,
                      fontWeight: FontWeight.w500,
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

  // =========================================================
  // OPEN TEXTBOOK
  // =========================================================

  Future<void> _openTextbook(BuildContext context, String textbookUrl) async {
    // Prevent multiple textbook downloads across every chapter,
    // even when the loading popup has been closed.
    if (_isAnyTextbookOperationActive || _isOpeningTextbook) return;

    final String chapterTitle = (widget.chapter['title'] ?? 'Textbook')
        .toString();
    final String chapterId = (widget.chapter['id'] ?? '').toString();
    final Stopwatch stopwatch = Stopwatch()..start();

    if (textbookUrl.isEmpty || textbookUrl == 'null') {
      _showTextbookError('Textbook link is not available.');
      return;
    }

    _isAnyTextbookOperationActive = true;

    setState(() {
      _isOpeningTextbook = true;
    });

    try {
      final provider = context.read<TextbookProvider>();

      debugPrint(
        'TEXTBOOK OPEN START | Chapter: $chapterTitle | '
        'ID: $chapterId | URL: $textbookUrl',
      );

      // Show the same animated loader used by the subject textbook page.
      _showTextbookLoadingDialog();

      File? file;
      try {
        file = await provider.getBook(textbookUrl);
        if (!mounted || !_isOpeningTextbook) return;
      } finally {
        _hideTextbookLoadingDialog();
      }

      if (!mounted) return;

      debugPrint(
        'Textbook provider completed in ${stopwatch.elapsedMilliseconds} ms',
      );

      if (file == null) {
        debugPrint(
          'TEXTBOOK RESULT: null after ${stopwatch.elapsedMilliseconds} ms',
        );
        _showTextbookError(
          'Unable to load this textbook. Check your internet connection and try again.',
        );
        return;
      }

      final downloadedFile = file;

      // Confirm that the provider returned a real local file.
      final bool exists = await downloadedFile.exists();

      if (!mounted) return;

      if (!exists) {
        debugPrint('TEXTBOOK ERROR: file does not exist: ${file.path}');
        _showTextbookError('Textbook file not found. Please try again.');
        return;
      }

      final int fileSize = await downloadedFile.length();

      if (!mounted) return;

      debugPrint('Textbook local path: ${file.path}');
      debugPrint('Textbook file size: $fileSize bytes');
      debugPrint('Textbook ready after ${stopwatch.elapsedMilliseconds} ms');

      if (fileSize <= 0) {
        debugPrint('TEXTBOOK ERROR: file is empty or incomplete.');
        _showTextbookError(
          'The textbook file is incomplete. Please try again.',
        );
        return;
      }

      // Keep the loading state active until the PDF viewer is closed.
      // This prevents another tap while the viewer is being opened.
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (context) => PdfViewerPage(
            url: downloadedFile.path,
            downloadUrl: textbookUrl,
            title: chapterTitle,
            isLocal: true,
            allowDownload: true,
            downloadFolderPath: [
              widget.className.trim(),
              widget.subjectName.trim(),
            ].where((value) => value.isNotEmpty).join('/'),
          ),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('TEXTBOOK OPEN ERROR: $error');
      debugPrint('TEXTBOOK OPEN STACK TRACE: $stackTrace');
      debugPrint(
        'Textbook operation failed after ${stopwatch.elapsedMilliseconds} ms',
      );

      if (!mounted) return;

      _showTextbookError('Unable to open this textbook. Please try again.');
    } finally {
      stopwatch.stop();

      _isAnyTextbookOperationActive = false;

      if (mounted) {
        setState(() {
          _isOpeningTextbook = false;
        });
      }
    }
  }

  // =========================================================
  // TEXTBOOK DOWNLOAD LOADER
  // =========================================================

  void _showTextbookLoadingDialog() {
    _isTextbookDialogVisible = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Closing this popup does not cancel or unlock the download.
                  Align(
                    alignment: Alignment.topRight,
                    child: IconButton(
                      onPressed: () {
                        _isTextbookDialogVisible = false;
                        Navigator.of(dialogContext).pop();
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.grey,
                        size: 24,
                      ),
                      tooltip: 'Close',
                    ),
                  ),

                  Lottie.asset(
                    'assets/animations/download_loader.json',
                    width: 145,
                    height: 145,
                    fit: BoxFit.contain,
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Downloading textbook...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Text books are sourced from the official NCERT website and may occasionally be unavailable when their servers are busy.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _hideTextbookLoadingDialog() {
    if (!mounted || !_isTextbookDialogVisible) return;

    _isTextbookDialogVisible = false;

    Navigator.of(context, rootNavigator: true).pop();
  }

  // =========================================================
  // ERROR MESSAGE
  // =========================================================

  void _showTextbookError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // =========================================================
  // RESOURCE CARD
  // =========================================================

  Widget _buildActionCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String description,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 165,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: accentColor.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withOpacity(0.15), width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: accentColor,
                    ),
                  ),

                  const SizedBox(height: 1),

                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Colors.grey.shade500,
                      fontWeight: FontWeight.w500,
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

  // =========================================================
  // VIDEO ACTION
  // =========================================================

  Widget _buildVideoRowAction(
    BuildContext context, {
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [accentColor, accentColor.withOpacity(0.85)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: accentColor.withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white,
              child: Icon(
                Icons.play_arrow_rounded,
                color: Color(0xFF1F2937),
                size: 22,
              ),
            ),

            const SizedBox(width: 14),

            const Text(
              "Watch Video Lessons",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: Colors.white,
                letterSpacing: .2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Displays only the menus assigned to the selected chapter by the API.
/// Expected API shape: menus: [{"id": 1, "name": "Chapter Notes"}, ...]
class ChapterMenusPage extends StatelessWidget {
  final String chapterId;
  final String chapterTitle;
  final String subjectName;
  final List<dynamic> menus;
  final bool hasVideos;
  final Future<void> Function(String url) onOpenNcertTextbook;

  const ChapterMenusPage({
    super.key,
    required this.chapterId,
    required this.chapterTitle,
    required this.menus,
    required this.subjectName,
    required this.onOpenNcertTextbook,
    required this.hasVideos,
  });

  IconData _menuIcon(String name) {
    final value = name.toLowerCase();
    if (value.contains('test') || value.contains('paper')) {
      return Icons.assignment_rounded;
    }
    if (value.contains('note')) return Icons.edit_note_rounded;
    if (value.contains('mcq') || value.contains('quiz')) {
      return Icons.quiz_rounded;
    }
    if (value.contains('question') || value.contains('answer')) {
      return Icons.question_answer_rounded;
    }
    if (value.contains('mind') || value.contains('map')) {
      return Icons.account_tree_rounded;
    }
    return Icons.folder_rounded;
  }

  static const List<Map<String, Color>> _menuThemes = [
    {
      'background': Color(0xFFFFF0F0),
      'accent': Color(0xFFE65368),
      'border': Color(0xFFF3B8C2),
    },
    {
      'background': Color(0xFFEAF5FF),
      'accent': Color(0xFF2789CE),
      'border': Color(0xFFB6D9F2),
    },
    {
      'background': Color(0xFFF3EDFF),
      'accent': Color(0xFF8956D8),
      'border': Color(0xFFD4C1F1),
    },
    {
      'background': Color(0xFFFFF5E5),
      'accent': Color(0xFFE99A25),
      'border': Color(0xFFF3D39C),
    },
    {
      'background': Color(0xFFE8F8F1),
      'accent': Color(0xFF159D78),
      'border': Color(0xFFA9DDC9),
    },
    {
      'background': Color(0xFFFDECF5),
      'accent': Color(0xFFD34E96),
      'border': Color(0xFFF0B9D6),
    },
    {
      'background': Color(0xFFEEF0FF),
      'accent': Color(0xFF5269D8),
      'border': Color(0xFFC1C9F4),
    },
    {
      'background': Color(0xFFF1F8E8),
      'accent': Color(0xFF79A943),
      'border': Color(0xFFD0E4B5),
    },
    {
      'background': Color(0xFFFFF0E9),
      'accent': Color(0xFFE47743),
      'border': Color(0xFFF2C6AF),
    },
    {
      'background': Color(0xFFE8F8FA),
      'accent': Color(0xFF159DB0),
      'border': Color(0xFFA8DDE3),
    },
  ];

  Color _menuColor(int index) {
    return _menuThemes[index % _menuThemes.length]['accent']!;
  }

  Color _menuBackgroundColor(int index) {
    return _menuThemes[index % _menuThemes.length]['background']!;
  }

  Color _menuBorderColor(int index) {
    return _menuThemes[index % _menuThemes.length]['border']!;
  }

  String _menuSubtitle(String name) {
    final value = name.toLowerCase();

    if (value.contains('video')) return 'Watch and learn';
    if (value.contains('note')) return 'Study materials';
    if (value.contains('question')) return 'Practice questions';
    if (value.contains('mcq') || value.contains('quiz')) {
      return 'Test your knowledge';
    }
    if (value.contains('paper') || value.contains('test')) {
      return 'Improve your performance';
    }
    if (value.contains('mind') || value.contains('map')) {
      return 'Explore visually';
    }
    if (value.contains('textbook')) return 'Read and explore';

    return 'Explore learning materials';
  }

  // Reusable responsive card content for every menu, including videos.
  Widget _buildMenuCardContent({
    required String name,
    required int index,
    required IconData icon,
    required String subtitle,
  }) {
    final color = _menuColor(index);

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: MenuCardPatternPainter(color: color)),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 360;
              final iconSize = compact ? 56.0 : 66.0;
              final horizontalPadding = compact ? 12.0 : 16.0;

              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: compact ? 13 : 16,
                ),
                child: Row(
                  children: [
                    Container(
                      height: iconSize,
                      width: iconSize,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [color, color.withOpacity(0.78)],
                        ),
                        borderRadius: BorderRadius.circular(19),
                        boxShadow: [
                          BoxShadow(
                            color: color.withOpacity(0.24),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: compact ? 28 : 33,
                      ),
                    ),
                    SizedBox(width: compact ? 10 : 14),
                    Container(
                      height: compact ? 62 : 76,
                      width: 3,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    SizedBox(width: compact ? 10 : 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compact ? 15.5 : 18,
                              fontWeight: FontWeight.w900,
                              height: 1.18,
                              letterSpacing: -0.3,
                              color: const Color(0xFF17105E),
                            ),
                          ),
                          const SizedBox(height: 9),
                          Container(
                            constraints: BoxConstraints(
                              maxWidth: compact ? 180 : 230,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.88),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icon, size: 14, color: color),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: compact ? 10 : 11,
                                      fontWeight: FontWeight.w800,
                                      color: color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: compact ? 6 : 10),
                    Container(
                      height: compact ? 36 : 42,
                      width: compact ? 36 : 42,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: color.withOpacity(0.22),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: CustomAppBar(
        height: 70,
        title: chapterTitle,
        autoScrollTitle: true,
      ),
      body: menus.isEmpty && !hasVideos
          ? const EmptyStateWidget(
              msg: 'No menus assigned to this chapter yet!',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: menus.length + (hasVideos ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (hasVideos && index == 0) {
                  return _buildVideoMenu(context);
                }

                final int menuIndex = hasVideos ? index - 1 : index;
                final dynamic item = menus[menuIndex];
                final Map<String, dynamic> menu = item is Map
                    ? Map<String, dynamic>.from(item)
                    : <String, dynamic>{};
                final String name =
                    (menu['name'] ?? menu['menu_name'] ?? 'Untitled Menu')
                        .toString();

                final dynamic id = menu['id'];
                final color = _menuColor(index);

                return Material(
                  color: _menuBackgroundColor(index),
                  elevation: 2,
                  shadowColor: _menuColor(index).withOpacity(0.12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: _menuBorderColor(index),
                      width: 1.5,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),

                    onTap: () async {
                      final String type = (menu['type'] ?? '').toString();

                      // 1. NCERT TEXTBOOK - Open PDF directly
                      if (type == 'ncert_textbook') {
                        final String fileUrl = (menu['file'] ?? '')
                            .toString()
                            .trim();

                        if (fileUrl.isEmpty || fileUrl == 'null') {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'NCERT textbook file is not available.',
                              ),
                            ),
                          );
                          return;
                        }

                        await onOpenNcertTextbook(fileUrl);
                        return;
                      }

                      // 2. OTHER TEXTBOOKS - Open existing textbook listing page
                      if (type == 'other_textbook' || type == 'textbook') {
                        final List<dynamic> textbooks =
                            menu['textbooks'] is List
                            ? List<dynamic>.from(menu['textbooks'])
                            : (menu['file'] != null
                                  ? [
                                      {
                                        'file': menu['file'],
                                        'chapter': {
                                          'id': chapterId,
                                          'chapter_title': chapterTitle,
                                        },
                                      },
                                    ]
                                  : []);

                        if (textbooks.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('No textbooks available.'),
                            ),
                          );
                          return;
                        }

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TextbookListingPage(
                              subjectName: subjectName,
                              textbooks: textbooks,
                            ),
                          ),
                        );

                        return;
                      }

                      // 3. CHAPTER QUESTION BANK - Open existing Question Bank page
                      if (type == 'chapter_question_bank') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChapterQuestionBankPage(
                              chapterId: chapterId,
                              chapterTitle: chapterTitle,
                            ),
                          ),
                        );

                        return;
                      }

                      // 4. NORMAL MENUS - Open existing notes/content page
                      if (id == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Menu ID is missing.')),
                        );
                        return;
                      }

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NotesListingPage(
                            chapterId: chapterId,
                            chapterTitle: name,
                            menuId: id,
                          ),
                        ),
                      );
                    },

                    child: _buildMenuCardContent(
                      name: name,
                      index: index,
                      icon: _menuIcon(name),
                      subtitle: _menuSubtitle(name),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildVideoMenu(BuildContext context) {
    const int themeIndex = 0;
    final color = _menuColor(themeIndex);

    return Material(
      color: _menuBackgroundColor(themeIndex),
      elevation: 2,
      shadowColor: color.withOpacity(0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: _menuBorderColor(themeIndex), width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => VideoListingPage(
                chapterTitle: chapterTitle,
                chapterId: chapterId,
                subjectName: subjectName,
              ),
            ),
          );
        },
        child: _buildMenuCardContent(
          name: 'Video Lessons',
          index: themeIndex,
          icon: Icons.play_circle_fill_rounded,
          subtitle: 'Watch and learn',
        ),
      ),
    );
  }
}

/// Lightweight vector decoration: no image assets or network images required.
class MenuCardPatternPainter extends CustomPainter {
  final Color color;

  const MenuCardPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final wavePaint = Paint()
      ..color = color.withOpacity(0.075)
      ..style = PaintingStyle.fill;

    final wave = Path()
      ..moveTo(size.width * 0.48, 0)
      ..cubicTo(
        size.width * 0.66,
        size.height * 0.20,
        size.width * 0.70,
        size.height * 0.58,
        size.width,
        size.height * 0.35,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.42, size.height)
      ..cubicTo(
        size.width * 0.60,
        size.height * 0.68,
        size.width * 0.30,
        size.height * 0.42,
        size.width * 0.48,
        0,
      )
      ..close();
    canvas.drawPath(wave, wavePaint);

    final dotPaint = Paint()
      ..color = color.withOpacity(0.10)
      ..style = PaintingStyle.fill;

    for (var row = 0; row < 3; row++) {
      for (var column = 0; column < 5; column++) {
        final dx = size.width * 0.70 + column * 13.0;
        final dy = 13.0 + row * 13.0;
        if (dx < size.width - 4) {
          canvas.drawCircle(Offset(dx, dy), 1.7, dotPaint);
        }
      }
    }

    final ringPaint = Paint()
      ..color = color.withOpacity(0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(
      Offset(size.width * 0.93, size.height * 0.82),
      17,
      ringPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.93, size.height * 0.82),
      25,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant MenuCardPatternPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
