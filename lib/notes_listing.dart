import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../providers/notes_provider.dart';
import 'widgets.dart/appbar_page.dart';
import 'pdf_view_page.dart';
import 'viewers/image_viewer_page.dart';
import 'viewers/video_viewer_page.dart';
import 'viewers/ppt_viewer_page.dart';
import 'widgets.dart/document_card.dart';

class NotesListingPage extends StatefulWidget {
  final dynamic chapterId;
  final String chapterTitle;
  final dynamic menuId;

  const NotesListingPage({
    super.key,
    required this.chapterId,
    required this.chapterTitle,
    this.menuId,
  });

  @override
  State<NotesListingPage> createState() => _NotesListingPageState();
}

class _NotesListingPageState extends State<NotesListingPage> {
  final List<Color> themeColors = const [
    Color(0xFF4F46E5),
    Color(0xFF10B981),
    Color(0xFFF43F5E),
    Color(0xFF8B5CF6),
    Color(0xFF06B6D4),
    Color(0xFFF59E0B),
  ];

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      final provider = context.read<NotesProvider>();

      if (widget.menuId != null) {
        provider.fetchMenuContents(widget.chapterId, widget.menuId);
      } else {
        provider.fetchNotes(widget.chapterId);
      }
    });
  }

  Future<void> _onFileTap(
    NotesProvider provider,
    Map<String, dynamic> note,
  ) async {
    final String url = (note['note_url'] ?? '').toString();

    final String title = (note['title'] ?? 'Study Material').toString();

    if (url.isEmpty || url == 'null') {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('File is not available.')));
      }

      return;
    }

    final Uri? uri = Uri.tryParse(url);

    String ext = '';

    if (uri != null && uri.pathSegments.isNotEmpty) {
      final String fileName = uri.pathSegments.last;

      if (fileName.contains('.')) {
        ext = fileName.split('.').last.toLowerCase();
      }
    }

    // Fallback: use the file type returned by Laravel
    if (ext.isEmpty) {
      ext = (note['type'] ?? '').toString().toLowerCase().trim();
    }

    // Handle MIME types if returned by the API
    if (ext == 'application/pdf') {
      ext = 'pdf';
    }

    if (ext.contains('ppt')) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PptWebViewer(url: url, title: title),
        ),
      );

      return;
    }

    try {
      final file = await provider.downloadFile(url);

      if (!mounted) {
        return;
      }

      if (file == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to download file. Please try again.'),
          ),
        );

        return;
      }

      _navigateToViewer(file.path, ext, title);
    } catch (e) {
      debugPrint('Error viewing note file => $e');

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Unable to open file.')));
      }
    }
  }

  void _navigateToViewer(String filePath, String ext, String title) {
    Widget? destination;

    if (ext == 'pdf') {
      destination = PdfViewerPage(url: filePath, title: title, isLocal: true);
    } else if (['jpg', 'jpeg', 'png'].contains(ext)) {
      destination = ImageViewerPage(path: filePath, title: title);
    } else if (['mp4', 'mov', 'avi'].contains(ext)) {
      destination = VideoViewerPage(path: filePath, title: title);
    }

    if (destination != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => destination!));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unsupported file type.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotesProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),

      appBar: CustomAppBar(
        height: 40,
        title: widget.chapterTitle,
        isDashboard: false,
      ),

      body: provider.isFetchingList
          ? _buildShimmerLoading()
          : provider.notes.isEmpty
          ? const Center(child: Text('No notes found.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),

              itemCount: provider.notes.length,

              itemBuilder: (context, index) {
                final Map<String, dynamic> note = provider.notes[index];

                final String noteUrl = (note['note_url'] ?? '').toString();

                final String noteTitle = (note['title'] ?? '').toString();

                if (noteUrl.isEmpty || noteUrl == 'null') {
                  return const SizedBox.shrink();
                }

                final Color accentColor =
                    themeColors[index % themeColors.length];

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: accentColor.withOpacity(0.30),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accentColor.withOpacity(0.13),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _onFileTap(provider, note),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: NotesCardPatternPainter(
                                  color: accentColor,
                                ),
                              ),
                            ),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final compact = constraints.maxWidth < 360;
                                final iconSize = compact ? 56.0 : 66.0;

                                return Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 12 : 16,
                                    vertical: compact ? 13 : 16,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        height: iconSize,
                                        width: iconSize,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              accentColor,
                                              accentColor.withOpacity(0.78),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            19,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: accentColor.withOpacity(
                                                0.24,
                                              ),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          _getDocumentIcon(noteUrl),
                                          color: Colors.white,
                                          size: compact ? 28 : 33,
                                        ),
                                      ),

                                      SizedBox(width: compact ? 10 : 14),

                                      Container(
                                        height: compact ? 62 : 76,
                                        width: 3,
                                        decoration: BoxDecoration(
                                          color: accentColor.withOpacity(0.35),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                      ),

                                      SizedBox(width: compact ? 10 : 14),

                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              noteTitle.isEmpty
                                                  ? 'Material Part ${index + 1}'
                                                  : noteTitle,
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
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 7,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withOpacity(
                                                  0.88,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(30),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (provider.isLoading(
                                                    noteUrl,
                                                  ))
                                                    SizedBox(
                                                      width: 14,
                                                      height: 14,
                                                      child:
                                                          CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                            color: accentColor,
                                                          ),
                                                    )
                                                  else
                                                    Icon(
                                                      Icons.menu_book_rounded,
                                                      size: 14,
                                                      color: accentColor,
                                                    ),
                                                  const SizedBox(width: 6),
                                                  Flexible(
                                                    child: Text(
                                                      provider.isLoading(
                                                            noteUrl,
                                                          )
                                                          ? 'Downloading...'
                                                          : 'Study materials',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: compact
                                                            ? 10
                                                            : 11,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: accentColor,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      const SizedBox(width: 8),

                                      Container(
                                        height: compact ? 42 : 48,
                                        width: compact ? 42 : 48,
                                        decoration: BoxDecoration(
                                          color: accentColor,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.chevron_right_rounded,
                                          color: Colors.white,
                                          size: 29,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  IconData _getDocumentIcon(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';

    if (path.endsWith('.pdf')) {
      return Icons.picture_as_pdf_rounded;
    }

    if (path.endsWith('.ppt') || path.endsWith('.pptx')) {
      return Icons.slideshow_rounded;
    }

    if (path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png')) {
      return Icons.image_rounded;
    }

    if (path.endsWith('.mp4') ||
        path.endsWith('.mov') ||
        path.endsWith('.avi')) {
      return Icons.play_circle_fill_rounded;
    }

    return Icons.insert_drive_file_rounded;
  }

  Widget _buildShimmerLoading() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),

      itemCount: 8,

      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,

          child: Container(
            margin: const EdgeInsets.only(bottom: 12),

            height: 72,

            decoration: BoxDecoration(
              color: Colors.white,

              borderRadius: BorderRadius.circular(15),
            ),
          ),
        );
      },
    );
  }
}

class NotesCardPatternPainter extends CustomPainter {
  final Color color;

  NotesCardPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint = Paint()..color = color.withOpacity(0.09);

    final circlePaint = Paint()..color = color.withOpacity(0.055);

    final linePaint = Paint()
      ..color = color.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Color.lerp(Colors.white, color, 0.10)!,
    );

    canvas.drawCircle(
      Offset(size.width * 0.82, -size.height * 0.15),
      size.width * 0.27,
      backgroundPaint,
    );

    for (int i = 0; i < 5; i++) {
      for (int j = 0; j < 3; j++) {
        canvas.drawCircle(
          Offset(size.width * 0.72 + i * 13, 18 + j * 13),
          1.8,
          circlePaint,
        );
      }
    }

    canvas.drawCircle(Offset(size.width - 45, size.height + 5), 30, linePaint);

    canvas.drawCircle(Offset(size.width - 45, size.height + 5), 20, linePaint);
  }

  @override
  bool shouldRepaint(covariant NotesCardPatternPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
