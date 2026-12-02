import 'pose_source.dart';
import 'pose_source_demo.dart'
    if (dart.library.io) 'pose_source_mediapipe.dart'
    as implementation;

PoseSource createPoseSource() => implementation.createPoseSource();
