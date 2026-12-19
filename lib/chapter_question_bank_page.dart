import 'package:flutter/material.dart';

import '../services/student_service.dart';
import 'pdf_view_page.dart';

class ChapterQuestionBankPage extends StatefulWidget {
  final String chapterId;
  final String chapterTitle;

  const ChapterQuestionBankPage({
    super.key,
    required this.chapterId,
    required this.chapterTitle,
  });

  @override
  State<ChapterQuestionBankPage> createState() =>
      _ChapterQuestionBankPageState();
}

class _ChapterQuestionBankPageState extends State<ChapterQuestionBankPage> {
  bool _isLoading = true;
  String? _errorMessage;

  Map<String, dynamic>? _questionBank;

  // false = Question PDF, true = Answer PDF
  bool _showAnswer = false;

  @override
  void initState() {
    super.initState();
    _loadQuestionBank();
  }

  // =========================================================
  // LOAD CHAPTER QUESTION BANK
  // =========================================================

  Future<void> _loadQuestionBank() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _questionBank = null;
      _showAnswer = false;
    });

    try {
      final result = await StudentService.fetchChapterQuestionBank(
        widget.chapterId,
      );

      if (!mounted) return;

      if (result['status'] == true && result['question_bank'] != null) {
        final bank = Map<String, dynamic>.from(result['question_bank'] as Map);

        final questionUrl = (bank['question_file'] ?? '').toString().trim();

        if (questionUrl.isEmpty || questionUrl == 'null') {
          setState(() {
            _questionBank = bank;
            _isLoading = false;
            _errorMessage = 'Question PDF is not available.';
          });
          return;
        }

        setState(() {
          _questionBank = bank;
          _isLoading = false;
          _errorMessage = null;
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage =
              result['message']?.toString() ??
              'No Chapter Question Bank found.';
        });
      }
    } catch (e) {
      debugPrint('CHAPTER QUESTION BANK ERROR: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            'Unable to load Chapter Question Bank. Please try again.';
      });
    }
  }

  // =========================================================
  // GET CURRENT PDF URL
  // =========================================================

  String _getPdfUrl() {
    if (_questionBank == null) return '';

    if (_showAnswer == true) {
      return (_questionBank!['answer_file'] ?? '').toString().trim();
    } else {
      return (_questionBank!['question_file'] ?? '').toString().trim();
    }
  }

  // =========================================================
  // SWITCH BETWEEN QUESTION AND ANSWER PDF
  // =========================================================

  void _togglePdf() {
    if (_questionBank == null) return;

    String nextUrl = '';

    if (_showAnswer == false) {
      // Currently showing Questions, switch to Answers.
      nextUrl = (_questionBank!['answer_file'] ?? '').toString().trim();
    } else {
      // Currently showing Answers, switch back to Questions.
      nextUrl = (_questionBank!['question_file'] ?? '').toString().trim();
    }

    if (nextUrl.isEmpty || nextUrl == 'null') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF file is not available.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _showAnswer = !_showAnswer;
    });
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F5F2),
        appBar: AppBar(
          title: Text(widget.chapterTitle),
          backgroundColor: const Color(0xFF1E293B),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFFFFB300)),
        ),
      );
    }

    if (_errorMessage != null || _questionBank == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F5F2),
        appBar: AppBar(
          title: Text(widget.chapterTitle),
          backgroundColor: const Color(0xFF1E293B),
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.picture_as_pdf_outlined,
                  size: 55,
                  color: Colors.grey,
                ),
                const SizedBox(height: 15),
                Text(
                  _errorMessage ?? 'Question Bank not available.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 15),
                ElevatedButton.icon(
                  onPressed: _loadQuestionBank,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final String pdfUrl = _getPdfUrl();

    if (pdfUrl.isEmpty || pdfUrl == 'null') {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F5F2),
        appBar: AppBar(
          title: Text(widget.chapterTitle),
          backgroundColor: const Color(0xFF1E293B),
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: ElevatedButton.icon(
            onPressed: _togglePdf,
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Open available PDF'),
          ),
        ),
      );
    }

    // =======================================================
    // PDF VIEWER
    // =======================================================

    return PdfViewerPage(
      key: ValueKey('chapter_pdf_$_showAnswer'),
      url: pdfUrl,
      title: widget.chapterTitle,
      allowDownload: false,
      customActions: [
        TextButton.icon(
          onPressed: _togglePdf,
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF29445F),
            backgroundColor: const Color(0xFFEAF3FF),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          icon: Icon(
            _showAnswer ? Icons.quiz_rounded : Icons.menu_book_rounded,
            color: const Color(0xFF38536F),
          ),
          label: Text(
            _showAnswer ? 'Questions' : 'Answers',
            style: const TextStyle(
              color: Color(0xFF29445F),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}
