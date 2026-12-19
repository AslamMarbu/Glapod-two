import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';
import 'package:Edmaster/pdf_view_page.dart';

import '../providers/textbook_provider.dart';
import 'widgets.dart/appbar_page.dart';
import 'widgets.dart/document_card.dart';

class TextbookListingPage extends StatefulWidget {
  final String subjectName;
  final List<dynamic> textbooks;
  final String className;

  const TextbookListingPage({
    super.key,
    required this.subjectName,
    required this.textbooks,
    this.className = '',
  });

  @override
  State<TextbookListingPage> createState() => _TextbookListingPageState();
}

class _TextbookListingPageState extends State<TextbookListingPage> {
  bool _isDownloading = false;
  bool _isLoadingDialogVisible = false;

  String get _downloadFolderPath {
    final className = widget.className.trim();

    return className.isEmpty
        ? widget.subjectName
        : '$className/${widget.subjectName}';
  }

  // ---------------------------------------------------------------------------
  // REMOVE DUPLICATE CHAPTERS
  // ---------------------------------------------------------------------------

  List<dynamic> _removeDuplicateTextbooks(List<dynamic> textbooks) {
    final List<dynamic> uniqueTextbooks = [];

    final Set<String> displayedChapters = {};

    for (final dynamic book in textbooks) {
      if (book is! Map) {
        continue;
      }

      final dynamic chapterData = book['chapter'];

      final Map<String, dynamic> chapter = chapterData is Map<String, dynamic>
          ? chapterData
          : <String, dynamic>{};

      final String fileUrl = (book['file'] ?? '').toString().trim();

      final String chapterId = (chapter['id'] ?? book['chapter_id'] ?? '')
          .toString()
          .trim();

      final String chapterNumber = (chapter['chapter_number'] ?? '')
          .toString()
          .trim();

      final String chapterTitle = (chapter['chapter_title'] ?? '')
          .toString()
          .trim();

      String uniqueKey;

      if (chapterId.isNotEmpty && chapterId != 'null') {
        uniqueKey = 'chapter_id_$chapterId';
      } else if (chapterNumber.isNotEmpty ||
          (chapterTitle.isNotEmpty && chapterTitle != 'null')) {
        uniqueKey =
            'chapter_${chapterNumber.toLowerCase()}_${chapterTitle.toLowerCase()}';
      } else {
        uniqueKey = 'file_${fileUrl.toLowerCase()}';
      }

      if (displayedChapters.contains(uniqueKey)) {
        debugPrint('Duplicate textbook skipped: $uniqueKey');
        continue;
      }

      displayedChapters.add(uniqueKey);
      uniqueTextbooks.add(book);
    }

    debugPrint('Original textbooks count: ${textbooks.length}');
    debugPrint('Unique textbooks count: ${uniqueTextbooks.length}');

    return uniqueTextbooks;
  }

  // ---------------------------------------------------------------------------
  // OPEN TEXTBOOK
  // ---------------------------------------------------------------------------

  Future<void> _handleAction(
    TextbookProvider provider,
    String url,
    String title,
  ) async {
    if (_isDownloading) return;

    if (url.isEmpty || url == 'null') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Textbook file is not available.')),
        );
      }

      return;
    }

    // -----------------------------------------------------------------------
    // FLUTTER WEB
    // -----------------------------------------------------------------------

    if (kIsWeb) {
      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PdfViewerPage(
            url: url,
            downloadUrl: url,
            allowDownload: true,
            title: title,
            isLocal: false,
            downloadFolderPath: _downloadFolderPath,
          ),
        ),
      );

      return;
    }

    // -----------------------------------------------------------------------
    // ANDROID / IOS DOWNLOAD
    // -----------------------------------------------------------------------

    debugPrint('TEXTBOOK BUTTON TAPPED');
    debugPrint('TEXTBOOK URL => $url');

    setState(() {
      _isDownloading = true;
    });

    _showTextbookLoadingDialog();

    try {
      final file = await provider.getBook(url);

      // User closed the popup while the download was running.
      if (!mounted || !_isDownloading) return;

      debugPrint('TEXTBOOK RESULT => ${file?.path ?? "NULL"}');

      // Close loading popup before opening PDF or showing an error.
      _hideTextbookLoadingDialog();

      if (!mounted) return;

      setState(() {
        _isDownloading = false;
      });

      if (file == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to download textbook. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );

        return;
      }

      final downloadedFile = file;

      // Open PDF viewer.
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PdfViewerPage(
            url: downloadedFile.path,
            downloadUrl: url,
            allowDownload: true,
            title: title,
            isLocal: true,
            downloadFolderPath: _downloadFolderPath,
          ),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('TEXTBOOK DOWNLOAD ERROR: $error');
      debugPrint('TEXTBOOK STACK TRACE: $stackTrace');

      if (!mounted) return;

      if (_isDownloading) {
        _hideTextbookLoadingDialog();

        setState(() {
          _isDownloading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to download textbook. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        _hideTextbookLoadingDialog();

        if (_isDownloading) {
          setState(() {
            _isDownloading = false;
          });
        }
      }
    }
  }

  // ---------------------------------------------------------------------------
  // TEXTBOOK DOWNLOAD LOADING POPUP
  // ---------------------------------------------------------------------------

  void _showTextbookLoadingDialog() {
    if (!mounted || _isLoadingDialogVisible) return;

    _isLoadingDialogVisible = true;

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
                  // CLOSE BUTTON
                  Align(
                    alignment: Alignment.topRight,
                    child: IconButton(
                      onPressed: () {
                        _isLoadingDialogVisible = false;

                        // Do not reset _isDownloading here.
                        // The download is still running.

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

                  // DOWNLOAD ANIMATION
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

  // ---------------------------------------------------------------------------
  // HIDE DOWNLOAD POPUP
  // ---------------------------------------------------------------------------

  void _hideTextbookLoadingDialog() {
    if (!mounted || !_isLoadingDialogVisible) return;

    _isLoadingDialogVisible = false;

    final navigator = Navigator.of(context, rootNavigator: true);

    if (navigator.canPop()) {
      navigator.pop();
    }
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TextbookProvider>();

    // Remove duplicates before building the ListView.
    final List<dynamic> uniqueTextbooks = _removeDuplicateTextbooks(
      widget.textbooks,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF1FAF2),

      appBar: CustomAppBar(
        height: 40,
        title: '${widget.subjectName} Textbooks',
        isDashboard: false,
      ),

      body: uniqueTextbooks.isEmpty
          ? const Center(
              child: Text(
                'No textbooks found.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: uniqueTextbooks.length,
              itemBuilder: (context, index) {
                final dynamic book = uniqueTextbooks[index];

                if (book is! Map) {
                  return const SizedBox.shrink();
                }

                // -----------------------------------------------------------
                // TEXTBOOK DATA
                // -----------------------------------------------------------

                final String fileUrl = (book['file'] ?? '').toString().trim();

                final dynamic chapterData = book['chapter'];

                final Map<String, dynamic> chapter =
                    chapterData is Map<String, dynamic>
                    ? chapterData
                    : <String, dynamic>{};

                final String chapterNumber = (chapter['chapter_number'] ?? '')
                    .toString()
                    .trim();

                final String chapterTitle = (chapter['chapter_title'] ?? '')
                    .toString()
                    .trim();

                // -----------------------------------------------------------
                // SKIP INVALID FILE
                // -----------------------------------------------------------

                if (fileUrl.isEmpty || fileUrl == 'null') {
                  return const SizedBox.shrink();
                }

                // -----------------------------------------------------------
                // DISPLAY TEXT
                // -----------------------------------------------------------

                final String title =
                    chapterTitle.isNotEmpty && chapterTitle != 'null'
                    ? chapterTitle
                    : 'Chapter ${index + 1}';

                final String subtitle =
                    chapterNumber.isNotEmpty && chapterNumber != 'null'
                    ? 'Chapter $chapterNumber'
                    : '';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DocumentCard(
                    title: title,
                    subtitle: subtitle,
                    isDownloading: provider.isLoading(fileUrl),
                    isDownloadedFuture: kIsWeb
                        ? Future<bool>.value(false)
                        : provider.isFileValid(fileUrl),
                    onTap: () {
                      _handleAction(
                        provider,
                        fileUrl,
                        subtitle.isNotEmpty ? '$subtitle - $title' : title,
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
