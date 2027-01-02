import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../config_creatoros.dart';

class CreatorOSProductionApiV63 {
  final String baseUrl;
  String? token;
  CreatorOSProductionApiV63({String? baseUrl, this.token}) : baseUrl=baseUrl ?? CreatorOSConfig.productionApi;
  Map<String,String> get _headers => {'Content-Type':'application/json', if(token!=null)'Authorization':'Bearer $token'};

  Future<Map<String,dynamic>> register(String email,String password,String name)=>_post('/auth/register',{'email':email,'password':password,'name':name});
  Future<Map<String,dynamic>> login(String email,String password)=>_post('/auth/login',{'email':email,'password':password});
  Future<Map<String,dynamic>> me()=>_get('/auth/me');
  Future<Map<String,dynamic>> projects()=>_get('/projects');
  Future<Map<String,dynamic>> createProject(String name,{String type='video',Map<String,dynamic> data=const {}})=>_post('/projects',{'name':name,'type':type,'data':data});
  Future<Map<String,dynamic>> updateProject(String id,Map<String,dynamic> data,{int? version})=>_put('/projects/$id',data,version);
  Future<Map<String,dynamic>> assets()=>_get('/storage/assets');
  Future<void> deleteAsset(String assetId) async { await _delete('/storage/assets/$assetId'); }
  Future<Map<String,dynamic>> createShareLink({String? assetId,String? projectId,int expiresInHours=168}) => _post('/share-links', {'assetId':assetId,'projectId':projectId,'expiresInHours':expiresInHours});
  Future<void> revokeShareLink(String token) async { await _delete('/share-links/$token'); }
  Future<Map<String,dynamic>> entitlement()=>_get('/billing/entitlement');
  Future<Map<String,dynamic>> checkout()=>_post('/billing/checkout-session',{});
  Future<Map<String,dynamic>> enhanceVideo(String assetId,{bool lighting=false}) =>
      _post('/jobs/ai/enhance', {'assetId':assetId,'enhancement':{'lighting':lighting}});
  Future<Map<String,dynamic>> cleanAudio(String assetId) => _post('/jobs/audio/clean', {'assetId':assetId});
  Future<Map<String,dynamic>> extractAudio(String assetId) => _post('/jobs/audio/extract', {'assetId':assetId});
  Future<Map<String,dynamic>> mixdownAudio(Map<String,dynamic> payload) => _post('/jobs/audio/mixdown', payload);
  Future<Map<String,dynamic>> renderProject(Map<String,dynamic> project, List<Map<String,String>> assets) =>
      _post('/jobs/video/render-project', {'project':project,'assets':assets});
  Future<Map<String,dynamic>> job(String id)=>_get('/jobs/$id');
  Future<void> cancelJob(String id) async { await _delete('/jobs/$id'); }

  Future<Map<String,dynamic>> health()=>_get('/health');
  Future<Map<String,dynamic>> ready()=>_get('/ready');

  Future<Map<String,dynamic>> uploadAsset({required String name, required String mimeType, required Uint8List bytes, void Function(int sent,int total)? onProgress}) async {
    final presign=await _post('/storage/presign',{'name':name,'mimeType':mimeType,'size':bytes.length});
    final uploadUrl=presign['uploadUrl'] as String;
    final request=http.Request('PUT',Uri.parse(uploadUrl));
    request.headers['Content-Type']=mimeType;
    request.bodyBytes=bytes;
    final streamed=await request.send();
    if(streamed.statusCode<200||streamed.statusCode>=300) throw Exception('Cloud upload failed (${streamed.statusCode})');
    onProgress?.call(bytes.length,bytes.length);
    return _post('/storage/assets/${presign['assetId']}/complete',{});
  }

  Future<Map<String,dynamic>> downloadUrl(String assetId)=>_get('/storage/assets/$assetId/download');

  Future<Map<String,dynamic>> _get(String p) async {final r=await http.get(Uri.parse('$baseUrl$p'),headers:_headers);return _decode(r);}
  Future<Map<String,dynamic>> _post(String p,Map<String,dynamic> body) async {final r=await http.post(Uri.parse('$baseUrl$p'),headers:_headers,body:jsonEncode(body));return _decode(r);}
  Future<void> _delete(String p) async { final r=await http.delete(Uri.parse('$baseUrl$p'),headers:_headers); if(r.statusCode<200||r.statusCode>=300) _decode(r); }
  Future<Map<String,dynamic>> _put(String p,Map<String,dynamic> body,int? version) async {final h={..._headers,if(version!=null)'If-Match':'$version'};final r=await http.put(Uri.parse('$baseUrl$p'),headers:h,body:jsonEncode(body));return _decode(r);}
  Map<String,dynamic> _decode(http.Response r){final data=jsonDecode(r.body.isEmpty?'{}':r.body) as Map<String,dynamic>;if(r.statusCode<200||r.statusCode>=300)throw Exception(data['error']??'Request failed (${r.statusCode})');return data;}
}
