import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../config_creatoros.dart';
import 'package:http/http.dart' as http;

class MvpApiV59 {
  final String baseUrl;
  String? token;

  MvpApiV59({String? baseUrl, this.token})
      : baseUrl = baseUrl ?? (kIsWeb ? Uri.base.origin : CreatorOSConfig.productionApi);

  Map<String,String> get _headers => {
        'Content-Type':'application/json',
        if(token!=null) 'Authorization':'Bearer $token',
      };

  Future<Map<String,dynamic>> register(String email,String password,String name) async =>
      _post('/auth/register',{'email':email,'password':password,'name':name});
  Future<Map<String,dynamic>> login(String email,String password) async =>
      _post('/auth/login',{'email':email,'password':password});
  Future<Map<String,dynamic>> me() async => _get('/auth/me');
  Future<Map<String,dynamic>> entitlement() async => _get('/billing/entitlement');
  Future<Map<String,dynamic>> checkout(String plan) async =>
      _post('/billing/checkout-session',{'plan':plan});
  Future<Map<String,dynamic>> aiJob({required String inputPath,String operation='enhance',String preset='hd'}) async =>
      _post('/ai/jobs',{'inputPath':inputPath,'operation':operation,'preset':preset});
  Future<Map<String,dynamic>> aiStatus(String id) async => _get('/ai/jobs/$id');

  Future<Map<String,dynamic>> _get(String p) async {
    final r=await http.get(Uri.parse('$baseUrl$p'),headers:_headers);
    return _decode(r);
  }
  Future<Map<String,dynamic>> _post(String p,Map<String,dynamic> body) async {
    final r=await http.post(Uri.parse('$baseUrl$p'),headers:_headers,body:jsonEncode(body));
    return _decode(r);
  }
  Map<String,dynamic> _decode(http.Response r){
    final data=jsonDecode(r.body.isEmpty?'{}':r.body) as Map<String,dynamic>;
    if(r.statusCode<200||r.statusCode>=300) throw Exception(data['error']??'Request failed (${r.statusCode})');
    return data;
  }
}