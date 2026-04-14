import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../config.dart';

/// Liveness detection states.
enum LivenessState {
  idle,
  detectingFace,
  waitingForBlink,
  blinkDetected,
  waitingForHeadTurn,
  headTurnDetected,
  passed,
  failed,
}

/// Service that manages liveness detection via ML Kit face features.
class LivenessService extends ChangeNotifier {
  LivenessState _state = LivenessState.idle;
  String _instruction = '';
  double _progress = 0.0;
  bool _enabled = true;

  // Blink tracking
  bool _eyesWereOpen = false;
  bool _blinkCompleted = false;

  // Head turn tracking
  bool _headWasCentered = false;
  bool _headTurnCompleted = false;

  LivenessState get state => _state;
  String get instruction => _instruction;
  double get progress => _progress;
  bool get enabled => _enabled;
  bool get isPassed => _state == LivenessState.passed;

  void setEnabled(bool value) {
    _enabled = value;
    notifyListeners();
  }

  /// Reset the liveness check to start fresh.
  void reset() {
    _state = LivenessState.idle;
    _instruction = '';
    _progress = 0.0;
    _eyesWereOpen = false;
    _blinkCompleted = false;
    _headWasCentered = false;
    _headTurnCompleted = false;
    notifyListeners();
  }

  /// Start the liveness detection sequence.
  void start() {
    if (!_enabled) {
      _state = LivenessState.passed;
      _progress = 1.0;
      _instruction = 'Liveness check disabled';
      notifyListeners();
      return;
    }
    _state = LivenessState.detectingFace;
    _instruction = 'Đưa khuôn mặt vào khung hình';
    _progress = 0.0;
    notifyListeners();
  }

  /// Process a detected face through the liveness check pipeline.
  /// Returns true when liveness check is passed.
  bool processFace(Face face) {
    if (_state == LivenessState.passed || _state == LivenessState.failed) {
      return _state == LivenessState.passed;
    }

    if (!_enabled) {
      _state = LivenessState.passed;
      _progress = 1.0;
      notifyListeners();
      return true;
    }

    switch (_state) {
      case LivenessState.idle:
        start();
        return false;

      case LivenessState.detectingFace:
        // Face detected — move to blink check
        _state = LivenessState.waitingForBlink;
        _instruction = 'Phát hiện khuôn mặt! Hãy chớp mắt';
        _progress = 0.25;
        notifyListeners();
        return false;

      case LivenessState.waitingForBlink:
        return _checkBlink(face);

      case LivenessState.blinkDetected:
        _state = LivenessState.waitingForHeadTurn;
        _instruction = 'Tốt lắm! Bây giờ quay đầu sang trái hoặc phải';
        _progress = 0.6;
        notifyListeners();
        return false;

      case LivenessState.waitingForHeadTurn:
        return _checkHeadTurn(face);

      case LivenessState.headTurnDetected:
        _state = LivenessState.passed;
        _instruction = 'Xác minh thành công! Đang chụp ảnh...';
        _progress = 1.0;
        notifyListeners();
        return true;

      case LivenessState.passed:
        return true;

      case LivenessState.failed:
        return false;
    }
  }

  /// Handle when no face is detected.
  void onNoFaceDetected() {
    if (_state != LivenessState.idle &&
        _state != LivenessState.passed &&
        _state != LivenessState.failed) {
      _state = LivenessState.detectingFace;
      _instruction = 'Đưa khuôn mặt vào khung hình';
      _progress = 0.0;
      // Reset intermediate states
      _eyesWereOpen = false;
      _blinkCompleted = false;
      _headWasCentered = false;
      _headTurnCompleted = false;
      notifyListeners();
    }
  }

  bool _checkBlink(Face face) {
    final leftEye = face.leftEyeOpenProbability ?? 1.0;
    final rightEye = face.rightEyeOpenProbability ?? 1.0;
    final avgEyeOpen = (leftEye + rightEye) / 2.0;

    if (avgEyeOpen > AppConfig.eyeOpenThreshold) {
      _eyesWereOpen = true;
    }

    if (_eyesWereOpen && avgEyeOpen < AppConfig.eyeClosedThreshold) {
      _blinkCompleted = true;
    }

    if (_blinkCompleted && avgEyeOpen > AppConfig.eyeOpenThreshold) {
      // Full blink cycle detected
      _state = LivenessState.blinkDetected;
      _instruction = 'Chớp mắt thành công!';
      _progress = 0.5;
      notifyListeners();
    }

    return false;
  }

  bool _checkHeadTurn(Face face) {
    final headY = face.headEulerAngleY ?? 0.0;

    if (headY.abs() < 10.0) {
      _headWasCentered = true;
    }

    if (_headWasCentered && headY.abs() > AppConfig.headTurnAngleThreshold) {
      _headTurnCompleted = true;
    }

    if (_headTurnCompleted && headY.abs() < 10.0) {
      // Head returned to center after turning
      _state = LivenessState.headTurnDetected;
      _instruction = 'Quay đầu thành công!';
      _progress = 0.85;
      notifyListeners();
    }

    return false;
  }
}
