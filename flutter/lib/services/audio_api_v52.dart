import 'dart:convert';
import 'package:http/http.dart' as http;

class AudioApiV52 {
  final String baseUrl;
  AudioApiV52({this.baseUrl=''});

  Future<Map<String,dynamic>> upload({String? path, List<int>? bytes, String filename='audio.wav'}) async {
    final req=http.MultipartRequest('POST',Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/upload'));
    if(bytes!=null) req.files.add(http.MultipartFile.fromBytes('file',bytes,filename:filename));
    else if(path!=null&&path.isNotEmpty) req.files.add(await http.MultipartFile.fromPath('file',path,filename:filename));
    else throw Exception('No audio data');
    final r=await req.send(); final body=await r.stream.bytesToString();
    if(r.statusCode>=300) throw Exception(body); return jsonDecode(body);
  }

  Future<List<double>> waveform(String sourcePath,{int samples=240}) async {
    final r=await http.post(Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/waveform'),headers:{'Content-Type':'application/json'},body:jsonEncode({'sourcePath':sourcePath,'samples':samples}));
    if(r.statusCode>=300) throw Exception(r.body);
    final d=jsonDecode(r.body); return (d['peaks'] as List).map((e)=>(e as num).toDouble()).toList();
  }

  Future<Map<String,dynamic>> analyze(String sourcePath) async { final r=await http.post(Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/analyze'),headers:{'Content-Type':'application/json'},body:jsonEncode({'sourcePath':sourcePath})); if(r.statusCode>=300)throw Exception(r.body); return jsonDecode(r.body);}
  Future<Map<String,dynamic>> preflight(String sourcePath,{required double targetLufs,required double targetTruePeak}) async { final r=await http.post(Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/preflight'),headers:{'Content-Type':'application/json'},body:jsonEncode({'sourcePath':sourcePath,'targetLufs':targetLufs,'targetTruePeak':targetTruePeak})); if(r.statusCode>=300)throw Exception(r.body); return jsonDecode(r.body);}
  Future<Map<String,dynamic>> mixdown({required List<Map<String,dynamic>> tracks,required String format,required double masterGain,required double masterLimiter,required double targetLufs,required double targetTruePeak,required bool masteringEnabled,required Map<String,double> busGain,required Map<String,double> busPan,required Map<String,bool> busMute}) async {
    final r=await http.post(Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/mixdown'),headers:{'Content-Type':'application/json'},body:jsonEncode({'tracks':tracks,'format':format,'masterGain':masterGain,'masterLimiter':masterLimiter,'targetLufs':targetLufs,'targetTruePeak':targetTruePeak,'masteringEnabled':masteringEnabled,'busGain':busGain,'busPan':busPan,'busMute':busMute}));
    if(r.statusCode>=300) throw Exception(r.body); return jsonDecode(r.body);
  }
  Future<Map<String,dynamic>> job(String id) async {final r=await http.get(Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/jobs/$id'));if(r.statusCode>=300)throw Exception(r.body);return jsonDecode(r.body);}
  Future<void> cancel(String id) async {final r=await http.delete(Uri.parse('${baseUrl.isEmpty ? Uri.base.origin : baseUrl}/jobs/$id'));if(r.statusCode>=300)throw Exception(r.body);}
  String resolve(String value)=>value.startsWith('http')?value:'$baseUrl${value.startsWith('/')?'':'/'}$value';
}
