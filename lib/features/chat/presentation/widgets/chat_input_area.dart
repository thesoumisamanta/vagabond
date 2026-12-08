import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/features/chat/domain/entities/chat.dart';

class ChatInputArea extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onTextChanged;
  final VoidCallback onPickMedia;
  final VoidCallback onSendMessage;
  final void Function(File audioFile, int durationSeconds, List<double> waveform)? onSendVoice;
  final VoidCallback? onToggleNotification;
  final String notificationMode;
  final Message? replyingTo;
  final String? currentUserId;
  final VoidCallback? onCancelReply;

  const ChatInputArea({
    super.key,
    required this.controller,
    required this.onTextChanged,
    required this.onPickMedia,
    required this.onSendMessage,
    this.onSendVoice,
    this.onToggleNotification,
    this.notificationMode = 'normal',
    this.replyingTo,
    this.currentUserId,
    this.onCancelReply,
  });

  @override
  State<ChatInputArea> createState() => _ChatInputAreaState();
}

class _ChatInputAreaState extends State<ChatInputArea> {
  AudioRecorder? _recorder;
  StreamSubscription<Amplitude>? _ampSub;
  Timer? _durationTimer;
  bool _isRecording = false;
  int _elapsedSeconds = 0;
  final List<double> _recordedSamples = [];

  @override
  void dispose() {
    _durationTimer?.cancel();
    _ampSub?.cancel();
    _recorder?.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (widget.onSendVoice == null) return;
    try {
      _recorder ??= AudioRecorder();
      final hasPermission = await _recorder!.hasPermission();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Microphone permission is required to record voice notes')),
          );
        }
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _recorder!.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 128000, sampleRate: 44100),
        path: filePath,
      );

      _recordedSamples.clear();
      _elapsedSeconds = 0;
      setState(() => _isRecording = true);

      _durationTimer?.cancel();
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _elapsedSeconds += 1);
      });

      _ampSub?.cancel();
      _ampSub = _recorder!.onAmplitudeChanged(const Duration(milliseconds: 140)).listen((amp) {
        if (!mounted) return;
        // Convert dBFS (-60..0) into normalized 0.1..1.0 bar height
        final normalized = ((amp.current + 55) / 55).clamp(0.12, 1.0);
        setState(() {
          _recordedSamples.add(normalized);
        });
      });
    } catch (e) {
      debugPrint('Failed to start recording: $e');
    }
  }

  Future<void> _cancelRecording() async {
    _durationTimer?.cancel();
    _ampSub?.cancel();
    try {
      await _recorder?.cancel();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _elapsedSeconds = 0;
      _recordedSamples.clear();
    });
  }

  Future<void> _stopAndSendRecording() async {
    _durationTimer?.cancel();
    _ampSub?.cancel();
    final duration = _elapsedSeconds < 1 ? 1 : _elapsedSeconds;
    final waveform = _compressWaveform(_recordedSamples);

    String? path;
    try {
      path = await _recorder?.stop();
    } catch (e) {
      debugPrint('Failed to stop recording: $e');
    }

    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _elapsedSeconds = 0;
      _recordedSamples.clear();
    });

    if (path != null && path.isNotEmpty) {
      widget.onSendVoice?.call(File(path), duration, waveform);
    }
  }

  List<double> _compressWaveform(List<double> raw) {
    const targetCount = 22;
    if (raw.isEmpty) {
      return List.filled(targetCount, 0.35);
    }
    if (raw.length <= targetCount) {
      return List<double>.from(raw);
    }
    return List.generate(targetCount, (i) {
      final idx = (i * raw.length / targetCount).floor().clamp(0, raw.length - 1);
      return double.parse(raw[idx].toStringAsFixed(3));
    });
  }

  String _formatElapsed(int seconds) {
    final mins = seconds ~/ 60;
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _replyPreview(Message msg) {
    if (msg.text.trim().isNotEmpty) return msg.text.trim();
    if (msg.media?.type == 'audio') return 'Voice message';
    if (msg.media?.type == 'video') return 'Video';
    if (msg.media != null) return 'Photo';
    return 'Message';
  }

  @override
  Widget build(BuildContext context) {
    final isMuted = widget.notificationMode == 'muted';

    return Container(
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        top: 10,
        bottom: 10 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withOpacity(0.95),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.08))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Quoted reply preview bar above composer
          if (widget.replyingTo != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.30)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.reply_rounded, size: 16, color: Color(0xFF818CF8)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Replying to ${widget.replyingTo!.sender.id == widget.currentUserId ? 'yourself' : (widget.replyingTo!.sender.fullName.isNotEmpty ? widget.replyingTo!.sender.fullName : widget.replyingTo!.sender.username)}',
                          style: const TextStyle(
                            color: Color(0xFF818CF8),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _replyPreview(widget.replyingTo!),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onCancelReply,
                    child: Icon(Icons.close_rounded, size: 18, color: Colors.white.withOpacity(0.6)),
                  ),
                ],
              ),
            ),
          ],

          // Top action chips row matching reference layout: Photo, Voice (left) & Normal/Muted (right)
          if (!_isRecording) ...[
            Row(
              children: [
                _ComposerChip(
                  icon: Icons.photo_outlined,
                  label: 'Photo',
                  onTap: widget.onPickMedia,
                ),
                if (widget.onSendVoice != null) ...[
                  const SizedBox(width: 8),
                  _ComposerChip(
                    icon: Icons.mic_none_rounded,
                    label: 'Voice',
                    iconColor: const Color(0xFF06B6D4),
                    onTap: _startRecording,
                  ),
                ],
                const Spacer(),
                if (widget.onToggleNotification != null)
                  _ComposerChip(
                    icon: isMuted ? Icons.notifications_off_outlined : Icons.notifications_none_rounded,
                    label: isMuted ? 'Muted' : 'Normal',
                    iconColor: isMuted ? Colors.amber : const Color(0xFF818CF8),
                    isHighlighted: isMuted,
                    onTap: widget.onToggleNotification!,
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],

          // Bottom row: either Voice Recording bar OR Pill text input + circular send button
          if (_isRecording)
            _buildRecordingBar()
          else
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: Colors.white.withOpacity(0.12)),
                    ),
                    child: TextField(
                      controller: widget.controller,
                      onChanged: widget.onTextChanged,
                      minLines: 1,
                      maxLines: 4,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                      onTapOutside: (_) => FocusScope.of(context).unfocus(),
                      decoration: InputDecoration(
                        hintText: AppStrings.chatTypeMessageHint,
                        hintStyle: TextStyle(color: Colors.white.withOpacity(0.38)),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: widget.onSendMessage,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF3B82F6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withOpacity(0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildRecordingBar() {
    final liveBars = _recordedSamples.length > 20
        ? _recordedSamples.sublist(_recordedSamples.length - 20)
        : _recordedSamples;

    return Row(
      children: [
        IconButton(
          onPressed: _cancelRecording,
          icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
        ),
        Expanded(
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.redAccent.withOpacity(0.45)),
            ),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(
                  _formatElapsed(_elapsedSeconds),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: liveBars
                        .map(
                          (amp) => Container(
                            width: 3,
                            height: 6 + (amp * 18),
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF818CF8),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: _stopAndSendRecording,
          child: Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }
}

class _ComposerChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color iconColor;
  final bool isHighlighted;

  const _ComposerChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor = const Color(0xFF818CF8),
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isHighlighted ? Colors.amber.withOpacity(0.12) : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isHighlighted ? Colors.amber.withOpacity(0.4) : Colors.white.withOpacity(0.12),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: iconColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
