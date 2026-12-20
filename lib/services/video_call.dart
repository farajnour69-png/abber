import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

// ===================================================================
// جلسة الفيديو الحقيقية: WebRTC بين جوالين، والتنظيم (signaling) عن طريق
// Firestore (الخطة المجانية، بلا سيرفر):
//
// bookings/{id}/calls/{sid}                    offer (الأخصائي) و answer (ولي الأمر)
// bookings/{id}/calls/{sid}/candidates/{cid}   مسارات الاتصال (ICE) من الطرفين
//
// الأخصائي دايمًا هو اللي بيبلّش (offer). ولي الأمر بيستنى العرض وبيرد (answer).
// إذا الأخصائي دخل من جديد بيعمل عرض جديد، وولي الأمر بيرد عليه من جديد.
// الصوت والصورة بيروحوا مباشرة بين الجوالين (مش عن طريق Firestore)، وما في تسجيل.
// خوادم STUN من جوجل (مجانية). بعض الشبكات المقفلة بتحتاج TURN (مدفوع) — لاحقًا.
// ===================================================================

const _iceServers = {
  'iceServers': [
    {
      'urls': ['stun:stun.l.google.com:19302', 'stun:stun1.l.google.com:19302'],
    },
  ],
};

/// [elsewhere]: جهاز تاني بنفس حساب ولي الأمر رد على المكالمة قبلنا
/// (أول جهاز بيرد هو اللي بيمسكها، والقواعد بتمنع رد تاني).
enum CallState { connecting, waiting, connected, failed, ended, elsewhere }

class VideoCall {
  VideoCall({required this.bookingId, required this.sessionId, required this.isTherapist});

  final String bookingId, sessionId;

  /// الأخصائي بيعمل العرض، وولي الأمر بيرد
  final bool isTherapist;

  final localRenderer = RTCVideoRenderer();
  final remoteRenderer = RTCVideoRenderer();
  final state = ValueNotifier<CallState>(CallState.connecting);

  /// الطرف التاني شغّل كاميرته (في صورة جاية)
  final remoteVideo = ValueNotifier<bool>(false);

  RTCPeerConnection? _pc;
  MediaStream? _local;
  final _subs = <StreamSubscription<Object?>>[];
  String? _answeredOffer;
  bool _closed = false;

  /// ولي الأمر: مسارات الاتصال بتستنى لحد ما ينقبل ردّنا (ما منبعتها إذا
  /// جهاز تاني مسك المكالمة)
  bool _answerAccepted = false;
  final _pendingCandidates = <RTCIceCandidate>[];

  DocumentReference<Map<String, dynamic>> get _call =>
      FirebaseFirestore.instance.collection('bookings').doc(bookingId).collection('calls').doc(sessionId);

  String get _me => isTherapist ? 'therapist' : 'guardian';

  /// بيفتح الكاميرا والميكروفون وبيبلّش الاتصال
  Future<void> start({bool mic = true, bool cam = true}) async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();
    try {
      _local = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': {'facingMode': 'user', 'width': 640, 'height': 480},
      });
    } catch (_) {
      // ما في إذن للكاميرا/الميكروفون
      state.value = CallState.failed;
      return;
    }
    localRenderer.srcObject = _local;
    setMic(mic);
    setCam(cam);
    if (isTherapist) {
      await _offer();
    } else {
      state.value = CallState.waiting;
      _subs.add(_call.snapshots().listen(_onCallDoc, onError: (_) => state.value = CallState.failed));
    }
  }

  Future<RTCPeerConnection> _newPeer() async {
    await _pc?.close();
    final pc = await createPeerConnection(_iceServers);
    for (final t in _local?.getTracks() ?? const <MediaStreamTrack>[]) {
      await pc.addTrack(t, _local!);
    }
    pc.onTrack = (e) {
      if (e.streams.isNotEmpty) {
        remoteRenderer.srcObject = e.streams.first;
        remoteVideo.value = e.track.kind == 'video' || remoteVideo.value;
      }
    };
    _answerAccepted = false;
    _pendingCandidates.clear();
    pc.onIceCandidate = (c) {
      if (c.candidate == null || _closed || pc != _pc) return;
      if (!isTherapist && !_answerAccepted) {
        _pendingCandidates.add(c);
        return;
      }
      _sendCandidate(c);
    };
    pc.onConnectionState = (s) {
      if (_closed) return;
      switch (s) {
        case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
          state.value = CallState.connected;
        case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
          state.value = CallState.failed;
        case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
          state.value = isTherapist ? CallState.connecting : CallState.waiting;
        default:
          break;
      }
    };
    _pc = pc;
    return pc;
  }

  /// الأخصائي: عرض جديد (وبيمسح الرد القديم)
  Future<void> _offer() async {
    final pc = await _newPeer();
    final offer = await pc.createOffer({'offerToReceiveAudio': true, 'offerToReceiveVideo': true});
    await pc.setLocalDescription(offer);
    await _call.set({
      'offer': {'type': offer.type, 'sdp': offer.sdp},
      'offerAt': FieldValue.serverTimestamp(),
      'answer': null,
    });
    state.value = CallState.waiting;
    _subs.add(_call.snapshots().listen((s) async {
      final a = s.data()?['answer'];
      if (a is Map && (await pc.getRemoteDescription()) == null) {
        await pc.setRemoteDescription(RTCSessionDescription(a['sdp'] as String?, a['type'] as String?));
      }
    }, onError: (_) => state.value = CallState.failed));
    _listenCandidates(pc);
  }

  void _sendCandidate(RTCIceCandidate c) {
    _call.collection('candidates').add({
      'from': _me,
      'candidate': c.candidate,
      'sdpMid': c.sdpMid,
      'sdpMLineIndex': c.sdpMLineIndex,
      'at': FieldValue.serverTimestamp(),
    }).ignore();
  }

  /// جهاز تاني مسك المكالمة: بنسكّر اتصالنا وبنستنى عرض جديد من الأخصائي
  Future<void> _yield() async {
    final pc = _pc;
    _pc = null;
    _pendingCandidates.clear();
    await pc?.close();
    if (!_closed) state.value = CallState.elsewhere;
  }

  /// ولي الأمر: وصل عرض (جديد) من الأخصائي ← بنرد عليه، إلا إذا جهاز تاني رد قبلنا
  Future<void> _onCallDoc(DocumentSnapshot<Map<String, dynamic>> s) async {
    final d = s.data();
    final o = d?['offer'];
    if (o is! Map || _closed) return;
    final sdp = o['sdp'] as String?;
    if (sdp == null || sdp == _answeredOffer) return;
    if (d?['answer'] != null) {
      // في رد على هالعرض ومش منّا ← المكالمة مفتوحة على جهاز تاني
      await _yield();
      return;
    }
    _answeredOffer = sdp;
    if (state.value == CallState.elsewhere) state.value = CallState.waiting;
    final pc = await _newPeer();
    await pc.setRemoteDescription(RTCSessionDescription(sdp, o['type'] as String?));
    final answer = await pc.createAnswer();
    await pc.setLocalDescription(answer);
    try {
      await _call.update({
        'answer': {'type': answer.type, 'sdp': answer.sdp},
        'answerAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (pc != _pc) return;
      // القواعد رفضت: جهاز تاني رد بنفس اللحظة
      if (e.code == 'permission-denied') {
        await _yield();
      } else {
        state.value = CallState.failed;
      }
      return;
    }
    if (pc != _pc || _closed) return;
    _answerAccepted = true;
    for (final c in _pendingCandidates) {
      _sendCandidate(c);
    }
    _pendingCandidates.clear();
    _listenCandidates(pc);
  }

  void _listenCandidates(RTCPeerConnection pc) {
    final other = isTherapist ? 'guardian' : 'therapist';
    _subs.add(_call.collection('candidates').where('from', isEqualTo: other).snapshots().listen((q) {
      for (final ch in q.docChanges) {
        if (ch.type != DocumentChangeType.added || pc != _pc) continue;
        final d = ch.doc.data();
        if (d == null) continue;
        pc
            .addCandidate(RTCIceCandidate(
                d['candidate'] as String?, d['sdpMid'] as String?, (d['sdpMLineIndex'] as num?)?.toInt()))
            .catchError((_) {});
      }
    }, onError: (_) {}));
  }

  void setMic(bool on) {
    for (final t in _local?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = on;
    }
  }

  void setCam(bool on) {
    for (final t in _local?.getVideoTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = on;
    }
  }

  Future<void> switchCamera() async {
    final v = _local?.getVideoTracks();
    if (v != null && v.isNotEmpty) await Helper.switchCamera(v.first);
  }

  /// إنهاء: بيسكّر الكاميرا والاتصال. الأخصائي بيمسح مستند المكالمة.
  Future<void> hangUp() async {
    if (_closed) return;
    _closed = true;
    state.value = CallState.ended;
    for (final s in _subs) {
      await s.cancel();
    }
    for (final t in _local?.getTracks() ?? const <MediaStreamTrack>[]) {
      await t.stop();
    }
    await _local?.dispose();
    await _pc?.close();
    localRenderer.srcObject = null;
    remoteRenderer.srcObject = null;
    await localRenderer.dispose();
    await remoteRenderer.dispose();
    if (isTherapist) {
      try {
        final cands = await _call.collection('candidates').get();
        for (final d in cands.docs) {
          await d.reference.delete();
        }
        await _call.delete();
      } on FirebaseException {
        // بيضل لحد المكالمة الجاية (عرض جديد بيحل محله)
      }
    }
  }
}
