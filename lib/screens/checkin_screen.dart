import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../services/api_service.dart';
import '../services/liveness_service.dart';
import '../models/checkin_result.dart';
import '../widgets/face_overlay_painter.dart';
import '../widgets/liveness_indicator.dart';
import '../widgets/checkin_result_card.dart';

/// Main check-in screen with camera preview, face detection, and liveness.
class CheckinScreen extends StatefulWidget {
  const CheckinScreen({super.key});

  @override
  State<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends State<CheckinScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isInitialized = false;
  bool _isProcessing = false;
  bool _isSending = false;

  late FaceDetector _faceDetector;
  List<Face> _detectedFaces = [];
  Size _lastImageSize = const Size(1, 1);

  late LivenessService _livenessService;
  CheckinResult? _checkinResult;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _livenessService = context.read<LivenessService>();

    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true, // For eye open probability
        enableTracking: true,
        performanceMode: FaceDetectorMode.fast,
        minFaceSize: 0.15,
      ),
    );

    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      _cameraController?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _initializeCamera() async {
    _cameras = await availableCameras();
    if (_cameras.isEmpty) return;

    // Use front camera
    final frontCamera = _cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => _cameras.first,
    );

    _cameraController = CameraController(
      frontCamera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    await _cameraController!.initialize();

    if (!mounted) return;

    // Start image stream for face detection
    await _cameraController!.startImageStream(_processImage);

    setState(() {
      _isInitialized = true;
    });

    // Start liveness check
    _livenessService.start();
  }

  Future<void> _processImage(CameraImage cameraImage) async {
    if (_isProcessing || _isSending || _checkinResult != null) return;
    _isProcessing = true;

    try {
      final inputImage = _convertToInputImage(cameraImage);
      if (inputImage == null) {
        _isProcessing = false;
        return;
      }

      final faces = await _faceDetector.processImage(inputImage);

      if (!mounted) return;

      setState(() {
        _detectedFaces = faces;
        _lastImageSize = inputImage.metadata?.size ?? _lastImageSize;
      });

      if (faces.isEmpty) {
        _livenessService.onNoFaceDetected();
      } else {
        // Process the largest face for liveness
        final mainFace = faces.reduce((a, b) =>
            a.boundingBox.width * a.boundingBox.height >
                    b.boundingBox.width * b.boundingBox.height
                ? a
                : b);

        final passed = _livenessService.processFace(mainFace);

        if (passed && !_isSending) {
          // Liveness passed — capture and send
          _captureAndSend();
        }
      }
    } catch (e) {
      debugPrint('Error processing image: $e');
    }

    _isProcessing = false;
  }

  InputImage? _convertToInputImage(CameraImage cameraImage) {
    final camera = _cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => _cameras.first,
    );

    final sensorOrientation = camera.sensorOrientation;
    InputImageRotation? rotation;

    if (Platform.isAndroid) {
      final rotationCompensation = sensorOrientation;
      rotation = InputImageRotation.values.firstWhere(
        (r) => r.rawValue == rotationCompensation,
        orElse: () => InputImageRotation.rotation0deg,
      );
    } else {
      rotation = InputImageRotation.rotation0deg;
    }

    final format = Platform.isAndroid
        ? InputImageFormat.nv21
        : InputImageFormat.bgra8888;

    if (cameraImage.planes.isEmpty) return null;

    return InputImage.fromBytes(
      bytes: cameraImage.planes.first.bytes,
      metadata: InputImageMetadata(
        size: Size(
          cameraImage.width.toDouble(),
          cameraImage.height.toDouble(),
        ),
        rotation: rotation,
        format: format,
        bytesPerRow: cameraImage.planes.first.bytesPerRow,
      ),
    );
  }

  Future<void> _captureAndSend() async {
    if (_isSending) return;

    // Capture reference before async gap
    final apiService = context.read<ApiService>();

    setState(() {
      _isSending = true;
    });

    try {
      // Stop image stream before taking picture
      await _cameraController?.stopImageStream();

      final xFile = await _cameraController?.takePicture();
      if (xFile == null) {
        setState(() => _isSending = false);
        return;
      }

      // Copy to temp file
      final tempDir = await getTemporaryDirectory();
      final tempPath =
          '${tempDir.path}/checkin_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final file = await File(xFile.path).copy(tempPath);

      // Send to API
      final result = await apiService.checkin(file);

      if (!mounted) return;

      setState(() {
        _checkinResult = result;
        _isSending = false;
      });

      // Clean up temp file
      try {
        await file.delete();
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSending = false;
        _checkinResult = CheckinResult(
          matched: false,
          timestamp: DateTime.now().toIso8601String(),
          message: 'Lỗi kết nối: ${e.toString()}',
        );
      });
    }
  }

  void _resetCheckin() {
    setState(() {
      _checkinResult = null;
      _detectedFaces = [];
      _isSending = false;
    });
    _livenessService.reset();
    _livenessService.start();

    // Restart camera stream
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      _cameraController!.startImageStream(_processImage);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera preview
          if (_isInitialized && _cameraController != null)
            _buildCameraPreview()
          else
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    color: Color(0xFF448AFF),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Đang khởi tạo camera...',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ],
              ),
            ),

          // Top gradient overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 120,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withAlpha(179),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // App bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(26),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withAlpha(38),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.face_retouching_natural,
                        color: Color(0xFF448AFF),
                        size: 22,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'FACE CHECK-IN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bottom liveness indicator
          if (_checkinResult == null)
            Positioned(
              bottom: 100,
              left: 0,
              right: 0,
              child: Consumer<LivenessService>(
                builder: (context, liveness, _) {
                  return LivenessIndicator(
                    state: liveness.state,
                    progress: liveness.progress,
                    instruction: liveness.instruction,
                  );
                },
              ),
            ),

          // Sending indicator
          if (_isSending)
            Center(
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(204),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: Color(0xFF448AFF),
                      strokeWidth: 3,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Đang xác thực...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Result card
          if (_checkinResult != null)
            Center(
              child: CheckinResultCard(
                result: _checkinResult!,
                onDismiss: _resetCheckin,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    final controller = _cameraController!;
    final previewSize = controller.value.previewSize;

    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          child: OverflowBox(
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: previewSize?.height ?? 1,
                height: previewSize?.width ?? 1,
                child: CameraPreview(controller),
              ),
            ),
          ),
        ),
        // Face overlay
        CustomPaint(
          painter: FaceOverlayPainter(
            faces: _detectedFaces,
            imageSize: _lastImageSize,
            rotation: InputImageRotation.rotation0deg,
            isFrontCamera: true,
          ),
        ),
      ],
    );
  }
}
