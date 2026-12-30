import 'dart:async';
import 'dart:io';

import 'package:alarm/alarm.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pedometer/pedometer.dart';

import 'alarms.dart';
import 'counters.dart';
import 'moves.dart';
import 'store.dart';
import 'system_alarm.dart';
import 'theme.dart';

/// The screen that shows while the alarm rings.
/// For the main alarm you must finish your move. For the awake check you only tap.
class RingScreen extends StatefulWidget {
  const RingScreen({super.key, required this.store, required this.alarmId});

  final Store store;
  final int alarmId;

  @override
  State<RingScreen> createState() => _RingScreenState();
}

class _RingScreenState extends State<RingScreen> {
  late final Move _move = widget.store.move;
  late final int _target = widget.store.target;
  bool get _isCheck => widget.alarmId == awakeCheckId;

  CameraController? _camera;
  CameraDescription? _cameraInfo;
  PoseDetector? _pose;
  FaceDetector? _face;
  StreamSubscription<StepCount>? _steps;
  int? _firstSteps;
  bool _busy = false;

  final _bend = BendCounter(downBelow: 100, upAbove: 150);
  final _arms = ArmsUpCounter();
  final _hold = HoldTimer();
  int _progress = 0;
  String _hint = 'Getting ready...';
  bool _done = false;
  int _newStreak = 0;
  Timer? _emergencyTimer;
  int _emergencyLeft = 0;
  Timer? _keepRinging;

  @override
  void initState() {
    super.initState();
    // While this screen is open, keep the system alarm's "ring again" a
    // little ahead. If the person leaves without the move, it rings again.
    if (SystemAlarm.on) {
      SystemAlarm.ringScreen(open: true);
      SystemAlarm.log('ring screen id=${widget.alarmId} move=${_move.name}');
      SystemAlarm.pushBack(widget.alarmId);
      _keepRinging = Timer.periodic(const Duration(seconds: 60), (_) {
        if (!_done) SystemAlarm.pushBack(widget.alarmId);
      });
    }
    if (!_isCheck) _start();
  }

  Future<void> _start() async {
    // The app closed by mistake on this screen last time: skip the camera,
    // so the hold button always works to stop the alarm.
    if (SystemAlarm.lastRingCrashed) {
      SystemAlarm.log('safe mode: camera skipped after last crash');
      setState(
        () => _hint =
            'The camera had a problem last time. Hold the button below to stop.',
      );
      return;
    }
    if (_move == Move.walk) {
      setState(() => _hint = 'Get up and walk around');
      _steps = Pedometer.stepCountStream.listen(
        (e) {
          _firstSteps ??= e.steps;
          _setProgress(e.steps - _firstSteps!);
        },
        onError: (_) => setState(
          () => _hint = 'Step counter not working. Hold the button below.',
        ),
      );
      return;
    }
    try {
      // Opened from the lock screen, the app may not be fully open yet.
      // Start the camera only once it is.
      await _waitUntilOpen();
      if (!mounted || _done) return;
      SystemAlarm.log('camera: finding cameras');
      final cams = await availableCameras();
      SystemAlarm.log('camera: ${cams.length} found');
      _cameraInfo = cams.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cams.first,
      );
      final c = CameraController(
        _cameraInfo!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await c.initialize();
      SystemAlarm.log('camera: ready');
      if (_move.usesFace) {
        _face = FaceDetector(
          options: FaceDetectorOptions(enableClassification: true),
        );
      } else {
        _pose = PoseDetector(
          options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
        );
      }
      await c.startImageStream(_onFrame);
      SystemAlarm.log('camera: stream started');
      if (!mounted) return;
      setState(() {
        _camera = c;
        _hint = _move.howTo;
      });
    } catch (e) {
      SystemAlarm.log('camera error: $e');
      if (mounted) {
        setState(
          () => _hint = 'Camera not working. Hold the button below to stop.',
        );
      }
    }
  }

  int _frames = 0;

  Future<void> _waitUntilOpen() async {
    for (var i = 0; i < 100; i++) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    SystemAlarm.log(
      'app state before camera: ${WidgetsBinding.instance.lifecycleState}',
    );
    await Future<void>.delayed(const Duration(milliseconds: 800));
  }

  Future<void> _onFrame(CameraImage image) async {
    if (_busy || _done) return;
    _busy = true;
    _frames++;
    if (_frames == 1 || _frames == 30) {
      SystemAlarm.log('camera: frame $_frames ${image.width}x${image.height}');
    }
    try {
      final input = _toInputImage(image);
      if (input == null) {
        if (_frames == 1) SystemAlarm.log('camera: frame not readable');
        return;
      }
      if (_face != null) {
        final faces = await _face!.processImage(input);
        if (_frames == 1) SystemAlarm.log('face: first result ${faces.length}');
        final smiling =
            faces.isNotEmpty && (faces.first.smilingProbability ?? 0) > 0.7;
        _hold.add(smiling, DateTime.now());
        _hint = faces.isEmpty
            ? 'Show your face'
            : (smiling ? 'Keep smiling!' : 'Big smile!');
        _setProgress(_hold.seconds);
      } else if (_pose != null) {
        final poses = await _pose!.processImage(input);
        if (_frames == 1) SystemAlarm.log('pose: first result ${poses.length}');
        if (poses.isEmpty) {
          setState(() => _hint = 'Step back so the camera sees you');
          return;
        }
        _countPose(poses.first);
      }
    } catch (e) {
      // Skip a bad frame.
      if (_frames < 3) SystemAlarm.log('frame error: $e');
    } finally {
      _busy = false;
    }
  }

  P? _pt(Pose pose, PoseLandmarkType t) {
    final l = pose.landmarks[t];
    if (l == null || l.likelihood < 0.5) return null;
    return P(l.x, l.y);
  }

  /// Angle at the joint [mid], or null if the camera can't see all 3 points.
  double? _angle(
    Pose pose,
    PoseLandmarkType a,
    PoseLandmarkType mid,
    PoseLandmarkType b,
  ) {
    final pa = _pt(pose, a), pm = _pt(pose, mid), pb = _pt(pose, b);
    if (pa == null || pm == null || pb == null) return null;
    return angleAt(pm, pa, pb);
  }

  double? _bestOf(double? left, double? right) => left ?? right;

  void _countPose(Pose pose) {
    switch (_move) {
      case Move.armsUp:
      case Move.stretch:
        final l = _angle(
          pose,
          PoseLandmarkType.leftHip,
          PoseLandmarkType.leftShoulder,
          PoseLandmarkType.leftWrist,
        );
        final r = _angle(
          pose,
          PoseLandmarkType.rightHip,
          PoseLandmarkType.rightShoulder,
          PoseLandmarkType.rightWrist,
        );
        if (l == null || r == null) {
          setState(() => _hint = 'Show your upper body and both arms');
          return;
        }
        if (_move == Move.armsUp) {
          _arms.add(l, r);
          _hint = _arms.isUp ? 'Now bring them down' : 'Arms up high!';
          _setProgress(_arms.count);
        } else {
          final up = l > 140 && r > 140;
          _hold.add(up, DateTime.now());
          _hint = up ? 'Hold it!' : 'Reach both arms up high';
          _setProgress(_hold.seconds);
        }
      case Move.wallPushUps:
      case Move.pushUps:
        final a = _bestOf(
          _angle(
            pose,
            PoseLandmarkType.leftShoulder,
            PoseLandmarkType.leftElbow,
            PoseLandmarkType.leftWrist,
          ),
          _angle(
            pose,
            PoseLandmarkType.rightShoulder,
            PoseLandmarkType.rightElbow,
            PoseLandmarkType.rightWrist,
          ),
        );
        if (a == null) {
          setState(() => _hint = 'Turn sideways so the camera sees your arm');
          return;
        }
        _bend.add(a);
        _hint = _bend.isDown ? 'Now push back!' : 'Bend your arms';
        _setProgress(_bend.count);
      case Move.squats:
        final a = _bestOf(
          _angle(
            pose,
            PoseLandmarkType.leftHip,
            PoseLandmarkType.leftKnee,
            PoseLandmarkType.leftAnkle,
          ),
          _angle(
            pose,
            PoseLandmarkType.rightHip,
            PoseLandmarkType.rightKnee,
            PoseLandmarkType.rightAnkle,
          ),
        );
        if (a == null) {
          setState(() => _hint = 'Step back so the camera sees your legs');
          return;
        }
        _bend.add(a);
        _hint = _bend.isDown ? 'Now stand up!' : 'Squat down';
        _setProgress(_bend.count);
      case Move.smile:
      case Move.walk:
        break;
    }
  }

  static const _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  /// Turns a camera frame into the picture format ML Kit reads.
  /// This follows the steps in the google_mlkit_commons guide.
  InputImage? _toInputImage(CameraImage image) {
    final cam = _cameraInfo, c = _camera;
    if (cam == null || c == null) return null;
    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(cam.sensorOrientation);
    } else {
      var comp = _orientations[c.value.deviceOrientation];
      if (comp == null) return null;
      comp = cam.lensDirection == CameraLensDirection.front
          ? (cam.sensorOrientation + comp) % 360
          : (cam.sensorOrientation - comp + 360) % 360;
      rotation = InputImageRotationValue.fromRawValue(comp);
    }
    if (rotation == null) return null;
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null ||
        (Platform.isAndroid && format != InputImageFormat.nv21) ||
        (Platform.isIOS && format != InputImageFormat.bgra8888)) {
      return null;
    }
    if (image.planes.length != 1) return null;
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  void _setProgress(int value) {
    if (!mounted || _done) return;
    setState(() => _progress = value.clamp(0, _target));
    if (value >= _target) _win();
  }

  Future<void> _win() async {
    if (_done) return;
    _done = true;
    HapticFeedback.heavyImpact();
    _keepRinging?.cancel();
    SystemAlarm.log('move done');
    await _stopSensors();
    await alarmFinished(mainAlarmId);
    final s = await widget.store.recordWin(DateTime.now());
    await scheduleMainAlarm(widget.store); // tomorrow
    if (widget.store.pro) await scheduleAwakeCheck(); // a Pro feature
    if (mounted) setState(() => _newStreak = s);
    unawaited(_maybeAskRating());
  }

  /// After the third morning won, ask once for an App Store rating.
  Future<void> _maybeAskRating() async {
    final store = widget.store;
    if (store.askedRating || store.winDays.length < 3) return;
    try {
      await store.setAskedRating();
      await Future<void>.delayed(const Duration(seconds: 2));
      final review = InAppReview.instance;
      if (await review.isAvailable()) await review.requestReview();
    } catch (_) {
      // A rating prompt is never worth an error on the wake-up screen.
    }
  }

  Future<void> _stopSensors() async {
    await _steps?.cancel();
    _steps = null;
    final c = _camera;
    _camera = null;
    if (c != null) {
      if (c.value.isStreamingImages) await c.stopImageStream();
      await c.dispose();
    }
    await _pose?.close();
    await _face?.close();
    _pose = null;
    _face = null;
  }

  /// Safety exit: hold for 10 seconds to stop the alarm without the move.
  void _emergencyDown() {
    setState(() => _emergencyLeft = 10);
    _emergencyTimer = Timer.periodic(const Duration(seconds: 1), (t) async {
      setState(() => _emergencyLeft--);
      if (_emergencyLeft <= 0) {
        t.cancel();
        _done = true;
        _keepRinging?.cancel();
        await _stopSensors();
        await alarmFinished(widget.alarmId);
        await scheduleMainAlarm(widget.store);
        if (mounted) Navigator.of(context).pop();
      }
    });
  }

  void _emergencyUp() {
    _emergencyTimer?.cancel();
    if (mounted && !_done) setState(() => _emergencyLeft = 0);
  }

  Future<void> _imAwake() async {
    _done = true;
    _keepRinging?.cancel();
    await alarmFinished(awakeCheckId);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _emergencyTimer?.cancel();
    _keepRinging?.cancel();
    if (SystemAlarm.on) SystemAlarm.ringScreen(open: false);
    _stopSensors();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _done,
      child: Scaffold(
        body: SafeArea(
          child: _isCheck ? _checkView() : (_done ? _doneView() : _moveView()),
        ),
      ),
    );
  }

  Widget _checkView() => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Mascot(size: 160),
        const SizedBox(height: 20),
        const Text(
          'Are you awake?',
          style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          'Tap below to show you are still up.',
          style: TextStyle(color: WB.muted),
        ),
        const SizedBox(height: 32),
        GradientButton(label: "I'm awake", onTap: _imAwake),
      ],
    ),
  );

  Widget _doneView() => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Good morning!',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: WB.muted,
          ),
        ),
        const SizedBox(height: 16),
        const Mascot(size: 180),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_fire_department, size: 44, color: WB.orange),
            ShaderMask(
              shaderCallback: (r) => WB.gradient.createShader(r),
              child: Text(
                '$_newStreak',
                style: const TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const Text(
          'day streak',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'I will check on you in 5 minutes.',
          textAlign: TextAlign.center,
          style: TextStyle(color: WB.muted),
        ),
        const SizedBox(height: 32),
        GradientButton(label: 'Done', onTap: () => Navigator.of(context).pop()),
      ],
    ),
  );

  Widget _moveView() {
    final c = _camera;
    return Column(
      children: [
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rise and shine!',
                      style: TextStyle(color: WB.muted, fontSize: 15),
                    ),
                    Text(
                      _move.label,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Mascot(size: 54),
            ],
          ),
        ),
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 170,
              height: 170,
              child: CircularProgressIndicator(
                value: _target == 0 ? 0 : _progress / _target,
                strokeWidth: 10,
                color: WB.orange,
                backgroundColor: WB.line,
              ),
            ),
            Text(
              '$_progress / $_target',
              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          _hint,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: c != null && c.value.isInitialized
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: CameraPreview(c),
                  ),
                )
              : Center(
                  child: Icon(Icons.directions_walk, size: 96, color: WB.line),
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: GestureDetector(
            onTapDown: (_) => _emergencyDown(),
            onTapUp: (_) => _emergencyUp(),
            onTapCancel: _emergencyUp,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: WB.card,
                border: Border.all(color: WB.line),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Text(
                _emergencyLeft > 0
                    ? 'Keep holding... $_emergencyLeft'
                    : 'Emergency stop: hold 10 seconds',
                style: TextStyle(color: WB.muted),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
