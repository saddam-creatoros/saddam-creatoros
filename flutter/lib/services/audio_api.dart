import 'dart:convert';
import 'package:http/http.dart' as http;

class AudioApi {
  final String baseUrl;
  AudioApi({this.baseUrl='http://localhost:8091'});

  Future<Map<String,dynamic>> process({required String sourcePath, required String preset, required String format}) async {
    final r=await http.post(Uri.parse('$baseUrl/process'),headers:{'Content-Type':'application/json'},body:jsonEncode({'sourcePath':sourcePath,'preset':preset,'format':format}));
    if(r.statusCode>=300) throw Exception(r.body);
    return jsonDecode(r.body) as Map<String,dynamic>;
  }
  Future<Map<String,dynamic>> job(String id) async { final r=await http.get(Uri.parse('$baseUrl/jobs/$id')); if(r.statusCode>=300)throw Exception(r.body); return jsonDecode(r.body); }
  Future<void> cancel(String id) async { final r=await http.delete(Uri.parse('$baseUrl/jobs/$id')); if(r.statusCode>=300)throw Exception(r.body); }
}
