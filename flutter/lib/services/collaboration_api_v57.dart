import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class CollaborationApiV57 {
  final String baseUrl;
  CollaborationApiV57({this.baseUrl='http://localhost:8092'});
  Future<Map<String,dynamic>> createSession(Map<String,dynamic> data)=>_json(http.post(Uri.parse('$baseUrl/sessions'),headers:{'Content-Type':'application/json'},body:jsonEncode(data)));
  Future<Map<String,dynamic>> getSession(String id)=>_json(http.get(Uri.parse('$baseUrl/sessions/$id')));
  Future<Map<String,dynamic>> updateSession(String id,Map<String,dynamic> data,{required int expectedVersion,required String actor})=>_json(http.put(Uri.parse('$baseUrl/sessions/$id'),headers:{'Content-Type':'application/json','If-Match':'$expectedVersion','X-Creator-Actor':actor},body:jsonEncode({...data,'actor':actor})));
  Future<Map<String,dynamic>> addComment(String id,Map<String,dynamic> data)=>_json(http.post(Uri.parse('$baseUrl/sessions/$id/comments'),headers:{'Content-Type':'application/json','X-Creator-Actor':'You'},body:jsonEncode(data)));
  Future<Map<String,dynamic>> addSnapshot(String id,Map<String,dynamic> data)=>_json(http.post(Uri.parse('$baseUrl/sessions/$id/snapshots'),headers:{'Content-Type':'application/json','X-Creator-Actor':'You'},body:jsonEncode(data)));
  Future<Map<String,dynamic>> presence(String id,{required String actor,required double playhead,required int selectedTrack,required int selectedClip})=>_json(http.post(Uri.parse('$baseUrl/sessions/$id/presence'),headers:{'Content-Type':'application/json'},body:jsonEncode({'actor':actor,'status':'online','playhead':playhead,'selectedTrack':selectedTrack,'selectedClip':selectedClip})));
  Future<Map<String,dynamic>> leavePresence(String id,String actor)=>_json(http.delete(Uri.parse('$baseUrl/sessions/$id/presence/${Uri.encodeComponent(actor)}')));
  Future<Map<String,dynamic>> getPresence(String id)=>_json(http.get(Uri.parse('$baseUrl/sessions/$id/presence')));
  Stream<Map<String,dynamic>> events(String id) async* { final client=http.Client(); try { final req=http.Request('GET',Uri.parse('$baseUrl/sessions/$id/events')); req.headers['Accept']='text/event-stream'; final response=await client.send(req); if(response.statusCode>=300)throw Exception('Realtime connection failed (${response.statusCode})'); var buffer=''; await for(final chunk in response.stream.transform(utf8.decoder)){buffer+=chunk;final parts=buffer.split('\n\n');buffer=parts.removeLast();for(final part in parts){final data=part.split('\n').where((x)=>x.startsWith('data:')).map((x)=>x.substring(5).trim()).join('\n');if(data.isNotEmpty){try{yield Map<String,dynamic>.from(jsonDecode(data));}catch(_){}}}}} finally{client.close();}}
  Future<Map<String,dynamic>> health()=>_json(http.get(Uri.parse('$baseUrl/health')));
  Map<String,dynamic> _decode(http.Response r){final d=jsonDecode(r.body);if(r.statusCode>=400)throw CollaborationException(r.statusCode,Map<String,dynamic>.from(d is Map?d:{}));return Map<String,dynamic>.from(d);}
  Future<Map<String,dynamic>> _json(Future<http.Response> f) async=>_decode(await f);
}
class CollaborationException implements Exception { final int statusCode; final Map<String,dynamic> data; CollaborationException(this.statusCode,this.data); String get message=>data['error']?.toString()??'Collaboration request failed'; @override String toString()=>message; }
