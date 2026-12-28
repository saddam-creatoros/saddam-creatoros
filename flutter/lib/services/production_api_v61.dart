import 'dart:convert';
import 'package:http/http.dart' as http;

class CreatorOSProductionApiV61 {
  final String baseUrl;
  String? token;
  CreatorOSProductionApiV61({this.baseUrl='http://localhost:8096', this.token});
  Map<String,String> get _headers => {'Content-Type':'application/json', if(token!=null)'Authorization':'Bearer $token'};
  Future<Map<String,dynamic>> register(String email,String password,String name)=>_post('/auth/register',{'email':email,'password':password,'name':name});
  Future<Map<String,dynamic>> login(String email,String password)=>_post('/auth/login',{'email':email,'password':password});
  Future<Map<String,dynamic>> me()=>_get('/auth/me');
  Future<Map<String,dynamic>> projects()=>_get('/projects');
  Future<Map<String,dynamic>> createProject(String name,{String type='video',Map<String,dynamic> data=const {}})=>_post('/projects',{'name':name,'type':type,'data':data});
  Future<Map<String,dynamic>> updateProject(String id,Map<String,dynamic> data,{int? version})=>_put('/projects/$id',data,version);
  Future<Map<String,dynamic>> storagePresign(String name,String mimeType,int size)=>_post('/storage/presign',{'name':name,'mimeType':mimeType,'size':size});
  Future<Map<String,dynamic>> assets()=>_get('/storage/assets');
  Future<Map<String,dynamic>> entitlement()=>_get('/billing/entitlement');
  Future<Map<String,dynamic>> checkout()=>_post('/billing/checkout-session',{});
  Future<Map<String,dynamic>> _get(String p) async {final r=await http.get(Uri.parse('$baseUrl$p'),headers:_headers);return _decode(r);}
  Future<Map<String,dynamic>> _post(String p,Map<String,dynamic> body) async {final r=await http.post(Uri.parse('$baseUrl$p'),headers:_headers,body:jsonEncode(body));return _decode(r);}
  Future<Map<String,dynamic>> _put(String p,Map<String,dynamic> body,int? version) async {final h={..._headers,if(version!=null)'If-Match':'$version'};final r=await http.put(Uri.parse('$baseUrl$p'),headers:h,body:jsonEncode(body));return _decode(r);}
  Map<String,dynamic> _decode(http.Response r){final data=jsonDecode(r.body.isEmpty?'{}':r.body) as Map<String,dynamic>;if(r.statusCode<200||r.statusCode>=300)throw Exception(data['error']??'Request failed (${r.statusCode})');return data;}
}
