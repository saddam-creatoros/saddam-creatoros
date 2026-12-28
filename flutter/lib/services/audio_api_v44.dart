import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class AudioApiV44 {
  final String baseUrl;
  AudioApiV44({this.baseUrl='http://localhost:8091'});

  Future<Map<String,dynamic>> upload({String? path, List<int>? bytes, String filename='audio.wav'}) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload'));
    if (bytes != null) {
      req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
    } else if (path != null && path.isNotEmpty) {
      req.files.add(await http.MultipartFile.fromPath('file', path, filename: filename));
    } else {
      throw Exception('No audio data');
    }
    final streamed = await req.send();
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode >= 300) throw Exception(body);
    return jsonDecode(body);
  }

  Future<Map<String,dynamic>> mixdown({required List<Map<String,dynamic>> tracks, required String format}) async {
    final r = await http.post(Uri.parse('$baseUrl/mixdown'), headers:{'Content-Type':'application/json'}, body:jsonEncode({'tracks':tracks,'format':format}));
    if (r.statusCode >= 300) throw Exception(r.body);
    return jsonDecode(r.body);
  }

  Future<Map<String,dynamic>> job(String id) async {
    final r=await http.get(Uri.parse('$baseUrl/jobs/$id'));
    if(r.statusCode>=300)throw Exception(r.body); return jsonDecode(r.body);
  }
  Future<void> cancel(String id) async {final r=await http.delete(Uri.parse('$baseUrl/jobs/$id'));if(r.statusCode>=300)throw Exception(r.body);}
  String resolve(String value)=>value.startsWith('http')?value:'$baseUrl${value.startsWith('/')?'':'/'}$value';
}
