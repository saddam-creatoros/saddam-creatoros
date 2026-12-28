import 'dart:convert';
import 'package:http/http.dart' as http;

class CollaborationApiV54 {
  final String baseUrl;
  CollaborationApiV54({this.baseUrl = 'http://localhost:8092'});

  Future<Map<String,dynamic>> createSession(Map<String,dynamic> data) async => _json(await http.post(Uri.parse('$baseUrl/sessions'), headers:{'Content-Type':'application/json'}, body:jsonEncode(data)));
  Future<Map<String,dynamic>> getSession(String id) async => _json(await http.get(Uri.parse('$baseUrl/sessions/$id')));
  Future<Map<String,dynamic>> updateSession(String id, Map<String,dynamic> data, {required int expectedVersion}) async => _json(await http.put(Uri.parse('$baseUrl/sessions/$id'), headers:{'Content-Type':'application/json','If-Match': '$expectedVersion'}, body:jsonEncode(data)));
  Future<Map<String,dynamic>> addComment(String id, Map<String,dynamic> comment) async => _json(await http.post(Uri.parse('$baseUrl/sessions/$id/comments'), headers:{'Content-Type':'application/json'}, body:jsonEncode(comment)));
  Future<Map<String,dynamic>> addSnapshot(String id, Map<String,dynamic> snapshot) async => _json(await http.post(Uri.parse('$baseUrl/sessions/$id/snapshots'), headers:{'Content-Type':'application/json'}, body:jsonEncode(snapshot)));
  Future<Map<String,dynamic>> health() async => _json(await http.get(Uri.parse('$baseUrl/health')));
  Map<String,dynamic> _json(http.Response r){ final d=jsonDecode(r.body); if(r.statusCode>=400) throw Exception(d is Map && d['error']!=null?d['error']:'Collaboration request failed (${r.statusCode})'); return Map<String,dynamic>.from(d); }
}
