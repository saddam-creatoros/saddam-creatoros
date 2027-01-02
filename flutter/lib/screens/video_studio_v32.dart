import 'dart:async';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../services/production_api_v63.dart';
import '../models/editor_state.dart';
import '../services/render_api.dart';
import '../services/project_io.dart';
import '../services/media_controller.dart';
import '../services/project_validator.dart';
import '../widgets/pro_timeline.dart';

class VideoStudioV32 extends StatefulWidget {
  final String? creationPreset;
  const VideoStudioV32({super.key, this.creationPreset});
  @override State<VideoStudioV32> createState() => _VideoStudioV32State();
}

class _VideoStudioV32State extends State<VideoStudioV32> {
  final e = EditorState();
  final api = RenderApi();
  final Map<String,String> localFiles = {};
  final Map<String,List<int>> webFiles = {};
  String? activeRenderId;
  bool productionRender = false;
  final Map<String,String> productionAssetIds = {};
  double renderProgress = 0;
  Timer? autosaveTimer;
  VideoPlayerController? controller;
  Timer? poll;
  Timer? sync;
  String status = 'Ready';
  String? output;
  bool dirty = false;
  String resolution = '1080p';
  String fps = '30';
  String quality = 'High';
  bool showSafe = false;
  String format = 'MP4';
  String projectName = 'Untitled Project';
  String exportName = 'CreatorOS_Export';
  final List<String> exportHistory = [];
  DateTime? renderStartedAt;
  String? lastExportPath;
  String? creationPreset;
  bool _presetApplied = false;
  @override
  void initState() {
    super.initState();
    creationPreset = widget.creationPreset;
    if (creationPreset != null) _applyCreationPreset(creationPreset!);
    autosaveTimer = Timer.periodic(const Duration(seconds: 8), (_) async {
      try {
        await ProjectIO.autosave(
          e,
          resolution: resolution,
          fps: int.parse(fps),
          quality: quality,
          format: format,
          projectName: projectName,
          exportName: exportName,
        );
      } catch (_) {}
    });
  }

  void _applyCreationPreset(String preset) {
    if (_presetApplied) return;
    _presetApplied = true;
    switch (preset) {
      case 'Short / Reel / TikTok':
        resolution = '1080p'; fps = '30'; quality = 'High'; projectName = 'Social Short';
        break;
      case 'YouTube video':
        resolution = '1080p'; fps = '30'; quality = 'High'; projectName = 'YouTube Video';
        break;
      case 'Ad / Promo':
        resolution = '1080p'; fps = '30'; quality = 'High'; projectName = 'Ad Promo';
        break;
      case 'Tutorial / How-to':
        resolution = '1080p'; fps = '30'; quality = 'High'; projectName = 'Tutorial';
        break;
      case 'Vlog / Story':
        resolution = '1080p'; fps = '30'; quality = 'High'; projectName = 'Vlog Story';
        break;
      case 'Music video':
        resolution = '1080p'; fps = '30'; quality = 'High'; projectName = 'Music Video';
        break;
      case 'Improve video quality':
        resolution = '1080p'; fps = '30'; quality = 'High'; projectName = 'Video Enhancement';
        break;
    }
  }

  String _safeName(String value, {String fallback='CreatorOS_Export'}) {
    final cleaned = value.trim().replaceAll(RegExp(r'[^a-zA-Z0-9 _-]+'), '_').replaceAll(RegExp(r'\s+'), ' ');
    return cleaned.isEmpty ? fallback : cleaned;
  }

  Future<void> configureExportName() async {
    final c = TextEditingController(text: exportName);
    final value = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Export file name'),
      content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(labelText: 'File name', hintText: 'My_Video')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Use name'))],
    ));
    c.dispose();
    if (value != null && value.trim().isNotEmpty && mounted) setState(() => exportName = _safeName(value));
  }

  Future<void> saveProject() async {
    try {
      final ok = await ProjectIO.saveToFile(e, resolution: resolution, fps: int.parse(fps), quality: quality, format: format, projectName: projectName, exportName: exportName);
      if (mounted) setState(() { status = ok ? 'Project saved' : 'Save cancelled'; if(ok) dirty=false; });
    } catch (x) { if (mounted) setState(() => status = 'Save failed: $x'); }
  }

  Future<void> openProject() async {
    try {
      final raw = await ProjectIO.openFromFile();
      if (raw == null) return;
      final j = ProjectIO.inspect(raw);
      e.loadProjectJson(raw);
      final pr = (j['project'] as Map?)?.cast<String,dynamic>();
      final ex = (j['export'] as Map?)?.cast<String,dynamic>();
      if (ex != null) {
        setState(() {
          projectName = pr?['name']?.toString() ?? projectName;
          exportName = ex['name']?.toString() ?? exportName;
          resolution = ex['resolution']?.toString() ?? resolution;
          fps = '${ex['fps'] ?? fps}';
          quality = ex['quality']?.toString() ?? quality;
          format = ex['format']?.toString().toUpperCase() ?? format;
        });
      }
      if (mounted) setState(() { status = 'Project opened'; dirty=false; });
    } catch (x) { if (mounted) setState(() => status = 'Open failed: $x'); }
  }

  Future<void> restoreAutosave() async {
    try {
      final raw = await ProjectIO.restoreAutosave();
      if (raw == null) { if (mounted) _snack('No recovery project found'); return; }
      e.loadProjectJson(raw);
      if (mounted) setState(() { status = 'Recovered autosave'; dirty=false; });
    } catch (x) { if (mounted) setState(() => status = 'Recovery failed: $x'); }
  }

  @override void dispose(){ poll?.cancel(); sync?.cancel(); autosaveTimer?.cancel(); controller?.dispose(); e.dispose(); super.dispose(); }

  Future<void> importVideo() async {
    final r = await FilePicker.pickFile(type: FileType.video);
    if (r == null) return;
    final f = r;
    final bytes = await f.readAsBytes();
    setState(()=>status='Preparing ${f.name}…');
    try {
      final c = await createLocalVideoController(path: f.path, bytes: bytes);
      final id=DateTime.now().microsecondsSinceEpoch.toString();
      final remote = f.path != null ? await api.upload(f.path!) : await api.uploadBytes(bytes, f.name);
      final clip=EditorClip(id:id,name:f.name,kind:TrackKind.video,sourceDuration:c.value.duration,sourcePath:remote);
      e.addClip(clip,'v1');
      if (f.path != null) localFiles[id]=f.path!;
      webFiles[id]=bytes;
      await controller?.dispose();
      controller=c;
      sync?.cancel();
      sync=Timer.periodic(const Duration(milliseconds:200),(_){
        if(!mounted || controller==null) return;
        final p=controller!.value.position;
        if(controller!.value.isPlaying) e.setPlayhead(p);
      });
      setState(()=>{status='Imported ${f.name}'; dirty=true;});
    } catch(x){ setState(()=>status='Import failed: $x'); }
  }

  Future<void> _runAiEnhancement() async {
    final videos = e.tracks.where((t)=>t.kind==TrackKind.video).expand((t)=>t.clips).toList();
    if(videos.isEmpty){ _snack('Import a video first'); return; }
    final clip = e.selectedClip?.kind == TrackKind.video ? e.selectedClip! : videos.first;
    final bytes = webFiles[clip.id];
    if(bytes==null || bytes.isEmpty){ _snack('This video needs to be re-imported before AI enhancement.'); return; }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('creatoros_token');
    if(token==null || token.isEmpty){
      if(mounted) await showDialog<void>(
        context:context,
        builder:(ctx)=>AlertDialog(
          title:const Text('Sign in required'),
          content:const Text('AI enhancement uses CreatorOS production processing and requires your signed-in account.'),
          actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('OK'))],
        ),
      );
      return;
    }
    final production = CreatorOSProductionApiV63(token:token);
    try{
      setState(()=>status='Uploading video for AI enhancement…');
      final uploaded = await production.uploadAsset(name:clip.name,mimeType:'video/mp4',bytes:Uint8List.fromList(bytes));
      final assetId=uploaded['id']?.toString() ?? uploaded['assetId']?.toString();
      if(assetId==null) throw Exception('Production upload did not return an asset id.');
      final job=await production.enhanceVideo(assetId,lighting:true);
      final jobId=job['id']?.toString();
      if(jobId==null) throw Exception('AI enhancement job was not created.');
      setState(()=>status='AI enhancement started • 0%');
      Map<String,dynamic>? done;
      for(var i=0;i<240;i++){
        await Future<void>.delayed(const Duration(seconds:1));
        final current=await production.job(jobId);
        final state=current['status']?.toString()??'running';
        final progress=(current['progress'] as num?)?.toDouble()??0;
        if(mounted)setState(()=>status='AI enhancement • ${(progress*100).toStringAsFixed(0)}%');
        if(state=='completed'){done=current;break;}
        if(state=='failed' || state=='cancelled') throw Exception('AI enhancement $state.');
      }
      if(done==null) throw Exception('AI enhancement timed out. The job may still be visible in your processing history.');
      final downloadUrl=done['downloadUrl']?.toString();
      if(downloadUrl==null || downloadUrl.isEmpty) throw Exception('Enhanced output is ready but no download URL was returned.');
      setState(()=>status='Downloading enhanced result…');
      final response=await http.get(Uri.parse(downloadUrl));
      if(response.statusCode<200 || response.statusCode>=300) throw Exception('Enhanced result download failed (${response.statusCode}).');
      final enhancedBytes=response.bodyBytes;
      setState(()=>status='Adding enhanced result to timeline…');
      final sourcePath=await api.uploadBytes(enhancedBytes,'CreatorOS_AI_Enhanced.mp4');
      final enhancedController=await createLocalVideoController(path:null,bytes:enhancedBytes);
      final enhancedId=DateTime.now().microsecondsSinceEpoch.toString();
      e.addClip(EditorClip(
        id:enhancedId,
        name:'AI Enhanced • ${clip.name}',
        kind:TrackKind.video,
        sourceDuration:enhancedController.value.duration,
        sourcePath:sourcePath,
      ),'v1');
      webFiles[enhancedId]=enhancedBytes;
      await controller?.dispose();
      controller=enhancedController;
      sync?.cancel();
      sync=Timer.periodic(const Duration(milliseconds:200),(_){
        if(!mounted || controller==null)return;
        final p=controller!.value.position;
        if(controller!.value.isPlaying)e.setPlayhead(p);
      });
      setState(()=>{dirty=true,status='AI enhancement complete • Enhanced clip added'});
    }catch(x){ if(mounted)setState(()=>status='AI enhancement failed: $x'); }
  }

  Future<double> _resolveAudioDuration(String sourcePath,{String? localPath}) async {
    AudioPlayer? probe;
    try {
      probe = AudioPlayer();
      if(localPath!=null && localPath.isNotEmpty){
        final d=await probe.setFilePath(localPath);
        if(d!=null && d>Duration.zero)return d.inMilliseconds/1000.0;
      }else{
        final url = sourcePath.startsWith('http')
            ? sourcePath
            : '${api.baseUrl.isEmpty ? Uri.base.origin : api.baseUrl}$sourcePath';
        final d=await probe.setUrl(url);
        if(d!=null && d>Duration.zero)return d.inMilliseconds/1000.0;
      }
    } catch (_) {
      // Some browser/local sources do not expose duration metadata.
    } finally {
      await probe?.dispose();
    }
    return 60.0;
  }

  Future<void> importAudio() async {
    final r = await FilePicker.pickFile(type: FileType.audio);
    if (r == null) return;
    final f=r; final bytes=await f.readAsBytes(); setState(()=>status='Uploading audio…');
    try{
      final remote = f.path != null ? await api.upload(f.path!) : await api.uploadBytes(bytes, f.name);
      final duration=await _resolveAudioDuration(remote,localPath:f.path);
      final id=DateTime.now().microsecondsSinceEpoch.toString();
      final c=EditorClip(id:id,name:f.name,kind:TrackKind.audio,sourceDuration:Duration(milliseconds:(duration*1000).round()),sourcePath:remote);
      e.addClipAt(c,'a1',e.playhead);
      webFiles[id]=bytes;
      setState(()=>{dirty=true,status='Audio added • ${duration.toStringAsFixed(1)}s'});
    }catch(x){setState(()=>status='Audio import failed: $x');}
  }

  Future<void> _extractAudioFromSelectedVideo() async {
    final selected=e.selectedClip;
    final videos=e.tracks.where((t)=>t.kind==TrackKind.video).expand((t)=>t.clips).toList();
    final video=selected?.kind==TrackKind.video ? selected : (videos.isEmpty?null:videos.first);
    if(video==null){_snack('Select or import a video first');return;}
    final bytes=webFiles[video.id];
    if(bytes==null || bytes.isEmpty){_snack('Re-import this video before extracting its sound.');return;}
    final prefs=await SharedPreferences.getInstance();
    final token=prefs.getString('creatoros_token');
    if(token==null || token.isEmpty){
      await showDialog<void>(
        context:context,
        builder:(ctx)=>AlertDialog(
          title:const Text('Sign in required'),
          content:const Text('CreatorOS extracts the soundtrack with the production FFmpeg engine so the result becomes a real, editable audio file. Sign in to use Extract Audio.'),
          actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('OK'))],
        ),
      );
      return;
    }
    final production=CreatorOSProductionApiV63(token:token);
    try{
      setState(()=>status='Preparing audio extraction…');
      final uploaded=await production.uploadAsset(name:video.name,mimeType:'video/mp4',bytes:Uint8List.fromList(bytes));
      final assetId=uploaded['id']?.toString() ?? uploaded['assetId']?.toString();
      if(assetId==null)throw Exception('Production upload did not return an asset id.');
      final job=await production.extractAudio(assetId);
      final jobId=job['id']?.toString();
      if(jobId==null)throw Exception('Audio extraction job was not created.');
      setState(()=>status='Extracting audio • 0%');
      Map<String,dynamic>? done;
      for(var i=0;i<240;i++){
        await Future<void>.delayed(const Duration(seconds:1));
        final current=await production.job(jobId);
        final state=current['status']?.toString()??'running';
        final progress=(current['progress'] as num?)?.toDouble()??0;
        if(mounted)setState(()=>status='Extracting audio • ${progress.toStringAsFixed(0)}%');
        if(state=='completed'){done=current;break;}
        if(state=='failed'||state=='cancelled')throw Exception('Audio extraction $state.');
      }
      if(done==null)throw Exception('Audio extraction timed out. The job may still be visible in processing history.');
      final downloadUrl=done['downloadUrl']?.toString();
      if(downloadUrl==null||downloadUrl.isEmpty)throw Exception('Extraction completed but no download URL was returned.');
      final response=await http.get(Uri.parse(downloadUrl));
      if(response.statusCode<200||response.statusCode>=300)throw Exception('Extracted audio download failed (${response.statusCode}).');
      final audioBytes=response.bodyBytes;
      setState(()=>status='Adding extracted audio to timeline…');
      final sourcePath=await api.uploadBytes(audioBytes,'CreatorOS_Extracted_Audio.wav');
      final audioId=DateTime.now().microsecondsSinceEpoch.toString();
      final extracted=EditorClip(
        id:audioId,
        name:'Extracted • ${video.name}',
        kind:TrackKind.audio,
        sourceDuration:video.sourceDuration,
        start:video.start,
        trimIn:video.trimIn,
        trimOut:video.trimOut,
        speed:video.speed,
        sourcePath:sourcePath,
      );
      e.addClipAt(extracted,'a1',video.start);
      e.select(video.id,'v1');
      e.setVolume(0);
      e.select(audioId,'a1');
      webFiles[audioId]=audioBytes;
      setState(()=>{dirty=true,status='Audio extracted • original video sound removed • track ready to move'});
    }catch(x){if(mounted)setState(()=>status='Audio extraction failed: $x');}
  }

  Future<void> _replaceSelectedVideoAudio() async {
    final selected=e.selectedClip;
    final videos=e.tracks.where((t)=>t.kind==TrackKind.video).expand((t)=>t.clips).toList();
    final video=selected?.kind==TrackKind.video ? selected : (videos.isEmpty?null:videos.first);
    if(video==null){_snack('Select or import a video first');return;}
    final r=await FilePicker.pickFile(type:FileType.audio);
    if(r==null)return;
    final f=r; final bytes=await f.readAsBytes();
    try{
      setState(()=>status='Adding replacement audio…');
      final remote=f.path!=null?await api.upload(f.path!):await api.uploadBytes(bytes,f.name);
      final duration=await _resolveAudioDuration(remote,localPath:f.path);
      e.select(video.id,'v1');
      e.setVolume(0);
      final audioId=DateTime.now().microsecondsSinceEpoch.toString();
      final replacement=EditorClip(
        id:audioId,
        name:'Replacement • ${f.name}',
        kind:TrackKind.audio,
        sourceDuration:Duration(milliseconds:(duration*1000).round()),
        start:video.start,
        sourcePath:remote,
      );
      e.addClipAt(replacement,'a1',video.start);
      webFiles[audioId]=bytes;
      setState(()=>{dirty=true,status='Original sound muted • replacement audio placed at video start'});
    }catch(x){if(mounted)setState(()=>status='Audio replacement failed: $x');}
  }

  Future<void> _removeOriginalVideoSound() async {
    final selected=e.selectedClip;
    final videos=e.tracks.where((t)=>t.kind==TrackKind.video).expand((t)=>t.clips).toList();
    final video=selected?.kind==TrackKind.video ? selected : (videos.isEmpty?null:videos.first);
    if(video==null){_snack('Select or import a video first');return;}
    e.select(video.id,'v1');
    e.setVolume(0);
    setState(()=>{dirty=true,status='Original video sound removed • picture kept intact'});
  }

  Future<void> _showAudioWorkflow() async {
    await showModalBottomSheet<void>(
      context:context,
      backgroundColor:const Color(0xff111114),
      isScrollControlled:true,
      builder:(ctx)=>SafeArea(child:Padding(
        padding:const EdgeInsets.fromLTRB(18,18,18,24),
        child:ConstrainedBox(
          constraints:const BoxConstraints(maxWidth:720),
          child:ListView(shrinkWrap:true,children:[
            Row(children:[const Expanded(child:Text('Audio for your video',style:TextStyle(fontSize:21,fontWeight:FontWeight.w900))),IconButton(tooltip:'Close',onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close))]),
            const SizedBox(height:6),
            const Text('Remove the original sound, extract it as an editable track, or replace it with audio you choose. Extracted audio starts aligned with the video so you can move it anywhere on the timeline.',style:TextStyle(color:Colors.white54)),
            const SizedBox(height:16),
            _audioAction(ctx,'Import audio / music','Add a music, voiceover or sound-effect file to the audio track.',Icons.library_music,importAudio),
            _audioAction(ctx,'Extract audio from video','Turn the selected video soundtrack into a real editable audio file.',Icons.call_split,_extractAudioFromSelectedVideo),
            _audioAction(ctx,'Replace video sound','Mute the selected video sound and place a chosen audio file at the same start.',Icons.swap_horiz,_replaceSelectedVideoAudio),
            _audioAction(ctx,'Remove original sound','Keep the picture and silence the selected video clip.',Icons.volume_off,_removeOriginalVideoSound),
          ]),
        ),
      )),
    );
  }

  Widget _audioAction(BuildContext ctx,String title,String body,IconData icon,VoidCallback action)=>Container(
    margin:const EdgeInsets.only(bottom:10),
    decoration:BoxDecoration(color:const Color(0xff18181d),borderRadius:BorderRadius.circular(14),border:Border.all(color:Colors.white10)),
    child:ListTile(
      leading:CircleAvatar(backgroundColor:const Color(0x1fa78bfa),child:Icon(icon,color:const Color(0xffa78bfa))),
      title:Text(title,style:const TextStyle(fontWeight:FontWeight.w800)),
      subtitle:Text(body,style:const TextStyle(color:Colors.white54,fontSize:12)),
      trailing:const Icon(Icons.chevron_right_rounded),
      onTap:(){Navigator.pop(ctx);action();},
    ),
  );

  Future<void> render() async {
    final local=ProjectValidator.validate(e,resolution:resolution,fps:int.parse(fps),quality:quality);
    if(!local.isValid){setState(()=>status='Export blocked: ${local.errors.first}');return;}
    setState(()=>status='Checking project…');
    try{
      final projectJson=e.saveProjectJson(resolution: resolution, fps: int.parse(fps), quality: quality, format: format, projectName: projectName, exportName: exportName);
      final project=ProjectIO.inspect(projectJson);
      final prefs=await SharedPreferences.getInstance();
      final token=prefs.getString('creatoros_token');
      final media=e.tracks.where((t)=>t.kind==TrackKind.video||t.kind==TrackKind.audio||t.kind==TrackKind.overlay).expand((t)=>t.clips).toList();
      final canUseProduction=token!=null && token.isNotEmpty && media.every((c)=>webFiles[c.id]?.isNotEmpty==true);

      if(canUseProduction){
        final production=CreatorOSProductionApiV63(token:token);
        final mappings=<Map<String,String>>[];
        setState(()=>status='Preparing production render…');
        for(final clip in media){
          var assetId=productionAssetIds[clip.id];
          if(assetId==null){
            final bytes=webFiles[clip.id]!;
            final lowerName=clip.name.toLowerCase();
            final mime=clip.kind==TrackKind.video?'video/mp4':(lowerName.endsWith('.wav')?'audio/wav':lowerName.endsWith('.m4a')?'audio/mp4':lowerName.endsWith('.aac')?'audio/aac':'audio/mpeg');
            final uploaded=await production.uploadAsset(name:clip.name,mimeType:mime,bytes:Uint8List.fromList(bytes));
            assetId=uploaded['id']?.toString() ?? uploaded['assetId']?.toString();
            if(assetId==null) throw Exception('Production asset upload did not return an asset id.');
            productionAssetIds[clip.id]=assetId;
          }
          mappings.add({'clipId':clip.id,'assetId':assetId});
        }
        final submitted=await production.renderProject(project,mappings);
        final id=submitted['id']?.toString();
        if(id==null) throw Exception('Production render job was not created.');
        renderStartedAt=DateTime.now();
        activeRenderId=id; productionRender=true; renderProgress=0; poll?.cancel();
        setState(()=>status='Production render queued • 0%');
        poll=Timer.periodic(const Duration(seconds:1),(t)async{
          try{
            final j=await production.job(id);
            final p=((j['progress'] as num?)?.toDouble() ?? 0)/100;
            final state=j['status']?.toString()??'running';
            if(mounted)setState(()=>{status='Production render • ${(p*100).toStringAsFixed(0)}%',renderProgress:p});
            if(state=='completed'){
              output=j['downloadUrl']?.toString();
              renderStartedAt=null;t.cancel();activeRenderId=null;productionRender=false;renderProgress=1;
              if(mounted)setState(()=>status='Production render complete • Ready to download');
            }else if(state=='failed'||state=='cancelled'){
              t.cancel();activeRenderId=null;productionRender=false;renderStartedAt=null;
              if(mounted)setState(()=>status='Production render $state');
            }
          }catch(x){}
        });
        return;
      }

      if(token==null || token.isEmpty){
        setState(()=>status='Production render unavailable without sign-in • Using local render');
      }else{
        setState(()=>status='Some media is not available for cloud render • Using existing render');
      }
      final check=await api.preflight(projectJson);
      if(check['ok']!=true){final errors=(check['errors'] as List? ?? const []).join(' • ');setState(()=>status='Export blocked: $errors');return;}
      setState(()=>status='Submitting $resolution • ${fps}fps • $quality…');
      final id=await api.render(projectJson);
      renderStartedAt=DateTime.now();
      activeRenderId=id; productionRender=false; renderProgress=0; poll?.cancel();
      poll=Timer.periodic(const Duration(seconds:1),(t)async{
        try{final j=await api.job(id);
          final p=(j['progress'] as num?)?.toDouble() ?? 0;
          if(mounted)setState(()=>{status='${j['status']} • ${(p*100).toStringAsFixed(0)}%',renderProgress:p});
          if(j['status']=='done'){output='${api.baseUrl}${j['output']}'; renderStartedAt=null;t.cancel();activeRenderId=null;renderProgress=1;if(mounted)setState(()=>status='Render complete • Ready to download');}
          if(j['status']=='error' || j['status']=='cancelled'){t.cancel();activeRenderId=null;renderStartedAt=null;if(mounted)setState(()=>status='Render ${j['status']}');}
        }catch(x){}
      });
    }catch(x){setState(()=>status='Render failed: $x');}
  }

  Future<void> cancelRender() async {
    final id=activeRenderId; if(id==null)return;
    try {
      if(productionRender){
        final prefs=await SharedPreferences.getInstance();
        final token=prefs.getString('creatoros_token');
        if(token==null || token.isEmpty) throw Exception('Sign in required to cancel production render.');
        await CreatorOSProductionApiV63(token:token).cancelJob(id);
      }else{
        await api.cancel(id);
      }
      poll?.cancel(); activeRenderId=null; productionRender=false;
      if(mounted)setState(()=>status='Render cancelled');
    }catch(x){ if(mounted)setState(()=>status='Cancel failed: $x'); }
  }

  Future<void> downloadExport() async {
    final url = output;
    if (url == null) {
      _snack('Export a video first');
      return;
    }
    try {
      setState(() => status = 'Preparing download…');
      final bytes = await api.downloadOutput(url);
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Save CreatorOS export',
        fileName: '${_safeName(exportName)}_$stamp.mp4',
        bytes: Uint8List.fromList(bytes),
        type: FileType.custom,
        allowedExtensions: ['mp4'],
      );
      if (!mounted) return;
      setState(() => status = saved == null ? 'Download cancelled' : 'Saved export successfully');
      if (saved != null) { lastExportPath=saved; exportHistory.insert(0, saved); if(exportHistory.length>10) exportHistory.removeLast(); _snack('Saved to: $saved'); }
    } catch (x) {
      if (mounted) setState(() => status = 'Download failed: $x');
    }
  }

  Future<void> showExportHistory() async {
    await showDialog<void>(context: context, builder: (ctx)=>AlertDialog(title:const Text('Export History'),content:SizedBox(width:620,height:360,child:exportHistory.isEmpty?const Center(child:Text('No exports saved in this session.')):ListView.builder(itemCount:exportHistory.length,itemBuilder:(_,i)=>ListTile(leading:const Icon(Icons.movie_outlined),title:Text(exportHistory[i].split(RegExp(r'[/\\]')).last),subtitle:Text(exportHistory[i],maxLines:2,overflow:TextOverflow.ellipsis)))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close'))]));
  }

  Future<void> configureProjectName() async {
    final c = TextEditingController(text: projectName);
    final value = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Project name'),
      content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(labelText: 'Project name')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Save'))],
    ));
    c.dispose();
    if (value != null && value.trim().isNotEmpty && mounted) setState(() { projectName = _safeName(value, fallback:'Untitled Project'); dirty=true; });
  }

  void togglePlay(){final c=controller;if(c==null)return;if(c.value.isPlaying){c.pause();}else{c.play();}setState((){});}
  void seekRelative(int seconds){final c=controller;if(c==null)return;final p=c.value.position+Duration(seconds:seconds);final d=c.value.duration;final cl=p<Duration.zero?Duration.zero:(p>d?d:p);c.seekTo(cl);e.setPlayhead(cl);}
  void seekFrame(int direction){final c=controller;if(c==null)return;final frame=Duration(microseconds:(1000000/int.parse(fps)).round());final p=c.value.position+Duration(microseconds:frame.inMicroseconds*direction);final d=c.value.duration;final cl=p<Duration.zero?Duration.zero:(p>d?d:p);c.pause();c.seekTo(cl);e.setPlayhead(cl);setState((){});}
  void addCaption(){final id=DateTime.now().microsecondsSinceEpoch.toString();e.addClip(EditorClip(id:id,name:'Caption',kind:TrackKind.text,sourceDuration:const Duration(seconds:5),start:e.playhead,text:'Your caption',fontSize:52),'t1'); setState(()=>dirty=true);}

  Future<void> _showCaptionWorkflow() async {
    final text = TextEditingController(text: 'Your caption');
    final seconds = TextEditingController(text: '5');
    var style = 'Clean';
    final result = await showModalBottomSheet<({String text, double seconds, String style})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xff111114),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheetState) {
        final bottom = MediaQuery.of(ctx).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, 24 + bottom),
          child: SafeArea(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                shrinkWrap: true,
                children: [
                  Row(children:[
                    const Expanded(child:Text('Text & Captions',style:TextStyle(fontSize:21,fontWeight:FontWeight.w900))),
                    IconButton(tooltip:'Close',onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close)),
                  ]),
                  const SizedBox(height:6),
                  const Text('Add readable text without learning editing terminology. Automatic speech transcription is not connected in V66, so CreatorOS will not pretend to generate it.',style:TextStyle(color:Colors.white54)),
                  const SizedBox(height:16),
                  TextField(controller:text,maxLines:3,autofocus:true,decoration:const InputDecoration(labelText:'What should appear on screen?',hintText:'Type your caption…')),
                  const SizedBox(height:10),
                  TextField(controller:seconds,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'How long should it stay visible?',suffixText:'seconds')),
                  const SizedBox(height:10),
                  DropdownButtonFormField<String>(
                    value:style,
                    decoration:const InputDecoration(labelText:'Style'),
                    items:const [
                      DropdownMenuItem(value:'Clean',child:Text('Clean')),
                      DropdownMenuItem(value:'Bold',child:Text('Bold')),
                      DropdownMenuItem(value:'Large',child:Text('Large')),
                    ],
                    onChanged:(v)=>setSheetState(()=>style=v??'Clean'),
                  ),
                  const SizedBox(height:16),
                  Row(children:[
                    Expanded(child:OutlinedButton.icon(onPressed:()=>_showUnavailableCaptionAI(ctx),icon:const Icon(Icons.auto_awesome),label:const Text('Auto captions'))),
                    const SizedBox(width:10),
                    Expanded(child:FilledButton.icon(
                      onPressed:(){
                        final value=text.text.trim();
                        final duration=double.tryParse(seconds.text.trim()) ?? 5;
                        if(value.isEmpty || duration <= 0) return;
                        Navigator.pop(ctx,(text:value,seconds:duration.clamp(.5,60).toDouble(),style:style));
                      },
                      icon:const Icon(Icons.add),label:const Text('Add caption'),
                    )),
                  ]),
                  const SizedBox(height:12),
                  const Text('Tip: add captions after your spoken edit is stable. If you later cut or reorder the video, review caption timing again.',style:TextStyle(color:Colors.white38,fontSize:11)),
                ],
              ),
            ),
          ),
        );
      }),
    );
    text.dispose();
    seconds.dispose();
    if(result==null || !mounted) return;
    final size = switch(result.style) {
      'Bold' => 64.0,
      'Large' => 76.0,
      _ => 52.0,
    };
    final id=DateTime.now().microsecondsSinceEpoch.toString();
    e.addClip(EditorClip(id:id,name:result.style == 'Clean' ? 'Caption' : result.style + ' Caption',kind:TrackKind.text,sourceDuration:Duration(milliseconds:(result.seconds*1000).round()),start:e.playhead,text:result.text,fontSize:size),'t1');
    setState((){dirty=true;status='Caption added';});
  }

  Future<void> _showUnavailableCaptionAI(BuildContext parent) async {
    await showDialog<void>(
      context: parent,
      builder:(ctx)=>AlertDialog(
        title:const Text('Auto captions'),
        content:const Text('Automatic speech-to-text captions are not connected to the CreatorOS V66 backend yet. Manual captions are ready now; automatic generation will be enabled only after the transcription service is actually connected and verified.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Got it'))],
      ),
    );
  }

  void _command(String key){
    switch(key){
      case 'play': togglePlay(); break;
      case 'split': e.splitSelected(); setState(()=>dirty=true); break;
      case 'delete': e.deleteSelected(); setState(()=>dirty=true); break;
      case 'undo': e.undo(); setState(()=>dirty=true); break;
      case 'redo': e.redo(); setState(()=>dirty=true); break;
      case 'left': seekRelative(-1); break;
      case 'right': seekRelative(1); break;
      case 'frameLeft': seekFrame(-1); break;
      case 'frameRight': seekFrame(1); break;
    }
  }

  @override Widget build(BuildContext context)=>Shortcuts(
    shortcuts: const <ShortcutActivator,Intent>{
      SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      SingleActivator(LogicalKeyboardKey.keyS): _CreatorCommandIntent('split'),
      SingleActivator(LogicalKeyboardKey.delete): _CreatorCommandIntent('delete'),
      SingleActivator(LogicalKeyboardKey.backspace): _CreatorCommandIntent('delete'),
      SingleActivator(LogicalKeyboardKey.keyZ, control:true): _CreatorCommandIntent('undo'),
      SingleActivator(LogicalKeyboardKey.keyZ, meta:true): _CreatorCommandIntent('undo'),
      SingleActivator(LogicalKeyboardKey.keyZ, control:true, shift:true): _CreatorCommandIntent('redo'),
      SingleActivator(LogicalKeyboardKey.keyZ, meta:true, shift:true): _CreatorCommandIntent('redo'),
      SingleActivator(LogicalKeyboardKey.arrowLeft): _CreatorCommandIntent('left'),
      SingleActivator(LogicalKeyboardKey.arrowRight): _CreatorCommandIntent('right'),
      SingleActivator(LogicalKeyboardKey.comma): _CreatorCommandIntent('frameLeft'),
      SingleActivator(LogicalKeyboardKey.period): _CreatorCommandIntent('frameRight'),
    },
    child: Actions(
      actions: <Type,Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { _command('play'); return null; }),
        _CreatorCommandIntent: CallbackAction<_CreatorCommandIntent>(onInvoke: (i) { _command(i.command); return null; }),
      },
      child: Scaffold(

    backgroundColor:const Color(0xff09090b),
    appBar:AppBar(backgroundColor:const Color(0xff111114),title:const Row(children:[const Tooltip(message:'Professional Video Studio',child:Text('CreatorOS • Video Studio',style:TextStyle(fontWeight:FontWeight.w800))),const SizedBox(width:8),if(dirty)const Tooltip(message:'Unsaved changes are protected by autosave',child:Icon(Icons.circle,size:8,color:Colors.amber))]),actions:[
      IconButton(tooltip:'Undo',onPressed:()=>setState(()=>e.undo()),icon:const Icon(Icons.undo)),IconButton(tooltip:'Redo',onPressed:()=>setState(()=>e.redo()),icon:const Icon(Icons.redo)),IconButton(tooltip:'Search tools',onPressed:_showToolSearch,icon:const Icon(Icons.search_rounded)),IconButton(tooltip:'Open project',onPressed:openProject,icon:const Icon(Icons.folder_open_outlined)),IconButton(tooltip:'Recover autosave',onPressed:restoreAutosave,icon:const Icon(Icons.restore)),IconButton(tooltip:'Project name',onPressed:configureProjectName,icon:const Icon(Icons.drive_file_rename_outline)),IconButton(tooltip:'Save project',onPressed:saveProject,icon:const Icon(Icons.save_outlined)),
      PopupMenuButton<String>(initialValue:resolution,onSelected:(v)=>setState(()=>resolution=v),itemBuilder:(_)=>['720p','1080p','4K'].map((v)=>PopupMenuItem(value:v,child:Text(v))).toList(),child:Padding(padding:const EdgeInsets.all(8),child:Text(resolution))),
      PopupMenuButton<String>(initialValue:format,onSelected:(v)=>setState(()=>format=v),itemBuilder:(_)=>['MP4'].map((v)=>PopupMenuItem(value:v,child:Text(v))).toList(),child:Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:Text(format))),
      if(output!=null) Padding(padding:const EdgeInsets.only(right:6),child:OutlinedButton.icon(onPressed:configureExportName,icon:const Icon(Icons.drive_file_rename_outline),label:const Text('Name'))),if(output!=null) Padding(padding:const EdgeInsets.only(right:8),child:OutlinedButton.icon(onPressed:downloadExport,icon:const Icon(Icons.download_outlined),label:const Text('Download'))),if(exportHistory.isNotEmpty) Padding(padding:const EdgeInsets.only(right:8),child:IconButton(tooltip:'Export history',onPressed:showExportHistory,icon:const Icon(Icons.history))),
      Padding(padding:const EdgeInsets.only(right:12),child:FilledButton.icon(onPressed:activeRenderId==null?render:cancelRender,icon:Icon(activeRenderId==null?Icons.file_upload_outlined:Icons.stop_circle_outlined),label:Text(activeRenderId==null?'Export':'Cancel')))
    ]),
    body:LayoutBuilder(builder:(context,constraints){
      final compact=constraints.maxWidth<1000;
      return Column(children:[
        Expanded(child:compact
          ? Column(children:[
              Expanded(child:_preview()),
              SizedBox(height:58,child:_compactToolRail()),
            ])
          : Row(children:[_toolRail(),Expanded(child:_preview()),_inspector()])
        ),
        SizedBox(height:compact?280:350,child:ProTimelineV10(editor:e)),
        _bottomBar(),
      ]);
    })));

  Widget _toolRail()=>Container(
    width:86,
    color:const Color(0xff111114),
    child:Column(children:[
      _tool(Icons.video_file,'Import',importVideo),
      _tool(Icons.lightbulb_outline,'Guide',_showBeginnerGuide),
      _tool(Icons.audiotrack,'Audio',_showAudioWorkflow),
      _tool(Icons.subtitles,'Captions',_showCaptionWorkflow),
      _tool(Icons.tune,'Tools',_showToolCenter),
      _tool(Icons.auto_fix_high,'AI Enhance',_runAiEnhancement),
      _tool(Icons.tune,'Snap',()=>setState(()=>e.toggleSnapping())),
      _tool(Icons.swap_horiz,e.rippleMode?'Ripple ON':'Ripple',_toggleRippleWithExplanation),
      const Spacer(),
      _tool(Icons.aspect_ratio,'Safe area',()=>setState(()=>showSafe=!showSafe)),
    ]),
  );
  Widget _tool(IconData i,String s,VoidCallback f)=>Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Tooltip(message:s,child:IconButton(onPressed:f,icon:Icon(i))));
  Widget _compactToolRail()=>Container(color:const Color(0xff111114),padding:const EdgeInsets.symmetric(horizontal:8),child:ListView(scrollDirection:Axis.horizontal,children:[
    _compactTool(Icons.video_file,'Import',importVideo),_compactTool(Icons.audiotrack,'Audio',_showAudioWorkflow),_compactTool(Icons.subtitles,'Captions',_showCaptionWorkflow),_compactTool(Icons.tune,'Tools',_showToolCenter),_compactTool(Icons.auto_fix_high,'AI Enhance',_runAiEnhancement),_compactTool(Icons.search_rounded,'Find',_showToolSearch),_compactTool(Icons.aspect_ratio,'Safe',()=>setState(()=>showSafe=!showSafe)),_compactTool(Icons.tune,'Inspector',_showMobileInspector),
  ]));
  Widget _compactTool(IconData icon,String label,VoidCallback action)=>Padding(padding:const EdgeInsets.symmetric(horizontal:3,vertical:5),child:OutlinedButton.icon(onPressed:action,icon:Icon(icon,size:17),label:Text(label)));
  Future<void> _showMobileInspector() async {
    await showModalBottomSheet<void>(context:context,isScrollControlled:true,backgroundColor:const Color(0xff111114),builder:(ctx)=>SafeArea(child:ConstrainedBox(constraints:const BoxConstraints(maxHeight:620),child:Padding(padding:const EdgeInsets.fromLTRB(12,12,12,18),child:Column(children:[
      Row(children:[const Expanded(child:Text('Inspector',style:TextStyle(fontSize:19,fontWeight:FontWeight.w800))),IconButton(tooltip:'Close inspector',onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close))]),
      const Divider(),Expanded(child:_inspector()),
    ])))));
  }

  Future<void> _showBeginnerGuide() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xff111114),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18,18,18,24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth:720,maxHeight:620),
            child: ListView(children:[
              Row(children:[
                const Expanded(child:Text('Make your video',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900))),
                IconButton(tooltip:'Close',onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close)),
              ]),
              const SizedBox(height:6),
              const Text('You do not need to know editing terms. Follow the outcome you want, then use the professional tools when you need more control.',style:TextStyle(color:Colors.white60)),
              const SizedBox(height:18),
              _guideStep(ctx,'1','Bring in your footage','Start with a video from your device.',Icons.video_file_outlined,importVideo),
              _guideStep(ctx,'2','Clean up the story','Select a clip, move the playhead, then split, trim or delete what you do not need.',Icons.content_cut,()=>_showToolCenter()),
              _guideStep(ctx,'3','Make it understandable','Add captions or audio. Use Text & Captions to choose the words, duration and a simple style.',Icons.subtitles,_showCaptionWorkflow),
              _guideStep(ctx,'4','Finish & export','Choose resolution and quality, then export when the preview looks right.',Icons.ios_share,render),
              const SizedBox(height:10),
              const Text('Professional controls remain available in Inspector, Tool Center and keyboard shortcuts.',style:TextStyle(color:Colors.white38,fontSize:11)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _guideStep(BuildContext ctx,String number,String title,String body,IconData icon,VoidCallback action)=>Container(
    margin:const EdgeInsets.only(bottom:10),
    padding:const EdgeInsets.all(14),
    decoration:BoxDecoration(color:const Color(0xff18181d),borderRadius:BorderRadius.circular(16),border:Border.all(color:Colors.white10)),
    child:Row(children:[
      CircleAvatar(radius:15,child:Text(number)),
      const SizedBox(width:12),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(title,style:const TextStyle(fontWeight:FontWeight.w800)),
        const SizedBox(height:4),
        Text(body,style:const TextStyle(color:Colors.white54,fontSize:12)),
      ])),
      const SizedBox(width:8),
      OutlinedButton.icon(onPressed:(){Navigator.pop(ctx);action();},icon:Icon(icon,size:17),label:Text(title)),
    ]),
  );

  Widget _preview()=>Container(color:Colors.black,child:Stack(children:[Center(child:controller==null?Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.ondemand_video,size:64,color:Colors.white24),const SizedBox(height:10),const Text('Start with your footage',style:TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w700)),const SizedBox(height:6),const Text('Import a video, then trim, caption, enhance and export.',textAlign:TextAlign.center,style:TextStyle(color:Colors.white54,fontSize:12)),const SizedBox(height:12),FilledButton.icon(onPressed:importVideo,icon:const Icon(Icons.video_file_outlined),label:const Text('Import video'))]):AspectRatio(aspectRatio:controller!.value.aspectRatio,child:VideoPlayer(controller!))),if(showSafe)Positioned.fill(child:IgnorePointer(child:CustomPaint(painter:SafeAreaPainter()))),if(controller!=null)Positioned(left:20,bottom:20,child:Row(children:[_round(Icons.replay_10,()=>seekRelative(-10)),const SizedBox(width:8),_round(controller!.value.isPlaying?Icons.pause:Icons.play_arrow,togglePlay),const SizedBox(width:8),_round(Icons.forward_10,()=>seekRelative(10))]))]));
  Widget _round(IconData i,VoidCallback f)=>Material(color:Colors.white12,borderRadius:BorderRadius.circular(30),child:InkWell(onTap:f,borderRadius:BorderRadius.circular(30),child:Padding(padding:const EdgeInsets.all(10),child:Icon(i,color:Colors.white))));

  void _toggleRippleWithExplanation(){
    e.toggleRipple();
    setState(()=>dirty=true);
    _snack(
      e.rippleMode
        ? 'Ripple ON • deleting a section moves later clips together across the timeline.'
        : 'Ripple OFF • deleting a clip leaves later clips where they are.',
    );
  }

  void _toggleLinkedMedia(){
    final c=e.selectedClip;
    if(c==null){_snack('Select a video or audio clip first');return;}
    if(c.linkedClipId!=null){
      e.unlinkSelected();
      setState(()=>dirty=true);
      _snack('Video and audio are no longer linked');
      return;
    }
    final other=e.findLinkCandidate(c);
    if(other==null){
      _snack('Select a video and audio clip that start within 0.5s, then link them.');
      return;
    }
    e.linkClips(c.id,other.id);
    setState(()=>dirty=true);
    _snack('Video and audio linked • edits will stay together');
  }

  Widget _inspector()=>Container(width:300,color:const Color(0xff111114),padding:const EdgeInsets.all(14),child:AnimatedBuilder(animation:e,builder:(_,__) {final c=e.selectedClip;if(c==null)return const Center(child:Text('Select a clip'));return ListView(children:[const Text('Inspector',style:TextStyle(fontSize:19,fontWeight:FontWeight.w800)),const SizedBox(height:14),Text(c.name,style:const TextStyle(fontWeight:FontWeight.w700)),const SizedBox(height:14),
    const Text('Timing',style:TextStyle(fontWeight:FontWeight.bold)),Text('Start ${c.start.inMilliseconds/1000}s • Duration ${c.timelineDuration.inMilliseconds/1000}s'),const SizedBox(height:8),
    DropdownButtonFormField<double>(value:c.speed,decoration:const InputDecoration(labelText:'Speed'),items:const[.25,.5,1,1.5,2,4].map((v)=>DropdownMenuItem(value:v,child:Text('${v}x'))).toList(),onChanged:(v)=>e.setSpeed(v??1)),
    const SizedBox(height:12),const Text('Color Grade',style:TextStyle(fontWeight:FontWeight.bold)),_signed('Brightness',c.brightness,-1,1,(v)=>e.setColorGrade(brightness:v)),_signed('Contrast',c.contrast,.2,2,(v)=>e.setColorGrade(contrast:v)),_signed('Saturation',c.saturation,0,2,(v)=>e.setColorGrade(saturation:v)),
    const Text('Audio',style:TextStyle(fontWeight:FontWeight.bold)),_signed('Volume',c.volume,0,2,(v)=>e.setVolume(v)),
    const SizedBox(height:8),Row(children:[Expanded(child:OutlinedButton.icon(onPressed:()=>seekFrame(-1),icon:const Icon(Icons.chevron_left),label:const Text('Frame'))),const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:()=>seekFrame(1),icon:const Icon(Icons.chevron_right),label:const Text('Frame')))]),
    const SizedBox(height:10),const Text('Motion',style:TextStyle(fontWeight:FontWeight.bold)),_slider('X',c.x,(v)=>e.setTransform(x:v)),_slider('Y',c.y,(v)=>e.setTransform(y:v)),_slider('Scale',c.width,(v)=>e.setTransform(width:v,height:v)),_slider('Opacity',c.opacity,(v)=>e.setTransform(opacity:v)),
    const SizedBox(height:8),Wrap(spacing:6,children:[for(final p in ['x','y','scale','opacity','rotation'])ActionChip(label:Text('Key $p'),onPressed:()=>e.toggleKeyframe(p))]),
    const SizedBox(height:10),Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Row(children:[Expanded(child:DropdownButtonFormField<String>(value:c.transitionIn,decoration:const InputDecoration(labelText:'Transition in'),items:const['none','fade'].map((v)=>DropdownMenuItem(value:v,child:Text(v=='none'?'None':'Fade from black'))).toList(),onChanged:(v)=>e.setTransitionIn(v??'none'))),const SizedBox(width:8),Expanded(child:DropdownButtonFormField<String>(value:c.transitionOut,decoration:const InputDecoration(labelText:'Transition out'),items:const['none','fade'].map((v)=>DropdownMenuItem(value:v,child:Text(v=='none'?'None':'Fade to black'))).toList(),onChanged:(v)=>e.setTransitionOut(v??'none')))]),const SizedBox(height:8),Row(children:[Expanded(child:_signed('In duration',c.transitionInDuration,.05,2,(v)=>e.setTransitionInDuration(v))),const SizedBox(width:8),Expanded(child:_signed('Out duration',c.transitionOutDuration,.05,2,(v)=>e.setTransitionOutDuration(v)))]),const SizedBox(height:4),const Text('Verified transitions: Fade in/out. Other transition styles are intentionally hidden until preview + production export parity is complete.',style:TextStyle(color:Colors.white38,fontSize:11))]),
    const SizedBox(height:10),FilledButton.icon(onPressed:e.splitSelected,icon:const Icon(Icons.content_cut),label:const Text('Split at Playhead')),OutlinedButton.icon(onPressed:e.deleteSelected,icon:const Icon(Icons.delete_outline),label:const Text('Delete')),OutlinedButton.icon(onPressed:e.toggleMute,icon:const Icon(Icons.volume_off),label:Text(c.muted?'Unmute':'Mute')),if(c.kind==TrackKind.video||c.kind==TrackKind.audio)OutlinedButton.icon(onPressed:_toggleLinkedMedia,icon:Icon(c.linkedClipId==null?Icons.link:Icons.link_off),label:Text(c.linkedClipId==null?'Keep video + audio together':'Unlink video + audio')),const SizedBox(height:8),DropdownButtonFormField<BlendMode>(value:c.blendMode,decoration:const InputDecoration(labelText:'Blend mode'),items:BlendMode.values.map((v)=>DropdownMenuItem(value:v,child:Text(v.name))).toList(),onChanged:(v)=>v==null?null:e.setBlendMode(v)),const SizedBox(height:8),_slider('Rotation',(c.rotation/360).clamp(0,1),(v)=>e.setRotation(v*360))]);}));
  Widget _signed(String l,double v,double min,double max,ValueChanged<double> f)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('$l ${v.toStringAsFixed(2)}'),Slider(value:v.clamp(min,max),min:min,max:max,onChanged:f)]);
  Widget _slider(String l,double v,ValueChanged<double> f)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(l),Slider(value:v.clamp(0,1),min:0,max:1,onChanged:f)]);

  Future<void> _showToolSearch() async {
    final actions = <({String name, String group, String description, IconData icon, VoidCallback run})>[
      (name:'Import video',group:'Media',description:'Add a video clip to the timeline',icon:Icons.video_file,run:importVideo),
      (name:'Import audio',group:'Media',description:'Add an audio clip to the timeline',icon:Icons.audiotrack,run:importAudio),
      (name:'Extract audio',group:'Audio',description:'Take the soundtrack out of the selected video and make it an editable audio track',icon:Icons.call_split,run:_extractAudioFromSelectedVideo),
      (name:'Replace video sound',group:'Audio',description:'Mute the selected video sound and place your chosen audio at the same start',icon:Icons.swap_horiz,run:_replaceSelectedVideoAudio),
      (name:'Remove original sound',group:'Audio',description:'Keep the picture and silence the selected video clip',icon:Icons.volume_off,run:_removeOriginalVideoSound),
      (name:'Text & Captions',group:'Text',description:'Add readable text with a duration and style',icon:Icons.subtitles,run:_showCaptionWorkflow),
      (name:'Split at playhead',group:'Edit',description:'Cut the selected clip at the playhead',icon:Icons.content_cut,run:()=>e.splitSelected()),
      (name:'Duplicate selected',group:'Edit',description:'Duplicate the selected timeline clip',icon:Icons.copy_outlined,run:()=>e.duplicateSelected()),
      (name:'Delete selected',group:'Edit',description:'Remove the selected timeline clip',icon:Icons.delete_outline,run:()=>e.deleteSelected()),
      (name:'Undo',group:'Edit',description:'Undo the last project change',icon:Icons.undo,run:()=>e.undo()),
      (name:'Redo',group:'Edit',description:'Redo the last undone change',icon:Icons.redo,run:()=>e.redo()),
      (name:'Trim left',group:'Trim',description:'Trim 0.1 seconds from the left',icon:Icons.first_page,run:()=>e.trimSelectedLeft(const Duration(milliseconds:100))),
      (name:'Trim right',group:'Trim',description:'Trim 0.1 seconds from the right',icon:Icons.last_page,run:()=>e.trimSelectedRight(const Duration(milliseconds:100))),
      (name:'Move left',group:'Trim',description:'Nudge the selected clip left',icon:Icons.keyboard_arrow_left,run:()=>e.nudgeSelected(const Duration(milliseconds:-100))),
      (name:'Move right',group:'Trim',description:'Nudge the selected clip right',icon:Icons.keyboard_arrow_right,run:()=>e.nudgeSelected(const Duration(milliseconds:100))),
      (name:'Keyframe position',group:'Motion',description:'Toggle position keyframing',icon:Icons.my_location,run:()=>e.toggleKeyframe('x')),
      (name:'Keyframe scale',group:'Motion',description:'Toggle scale keyframing',icon:Icons.zoom_in,run:()=>e.toggleKeyframe('scale')),
      (name:'Keyframe opacity',group:'Motion',description:'Toggle opacity keyframing',icon:Icons.opacity,run:()=>e.toggleKeyframe('opacity')),
      (name:'Keyframe rotation',group:'Motion',description:'Toggle rotation keyframing',icon:Icons.rotate_right,run:()=>e.toggleKeyframe('rotation')),
      (name:'Mute audio',group:'Audio',description:'Mute or unmute the selected clip',icon:Icons.volume_off,run:()=>e.toggleMute()),
      (name:'Keep video and audio together',group:'Audio',description:'Link the nearest video and audio clips so moving, trimming, splitting and speed changes stay synchronized',icon:Icons.link,run:_toggleLinkedMedia),

      (name:'Toggle snapping',group:'Workflow',description:'Snap clips to useful timeline positions',icon:Icons.grid_3x3,run:()=>e.toggleSnapping()),
      (name:'Toggle ripple editing',group:'Workflow',description:'When you delete a section, move later clips together across the timeline',icon:Icons.swap_horiz,run:_toggleRippleWithExplanation),
      (name:'Save project',group:'Project',description:'Save the editable CreatorOS project file',icon:Icons.save_outlined,run:saveProject),
      (name:'Recover autosave',group:'Project',description:'Restore the latest local recovery snapshot',icon:Icons.restore,run:restoreAutosave),
      (name:'Export / render',group:'Delivery',description:'Validate, render and prepare the final video',icon:Icons.file_upload_outlined,run:render),
    ];
    final selected = await showDialog<({String name, String group, String description, IconData icon, VoidCallback run})>(
      context: context,
      builder: (ctx) => _VideoToolSearchDialog(actions: actions),
    );
    if (selected != null && mounted) {
      await selected.run();
      if (mounted) setState(() => dirty = true);
    }
  }

  Future<void> _showToolCenter() async {
    await showModalBottomSheet<void>(
      context:context, backgroundColor:const Color(0xff111114), isScrollControlled:true,
      builder:(ctx)=>SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(18,18,18,24),child:ConstrainedBox(
        constraints:const BoxConstraints(maxWidth:760,maxHeight:680),
        child:ListView(children:[
          Row(children:[const Expanded(child:Text('Video Tool Center',style:TextStyle(fontSize:21,fontWeight:FontWeight.w900))),IconButton(tooltip:'Close',onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close))]),
          const SizedBox(height:6),
          const Text('Professional editing commands grouped by workflow. Every action below changes the current project state.',style:TextStyle(color:Colors.white54)),
          const SizedBox(height:18),
          _toolGroup('EDIT',Icons.content_cut,[_sheetAction(ctx,'Split at playhead',Icons.content_cut,()=>e.splitSelected()),_sheetAction(ctx,'Duplicate selected',Icons.copy_outlined,()=>e.duplicateSelected()),_sheetAction(ctx,'Delete selected',Icons.delete_outline,()=>e.deleteSelected()),_sheetAction(ctx,'Undo',Icons.undo,()=>e.undo()),_sheetAction(ctx,'Redo',Icons.redo,()=>e.redo())]),
          _toolGroup('TRIM & MOVE',Icons.open_with,[_sheetAction(ctx,'Trim 0.1s from left',Icons.first_page,()=>e.trimSelectedLeft(const Duration(milliseconds:100))),_sheetAction(ctx,'Trim 0.1s from right',Icons.last_page,()=>e.trimSelectedRight(const Duration(milliseconds:100))),_sheetAction(ctx,'Move left 0.1s',Icons.keyboard_arrow_left,()=>e.nudgeSelected(const Duration(milliseconds:-100))),_sheetAction(ctx,'Move right 0.1s',Icons.keyboard_arrow_right,()=>e.nudgeSelected(const Duration(milliseconds:100)))]),
          _toolGroup('MOTION & LOOK',Icons.auto_awesome_motion,[_sheetAction(ctx,'Keyframe position',Icons.my_location,()=>e.toggleKeyframe('x')),_sheetAction(ctx,'Keyframe scale',Icons.zoom_in,()=>e.toggleKeyframe('scale')),_sheetAction(ctx,'Keyframe opacity',Icons.opacity,()=>e.toggleKeyframe('opacity')),_sheetAction(ctx,'Keyframe rotation',Icons.rotate_right,()=>e.toggleKeyframe('rotation')),_sheetAction(ctx,'Mute / unmute',Icons.volume_off,()=>e.toggleMute())]),
          _toolGroup('AUDIO & WORKFLOW',Icons.audiotrack,[_sheetAction(ctx,'Audio workflow',Icons.audiotrack,_showAudioWorkflow),_sheetAction(ctx,'Extract audio',Icons.call_split,_extractAudioFromSelectedVideo),_sheetAction(ctx,'Keep video + audio together',Icons.link,_toggleLinkedMedia),_sheetAction(ctx,'Remove original sound',Icons.volume_off,_removeOriginalVideoSound),_sheetAction(ctx,'Toggle snapping',Icons.grid_3x3,()=>e.toggleSnapping()),_sheetAction(ctx,'Toggle ripple editing',Icons.swap_horiz,_toggleRippleWithExplanation),_sheetAction(ctx,'Text & Captions',Icons.subtitles,_showCaptionWorkflow)]),
          _toolGroup('DELIVERY',Icons.ios_share,[_sheetAction(ctx,'Export / render',Icons.file_upload_outlined,render),_sheetAction(ctx,'Recover autosave',Icons.restore,restoreAutosave),_sheetAction(ctx,'Save project',Icons.save_outlined,saveProject)]),
          const SizedBox(height:8),
          const Text('AI masking, tracking, multicam, transcription, proxy generation and production enhancement remain backend-engine requirements and are not presented as fake completed tools.',style:TextStyle(color:Colors.white38,fontSize:11)),
        ]),
      ))),
    );
  }

  Widget _toolGroup(String title,IconData icon,List<Widget> children)=>Container(
    margin:const EdgeInsets.only(bottom:12), padding:const EdgeInsets.all(12),
    decoration:BoxDecoration(color:const Color(0xff18181d),borderRadius:BorderRadius.circular(16),border:Border.all(color:Colors.white10)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Icon(icon,size:17,color:const Color(0xffa78bfa)),const SizedBox(width:8),Text(title,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:12,letterSpacing:1.1))]),const SizedBox(height:8),Wrap(spacing:8,runSpacing:8,children:children)]),
  );

  Widget _sheetAction(BuildContext ctx,String label,IconData icon,VoidCallback action)=>OutlinedButton.icon(
    onPressed:(){action();if(mounted)setState(()=>dirty=true);},icon:Icon(icon,size:17),label:Text(label),
  );

  Widget _bottomBar()=>Container(height:46,color:const Color(0xff111114),padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[SizedBox(width:220,child:LinearProgressIndicator(value: activeRenderId==null?0:renderProgress,minHeight:3)),const SizedBox(width:10),Text(status,style:const TextStyle(color:Colors.white54)),if(renderStartedAt!=null) ...[const SizedBox(width:8),Text('Elapsed ${DateTime.now().difference(renderStartedAt!).inSeconds}s',style:const TextStyle(fontSize:11,color:Colors.white38))],const SizedBox(width:12),Text(e.snapping?'SNAP':'FREE',style:const TextStyle(fontSize:11,color:Colors.white38)),const SizedBox(width:8),Text(e.rippleMode?'RIPPLE':'RIPPLE OFF',style:const TextStyle(fontSize:11,color:Colors.white38)),const SizedBox(width:12),Text('Playhead ${e.playhead.inMilliseconds/1000}s',style:const TextStyle(fontSize:11,color:Colors.white38)),const Spacer(),IconButton(tooltip:'Zoom out',onPressed:()=>e.setZoom(e.pixelsPerSecond-15),icon:const Icon(Icons.remove)),Text('${e.pixelsPerSecond.toInt()} px/s',style:const TextStyle(fontSize:11)),IconButton(tooltip:'Zoom in',onPressed:()=>e.setZoom(e.pixelsPerSecond+15),icon:const Icon(Icons.add)),const SizedBox(width:8),DropdownButton<String>(value:fps,underline:const SizedBox(),items:['24','30','60'].map((v)=>DropdownMenuItem(value:v,child:Text('$v FPS'))).toList(),onChanged:(v)=>setState(()=>fps=v??'30')),const SizedBox(width:14),DropdownButton<String>(value:quality,underline:const SizedBox(),items:['Standard','High','Ultra'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>quality=v??'High'))]));
  void _snack(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
}

class _VideoToolSearchDialog extends StatefulWidget {
  final List<({String name, String group, String description, IconData icon, VoidCallback run})> actions;
  const _VideoToolSearchDialog({required this.actions});
  @override State<_VideoToolSearchDialog> createState()=>_VideoToolSearchDialogState();
}

class _VideoToolSearchDialogState extends State<_VideoToolSearchDialog> {
  String query='';
  @override Widget build(BuildContext context) {
    final q=query.trim().toLowerCase();
    final filtered=widget.actions.where((a)=>q.isEmpty || a.name.toLowerCase().contains(q) || a.group.toLowerCase().contains(q) || a.description.toLowerCase().contains(q)).toList();
    return AlertDialog(
      title: Row(children:[const Expanded(child:Text('Search video tools')),IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close))]),
      content: SizedBox(width:560,height:460,child:Column(children:[
        TextField(autofocus:true,onChanged:(v)=>setState(()=>query=v),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Try split, caption, keyframe, export…',border:OutlineInputBorder())),
        const SizedBox(height:10),
        Expanded(child:filtered.isEmpty?const Center(child:Text('No matching tool found.')):ListView.separated(
          itemCount:filtered.length,
          separatorBuilder:(_,__)=>const Divider(height:1),
          itemBuilder:(_,i){final item=filtered[i];return ListTile(
            leading:CircleAvatar(backgroundColor:const Color(0x1fa78bfa),child:Icon(item.icon,color:const Color(0xffa78bfa))),
            title:Text(item.name,style:const TextStyle(fontWeight:FontWeight.w800)),
            subtitle:Text(item.group + ' • ' + item.description),
            trailing:const Icon(Icons.chevron_right_rounded),
            onTap:()=>Navigator.pop(context,item),
          );},
        )),
      ])),
    );
  }
}

class SafeAreaPainter extends CustomPainter { @override void paint(Canvas c,Size s){final p=Paint()..style=PaintingStyle.stroke..strokeWidth=1..color=Colors.white24;c.drawRect(Rect.fromLTWH(s.width*.05,s.height*.05,s.width*.9,s.height*.9),p);c.drawRect(Rect.fromLTWH(s.width*.1,s.height*.1,s.width*.8,s.height*.8),p);} @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false; }