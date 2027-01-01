import 'dart:js_interop';
import 'dart:typed_data';

import 'package:video_player/video_player.dart';
import 'package:web/web.dart' as web;

Future<VideoPlayerController> createLocalVideoController({
  String? path,
  List<int>? bytes,
}) async {
  if (bytes == null || bytes.isEmpty) {
    throw ArgumentError('Video bytes are required on Web.');
  }

  final data = Uint8List.fromList(bytes).buffer.toJS;
  final blob = web.Blob(
    [data].toJS,
    web.BlobPropertyBag(type: 'video/*'),
  );
  final url = web.URL.createObjectURL(blob);

  final controller = VideoPlayerController.networkUrl(Uri.parse(url));
  await controller.initialize();
  return controller;
}
