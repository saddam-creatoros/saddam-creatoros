import 'dart:convert';
import 'package:http/http.dart' as http;

class MvpApiV60 {
  MvpApiV60({this.baseUrl='http://localhost:8095', this.token});
  final String baseUrl;
  String? token;
  Map<String,String> get headers=>{'Content-Type':'application/json',if(token!=null)'Authorization':'Bearer $token'};
  Future<Map<String,dynamic>> _json(http.Response r) async {final b=r.body.isEmpty?{}:jsonDecode(r.body) as Map<String,dynamic>;if(r.statusCode>=400)throw Exception(b['error']??'HTTP ${r.statusCode}');return b;}
  Future<List<Map<String,dynamic>>> projects() async {final r=await http.get(Uri.parse('$baseUrl/projects'),headers:headers);final j=await _json(r);return (j['projects'] as List).map((e)=>Map<String,dynamic>.from(e)).toList();}
  Future<Map<String,dynamic>> createProject(String name,{String type='video',Map<String,dynamic> data=const{}}) async {final r=await http.post(Uri.parse('$baseUrl/projects'),headers:headers,body:jsonEncode({'name':name,'type':type,'data':data}));return _json(r);}
  Future<Map<String,dynamic>> getProject(String id) async {final r=await http.get(Uri.parse('$baseUrl/projects/$id'),headers:headers);return _json(r);}
  Future<Map<String,dynamic>> updateProject(String id,Map<String,dynamic> data,{required int version}) async {final h={...headers,'If-Match':'$version'};final r=await http.put(Uri.parse('$baseUrl/projects/$id'),headers:h,body:jsonEncode(data));return _json(r);}
  Future<void> deleteProject(String id) async {final r=await http.delete(Uri.parse('$baseUrl/projects/$id'),headers:headers);if(r.statusCode>=400)await _json(r);}
  Future<Map<String,dynamic>> createAiJob({String? assetId,String? inputPath,String operation='enhance',String preset='hd'}) async {final r=await http.post(Uri.parse('$baseUrl/ai/jobs'),headers:headers,body:jsonEncode({'assetId':assetId,'inputPath':inputPath,'operation':operation,'preset':preset}));return _json(r);}
}
