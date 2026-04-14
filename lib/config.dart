/// App configuration constants.
class AppConfig {
  // API Settings
  static const String defaultApiBaseUrl = 'http://10.0.2.2:8000';

  // Liveness Detection Thresholds
  static const double eyeOpenThreshold = 0.3;
  static const double eyeClosedThreshold = 0.1;
  static const double headTurnAngleThreshold = 25.0;

  // Liveness timing
  static const int blinkDetectionTimeoutMs = 8000;
  static const int headTurnDetectionTimeoutMs = 8000;

  // Face detection
  static const double minFaceSize = 0.15;
}
