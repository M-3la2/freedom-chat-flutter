import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../constants.dart';
import '../../../models/chat_message.dart';
import '../../../theme.dart';

class AudioMessage extends StatefulWidget {
  final ChatMessage? message;

  const AudioMessage({super.key, this.message});

  @override
  State<AudioMessage> createState() => _AudioMessageState();
}

class _AudioMessageState extends State<AudioMessage> {
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;

  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    final initialSeconds = widget.message?.audioDurationSeconds;
    if (initialSeconds != null && initialSeconds > 0) {
      _duration = Duration(seconds: initialSeconds);
    }
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final totalSeconds = d.inSeconds;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return "$minutes:${seconds.toString().padLeft(2, '0')}";
  }

  Future<void> _togglePlay() async {
    final path = widget.message?.filePath;
    if (kIsWeb || path == null || !File(path).existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Demo voice message (record one with the mic to play audio)")),
      );
      return;
    }

    _player ??= _createPlayer();

    if (_isPlaying) {
      await _player!.pause();
    } else {
      if (_position >= _duration && _duration > Duration.zero) {
        await _player!.seek(Duration.zero);
      }
      await _player!.play(DeviceFileSource(path));
    }
  }

  AudioPlayer _createPlayer() {
    final player = AudioPlayer();
    _stateSub = player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlaying = state == PlayerState.playing;
        if (state == PlayerState.completed) {
          _position = Duration.zero;
        }
      });
    });
    _positionSub = player.onPositionChanged.listen((pos) {
      if (!mounted) return;
      setState(() => _position = pos);
    });
    _durationSub = player.onDurationChanged.listen((dur) {
      if (!mounted) return;
      setState(() => _duration = dur);
    });
    return player;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final msg = widget.message!;
    final hasRealAudio =
        !kIsWeb && msg.filePath != null && File(msg.filePath!).existsSync();
    final progress = (_duration.inMilliseconds > 0)
        ? (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final displayTime = _isPlaying
        ? _formatDuration(_position)
        : (_duration > Duration.zero
            ? _formatDuration(_duration)
            : (hasRealAudio ? "0:00" : "0:37"));

    return Container(
      width: MediaQuery.of(context).size.width * 0.55,
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(msg.isSender ? 18 : 4),
          bottomRight: Radius.circular(msg.isSender ? 4 : 18),
        ),
        color: msg.isSender ? colors.bubbleSent : colors.bubbleReceived,
        border: msg.isSender ? null : Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: _togglePlay,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(
                _isPlaying ? Icons.pause : Icons.play_arrow,
                color: msg.isSender ? Colors.white : kPrimaryColor,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: kDefaultPadding / 2),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final dotLeft =
                      (constraints.maxWidth - 8).clamp(0.0, double.infinity) *
                          progress;
                  return Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: double.infinity,
                        height: 2,
                        color: msg.isSender
                            ? Colors.white.withValues(alpha: 0.45)
                            : kPrimaryColor.withValues(alpha: 0.3),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: constraints.maxWidth * progress,
                          height: 2,
                          color: msg.isSender ? Colors.white : kPrimaryColor,
                        ),
                      ),
                      Positioned(
                        left: dotLeft,
                        child: Container(
                          height: 8,
                          width: 8,
                          decoration: BoxDecoration(
                            color: msg.isSender ? Colors.white : kPrimaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          Text(
            displayTime,
            style: TextStyle(
              fontSize: 12,
              color: msg.isSender ? Colors.white : null,
            ),
          ),
        ],
      ),
    );
  }
}
