import 'dart:io';
import 'package:video_player/video_player.dart';
Future<VideoPlayerController> createLocalVideoController({String? path, List<int>? bytes}) async { if(path==null||path.isEmpty) throw ArgumentError('A local media path is required.'); final c=VideoPlayerController.file(File(path)); await c.initialize(); return c; }
