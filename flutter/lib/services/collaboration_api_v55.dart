import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class CollaborationApiV55 {
  final String baseUrl;
  CollaborationApiV55({this.baseUrl = 'http://localhost:8092'});
  Future<Map<String,dynamic>> createSession(Map<String,dynamic> data) async => _json(await http.post(Uri.parse('$baseUrl/sessions'), headers:{'Content-Type':'application/json'}, body:jsonEncode(data)));
  Future<Map<String,dynamic>> getSession(String id) async => _json(await http.get(Uri.parse('$baseUrl/sessions/$id')));
  Future<Map<String,dynamic>> updateSession(String id, Map<String,dynamic> data, {required int expectedVersion}) async => _json(await http.put(Uri.parse('$baseUrl/sessions/$id'), headers:{'Content-Type':'application/json','If-Match':'$expectedVersion'}, body:jsonEncode(data)));
  Future<Map<String,dynamic>> addComment(String id, Map<String,dynamic> comment) async => _json(await http.post(Uri.parse('$baseUrl/sessions/$id/comments'),headers:{'Content-Type':'application/json'},body:jsonEncode(comment)));
  Future<Map<String,dynamic>> addSnapshot(String id, Map<String,dynamic> snapshot) async => _json(await http.post(Uri.parse('$baseUrl/sessions/$id/snapshots'),headers:{'Content-Type':'application/json'},body:jsonEncode(snapshot)));
  Stream<Map<String,dynamic>> events(String id) async* {
    final client=http.Client();
    try {
      final req=http.Request('GET',Uri.parse('$baseUrl/sessions/$id/events'));
      req.headers['Accept']='text/event-stream';
      final response=await client.send(req);
      if(response.statusCode>=300) throw Exception('Realtime connection failed (${response.statusCode})');
      var buffer='';
      await for(final chunk in response.stream.transform(utf8.decoder)) {
        buffer += chunk;
        final parts=buffer.split('\n\n'); buffer=parts.removeLast();
        for(final part in parts){
          final data=part.split('\n').where((x)=>x.startsWith('data:')).map((x)=>x.substring(5).trim()).join('\n');
          if(data.isNotEmpty){try{yield Map<String,dynamic>.from(jsonDecode(data));}catch(_){}}
        }
      }
    } finally { client.close(); }
  }
  Future<Map<String,dynamic>> health() async => _json(await http.get(Uri.parse('$baseUrl/health')));
  Map<String,dynamic> _json(http.Response r){final d=jsonDecode(r.body);if(r.statusCode>=400)throw Exception(d is Map&&d['error']!=null?d['error']:'Collaboration request failed (${r.statusCode})');return Map<String,dynamic>.from(d);}
}
