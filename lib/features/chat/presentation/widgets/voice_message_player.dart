import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

class VoiceMessagePlayer extends StatefulWidget {
  final String url;
  final int? durationSeconds;
  final List<double> waveform;
  final Color accentColor;

  const VoiceMessagePlayer({
    super.key,
    required this.url,
    this.durationSeconds,
    this.waveform = const [],
    this.accentColor = const Color(0xFF6366F1),
  });

  @override
  State<VoiceMessagePlayer> createState() => _VoiceMessagePlayerState();
}

class _VoiceMessagePlayerState extends State<VoiceMessagePlayer> {
  final AudioPlayer _player = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;
  Duration _position = Duration.zero;
  Duration _totalDuration = Duration.zero;
  bool _hasLoadedSource = false;

  late final StreamSubscription<PlayerState> _stateSub;
  late final StreamSubscription<Duration> _posSub;
  late final StreamSubscription<Duration> _durSub;

  static const List<double> _fallbackBars = [
    0.35, 0.70, 0.50, 0.90, 0.65, 0.40, 0.85, 1.00, 0.55, 0.75, 0.45,
    0.80, 0.60, 0.35, 0.70, 0.90, 0.50, 0.40, 0.65, 0.45, 0.30, 0.25,
  ];

  @override
  void initState() {
    super.initState();
    if (widget.durationSeconds != null && widget.durationSeconds! > 0) {
      _totalDuration = Duration(seconds: widget.durationSeconds!);
    }

    _stateSub = _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _playerState = state;
        if (state == PlayerState.completed) {
          _position = Duration.zero;
        }
      });
    });

    _posSub = _player.onPositionChanged.listen((pos) {
      if (!mounted) return;
      setState(() => _position = pos);
    });

    _durSub = _player.onDurationChanged.listen((dur) {
      if (!mounted || dur <= Duration.zero) return;
      setState(() => _totalDuration = dur);
    });
  }

  @override
  void dispose() {
    _stateSub.cancel();
    _posSub.cancel();
    _durSub.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPause() async {
    try {
      if (_playerState == PlayerState.playing) {
        await _player.pause();
      } else {
        if (!_hasLoadedSource || _playerState == PlayerState.completed) {
          await _player.play(UrlSource(widget.url));
          _hasLoadedSource = true;
        } else {
          await _player.resume();
        }
      }
    } catch (_) {
      // Ignore playback errors gracefully
    }
  }

  List<double> _normalizedBars() {
    if (widget.waveform.isEmpty) return _fallbackBars;
    const targetCount = 22;
    if (widget.waveform.length == targetCount) return widget.waveform;
    return List.generate(targetCount, (i) {
      final sourceIndex = (i * widget.waveform.length / targetCount).floor().clamp(0, widget.waveform.length - 1);
      return widget.waveform[sourceIndex].clamp(0.15, 1.0);
    });
  }

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds;
    final mins = totalSecs ~/ 60;
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _playerState == PlayerState.playing;
    final bars = _normalizedBars();
    final progress = (_totalDuration.inMilliseconds > 0)
        ? (_position.inMilliseconds / _totalDuration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    final displayedDuration = isPlaying || _position > Duration.zero
        ? _position
        : (_totalDuration > Duration.zero ? _totalDuration : Duration.zero);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.10)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _togglePlayPause,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.accentColor,
              ),
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 26,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: List.generate(bars.length, (index) {
                  final barFraction = (index + 1) / bars.length;
                  final isActive = progress > 0 && barFraction <= progress;
                  return Container(
                    width: 3,
                    height: 6 + (bars[index] * 18),
                    decoration: BoxDecoration(
                      color: isActive ? widget.accentColor : Colors.white.withOpacity(0.28),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            _formatDuration(displayedDuration),
            style: TextStyle(
              color: Colors.white.withOpacity(0.65),
              fontSize: 12,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
