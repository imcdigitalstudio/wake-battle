import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

/// Runs Google's face and pose checks on a camera-sized picture, the same
/// way the ring screen does, then waits so their background logging runs.
/// The test phone has no camera, so this stands in for the camera frames.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  InputImage frame(int i) {
    const w = 480, h = 640;
    final bytes = Uint8List(w * h * 4);
    for (var p = 0; p < w * h; p++) {
      final v = (p * 7 + i * 13) % 255;
      bytes[p * 4] = v;
      bytes[p * 4 + 1] = (v + 40) % 255;
      bytes[p * 4 + 2] = (v + 80) % 255;
      bytes[p * 4 + 3] = 255;
    }
    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: const Size(480, 640),
        rotation: InputImageRotation.rotation270deg,
        format: InputImageFormat.bgra8888,
        bytesPerRow: w * 4,
      ),
    );
  }

  testWidgets('ml kit face and pose', (t) async {
    final face = FaceDetector(
      options: FaceDetectorOptions(enableClassification: true),
    );
    for (var i = 0; i < 40; i++) {
      final faces = await face.processImage(frame(i));
      if (i == 0) print('MLKIT: face frame 0 -> ${faces.length} faces');
    }
    await face.close();
    print('MLKIT: face 40 frames done');

    final pose = PoseDetector(
      options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
    );
    for (var i = 0; i < 40; i++) {
      final poses = await pose.processImage(frame(i));
      if (i == 0) print('MLKIT: pose frame 0 -> ${poses.length} poses');
    }
    await pose.close();
    print('MLKIT: pose 40 frames done');

    // Google's logging writes in the background after a while.
    for (var s = 0; s < 45; s++) {
      await t.pump(const Duration(seconds: 1));
    }
    print('MLKIT: ALL DONE, no crash');
  });
}
