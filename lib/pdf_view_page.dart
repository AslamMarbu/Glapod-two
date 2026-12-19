import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';

import 'utils/file_utils.dart';

/// PDF reader that renders pages as high-resolution PNG images.
///
/// Add the dependency with: flutter pub add pdfx
class PdfViewerPage extends StatefulWidget {
  final String url;
  final String title;
  final bool isLocal;
  final String? downloadUrl;
  final bool allowDownload;
  final List<Widget> customActions;
  final String downloadFolderPath;

  const PdfViewerPage({
    super.key,
    required this.url,
    required this.title,
    this.isLocal = false,
    this.downloadUrl,
    this.allowDownload = false,
    this.customActions = const [],
    this.downloadFolderPath = 'General',
  });

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage>
    with TickerProviderStateMixin {
  // Render a lightweight preview first so zoom becomes available quickly.
  static const double _previewRenderScale = 1.5;
  static const double _renderScale = 3.0;
  final Dio _dio = Dio();
  final PageController _pageController = PageController();
  final TransformationController _transformationController =
      TransformationController();

  PdfDocument? _document;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isDownloading = false;
  bool _isLandscape = false;
  bool _isFullscreen = false;

  String _status = 'Initializing...';
  String? _pdfPath;
  int _totalPages = 0;
  int _currentPage = 1;

  static const MethodChannel _downloadsChannel = MethodChannel(
    'com.edmaster.learning/downloads',
  );

  final Map<int, Uint8List> _pageImages = {};
  final Map<int, Uint8List> _pagePreviews = {};
  // Original PDF dimensions are required so zoom boundaries follow the
  // actual page edges, not a viewport-sized wrapper.
  final Map<int, Size> _pageSizes = {};
  final Map<int, String> _pageErrors = {};
  final Set<int> _renderingPages = {};
  final Set<int> _renderingHighResolutionPages = {};
  bool _isZoomed = false;
  // Tracks the page/orientation whose initial centered position was applied.
  String? _appliedInitialPositionKey;
  String? _scheduledInitialPositionKey;
  Offset _initialPageOffset = Offset.zero;
  Offset _doubleTapPosition = Offset.zero;
  late final AnimationController _zoomAnimationController;
  Animation<Matrix4>? _zoomAnimation;
  OverlayEntry? _downloadNotification;

  @override
  void initState() {
    super.initState();
    _transformationController.addListener(_onTransformChanged);
    _zoomAnimationController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 260),
        )..addListener(() {
          final animation = _zoomAnimation;
          if (animation != null) {
            _transformationController.value = animation.value;
          }
        });
    unawaited(_initializePdf());
  }

  Future<void> _initializePdf() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
      _status = widget.isLocal ? 'Opening PDF...' : 'Downloading PDF...';
      _pdfPath = null;
      _totalPages = 0;
      _currentPage = 1;
      _pageImages.clear();
      _pagePreviews.clear();
      _pageSizes.clear();
      _pageErrors.clear();
      _renderingPages.clear();
      _renderingHighResolutionPages.clear();
      _isZoomed = false;
      _zoomAnimationController.stop();
      _zoomAnimation = null;
    });

    final oldDocument = _document;
    _document = null;
    if (oldDocument != null) {
      try {
        await oldDocument.close();
      } catch (_) {}
    }

    PdfDocument? openedDocument;
    try {
      final String path;

      if (kIsWeb) {
        // Browsers cannot use dart:io File paths. Fetch PDF bytes and open
        // them directly. The source server must allow CORS for this request.
        final bytes = await _downloadTemporaryPdfBytes();
        if (!mounted) return;
        setState(() => _status = 'Reading PDF pages...');
        openedDocument = await PdfDocument.openData(bytes);
        path = widget.downloadUrl ?? widget.url;
      } else {
        if (widget.isLocal) {
          path = widget.url;
          final file = File(path);
          if (!await file.exists()) {
            throw Exception('Local PDF file not found.');
          }
          await _validatePdfFile(file);
        } else {
          path = await _downloadTemporaryPdf();
        }

        if (!mounted) return;
        setState(() => _status = 'Reading PDF pages...');
        openedDocument = await PdfDocument.openFile(path);
      }

      final pageCount = openedDocument.pagesCount;
      if (pageCount < 1) throw Exception('The PDF contains no pages.');

      if (!mounted) {
        await openedDocument.close();
        return;
      }

      _document = openedDocument;
      openedDocument = null;
      setState(() {
        _pdfPath = path;
        _totalPages = pageCount;
        _currentPage = 1;
        _status = 'Preparing first page...';
      });

      await _renderPage(1);
      if (!mounted) return;

      if (!_pagePreviews.containsKey(1) && !_pageImages.containsKey(1)) {
        throw Exception(_pageErrors[1] ?? 'Could not render the first page.');
      }

      setState(() {
        _isLoading = false;
        _hasError = false;
        _status = 'PDF ready';
      });

      if (_totalPages >= 2) unawaited(_renderPage(2));
    } catch (error, stackTrace) {
      debugPrint('PDF OPEN/RENDER ERROR: $error\n$stackTrace');
      if (openedDocument != null) {
        try {
          await openedDocument.close();
        } catch (_) {}
      }
      final currentDocument = _document;
      _document = null;
      if (currentDocument != null) {
        try {
          await currentDocument.close();
        } catch (_) {}
      }
      _showError(
        'Unable to open this PDF. It may be incomplete, damaged, '
        'or password-protected.\n\nDetails: $error',
      );
    }
  }

  Future<String> _downloadTemporaryPdf() async {
    final sourceUrl = widget.downloadUrl ?? widget.url;

    // Remote PDFs use the same centralized 24-hour cache as other study files.
    // The permanent "Download PDF" action below still saves a separate copy
    // under Documents/EdMaster_PDFs and is not subject to cache cleanup.
    final cachedFile = await FileUtils.downloadFile(sourceUrl);
    if (cachedFile == null) {
      throw Exception('Unable to download this PDF. Please try again.');
    }

    try {
      await _validatePdfFile(cachedFile);
      return cachedFile.path;
    } catch (_) {
      // Do not let an HTML/error response be reused as a PDF on the next open.
      await FileUtils.deleteCachedFile(sourceUrl);
      rethrow;
    }
  }

  /// Web-only download path. Browser CORS rules apply to the PDF host.
  Future<Uint8List> _downloadTemporaryPdfBytes() async {
    final sourceUrl = widget.downloadUrl ?? widget.url;

    try {
      final response = await _dio.get<List<int>>(
        sourceUrl,
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: true,
          receiveTimeout: const Duration(seconds: 90),
          validateStatus: (status) =>
              status != null && status >= 200 && status < 300,
        ),
      );

      final data = response.data;
      if (data == null || data.length < 5) {
        throw Exception('The server returned an empty or incomplete PDF.');
      }

      final bytes = Uint8List.fromList(data);
      if (!_hasPdfSignature(bytes)) {
        throw Exception(
          'The server did not return a PDF. It may have returned an HTML '
          'error page instead.',
        );
      }

      return bytes;
    } on DioException catch (error) {
      debugPrint('WEB PDF DOWNLOAD ERROR: $error');
      throw Exception(
        'Unable to load this PDF in the browser. Check the PDF URL and '
        'whether its server allows cross-origin (CORS) requests.',
      );
    }
  }

  bool _hasPdfSignature(Uint8List bytes) {
    const signature = <int>[0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
    final limit = bytes.length < 1024 ? bytes.length : 1024;

    for (var i = 0; i <= limit - signature.length; i++) {
      var matches = true;
      for (var j = 0; j < signature.length; j++) {
        if (bytes[i + j] != signature[j]) {
          matches = false;
          break;
        }
      }
      if (matches) return true;
    }
    return false;
  }

  Future<void> _validatePdfFile(File file) async {
    if (!await file.exists()) throw Exception('PDF file does not exist.');
    final length = await file.length();
    if (length < 5) throw Exception('PDF file is empty or incomplete.');

    final header = await file
        .openRead(0, length < 1024 ? length : 1024)
        .fold<List<int>>(<int>[], (previous, chunk) => previous..addAll(chunk));

    const signature = <int>[0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
    var found = false;
    for (var i = 0; i <= header.length - signature.length; i++) {
      var matches = true;
      for (var j = 0; j < signature.length; j++) {
        if (header[i + j] != signature[j]) {
          matches = false;
          break;
        }
      }
      if (matches) {
        found = true;
        break;
      }
    }
    if (!found) {
      throw Exception(
        'The server did not return a PDF. It may have returned an HTML '
        'error or login page instead.',
      );
    }
  }

  String _safeTitle(String value) {
    final cleaned = value
        .replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .trim();
    return cleaned.isEmpty ? 'document' : cleaned;
  }

  Future<void> _renderPage(int pageNumber) async {
    final document = _document;
    if (!mounted ||
        document == null ||
        pageNumber < 1 ||
        pageNumber > _totalPages ||
        _pagePreviews.containsKey(pageNumber) ||
        _pageImages.containsKey(pageNumber) ||
        !_renderingPages.add(pageNumber)) {
      return;
    }

    PdfPage? page;
    try {
      final renderedPage = await document.getPage(pageNumber);
      page = renderedPage;

      // Capture dimensions in non-nullable local variables before callbacks.
      final double pageWidth = renderedPage.width;
      final double pageHeight = renderedPage.height;

      final preview = await renderedPage.render(
        width: pageWidth * _previewRenderScale,
        height: pageHeight * _previewRenderScale,
        format: PdfPageImageFormat.png,
        quality: 100,
        backgroundColor: '#FFFFFF',
      );

      if (preview == null) {
        throw Exception('Renderer returned an empty preview.');
      }
      if (!mounted || !identical(document, _document)) return;

      // Show the page as soon as this lightweight preview is ready.
      setState(() {
        _pagePreviews[pageNumber] = preview.bytes;
        _pageSizes[pageNumber] = Size(pageWidth, pageHeight);
        _pageErrors.remove(pageNumber);
        _pruneImageCache();
      });

      // Upgrade to a sharper image in the background.
      unawaited(_renderHighResolutionPage(pageNumber, document));
    } catch (error, stackTrace) {
      debugPrint('PDF PAGE $pageNumber PREVIEW ERROR: $error\n$stackTrace');
      if (mounted && identical(document, _document)) {
        setState(() => _pageErrors[pageNumber] = error.toString());
      }
    } finally {
      if (page != null) {
        try {
          await page.close();
        } catch (_) {}
      }
      _renderingPages.remove(pageNumber);
    }
  }

  Future<void> _renderHighResolutionPage(
    int pageNumber,
    PdfDocument document,
  ) async {
    if (!mounted ||
        !identical(document, _document) ||
        _pageImages.containsKey(pageNumber) ||
        !_renderingHighResolutionPages.add(pageNumber)) {
      return;
    }

    PdfPage? page;
    try {
      final renderedPage = await document.getPage(pageNumber);
      page = renderedPage;
      final double pageWidth = renderedPage.width;
      final double pageHeight = renderedPage.height;

      final rendered = await renderedPage.render(
        width: pageWidth * _renderScale,
        height: pageHeight * _renderScale,
        format: PdfPageImageFormat.png,
        quality: 100,
        backgroundColor: '#FFFFFF',
      );
      if (rendered == null) return;
      if (!mounted || !identical(document, _document)) return;

      setState(() {
        _pageImages[pageNumber] = rendered.bytes;
        _pruneImageCache();
      });
    } catch (error, stackTrace) {
      // Keep the preview usable even if high-resolution rendering fails.
      debugPrint('PDF PAGE $pageNumber HI-RES ERROR: $error\n$stackTrace');
    } finally {
      if (page != null) {
        try {
          await page.close();
        } catch (_) {}
      }
      _renderingHighResolutionPages.remove(pageNumber);
    }
  }

  void _animateToTransformation(Matrix4 target) {
    _zoomAnimationController.stop();

    _zoomAnimation =
        Matrix4Tween(
          begin: Matrix4.copy(_transformationController.value),
          end: target,
        ).animate(
          CurvedAnimation(
            parent: _zoomAnimationController,
            curve: Curves.easeInOutCubic,
          ),
        );

    _zoomAnimationController.forward(from: 0);
  }

  void _onTransformChanged() {
    if (!mounted) return;
    final zoomed = _transformationController.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _isZoomed) setState(() => _isZoomed = zoomed);
  }

  void _pruneImageCache() {
    final keep = <int>{_currentPage - 1, _currentPage, _currentPage + 1};
    _pageImages.removeWhere((page, _) => !keep.contains(page));
    _pagePreviews.removeWhere((page, _) => !keep.contains(page));
    _pageSizes.removeWhere((page, _) => !keep.contains(page));
    _pageErrors.removeWhere((page, _) => !keep.contains(page));
  }

  void _onPageChanged(int index) {
    final pageNumber = index + 1;
    if (!mounted || pageNumber == _currentPage) return;

    _zoomAnimationController.stop();
    _zoomAnimation = null;
    _transformationController.value = Matrix4.identity();
    _appliedInitialPositionKey = null;
    setState(() {
      _currentPage = pageNumber;
      _pruneImageCache();
    });

    unawaited(_renderPage(pageNumber));
    if (pageNumber > 1) unawaited(_renderPage(pageNumber - 1));
    if (pageNumber < _totalPages) unawaited(_renderPage(pageNumber + 1));
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _hasError = true;
      _status = message;
    });
  }

  Widget _buildPdfPages() {
    if (_totalPages == 0) return const SizedBox.shrink();

    return PageView.builder(
      key: ValueKey(_pdfPath),
      controller: _pageController,
      scrollDirection: Axis.horizontal,
      // Disable page swiping while the current PDF page is zoomed.
      // InteractiveViewer will handle horizontal and vertical panning instead.
      // In landscape the page itself owns touch gestures so pinch-to-zoom
      // cannot be mistaken for a horizontal PageView swipe. Page navigation
      // remains available through the page-number / jump-to-page control.
      physics: _isZoomed
          ? const NeverScrollableScrollPhysics()
          : const PageScrollPhysics(),
      itemCount: _totalPages,
      onPageChanged: _onPageChanged,
      itemBuilder: (context, index) {
        final pageNumber = index + 1;
        final bytes = _pageImages[pageNumber] ?? _pagePreviews[pageNumber];

        if (bytes == null) {
          if (!_pageErrors.containsKey(pageNumber)) {
            unawaited(_renderPage(pageNumber));
          }
          if (_pageErrors.containsKey(pageNumber)) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.redAccent,
                      size: 34,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Could not render page $pageNumber.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.black87),
                    ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: () {
                        setState(() => _pageErrors.remove(pageNumber));
                        unawaited(_renderPage(pageNumber));
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry page'),
                    ),
                  ],
                ),
              ),
            );
          }

          // Keep the page clean while its high-resolution PNG is rendering.
          return const Center(
            child: SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                color: Color(0xFFFFB300),
                strokeWidth: 3,
              ),
            ),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            // Portrait keeps a small reading margin. Landscape uses the
            // complete available width and starts at the top of the screen.
            // The Scaffold has already accounted for the app bar in portrait;
            // landscape hides the app bar and uses immersive system UI.
            final horizontalSpacing = _isLandscape ? 48.0 : 8.0;
            final topSpacing = _isLandscape ? 0.6 : 6.0;
            final bottomSpacing = _isLandscape ? 0.0 : 12.0;

            final viewportWidth = math.max(
              1.0,
              constraints.maxWidth - horizontalSpacing * 2,
            );
            final viewportHeight = math.max(
              1.0,
              constraints.maxHeight - topSpacing - bottomSpacing,
            );

            // Landscape: fit the PDF to the full screen width. Its height is
            // calculated from the original PDF aspect ratio, so long pages
            // extend below the viewport and can be panned vertically.
            // Portrait: fit the complete page inside the available viewport.
            final pageSize =
                _pageSizes[pageNumber] ?? Size(viewportWidth, viewportHeight);
            final widthScale = viewportWidth / pageSize.width;
            final fitScale = _isLandscape
                ? widthScale
                : math.min(widthScale, viewportHeight / pageSize.height);
            final pageDisplayWidth = pageSize.width * fitScale;
            final pageDisplayHeight = pageSize.height * fitScale;

            // InteractiveViewer with unconstrained:false keeps the page's
            // natural dimensions, but does not automatically center a page
            // that is smaller than the viewport. Apply an initial translation
            // once per page/orientation so portrait pages are centered in the
            // space between the app bar and bottom system area. Landscape
            // remains top-aligned and full-width.
            final landscapeForLayout = _isLandscape;
            final positionKey =
                '$pageNumber-${landscapeForLayout ? 'landscape' : 'portrait'}';
            final initialOffset = Offset(
              math.max(0.0, (viewportWidth - pageDisplayWidth) / 2),
              landscapeForLayout
                  ? 0.0
                  : math.max(0.0, (viewportHeight - pageDisplayHeight) / 2),
            );
            _initialPageOffset = initialOffset;

            if (_appliedInitialPositionKey != positionKey &&
                _scheduledInitialPositionKey != positionKey) {
              _scheduledInitialPositionKey = positionKey;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (_scheduledInitialPositionKey == positionKey) {
                  _scheduledInitialPositionKey = null;
                }
                if (!mounted ||
                    pageNumber != _currentPage ||
                    landscapeForLayout != _isLandscape) {
                  return;
                }

                // Do not overwrite a gesture/zoom that began before this
                // post-frame callback ran.
                if (_transformationController.value.getMaxScaleOnAxis() <=
                    1.01) {
                  _transformationController.value = Matrix4.identity()
                    ..translate(initialOffset.dx, initialOffset.dy);
                }
                _appliedInitialPositionKey = positionKey;
                // Keep the page as a static, correctly aligned image until
                // its initial transform is ready. This avoids a one-frame
                // jump from the top-left when a new page becomes active.
                if (mounted && pageNumber == _currentPage) {
                  setState(() {});
                }
              });
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalSpacing,
                topSpacing,
                horizontalSpacing,
                bottomSpacing,
              ),
              child: SizedBox(
                width: viewportWidth,
                height: viewportHeight,
                child: ClipRect(
                  child:
                      pageNumber == _currentPage &&
                          _appliedInitialPositionKey == positionKey
                      ? GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onDoubleTapDown: (details) {
                            _doubleTapPosition = details.localPosition;
                          },
                          onDoubleTap: () {
                            // Preserve the original portrait behaviour:
                            // double-tap toggles between fitted and 2x zoom.
                            if (_isZoomed) {
                              final resetTransform = Matrix4.identity()
                                ..translate(
                                  _initialPageOffset.dx,
                                  _initialPageOffset.dy,
                                );
                              _animateToTransformation(resetTransform);
                              return;
                            }

                            const zoomScale = 2.0;
                            final tap = _doubleTapPosition;
                            final scenePoint = _transformationController
                                .toScene(tap);
                            final target = Matrix4.identity()
                              ..translate(tap.dx, tap.dy)
                              ..scale(zoomScale)
                              ..translate(-scenePoint.dx, -scenePoint.dy);
                            _animateToTransformation(target);
                          },
                          child: InteractiveViewer(
                            transformationController: _transformationController,
                            // Keep portrait's original 1x minimum. Only
                            // landscape permits pinch zoom-out to 55%.
                            minScale: _isLandscape ? 0.55 : 1.0,
                            maxScale: 6.0,
                            // Landscape needs one-finger vertical panning
                            // because a width-fitted page is taller than
                            // the screen. Portrait pans only after zooming.
                            panEnabled: _isLandscape || _isZoomed,
                            scaleEnabled: true,
                            // The initial translation handles centering.
                            // A top-left origin avoids applying a second
                            // implicit center offset during scaling.
                            alignment: Alignment.topLeft,
                            constrained: false,
                            boundaryMargin: EdgeInsets.zero,
                            clipBehavior: Clip.hardEdge,
                            onInteractionEnd: (details) {
                              if (!_isLandscape) return;
                              final scale = _transformationController.value
                                  .getMaxScaleOnAxis();
                              if (scale < 1.0) {
                                // Keep a zoomed-out landscape page centered
                                // whenever it becomes smaller than viewport.
                                final dx = math.max(
                                  0.0,
                                  (viewportWidth - pageDisplayWidth * scale) /
                                      2,
                                );
                                final dy = math.max(
                                  0.0,
                                  (viewportHeight - pageDisplayHeight * scale) /
                                      2,
                                );
                                _transformationController.value =
                                    Matrix4.identity()
                                      ..translate(dx, dy)
                                      ..scale(scale);
                              }
                            },
                            child: SizedBox(
                              width: pageDisplayWidth,
                              height: pageDisplayHeight,
                              child: Image.memory(
                                bytes,
                                fit: BoxFit.fill,
                                filterQuality: FilterQuality.high,
                                gaplessPlayback: true,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Center(
                                    child: Text(
                                      'Could not display this page image.',
                                      style: TextStyle(color: Colors.black87),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        )
                      : Align(
                          // Neighbouring PageView pages are painted as
                          // static previews. Only the active page owns the
                          // shared InteractiveViewer transformation controller.
                          alignment: _isLandscape
                              ? Alignment.topCenter
                              : Alignment.center,
                          child: SizedBox(
                            width: pageDisplayWidth,
                            height: pageDisplayHeight,
                            child: Image.memory(
                              bytes,
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.high,
                              gaplessPlayback: true,
                            ),
                          ),
                        ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _toggleOrientation() async {
    if (_isLandscape) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      if (!mounted) return;
      _zoomAnimationController.stop();
      _zoomAnimation = null;
      _transformationController.value = Matrix4.identity();
      _appliedInitialPositionKey = null;
      setState(() {
        _isLandscape = false;
        _isFullscreen = false;
      });
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      if (!mounted) return;
      _zoomAnimationController.stop();
      _zoomAnimation = null;
      _transformationController.value = Matrix4.identity();
      _appliedInitialPositionKey = null;
      setState(() {
        _isLandscape = true;
        _isFullscreen = true;
      });
    }
  }

  Future<void> _toggleFullscreen() async {
    await SystemChrome.setEnabledSystemUIMode(
      _isFullscreen ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
    );
    if (!mounted) return;
    _zoomAnimationController.stop();
    _zoomAnimation = null;
    _transformationController.value = Matrix4.identity();
    _appliedInitialPositionKey = null;
    setState(() => _isFullscreen = !_isFullscreen);
  }

  void _showGoToPageDialog() {
    final textController = TextEditingController(text: '$_currentPage');
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text('Jump to Page'),
        content: TextField(
          controller: textController,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter page 1 - $_totalPages',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0A6ED1),
            ),
            onPressed: () {
              final target = int.tryParse(textController.text.trim());
              if (target == null || target < 1 || target > _totalPages) return;
              _transformationController.value = Matrix4.identity();
              _pageController.jumpToPage(target - 1);
              Navigator.pop(dialogContext);
            },
            child: const Text('Go', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ).then((_) => textController.dispose());
  }

  Future<void> _downloadPdf() async {
    if (!widget.allowDownload || _isDownloading) return;

    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Use the browser PDF download option to save this textbook.',
          ),
        ),
      );
      return;
    }

    if (Platform.isIOS) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'iPhone does not provide a shared Downloads folder. '
            'Use the Files save option instead.',
          ),
        ),
      );
      return;
    }

    String? stagingPath;

    try {
      if (!mounted) return;
      setState(() => _isDownloading = true);

      // Create a temporary validated copy first. FileSaver then places it
      // in the public Downloads/EdMaster folder using Android MediaStore.
      final directory = await getTemporaryDirectory();
      final stagingDirectory = Directory(
        '${directory.path}/edmaster_pdf_downloads',
      );
      if (!await stagingDirectory.exists()) {
        await stagingDirectory.create(recursive: true);
      }

      final fileName = _safeTitle(widget.title);
      stagingPath = '${stagingDirectory.path}/$fileName.pdf';
      final stagingFile = File(stagingPath);
      if (await stagingFile.exists()) await stagingFile.delete();

      if (widget.isLocal) {
        final source = File(widget.url);
        if (!await source.exists()) throw Exception('Source PDF not found.');
        await source.copy(stagingPath);
      } else {
        await _dio.download(
          widget.downloadUrl ?? widget.url,
          stagingPath,
          options: Options(
            followRedirects: true,
            receiveTimeout: const Duration(seconds: 90),
            validateStatus: (status) =>
                status != null && status >= 200 && status < 300,
          ),
        );
      }

      await _validatePdfFile(stagingFile);

      final savedLocation = await _downloadsChannel
          .invokeMethod<String>('savePdfToDownloads', {
            'sourcePath': stagingPath,
            'fileName': '$fileName.pdf',
            'folderPath': widget.downloadFolderPath,
          });

      if (!mounted) return;

      if (savedLocation != null && savedLocation.isNotEmpty) {
        _showDownloadNotification('PDF downloaded successfully');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Download could not be completed.')),
        );
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Download failed: $error')));
    } finally {
      if (stagingPath != null) {
        final staging = File(stagingPath);

        if (await staging.exists()) {
          try {
            await staging.delete();
          } catch (_) {}
        }
      }

      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  PreferredSizeWidget? _buildAppBar() {
    if (_isLandscape || _isFullscreen) return null;

    // Keep the app bar focused on the document title and page search.
    return AppBar(
      toolbarHeight: 60,
      backgroundColor: const Color(0xFF0A6ED1),
      foregroundColor: Colors.white,
      elevation: 2,
      centerTitle: false,
      titleSpacing: 16,
      title: Text(
        widget.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Search / Go to page',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.search, size: 23),
          onPressed: _totalPages > 0 && !_isLoading
              ? _showGoToPageDialog
              : null,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildReaderToolbar() {
    if (_isLandscape || _isFullscreen || _totalPages == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6EAF0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.045),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 380;

          return Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 9 : 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3FF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.menu_book_rounded,
                      color: Color(0xFF0A6ED1),
                      size: 17,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$_currentPage / $_totalPages',
                      style: const TextStyle(
                        color: Color(0xFF174A7E),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildToolbarAction(
                        icon: Icons.stay_current_landscape_rounded,
                        label: 'Landscape',
                        onPressed: _toggleOrientation,
                      ),
                      if (widget.allowDownload) ...[
                        const SizedBox(width: 7),
                        _buildToolbarAction(
                          icon: Icons.download_rounded,
                          label: _isDownloading ? 'Saving...' : 'Download',
                          onPressed: _isDownloading ? null : _downloadPdf,
                          isLoading: _isDownloading,
                        ),
                      ],
                      if (widget.customActions.isNotEmpty) ...[
                        const SizedBox(width: 7),
                        ...widget.customActions.map(
                          (action) => Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: IconTheme(
                              data: const IconThemeData(
                                color: Color(0xFF38536F),
                                size: 21,
                              ),
                              child: action,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildToolbarAction({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return Material(
      color: const Color(0xFFF3F6FA),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF0A6ED1),
                  ),
                )
              else
                Icon(icon, size: 18, color: const Color(0xFF38536F)),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF29445F),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLandscapePortraitButton() {
    if (!_isLandscape) return const SizedBox.shrink();
    return Positioned(
      top: 8,
      right: 8,
      child: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggleOrientation,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.55),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.25),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.stay_current_portrait,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 42,
              height: 42,
              child: CircularProgressIndicator(
                color: Color(0xFFFFB300),
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 55),
            const SizedBox(height: 15),
            Text(
              _status,
              style: const TextStyle(color: Colors.black87, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _initializePdf,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    final document = _document;
    _document = null;
    if (document != null) {
      unawaited(document.close().catchError((_) {}));
    }
    _pageController.dispose();
    _zoomAnimationController.dispose();
    _transformationController.removeListener(_onTransformChanged);
    _transformationController.dispose();

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _downloadNotification?.remove();
    _downloadNotification = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F2),
      appBar: _buildAppBar(),
      body: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          children: [
            if (!_isLoading && !_hasError) _buildReaderToolbar(),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_isLoading)
                    _buildLoadingView()
                  else if (_hasError)
                    _buildErrorView()
                  else
                    ColoredBox(
                      color: const Color(0xFFF5F5F2),
                      child: _buildPdfPages(),
                    ),
                  _buildLandscapePortraitButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDownloadNotification(String message) {
    _downloadNotification?.remove();
    _downloadNotification = null;

    final overlay = Overlay.of(context);

    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 8,
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: SafeArea(
            bottom: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF16834A),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.22),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 25),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      entry.remove();
                      if (identical(_downloadNotification, entry)) {
                        _downloadNotification = null;
                      }
                    },
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    _downloadNotification = entry;
    overlay.insert(entry);

    Future.delayed(const Duration(seconds: 1), () {
      if (entry.mounted) {
        entry.remove();
      }

      if (identical(_downloadNotification, entry)) {
        _downloadNotification = null;
      }
    });
  }
}
