import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class WebRtcCallService {
  WebRtcCallService({
    required this.callId,
    required this.isCaller,
    required this.isVideo,
    this.onStateChanged,
  });

  final String callId;
  final bool isCaller;
  final bool isVideo;
  final VoidCallback? onStateChanged;

  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _roomSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _candidatesSub;

  final List<RTCIceCandidate> _pendingRemoteCandidates = [];
  bool _remoteDescriptionSet = false;
  bool _answerCreated = false;
  bool _disposed = false;

  bool hasLocalVideo = false;
  bool hasRemoteStream = false;
  String connectionStatus = 'Initializing media...';
  String? errorMessage;

  static const Map<String, dynamic> _iceConfig = {
    'iceServers': [
      {
        'urls': [
          'stun:stun.l.google.com:19302',
          'stun:stun1.l.google.com:19302',
          'stun:stun2.l.google.com:19302',
        ],
      },
    ],
  };

  void _notify() {
    if (!_disposed) {
      onStateChanged?.call();
    }
  }

  Future<void> start() async {
    try {
      await localRenderer.initialize();
      await remoteRenderer.initialize();

      await _openUserMedia();
      if (_disposed) return;

      _peerConnection = await createPeerConnection(_iceConfig);
      if (_disposed) return;

      // Attach local audio & video tracks
      final local = _localStream;
      if (local != null) {
        for (final track in local.getTracks()) {
          await _peerConnection!.addTrack(track, local);
        }
      }

      // Listen for remote tracks
      _peerConnection!.onTrack = (RTCTrackEvent event) async {
        if (_disposed) return;
        if (event.streams.isNotEmpty) {
          _remoteStream = event.streams.first;
          remoteRenderer.srcObject = _remoteStream;
        } else {
          _remoteStream ??= await createLocalMediaStream('remote_$callId');
          _remoteStream!.addTrack(event.track);
          remoteRenderer.srcObject = _remoteStream;
        }
        hasRemoteStream = true;
        connectionStatus = 'Connected';
        _notify();
      };

      _peerConnection!.onIceConnectionState = (RTCIceConnectionState state) {
        if (_disposed) return;
        if (state == RTCIceConnectionState.RTCIceConnectionStateConnected ||
            state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
          connectionStatus = 'Connected';
          _notify();
        } else if (state ==
            RTCIceConnectionState.RTCIceConnectionStateDisconnected) {
          connectionStatus = 'Reconnecting...';
          _notify();
        }
      };

      final roomRef = FirebaseFirestore.instance.collection('calls').doc(callId);
      final localCandidatesCol = roomRef.collection(
        isCaller ? 'callerCandidates' : 'calleeCandidates',
      );
      final remoteCandidatesCol = roomRef.collection(
        isCaller ? 'calleeCandidates' : 'callerCandidates',
      );

      _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
        if (_disposed || candidate.candidate == null) return;
        localCandidatesCol.add(candidate.toMap());
      };

      if (isCaller) {
        connectionStatus = 'Calling...';
        _notify();

        final offer = await _peerConnection!.createOffer({
          'offerToReceiveAudio': true,
          'offerToReceiveVideo': isVideo,
        });
        await _peerConnection!.setLocalDescription(offer);
        await roomRef.set({
          'offer': {'sdp': offer.sdp, 'type': offer.type},
        }, SetOptions(merge: true));

        _roomSub = roomRef.snapshots().listen((snapshot) async {
          if (_disposed) return;
          final data = snapshot.data();
          if (data == null || _remoteDescriptionSet) return;
          final answer = data['answer'] as Map<String, dynamic>?;
          if (answer != null) {
            final sdp = answer['sdp'] as String?;
            final type = answer['type'] as String?;
            if (sdp != null && type != null) {
              _remoteDescriptionSet = true;
              await _peerConnection!.setRemoteDescription(
                RTCSessionDescription(sdp, type),
              );
              await _flushPendingCandidates();
              connectionStatus = 'Connecting media...';
              _notify();
            }
          }
        });
      } else {
        connectionStatus = 'Joining call...';
        _notify();

        _roomSub = roomRef.snapshots().listen((snapshot) async {
          if (_disposed || _answerCreated) return;
          final data = snapshot.data();
          if (data == null) return;
          final offer = data['offer'] as Map<String, dynamic>?;
          if (offer != null) {
            final sdp = offer['sdp'] as String?;
            final type = offer['type'] as String?;
            if (sdp != null && type != null) {
              _answerCreated = true;
              _remoteDescriptionSet = true;
              await _peerConnection!.setRemoteDescription(
                RTCSessionDescription(sdp, type),
              );
              await _flushPendingCandidates();

              final answer = await _peerConnection!.createAnswer({
                'offerToReceiveAudio': true,
                'offerToReceiveVideo': isVideo,
              });
              await _peerConnection!.setLocalDescription(answer);
              await roomRef.set({
                'answer': {'sdp': answer.sdp, 'type': answer.type},
              }, SetOptions(merge: true));
              connectionStatus = 'Connecting media...';
              _notify();
            }
          }
        });
      }

      _candidatesSub = remoteCandidatesCol.snapshots().listen((snapshot) async {
        if (_disposed) return;
        for (final change in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added) continue;
          final data = change.doc.data();
          if (data == null) continue;
          final candidate = RTCIceCandidate(
            data['candidate'] as String?,
            data['sdpMid'] as String?,
            (data['sdpMLineIndex'] as num?)?.toInt(),
          );
          if (_remoteDescriptionSet) {
            try {
              await _peerConnection?.addCandidate(candidate);
            } catch (_) {}
          } else {
            _pendingRemoteCandidates.add(candidate);
          }
        }
      });
    } catch (e) {
      errorMessage = 'Could not start call media: $e';
      connectionStatus = 'Media unavailable';
      _notify();
    }
  }

  Future<void> _openUserMedia() async {
    final constraints = <String, dynamic>{
      'audio': {
        'echoCancellation': true,
        'noiseSuppression': true,
        'autoGainControl': true,
      },
      'video': isVideo
          ? {
              'facingMode': 'user',
              'width': {'ideal': 640},
              'height': {'ideal': 480},
            }
          : false,
    };

    try {
      _localStream = await navigator.mediaDevices.getUserMedia(constraints);
      hasLocalVideo = isVideo && _localStream!.getVideoTracks().isNotEmpty;
      localRenderer.srcObject = _localStream;
    } catch (e) {
      // Fallback to audio-only if camera permission/hardware fails
      if (isVideo) {
        try {
          _localStream = await navigator.mediaDevices.getUserMedia({
            'audio': true,
            'video': false,
          });
          hasLocalVideo = false;
          localRenderer.srcObject = _localStream;
          errorMessage = 'Camera unavailable — continuing with audio only.';
        } catch (audioErr) {
          errorMessage = 'Allow microphone/camera access in your browser.';
          debugPrint('WebRTC getUserMedia failed: $audioErr');
        }
      } else {
        errorMessage = 'Allow microphone access in your browser to talk.';
        debugPrint('WebRTC getUserMedia failed: $e');
      }
    }
    _notify();
  }

  Future<void> _flushPendingCandidates() async {
    for (final c in _pendingRemoteCandidates) {
      try {
        await _peerConnection?.addCandidate(c);
      } catch (_) {}
    }
    _pendingRemoteCandidates.clear();
  }

  void setMuted(bool muted) {
    final tracks = _localStream?.getAudioTracks() ?? const [];
    for (final track in tracks) {
      track.enabled = !muted;
    }
  }

  void setCameraEnabled(bool enabled) {
    final tracks = _localStream?.getVideoTracks() ?? const [];
    for (final track in tracks) {
      track.enabled = enabled;
    }
    hasLocalVideo = enabled && tracks.isNotEmpty;
    _notify();
  }

  Future<void> switchCamera() async {
    final tracks = _localStream?.getVideoTracks() ?? const [];
    if (tracks.isEmpty) return;
    try {
      await Helper.switchCamera(tracks.first);
    } catch (_) {}
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _roomSub?.cancel();
    await _candidatesSub?.cancel();
    try {
      for (final track in _localStream?.getTracks() ?? const <MediaStreamTrack>[]) {
        await track.stop();
      }
      await _localStream?.dispose();
    } catch (_) {}
    try {
      await _peerConnection?.close();
      await _peerConnection?.dispose();
    } catch (_) {}
    localRenderer.srcObject = null;
    remoteRenderer.srcObject = null;
    await localRenderer.dispose();
    await remoteRenderer.dispose();
  }
}
