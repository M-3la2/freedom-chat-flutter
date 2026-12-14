import 'dart:async';

import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../constants.dart';
import '../../services/firebase_chat_service.dart';
import '../../services/webrtc_call_service.dart';

class LiveCallScreen extends StatefulWidget {
  const LiveCallScreen({
    super.key,
    required this.call,
    required this.chatroom,
  });

  final CloudCallRecord call;
  final CloudChatroom chatroom;

  @override
  State<LiveCallScreen> createState() => _LiveCallScreenState();
}

class _LiveCallScreenState extends State<LiveCallScreen> {
  late final Stream<CloudCallRecord?> _callStream;
  late final WebRtcCallService _rtc;
  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _isMuted = false;
  bool _isCameraOn = true;
  bool _ending = false;

  @override
  void initState() {
    super.initState();
    _isCameraOn = widget.call.isVideo;
    _callStream = FirebaseChatService.watchCallSession(widget.call.id);

    final myUid = FirebaseChatService.currentUid ?? '';
    _rtc = WebRtcCallService(
      callId: widget.call.id,
      isCaller: widget.call.callerUid == myUid,
      isVideo: widget.call.isVideo,
      onStateChanged: () {
        if (mounted) setState(() {});
      },
    );
    _rtc.start();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _rtc.dispose();
    super.dispose();
  }

  String _formatTime(int s) {
    final m = s ~/ 60;
    final rem = s % 60;
    return "${m.toString().padLeft(2, '0')}:${rem.toString().padLeft(2, '0')}";
  }

  Future<void> _endCall() async {
    if (_ending) return;
    _ending = true;
    await _rtc.dispose();
    await FirebaseChatService.endCallSession(widget.call.id);
    if (mounted) Navigator.pop(context);
  }

  void _toggleMute() {
    setState(() => _isMuted = !_isMuted);
    _rtc.setMuted(_isMuted);
  }

  void _toggleCamera() {
    setState(() => _isCameraOn = !_isCameraOn);
    _rtc.setCameraEnabled(_isCameraOn);
  }

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseChatService.currentUid ?? '';
    final title = widget.chatroom.displayName(myUid);
    final avatar = widget.chatroom.displayAvatar(myUid);

    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      body: SafeArea(
        child: StreamBuilder<CloudCallRecord?>(
          stream: _callStream,
          builder: (context, snapshot) {
            final live = snapshot.data ?? widget.call;
            if (live.status == 'ended' && !_ending) {
              _ending = true;
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                await _rtc.dispose();
                if (mounted) Navigator.pop(this.context);
              });
            }

            final joined = live.joinedNames.entries.toList();
            final totalParticipants = widget.chatroom.participants.length;

            return Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: kSpaceLg,
                    vertical: kSpaceMd,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: kAccentOnlineColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(kRadiusPill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: kAccentOnlineColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              widget.call.isVideo
                                  ? "Live Video • ${_formatTime(_elapsedSeconds)}"
                                  : "Live Audio • ${_formatTime(_elapsedSeconds)}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        "${joined.length}/$totalParticipants joined",
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

                if (_rtc.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: kSpaceLg,
                      vertical: 4,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: kWarninngColor.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: kWarninngColor.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: kWarninngColor,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _rtc.errorMessage!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Main video / audio stage
                Expanded(
                  child: widget.call.isVideo
                      ? _buildVideoStage(title, avatar, joined.length > 1)
                      : _buildAudioStage(title, avatar, live, myUid),
                ),

                // Call controls
                Padding(
                  padding: const EdgeInsets.only(bottom: 28, top: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _CallControlButton(
                        icon: _isMuted ? Icons.mic_off : Icons.mic,
                        label: _isMuted ? "Unmute" : "Mute",
                        active: !_isMuted,
                        onTap: _toggleMute,
                      ),
                      const SizedBox(width: 18),
                      if (widget.call.isVideo) ...[
                        _CallControlButton(
                          icon: _isCameraOn
                              ? Icons.videocam
                              : Icons.videocam_off,
                          label: _isCameraOn ? "Camera" : "Cam Off",
                          active: _isCameraOn,
                          onTap: _toggleCamera,
                        ),
                        const SizedBox(width: 18),
                        _CallControlButton(
                          icon: Icons.cameraswitch_outlined,
                          label: "Flip",
                          active: true,
                          onTap: _rtc.switchCamera,
                        ),
                        const SizedBox(width: 18),
                      ],
                      _CallControlButton(
                        icon: Icons.call_end,
                        label: "End",
                        active: false,
                        isDanger: true,
                        onTap: _endCall,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildVideoStage(String title, String avatar, bool remoteJoined) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Remote video (full screen)
            Container(
              color: const Color(0xFF111827),
              child: _rtc.hasRemoteStream
                  ? RTCVideoView(
                      _rtc.remoteRenderer,
                      objectFit:
                          RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        UserAvatar(
                          radius: 52,
                          avatarId: avatar,
                          imageBase64: widget.chatroom.groupImageBase64,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          remoteJoined
                              ? _rtc.connectionStatus
                              : "Ringing $title...",
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
            ),

            // Remote name overlay at bottom-left
            if (_rtc.hasRemoteStream)
              Positioned(
                left: 16,
                bottom: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "$title • ${_rtc.connectionStatus}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

            // Local camera PiP in top-right
            Positioned(
              right: 14,
              top: 14,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 148,
                  height: 200,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F2937),
                    border: Border.all(
                      color: Colors.white24,
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: _rtc.hasLocalVideo && _isCameraOn
                      ? RTCVideoView(
                          _rtc.localRenderer,
                          mirror: true,
                          objectFit:
                              RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                        )
                      : const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.videocam_off,
                                color: Colors.white54,
                                size: 28,
                              ),
                              SizedBox(height: 6),
                              Text(
                                "You",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioStage(
    String title,
    String avatar,
    CloudCallRecord live,
    String myUid,
  ) {
    return Stack(
      children: [
        // Hidden remote renderer so Web browsers actually play remote audio!
        Positioned(
          width: 1,
          height: 1,
          child: Opacity(
            opacity: 0.01,
            child: RTCVideoView(_rtc.remoteRenderer),
          ),
        ),
        Column(
          children: [
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _rtc.hasRemoteStream
                  ? "Connected • Live Audio"
                  : (live.joinedUids.length > 1
                      ? _rtc.connectionStatus
                      : "Ringing ${widget.chatroom.isGroup ? 'group members' : title}..."),
              style: const TextStyle(color: Colors.white60, fontSize: 14),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: GridView.builder(
                    padding: const EdgeInsets.all(kSpaceMd),
                    shrinkWrap: true,
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 240,
                      childAspectRatio: 1.05,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                    ),
                    itemCount: widget.chatroom.participants.length,
                    itemBuilder: (context, index) {
                      final uid = widget.chatroom.participants[index];
                      final name =
                          widget.chatroom.participantNames[uid] ?? 'User';
                      final memberAvatar =
                          widget.chatroom.participantAvatars[uid] ??
                              'ai_bot_blue';
                      final isJoined = live.joinedUids.contains(uid);
                      final isMe = uid == myUid;

                      return Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF111827),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isJoined
                                ? kPrimaryColor.withValues(alpha: 0.7)
                                : Colors.white12,
                            width: isJoined ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            UserAvatar(
                              radius: 36,
                              avatarId: memberAvatar,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isMe ? "$name (You)" : name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isJoined
                                  ? (isMe && _isMuted
                                      ? "Muted"
                                      : (_rtc.hasRemoteStream || isMe
                                          ? "Voice Active"
                                          : "Connecting..."))
                                  : "Ringing...",
                              style: TextStyle(
                                color: isJoined
                                    ? kAccentOnlineColor
                                    : Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CallControlButton extends StatelessWidget {
  const _CallControlButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.isDanger = false,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final bg = isDanger
        ? kErrorColor
        : (active ? Colors.white.withValues(alpha: 0.16) : Colors.white10);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: bg,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: isDanger ? 64 : 56,
              height: isDanger ? 64 : 56,
              child: Icon(
                icon,
                color: Colors.white,
                size: isDanger ? 28 : 24,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}
