import 'package:video_player/video_player.dart';

import 'media_controller_io.dart'
  if (dart.library.js_interop) 'media_controller_web.dart' as platform;

Future<VideoPlayerController> createLocalVideoController({String? path, List<int>? bytes}) =>
    platform.createLocalVideoController(path: path, bytes: bytes);
