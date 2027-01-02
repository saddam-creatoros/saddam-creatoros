import 'dart:convert';
import 'package:http/http.dart' as http;

class RenderApi {
  final String baseUrl;
  RenderApi({this.baseUrl=''});

  Future<String> upload(String path) async {
    final req=http.MultipartRequest('POST',Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/upload'));
    req.files.add(await http.MultipartFile.fromPath('media',path));
    final r=await req.send(); final body=await r.stream.bytesToString();
    if(r.statusCode>=300) throw Exception(body);
    return (jsonDecode(body)['sourcePath'] as String);
  }

  Future<String> uploadBytes(List<int> bytes, String filename) async {
    final req=http.MultipartRequest('POST',Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/upload'));
    req.files.add(http.MultipartFile.fromBytes('media',bytes,filename:filename));
    final r=await req.send(); final body=await r.stream.bytesToString();
    if(r.statusCode>=300) throw Exception(body);
    return (jsonDecode(body)['sourcePath'] as String);
  }

  Future<Map<String,dynamic>> preflight(String projectJson) async {
    final r=await http.post(Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/preflight'),headers:{'Content-Type':'application/json'},body:projectJson);
    if(r.statusCode>=300) throw Exception(r.body);
    return jsonDecode(r.body) as Map<String,dynamic>;
  }

  Future<String> render(String projectJson) async {
    final r=await http.post(Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/render'),headers:{'Content-Type':'application/json'},body:projectJson);
    if(r.statusCode>=300) throw Exception(r.body);
    return jsonDecode(r.body)['id'] as String;
  }

  Future<Map<String,dynamic>> job(String id) async {
    final r=await http.get(Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/jobs/$id')); if(r.statusCode>=300)throw Exception(r.body);return jsonDecode(r.body);
  }

  Future<void> cancel(String id) async {
    final r=await http.delete(Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/jobs/$id')); if(r.statusCode>=300)throw Exception(r.body);
  }

  Future<List<int>> downloadOutput(String outputPath) async {
    final uri = Uri.parse(outputPath.startsWith('http') ? outputPath : '$baseUrl$outputPath');
    final r = await http.get(uri);
    if (r.statusCode >= 300) throw Exception('Download failed: HTTP ${r.statusCode}');
    return r.bodyBytes;
  }
}
