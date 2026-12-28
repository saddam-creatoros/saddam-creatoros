import 'package:video_player/video_player.dart';
import 'media_controller_io_v42.dart' if (dart.library.html) 'media_controller_web_v42.dart' as platform;
Future<VideoPlayerController> createLocalVideoController({String? path, List<int>? bytes}) => platform.createLocalVideoController(path:path, bytes:bytes);
