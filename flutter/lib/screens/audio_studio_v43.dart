import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../design/creatoros_design_system.dart';
import '../services/audio_api_v43.dart';
import '../services/media_controller_v42.dart';

class AudioClipV43 {
  AudioClipV43({required this.id, required this.name, required this.path, this.start = 0, this.trimIn = 0, this.trimOut = 60, this.volume = 1, this.speed = 1, this.muted = false, this.fadeIn = 0, this.fadeOut = 0, this.pan = 0, this.eqGain = 0, this.compressor = 0, this.reverb = 0, this.limiter = 0, this.gate = 0, this.bytes});
  final String id;
  String name;
  String path;
  double start;
  double trimIn;
  double trimOut;
  double volume;
  double speed;
  bool muted;
  double fadeIn;
  double fadeOut;
  double pan;
  double eqGain;
  double compressor;
  double reverb;
  double limiter;
  double gate;
  List<int>? bytes;
  double get duration => math.max(0.01, trimOut - trimIn) / math.max(.25, speed);
}

class AudioStudioV43 extends StatefulWidget {
  const AudioStudioV43({super.key});
  @override State<AudioStudioV43> createState() => _AudioStudioV43State();
}

class _AudioStudioV43State extends State<AudioStudioV43> {
  final clips = <AudioClipV43>[];
  final api = AudioApi();
  VideoPlayerController? player;
  int selected = -1;
  bool playing = false;
  bool snap = true;
  bool grid = true;
  double zoom = 1;
  String preset = 'Clean Voice';
  String exportFormat = 'WAV';
  String status = 'Ready';
  String projectName = 'Untitled Audio Project';
  String? currentJobId;
  bool processing = false;
  Timer? autosaveTimer;
  Timer? ticker;
  double playhead = 0;

  AudioClipV43? get active => selected >= 0 && selected < clips.length ? clips[selected] : null;

  @override void dispose() { ticker?.cancel(); autosaveTimer?.cancel(); player?.dispose(); super.dispose(); }

  Future<void> importAudio() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['mp3','wav','m4a','aac','flac','ogg'], withData: true);
    if (r == null || r.files.isEmpty) return;
    final f = r.files.single;
    final path = f.path;
    if (path == null && f.bytes == null) return;
    final source = path ?? '';
    final clip = AudioClipV43(id: DateTime.now().microsecondsSinceEpoch.toString(), name: f.name, path: source, bytes: f.bytes, trimOut: 60);
    setState(() { clips.add(clip); selected = clips.length - 1; status = 'Imported ${f.name}'; });
    await _loadPreview(path: path, bytes: f.bytes);
  }

  Future<void> _loadPreview({String? path, List<int>? bytes}) async {
    await player?.dispose();
    try {
      final c = await createLocalVideoController(path: path, bytes: bytes);
      if (!mounted) { c.dispose(); return; }
      setState(() { player = c; if (selected >= 0) clips[selected].trimOut = c.value.duration.inMilliseconds / 1000.0; });
    } catch (_) {
      setState(() => status = 'Audio imported. Preview engine could not open this codec on this platform.');
    }
  }

  Future<void> saveProject() async {
    final data = {'version':43,'projectName':projectName,'clips':clips.map((c)=>{'id':c.id,'name':c.name,'path':c.path,'start':c.start,'trimIn':c.trimIn,'trimOut':c.trimOut,'volume':c.volume,'speed':c.speed,'muted':c.muted,'fadeIn':c.fadeIn,'fadeOut':c.fadeOut,'pan':c.pan,'eqGain':c.eqGain,'compressor':c.compressor,'reverb':c.reverb,'limiter':c.limiter,'gate':c.gate}).toList()};
    final json = jsonEncode(data);
    final file = await FilePicker.platform.saveFile(dialogTitle:'Save CreatorOS Audio Project',fileName:'${projectName.replaceAll(' ','_')}.creatoros.json',bytes:Uint8List.fromList(utf8.encode(json)));
    if (file != null) setState(()=>status='Project saved');
  }

  Future<void> openProject() async {
    final r=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['json'],withData:true);
    if(r==null||r.files.isEmpty||r.files.single.bytes==null)return;
    try { final d=jsonDecode(utf8.decode(r.files.single.bytes!)); if((d['version'] as num?)?.toInt()!=43) throw Exception('Unsupported project version'); projectName=d['projectName']??'Untitled Audio Project'; clips..clear()..addAll((d['clips'] as List).map((x)=>AudioClipV43(id:x['id'],name:x['name'],path:x['path']??'',start:(x['start'] as num).toDouble(),trimIn:(x['trimIn'] as num).toDouble(),trimOut:(x['trimOut'] as num).toDouble(),volume:(x['volume'] as num).toDouble(),speed:(x['speed'] as num).toDouble(),muted:x['muted']??false,fadeIn:(x['fadeIn'] as num).toDouble(),fadeOut:(x['fadeOut'] as num).toDouble(),pan:(x['pan'] as num).toDouble(),eqGain:(x['eqGain'] as num? ?? 0).toDouble(),compressor:(x['compressor'] as num? ?? 0).toDouble(),reverb:(x['reverb'] as num? ?? 0).toDouble(),limiter:(x['limiter'] as num? ?? 0).toDouble(),gate:(x['gate'] as num? ?? 0).toDouble()))); selected=clips.isEmpty?-1:0; setState(()=>status='Project opened'); } catch(e){setState(()=>status='Open failed: $e');}
  }

  Future<void> exportAudio() async {
    final c=active; if(c==null)return; setState(()=>processing=true);
    try { final j=await api.process(sourcePath:c.path,preset:preset,format:exportFormat,volume:c.volume,pan:c.pan,speed:c.speed,trimIn:c.trimIn,trimOut:c.trimOut,fadeIn:c.fadeIn,fadeOut:c.fadeOut,eqGain:c.eqGain,compressor:c.compressor,reverb:c.reverb,limiter:c.limiter,gate:c.gate); currentJobId=j['id']; String state='queued'; while(state=='queued'||state=='processing'){await Future.delayed(const Duration(milliseconds:600)); final s=await api.job(currentJobId!); state=s['status']; if(state=='error'||state=='cancelled') throw Exception(s['error']??state); setState(()=>status='Audio render: $state');} final url=j['downloadUrl']??(await api.job(currentJobId!))['outputUrl']; if(url==null)throw Exception('No output URL'); final resp=await http.get(Uri.parse(api.resolve(url))); if(resp.statusCode>=300)throw Exception('Download failed'); final file=await FilePicker.platform.saveFile(dialogTitle:'Save audio export',fileName:'${projectName.replaceAll(' ','_')}.$exportFormat'.toLowerCase(),bytes:resp.bodyBytes); setState(()=>status=file==null?'Save cancelled':'Export saved'); } catch(e){setState(()=>status='Export failed: $e');} finally{if(mounted)setState(()=>processing=false);}
  }

  Future<void> cancelExport() async { if(currentJobId==null)return; await api.cancel(currentJobId!); setState(()=>status='Export cancelled'); }

  void togglePlay() {
    final p = player;
    if (p == null) { setState(() => status = 'Import an audio file to preview it.'); return; }
    if (p.value.isPlaying) { p.pause(); ticker?.cancel(); setState(() => playing = false); }
    else { p.play(); ticker = Timer.periodic(const Duration(milliseconds: 100), (_) { if (!mounted || !p.value.isPlaying) return; setState(() { playhead = p.value.position.inMilliseconds / 1000; }); }); setState(() => playing = true); }
  }

  void split() {
    final c = active; if (c == null) return;
    final local = (playhead - c.start).clamp(0.0, c.duration);
    if (local <= .05 || local >= c.duration - .05) return;
    final cut = c.trimIn + local * c.speed;
    final right = AudioClipV43(id: '${c.id}_b', name: '${c.name} — Split', path: c.path, start: c.start + local, trimIn: cut, trimOut: c.trimOut, volume: c.volume, speed: c.speed, muted: c.muted, fadeIn: 0, fadeOut: c.fadeOut, pan: c.pan, eqGain: c.eqGain, compressor: c.compressor, reverb: c.reverb, limiter: c.limiter, gate: c.gate);
    c.trimOut = cut; c.fadeOut = 0; clips.insert(selected + 1, right); setState(() => status = 'Split at ${_fmt(playhead)}');
  }

  void deleteClip() { if (active == null) return; final n = active!.name; clips.removeAt(selected); selected = clips.isEmpty ? -1 : math.min(selected, clips.length - 1); setState(() => status = 'Deleted $n'); }

  Future<void> process() async {
    final c = active; if (c == null) return;
    setState(() => status = 'Processing $preset…');
    try { await api.process(sourcePath: c.path, preset: preset, format: exportFormat); setState(() => status = '$preset render submitted'); }
    catch (e) { setState(() => status = 'Processing failed: $e'); }
  }

  String _fmt(double s) { final m=(s~/60).toString().padLeft(2,'0'); final sec=(s%60).floor().toString().padLeft(2,'0'); return '$m:$sec'; }

  @override Widget build(BuildContext context) {
    return Scaffold(backgroundColor: CreatorOSDesign.bg, appBar: AppBar(backgroundColor: CreatorOSDesign.surface, title: const Text('Audio Studio', style: TextStyle(fontWeight: FontWeight.w900)), actions: [IconButton(tooltip:'Open Project',onPressed:openProject,icon:const Icon(Icons.folder_open)), IconButton(tooltip:'Save Project',onPressed:saveProject,icon:const Icon(Icons.save_outlined)), IconButton(onPressed: importAudio, icon: const Icon(Icons.library_add)), PopupMenuButton<String>(onSelected:(v){setState(()=>exportFormat=v);}, itemBuilder:(_)=>['WAV','MP3','M4A'].map((x)=>PopupMenuItem(value:x, child:Text(x))).toList(), child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.download_outlined)))]), body: Column(children: [Expanded(child: Row(children: [Expanded(child: _workspace()), SizedBox(width: 300, child: _inspector())]),), _bottomBar()]), floatingActionButton: FloatingActionButton.extended(onPressed: importAudio, icon: const Icon(Icons.add), label: const Text('Import Audio')));
  }

  Widget _workspace() => Column(children: [
    Container(height: 260, margin: const EdgeInsets.all(16), decoration: BoxDecoration(color: CreatorOSDesign.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: CreatorOSDesign.border)), child: Column(children: [
      Padding(padding: const EdgeInsets.all(14), child: Row(children: [const Icon(Icons.graphic_eq, color: CreatorOSDesign.cyan), const SizedBox(width: 10), Text(active?.name ?? 'No audio selected', style: const TextStyle(fontWeight: FontWeight.w800)), const Spacer(), Text(_fmt(playhead), style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])), const SizedBox(width: 12), IconButton(onPressed: togglePlay, icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_fill, size: 34))])),
      Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 14), child: CustomPaint(painter: _WavePainter(seed: active?.id.hashCode ?? 1, progress: active == null ? 0 : (active!.duration == 0 ? 0 : (playhead-active!.start)/active!.duration), grid: grid)),)),
    ])),
    Expanded(child: _timeline()),
  ]);

  Widget _timeline() => Container(margin: const EdgeInsets.fromLTRB(16,0,16,16), decoration: BoxDecoration(color: CreatorOSDesign.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: CreatorOSDesign.border)), child: Column(children: [
    Padding(padding: const EdgeInsets.all(12), child: Row(children: [const Text('TIMELINE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)), const SizedBox(width: 16), IconButton(tooltip:'Split', onPressed: split, icon: const Icon(Icons.content_cut)), IconButton(tooltip:'Delete', onPressed: deleteClip, icon: const Icon(Icons.delete_outline)), const Spacer(), IconButton(onPressed:()=>setState(()=>snap=!snap), icon: Icon(snap?Icons.grid_on:Icons.grid_off)), IconButton(onPressed:()=>setState(()=>grid=!grid), icon: Icon(grid?Icons.grid_4x4:Icons.grid_off)), IconButton(onPressed:()=>setState(()=>zoom=(zoom+0.25).clamp(.5,3.0)), icon: const Icon(Icons.zoom_in)), IconButton(onPressed:()=>setState(()=>zoom=(zoom-0.25).clamp(.5,3.0)), icon: const Icon(Icons.zoom_out))])),
    const Divider(height:1), Expanded(child: ListView.builder(itemCount: clips.length, itemBuilder:(context,i){final c=clips[i]; final is=i==selected; return GestureDetector(onTap:()=>setState(()=>selected=i), child: Container(height:88, margin:const EdgeInsets.fromLTRB(10,8,10,0), decoration:BoxDecoration(color:is?CreatorOSDesign.violet.withOpacity(.12):CreatorOSDesign.surface2, borderRadius:12, border:Border.all(color:is?CreatorOSDesign.violet:CreatorOSDesign.border)), child: Row(children:[SizedBox(width:150, child:Padding(padding:const EdgeInsets.all(12), child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[Text(c.name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800)),Text('${_fmt(c.duration)} • ${c.muted?'Muted':'Audio'}',style:const TextStyle(fontSize:11,color:CreatorOSDesign.muted))]))), Expanded(child: CustomPaint(painter:_WavePainter(seed:c.id.hashCode, progress:is?((playhead-c.start)/math.max(.01,c.duration)):0, grid:false))), const SizedBox(width:10)])));})),
  ]));

  Widget _inspector() => Container(color:CreatorOSDesign.surface, child: SingleChildScrollView(padding:const EdgeInsets.all(18), child: Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
    const Text('AUDIO INSPECTOR', style: TextStyle(fontSize:11,fontWeight:FontWeight.w900,color:CreatorOSDesign.muted)), const SizedBox(height:16),
    if(active==null) const Text('Select or import an audio clip.', style: TextStyle(color:CreatorOSDesign.muted)) else ...[
      Text(active!.name, maxLines:2, overflow:TextOverflow.ellipsis, style:const TextStyle(fontSize:18,fontWeight:FontWeight.w900)), const SizedBox(height:18),
      _slider('Volume',active!.volume,0,2,(v)=>setState(()=>active!.volume=v)),
      _slider('Pan',active!.pan,-1,1,(v)=>setState(()=>active!.pan=v)),
      _slider('Speed',active!.speed,.25,4,(v)=>setState(()=>active!.speed=v)),
      _slider('Fade In',active!.fadeIn,0,5,(v)=>setState(()=>active!.fadeIn=v)),
      _slider('Fade Out',active!.fadeOut,0,5,(v)=>setState(()=>active!.fadeOut=v)),
      _slider('EQ',active!.eqGain,-12,12,(v)=>setState(()=>active!.eqGain=v)),
      _slider('Compressor',active!.compressor,0,1,(v)=>setState(()=>active!.compressor=v)),
      _slider('Reverb',active!.reverb,0,1,(v)=>setState(()=>active!.reverb=v)),
      _slider('Limiter',active!.limiter,0,1,(v)=>setState(()=>active!.limiter=v)),
      _slider('Noise Gate',active!.gate,0,1,(v)=>setState(()=>active!.gate=v)),
      SwitchListTile(contentPadding:EdgeInsets.zero,value:active!.muted,onChanged:(v)=>setState(()=>active!.muted=v),title:const Text('Mute')), const SizedBox(height:8),
      const Text('AI / AUDIO PROCESSING',style:TextStyle(fontSize:11,fontWeight:FontWeight.w900,color:CreatorOSDesign.muted)), const SizedBox(height:8),
      DropdownButtonFormField<String>(value:preset, decoration:const InputDecoration(labelText:'Processing preset'), items:['Clean Voice','Noise Remove','Normalize','Podcast Master','Music Master'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(), onChanged:(v)=>setState(()=>preset=v??preset)), const SizedBox(height:10),
      FilledButton.icon(onPressed:processing?cancelExport:process,icon:Icon(processing?Icons.stop_circle_outlined:Icons.auto_fix_high),label:Text(processing?'Cancel':'Process Audio')), const SizedBox(height:18),
      const Text('TOOLS',style:TextStyle(fontSize:11,fontWeight:FontWeight.w900,color:CreatorOSDesign.muted)), const SizedBox(height:8),
      Wrap(spacing:8,runSpacing:8,children:['EQ','Compressor','Reverb','Limiter','Noise Gate'].map((x)=>OutlinedButton(onPressed:()=>setState(()=>status='$x enabled'),child:Text(x))).toList()),
    ]
  ]));

  Widget _slider(String label,double value,double min,double max,ValueChanged<double> fn)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(label)),Text(value.toStringAsFixed(2),style:const TextStyle(color:CreatorOSDesign.muted))]),Slider(value:value.clamp(min,max),min:min,max:max,onChanged:fn)]);

  Widget _bottomBar()=>Container(height:64,color:CreatorOSDesign.surface,child:Row(children:[const SizedBox(width:16),Icon(Icons.info_outline,size:18,color:CreatorOSDesign.muted),const SizedBox(width:8),Expanded(child:Text(status,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:CreatorOSDesign.muted))),Text(exportFormat,style:const TextStyle(fontWeight:FontWeight.w800)),const SizedBox(width:10),FilledButton.icon(onPressed:active==null||processing?null:exportAudio,icon:const Icon(Icons.ios_share),label:const Text('Export')),const SizedBox(width:16)]));
}

class _WavePainter extends CustomPainter {
  _WavePainter({required this.seed,required this.progress,required this.grid});
  final int seed; final double progress; final bool grid;
  @override void paint(Canvas canvas, Size size) {
    final p=Paint()..strokeWidth=1; final bars=math.max(30,(size.width/5).floor()); final r=math.Random(seed);
    if(grid){for(int x=0;x<size.width;x+=40){p.color=CreatorOSDesign.border.withOpacity(.5);canvas.drawLine(Offset(x.toDouble(),0),Offset(x.toDouble(),size.height),p);}}
    for(int i=0;i<bars;i++){final x=i*size.width/bars;final amp=(.12+r.nextDouble()*.82)*size.height*.45;final y=size.height/2; p.color=i/bars<progress?CreatorOSDesign.cyan:CreatorOSDesign.violet.withOpacity(.65);canvas.drawLine(Offset(x,y-amp),Offset(x,y+amp),p);}
    p.color=Colors.white.withOpacity(.9);p.strokeWidth=2;final px=(progress.clamp(0,1))*size.width;canvas.drawLine(Offset(px,0),Offset(px,size.height),p);
  }
  @override bool shouldRepaint(covariant _WavePainter old)=>old.seed!=seed||old.progress!=progress||old.grid!=grid;
}
