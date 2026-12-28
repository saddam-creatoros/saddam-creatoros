import 'dart:html' as html;
import 'dart:typed_data';
import 'package:video_player/video_player.dart';

Future<VideoPlayerController> createLocalVideoController({String? path, List<int>? bytes}) async {
  if (bytes == null || bytes.isEmpty) throw ArgumentError('Video bytes are required on Web.');
  final blob = html.Blob([Uint8List.fromList(bytes)], 'video/*');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final c = VideoPlayerController.networkUrl(Uri.parse(url));
  await c.initialize();
  return c;
}
