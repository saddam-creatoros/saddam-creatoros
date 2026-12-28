import 'dart:convert';
import 'package:http/http.dart' as http;
class AudioApi {
  final String baseUrl;
  AudioApi({this.baseUrl='http://localhost:8091'});
  Future<Map<String,dynamic>> process({required String sourcePath,required String preset,required String format,double volume=1,double pan=0,double speed=1,double trimIn=0,double trimOut=0,double fadeIn=0,double fadeOut=0,double eqGain=0,double compressor=0,double reverb=0,double limiter=0,double gate=0}) async {
    final r=await http.post(Uri.parse('$baseUrl/process'),headers:{'Content-Type':'application/json'},body:jsonEncode({'sourcePath':sourcePath,'preset':preset,'format':format,'volume':volume,'pan':pan,'speed':speed,'trimIn':trimIn,'trimOut':trimOut,'fadeIn':fadeIn,'fadeOut':fadeOut,'eqGain':eqGain,'compressor':compressor,'reverb':reverb,'limiter':limiter,'gate':gate}));
    if(r.statusCode>=300)throw Exception(r.body); return jsonDecode(r.body);
  }
  Future<Map<String,dynamic>> job(String id) async {final r=await http.get(Uri.parse('$baseUrl/jobs/$id'));if(r.statusCode>=300)throw Exception(r.body);return jsonDecode(r.body);}
  Future<void> cancel(String id) async {final r=await http.delete(Uri.parse('$baseUrl/jobs/$id'));if(r.statusCode>=300)throw Exception(r.body);}
  String resolve(String value)=>value.startsWith('http')?value:'$baseUrl${value.startsWith('/')?'':'/'}$value';
}
