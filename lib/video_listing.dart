import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart'; // Ensure shimmer is in pubspec.yaml
import '../providers/video_provider.dart';
import 'widgets.dart/appbar_page.dart';
import 'widgets.dart/app_refresh_wrapper.dart';

// --- SHIMMER PLACEHOLDER WIDGET ---
class ShimmerPlaceholder extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerPlaceholder({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class VideoListingPage extends StatefulWidget {
  final String chapterTitle;
  final String subjectName;
  final dynamic chapterId;

  const VideoListingPage({
    super.key,
    required this.chapterTitle,
    required this.chapterId,
    required this.subjectName,
  });

  @override
  State<VideoListingPage> createState() => _VideoListingPageState();
}

class _VideoListingPageState extends State<VideoListingPage> {
  YoutubePlayerController? _controller;

  // Used only as the builder's hidden placeholder before a video is selected.
  // It is created once, not on every build.
  late final YoutubePlayerController _idleController;

  bool _isVideoSelected = false;
  bool _isRetrying = false;
  bool _errorHandled = false;
  int _automaticRetryCount = 0;
  int? _playbackErrorCode;
  String? _activeVideoTitle;
  String? _activeVideoId;
  int? _selectedVideoIndex;
  bool _lastIsPlaying = false;
  int _lastPositionSecond = -1;
  double _selectedPlaybackSpeed = 1.0;
  bool _controlsVisible = true;
  double _doubleTapX = 0;
  Timer? _controlsHideTimer;

  final List<Color> _subjectPalette = [
    const Color.fromARGB(255, 92, 95, 239),
    const Color(0xFF10B981),
    const Color(0xFFEC4899),
    const Color(0xFFF59E0B),
    const Color.fromARGB(255, 111, 14, 255),
    const Color.fromARGB(255, 17, 248, 252),
  ];

  @override
  void initState() {
    super.initState();

    _idleController = YoutubePlayerController(
      initialVideoId: '',
      flags: const YoutubePlayerFlags(autoPlay: false, hideControls: true),
    );

    Future.microtask(
      () => context.read<VideoProvider>().initialFetch(widget.chapterId),
    );
  }

  void _showControlsAndScheduleHide() {
    _controlsHideTimer?.cancel();

    if (mounted && !_controlsVisible) {
      setState(() => _controlsVisible = true);
    }

    _controlsHideTimer = Timer(const Duration(seconds: 1), () {
      if (!mounted) return;
      if (_controlsVisible) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _hideControlsNow() {
    _controlsHideTimer?.cancel();
    if (mounted && _controlsVisible) {
      setState(() => _controlsVisible = false);
    }
  }

  void _onVideoSelected(String url, String? title, int index) {
    final id = YoutubePlayer.convertUrlToId(url);

    if (id == null || id.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invalid video link.')));
      return;
    }

    _automaticRetryCount = 0;
    _errorHandled = false;

    // Update the active list item immediately.
    setState(() {
      _activeVideoId = id;
      _selectedVideoIndex = index;
      _activeVideoTitle = title ?? 'Video ${index + 1}';
      _playbackErrorCode = null;
      _isRetrying = false;
      _isVideoSelected = true;
      _lastIsPlaying = true;
      _lastPositionSecond = -1;
      _selectedPlaybackSpeed = 1.0;
    });

    _showControlsAndScheduleHide();

    // Reuse the current IFrame controller when switching videos.
    // This avoids disposing the controller while YoutubePlayer is still
    // attached to it, which can prevent the next video from loading.
    if (_controller != null) {
      _controller!.load(id);
      _controller!.setPlaybackRate(1.0);
    } else {
      _createVideoController(id);
    }
  }

  void _playNextVideo(VideoProvider vp) {
    if (vp.videos.isEmpty) return;
    final nextIndex = (_selectedVideoIndex ?? -1) + 1;
    if (nextIndex >= vp.videos.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You have reached the last video.')),
      );
      return;
    }
    final video = vp.videos[nextIndex];
    _onVideoSelected(
      video['video_url']?.toString() ?? '',
      video['title']?.toString(),
      nextIndex,
    );
  }

  void _playPreviousVideo(VideoProvider vp) {
    if (vp.videos.isEmpty) return;
    final previousIndex = (_selectedVideoIndex ?? 0) - 1;
    if (previousIndex < 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('This is the first video.')));
      return;
    }
    final video = vp.videos[previousIndex];
    _onVideoSelected(
      video['video_url']?.toString() ?? '',
      video['title']?.toString(),
      previousIndex,
    );
  }

  void _seekBySeconds(int seconds) {
    final controller = _controller;
    if (controller == null) return;

    final current = controller.value.position;
    final duration = controller.value.metaData.duration;
    final targetSeconds = (current.inSeconds + seconds)
        .clamp(0, duration.inSeconds)
        .toInt();

    controller.seekTo(Duration(seconds: targetSeconds));
  }

  void _togglePlayback() {
    final controller = _controller;
    if (controller == null) return;

    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }
  }

  Future<void> _changeLanguage(VideoProvider vp, dynamic languageId) async {
    // Keep the player area in place while the selected language's list reloads.
    // Pause the previous-language video and clear its active-list selection.
    _controller?.pause();

    setState(() {
      _isVideoSelected = false;
      _selectedVideoIndex = null;
      _activeVideoId = null;
      _activeVideoTitle = null;
      _playbackErrorCode = null;
      _isRetrying = false;
      _lastIsPlaying = false;
      _lastPositionSecond = -1;
      _selectedPlaybackSpeed = 1.0;
    });

    await vp.selectLanguage(languageId, widget.chapterId);
  }

  Color _languageAccentColor(String language, {int fallbackIndex = 0}) {
    final normalized = language.trim().toLowerCase();

    if (normalized.contains('english')) {
      return const Color(0xFF6255D8); // English: purple
    }

    if (normalized.contains('hindi') ||
        normalized.contains('हिंदी') ||
        normalized.contains('हिन्दी')) {
      return const Color(0xFF16A34A); // Hindi: green
    }

    return _subjectPalette[fallbackIndex % _subjectPalette.length];
  }

  void _setPlaybackSpeed(double speed) {
    _controller?.setPlaybackRate(speed);
    setState(() => _selectedPlaybackSpeed = speed);
  }

  void _createVideoController(String videoId) {
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();

    _errorHandled = false;

    final newController = YoutubePlayerController(
      initialVideoId: videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        hideControls: true,
        controlsVisibleAtStart: false,
      ),
    );

    _controller = newController;
    newController.addListener(_onControllerChanged);

    if (mounted) {
      setState(() {
        _isVideoSelected = true;
        _playbackErrorCode = null;
      });
    }
  }

  void _onControllerChanged() {
    final currentController = _controller;
    if (!mounted || currentController == null || _errorHandled) return;

    // Refresh the custom play/pause control only when playback state changes.
    final isPlaying = currentController.value.isPlaying;
    final positionSecond = currentController.value.position.inSeconds;

    if (isPlaying != _lastIsPlaying || positionSecond != _lastPositionSecond) {
      _lastIsPlaying = isPlaying;
      _lastPositionSecond = positionSecond;
      setState(() {});
    }

    // youtube_player_flutter exposes the YouTube IFrame error code.
    final errorCode = currentController.value.errorCode;
    if (errorCode == 0) return;

    _errorHandled = true;

    debugPrint('EdMaster YouTube player error: $errorCode');

    if (_automaticRetryCount < 1 && _activeVideoId != null) {
      _automaticRetryCount++;

      setState(() {
        _isRetrying = true;
        _playbackErrorCode = null;
      });

      // Recreate the embedded player once. Do not retry continuously.
      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted || _activeVideoId == null) return;
        _createVideoController(_activeVideoId!);
        setState(() => _isRetrying = false);
      });
    } else {
      setState(() {
        _isRetrying = false;
        _playbackErrorCode = errorCode;
      });
    }
  }

  void _retryVideoManually() {
    final videoId = _activeVideoId;
    if (videoId == null) return;

    _automaticRetryCount = 0;
    _playbackErrorCode = null;
    _isRetrying = true;

    _createVideoController(videoId);

    setState(() => _isRetrying = false);
  }

  Widget _buildPlaybackError() {
    final code = _playbackErrorCode;

    String message;
    if (code == 150 || code == 101) {
      message =
          'YouTube is currently preventing this video from playing inside the app on this device.';
    } else if (code == 153) {
      message =
          'The video player could not complete its playback request. Please try again.';
    } else {
      message = 'This video could not be played right now. Please try again.';
    }

    return Container(
      width: double.infinity,
      color: Colors.black,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Colors.white,
            size: 42,
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to play video',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Error code: ${code ?? "Unknown"}',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _retryVideoManually,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controlsHideTimer?.cancel();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    _idleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vp = context.watch<VideoProvider>();

    return YoutubePlayerBuilder(
      onEnterFullScreen: () {
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      },
      onExitFullScreen: () {
        SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      },
      // YoutubePlayerBuilder.player must be a YoutubePlayer, not a Stack.
      player: YoutubePlayer(
        key: ValueKey(
          _controller == null ? 'idle-player' : identityHashCode(_controller),
        ),
        controller: _controller ?? _idleController,
        // Keep the existing inline controls below unchanged. These package
        // actions are shown ONLY while the player is in fullscreen, because
        // the external Stack overlay above does not travel with the fullscreen
        // route created by YoutubePlayerBuilder.
        showVideoProgressIndicator: false,
        progressIndicatorColor: const Color(0xFFF36C00),
        controlsTimeOut: const Duration(seconds: 1),
        topActions: [
          FullscreenOnlyPlayerAction(
            controller: _controller ?? _idleController,
            child: IconButton(
              tooltip: 'Back 5 seconds',
              onPressed: () => _seekBySeconds(-5),
              icon: const Icon(Icons.replay_5_rounded, color: Colors.white),
            ),
          ),
          FullscreenOnlyPlayerAction(
            controller: _controller ?? _idleController,
            child: IconButton(
              tooltip: 'Forward 5 seconds',
              onPressed: () => _seekBySeconds(5),
              icon: const Icon(Icons.forward_5_rounded, color: Colors.white),
            ),
          ),
        ],
        bottomActions: [
          FullscreenOnlyPlayerAction(
            controller: _controller ?? _idleController,
            child: PlayPauseButton(),
          ),
          FullscreenOnlyPlayerAction(
            controller: _controller ?? _idleController,
            child: CurrentPosition(),
          ),
          FullscreenOnlyPlayerAction(
            controller: _controller ?? _idleController,
            child: ProgressBar(isExpanded: true),
          ),
          FullscreenOnlyPlayerAction(
            controller: _controller ?? _idleController,
            child: RemainingDuration(),
          ),
          FullscreenOnlyPlayerAction(
            controller: _controller ?? _idleController,
            child: PlaybackSpeedButton(),
          ),
          FullscreenOnlyPlayerAction(
            controller: _controller ?? _idleController,
            child: FullScreenButton(
              controller: _controller ?? _idleController,
              color: Colors.white,
            ),
          ),
        ],
      ),
      builder: (context, player) {
        bool isFull = _controller?.value.isFullScreen ?? false;

        return Scaffold(
          backgroundColor: const Color(0xFFF1FAF2),
          appBar: isFull
              ? null
              : CustomAppBar(
                  height: 60,
                  title: widget.chapterTitle,
                  isSubtitle: true,
                  subtitleText: widget.subjectName,
                  isDashboard: false,
                ),
          body: vp.isPageLoading
              ? AppRefreshWrapper(
                  onRefresh: () async {
                    await vp.initialFetch(widget.chapterId);
                  },
                  child: _buildFullPageShimmer(),
                )
              : Column(
                  children: [
                    if (_controller != null)
                      Column(
                        children: [
                          if (_isRetrying)
                            Container(
                              width: double.infinity,
                              height: 210,
                              color: Colors.black,
                              child: const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(
                                      color: Colors.white,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'Reconnecting video...',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (_playbackErrorCode != null)
                            _buildPlaybackError()
                          else
                            LayoutBuilder(
                              builder: (playerContext, constraints) {
                                return GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onTap: _showControlsAndScheduleHide,
                                  onDoubleTapDown: (details) {
                                    _doubleTapX = details.localPosition.dx;
                                  },
                                  onDoubleTap: () {
                                    final midpoint = constraints.maxWidth / 2;
                                    _seekBySeconds(
                                      _doubleTapX < midpoint ? -5 : 5,
                                    );
                                    _showControlsAndScheduleHide();
                                  },
                                  child: Center(
                                    child: AspectRatio(
                                      aspectRatio: 16 / 9,
                                      child: Stack(
                                        children: [
                                          player,

                                          if (_isVideoSelected &&
                                              _controller != null)
                                            Positioned.fill(
                                              child: IgnorePointer(
                                                ignoring: !_controlsVisible,
                                                child: AnimatedOpacity(
                                                  opacity: _controlsVisible
                                                      ? 1
                                                      : 0,
                                                  duration: const Duration(
                                                    milliseconds: 160,
                                                  ),
                                                  child: Stack(
                                                    children: [
                                                      // The only Play/Pause control.
                                                      Center(
                                                        child: _buildPlayerControl(
                                                          icon:
                                                              _controller!
                                                                  .value
                                                                  .isPlaying
                                                              ? Icons
                                                                    .pause_rounded
                                                              : Icons
                                                                    .play_arrow_rounded,
                                                          tooltip:
                                                              _controller!
                                                                  .value
                                                                  .isPlaying
                                                              ? 'Pause'
                                                              : 'Play',
                                                          size: 64,
                                                          iconSize: 46,
                                                          onPressed: () {
                                                            _togglePlayback();
                                                            _showControlsAndScheduleHide();
                                                          },
                                                        ),
                                                      ),

                                                      // Time/progress on the left;
                                                      // speed and fullscreen on the right.
                                                      Positioned(
                                                        left: 0,
                                                        right: 0,
                                                        bottom: 0,
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets.fromLTRB(
                                                                8,
                                                                8,
                                                                8,
                                                                5,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            gradient: LinearGradient(
                                                              begin: Alignment
                                                                  .topCenter,
                                                              end: Alignment
                                                                  .bottomCenter,
                                                              colors: [
                                                                Colors
                                                                    .transparent,
                                                                Colors.black
                                                                    .withOpacity(
                                                                      0.78,
                                                                    ),
                                                              ],
                                                            ),
                                                          ),
                                                          child: Column(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Row(
                                                                children: [
                                                                  Text(
                                                                    '${_formatVideoTime(_controller!.value.position)} / ${_formatVideoTime(_controller!.value.metaData.duration)}',
                                                                    style: const TextStyle(
                                                                      color: Colors
                                                                          .white,
                                                                      fontSize:
                                                                          11,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                    ),
                                                                  ),
                                                                  const Spacer(),
                                                                  PopupMenuButton<
                                                                    double
                                                                  >(
                                                                    tooltip:
                                                                        'Playback speed',
                                                                    initialValue:
                                                                        _selectedPlaybackSpeed,
                                                                    color: const Color(
                                                                      0xFF252525,
                                                                    ),
                                                                    onSelected: (speed) {
                                                                      _setPlaybackSpeed(
                                                                        speed,
                                                                      );
                                                                      _showControlsAndScheduleHide();
                                                                    },
                                                                    itemBuilder: (context) => [
                                                                      for (final speed
                                                                          in <
                                                                            double
                                                                          >[
                                                                            0.5,
                                                                            0.75,
                                                                            1.0,
                                                                            1.25,
                                                                            1.5,
                                                                            1.75,
                                                                            2.0,
                                                                          ])
                                                                        PopupMenuItem<
                                                                          double
                                                                        >(
                                                                          value:
                                                                              speed,
                                                                          child: Text(
                                                                            speed ==
                                                                                    1.0
                                                                                ? 'Normal'
                                                                                : '${speed}x',
                                                                            style: TextStyle(
                                                                              color: Colors.white,
                                                                              fontWeight:
                                                                                  speed ==
                                                                                      _selectedPlaybackSpeed
                                                                                  ? FontWeight.bold
                                                                                  : FontWeight.normal,
                                                                            ),
                                                                          ),
                                                                        ),
                                                                    ],
                                                                    child: Padding(
                                                                      padding: const EdgeInsets.symmetric(
                                                                        horizontal:
                                                                            8,
                                                                        vertical:
                                                                            6,
                                                                      ),
                                                                      child: Text(
                                                                        '${_selectedPlaybackSpeed}x',
                                                                        style: const TextStyle(
                                                                          color:
                                                                              Colors.white,
                                                                          fontSize:
                                                                              12,
                                                                          fontWeight:
                                                                              FontWeight.bold,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  FullScreenButton(
                                                                    controller:
                                                                        _controller!,
                                                                    color: Colors
                                                                        .white,
                                                                  ),
                                                                ],
                                                              ),
                                                              Builder(
                                                                builder: (context) {
                                                                  final duration =
                                                                      _controller!
                                                                          .value
                                                                          .metaData
                                                                          .duration;
                                                                  final totalSeconds =
                                                                      duration
                                                                          .inSeconds;
                                                                  final currentSeconds = _controller!
                                                                      .value
                                                                      .position
                                                                      .inSeconds
                                                                      .clamp(
                                                                        0,
                                                                        totalSeconds >
                                                                                0
                                                                            ? totalSeconds
                                                                            : 0,
                                                                      )
                                                                      .toDouble();

                                                                  return SliderTheme(
                                                                    data: SliderTheme.of(context).copyWith(
                                                                      trackHeight:
                                                                          2.5,
                                                                      thumbShape:
                                                                          const RoundSliderThumbShape(
                                                                            enabledThumbRadius:
                                                                                5,
                                                                          ),
                                                                      overlayShape: const RoundSliderOverlayShape(
                                                                        overlayRadius:
                                                                            10,
                                                                      ),
                                                                      activeTrackColor:
                                                                          const Color(
                                                                            0xFFF36C00,
                                                                          ),
                                                                      inactiveTrackColor:
                                                                          Colors
                                                                              .white38,
                                                                      thumbColor:
                                                                          const Color(
                                                                            0xFFF36C00,
                                                                          ),
                                                                    ),
                                                                    child: Slider(
                                                                      min: 0,
                                                                      max:
                                                                          totalSeconds >
                                                                              0
                                                                          ? totalSeconds.toDouble()
                                                                          : 1,
                                                                      value:
                                                                          totalSeconds >
                                                                              0
                                                                          ? currentSeconds
                                                                          : 0,
                                                                      onChanged:
                                                                          totalSeconds <=
                                                                              0
                                                                          ? null
                                                                          : (
                                                                              value,
                                                                            ) {
                                                                              _controller!.seekTo(
                                                                                Duration(
                                                                                  seconds: value.round(),
                                                                                ),
                                                                              );
                                                                            },
                                                                      onChangeEnd:
                                                                          (_) {
                                                                            _showControlsAndScheduleHide();
                                                                          },
                                                                    ),
                                                                  );
                                                                },
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),

                                          if (!_isVideoSelected)
                                            Positioned.fill(
                                              child: Container(
                                                color: Colors.black.withOpacity(
                                                  0.78,
                                                ),
                                                alignment: Alignment.center,
                                                padding: const EdgeInsets.all(
                                                  24,
                                                ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .video_library_rounded,
                                                      color: Colors.white,
                                                      size: 38,
                                                    ),
                                                    const SizedBox(height: 10),
                                                    Text(
                                                      'Choose a video in ${vp.selectedLanguageName}',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          if (!isFull) ...[
                            Container(
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                              width: double.infinity,
                              color: Colors.white,
                              child: Text(
                                _activeVideoTitle ??
                                    'Select a video in ${vp.selectedLanguageName}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF171717),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),

                    if (!isFull)
                      Expanded(
                        child: AppRefreshWrapper(
                          onRefresh: () async {
                            await vp.initialFetch(widget.chapterId);
                          },
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLanguageHeader(vp),
                                _buildVideoListBody(vp),

                                const SizedBox(height: 30),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildPlayerControl({
    required IconData icon,
    required String tooltip,
    required double size,
    required double iconSize,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withOpacity(0.48),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: iconSize, color: Colors.white),
          ),
        ),
      ),
    );
  }

  String _formatVideoTime(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  // 🔹 Shimmer for the entire page (Header + Video List)
  Widget _buildFullPageShimmer() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerPlaceholder(width: 150, height: 20),
                const SizedBox(height: 12),
                Row(
                  children: List.generate(
                    3,
                    (index) => const Padding(
                      padding: EdgeInsets.only(right: 10),
                      child: ShimmerPlaceholder(
                        width: 80,
                        height: 35,
                        borderRadius: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                const ShimmerPlaceholder(width: 120, height: 20),
              ],
            ),
          ),
          _buildVideoListShimmer(),
        ],
      ),
    );
  }

  // 🔹 Shimmer specifically for the video list
  Widget _buildVideoListShimmer() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: 5,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 18),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.grey.shade300, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLanguageHeader(VideoProvider vp) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Video Language",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: vp.languages.asMap().entries.map((entry) {
                final index = entry.key;
                final lang = entry.value;

                final Color accentColor = _languageAccentColor(
                  lang['language']?.toString() ?? '',
                  fallbackIndex: index,
                );

                bool isSelected =
                    vp.selectedLanguageId == vp.toSafeInt(lang['id']);

                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: GestureDetector(
                    onTap: () {
                      if (!isSelected) {
                        _changeLanguage(vp, vp.toSafeInt(lang['id']));
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? accentColor
                            : accentColor.withOpacity(.10),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: accentColor, width: 2),
                      ),
                      child: Text(
                        lang['language'],
                        style: TextStyle(
                          color: isSelected ? Colors.white : accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "Videos (${vp.selectedLanguageName})",
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoListBody(VideoProvider vp) {
    if (vp.isVideosLoading) return _buildVideoListShimmer();

    if (vp.videos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20.0),
        child: Center(child: Text("No videos found.")),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: vp.videos.length,
      itemBuilder: (context, index) {
        final video = vp.videos[index];
        final bool isActive = _selectedVideoIndex == index;
        final Color accentColor = _languageAccentColor(
          vp.selectedLanguageName,
          fallbackIndex: index,
        );
        final Color activeTint = Color.alphaBlend(
          accentColor.withOpacity(0.10),
          Colors.white,
        );

        return GestureDetector(
          onTap: () => _onVideoSelected(
            video['video_url']?.toString() ?? '',
            video['title']?.toString(),
            index,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isActive ? activeTint : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isActive ? accentColor : Colors.grey.shade300,
                width: isActive ? 2.2 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isActive ? 0.09 : 0.04),
                  blurRadius: 9,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: isActive
                        ? accentColor
                        : accentColor.withOpacity(.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isActive
                        ? Icons.graphic_eq_rounded
                        : Icons.play_arrow_rounded,
                    color: isActive ? Colors.white : accentColor,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video['title']?.toString() ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isActive
                              ? const Color(0xFFB84E00)
                              : const Color(0xFF202020),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        isActive ? 'NOW PLAYING' : 'Part ${index + 1}',
                        style: TextStyle(
                          color: isActive
                              ? const Color(0xFFF36C00)
                              : Colors.grey.shade600,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isActive)
                  const Icon(
                    Icons.equalizer_rounded,
                    color: Color(0xFFF36C00),
                    size: 28,
                  )
                else
                  Icon(
                    Icons.play_circle_outline_rounded,
                    color: Colors.grey.shade500,
                    size: 30,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlayThumbnail() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          height: 65,
          width: 65,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: const LinearGradient(
              colors: [Color(0xFF53D4FF), Color(0xFF2478FF)],
            ),
          ),
        ),
        const Icon(Icons.play_arrow, color: Colors.white, size: 35),
      ],
    );
  }
}

/// Shows a YoutubePlayer action only in fullscreen mode. The normal-screen
/// custom controls remain the original overlay in VideoListingPage.
class FullscreenOnlyPlayerAction extends StatefulWidget {
  final YoutubePlayerController controller;
  final Widget child;

  const FullscreenOnlyPlayerAction({
    super.key,
    required this.controller,
    required this.child,
  });

  @override
  State<FullscreenOnlyPlayerAction> createState() =>
      _FullscreenOnlyPlayerActionState();
}

class _FullscreenOnlyPlayerActionState
    extends State<FullscreenOnlyPlayerAction> {
  late bool _isFullScreen;

  @override
  void initState() {
    super.initState();
    _isFullScreen = widget.controller.value.isFullScreen;
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant FullscreenOnlyPlayerAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      _isFullScreen = widget.controller.value.isFullScreen;
      widget.controller.addListener(_handleControllerChanged);
    }
  }

  void _handleControllerChanged() {
    final nextValue = widget.controller.value.isFullScreen;
    if (nextValue == _isFullScreen || !mounted) return;
    setState(() => _isFullScreen = nextValue);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _isFullScreen ? widget.child : const SizedBox.shrink();
  }
}
