import 'dart:io';
import 'package:video_player/video_player.dart';

Future<VideoPlayerController> createLocalVideoController({String? path, List<int>? bytes}) async {
  if (path == null) throw ArgumentError('A local file path is required on this platform.');
  final c = VideoPlayerController.file(File(path));
  await c.initialize();
  return c;
}
