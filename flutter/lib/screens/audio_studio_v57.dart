import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import '../design/creatoros_design_system.dart';
import '../services/audio_api_v52.dart';
import '../services/collaboration_api_v57.dart';
import '../services/production_api_v63.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AudioClipV49 {
  AudioClipV49({required this.id,required this.name,required this.sourcePath,this.start=0,this.trimIn=0,this.trimOut=60,this.volume=1,this.speed=1,this.muted=false,this.fadeIn=0,this.fadeOut=0,this.pan=0,this.eqGain=0,this.eqLow=0,this.eqMid=0,this.eqHigh=0,this.compressor=0,this.compressorThreshold,this.compressorRatio,this.compressorAttack,this.compressorRelease,this.compressorMakeup=1,this.reverb=0,this.reverbPreDelay=40,this.reverbDecay=0.35,this.reverbMix=0.3,this.limiter=0,this.gate=0,this.gateThreshold,this.gateRange=0.06125,this.gateRatio=2,this.gateAttack=20,this.gateRelease=250,this.bytes});
  final String id; String name; String sourcePath; double start,trimIn,trimOut,volume,speed,fadeIn,fadeOut,pan,eqGain,eqLow,eqMid,eqHigh,compressor,reverb,limiter,gate; bool muted; List<int>? bytes; List<Map<String,dynamic>> volumeKeyframes=[]; bool effectsBypass=false; String effectPreset='Custom';
  double? compressorThreshold,compressorRatio,compressorAttack,compressorRelease; double compressorMakeup; double reverbPreDelay,reverbDecay,reverbMix; double? gateThreshold,gateRange,gateRatio,gateAttack,gateRelease; double get duration=>math.max(.01,trimOut-trimIn)/math.max(.25,speed);
  Map<String,dynamic> toJson()=>{'id':id,'name':name,'sourcePath':sourcePath,'start':start,'trimIn':trimIn,'trimOut':trimOut,'volume':volume,'speed':speed,'muted':muted,'fadeIn':fadeIn,'fadeOut':fadeOut,'pan':pan,'eqGain':eqGain,'eqLow':eqLow,'eqMid':eqMid,'eqHigh':eqHigh,'compressor':compressor,'compressorThreshold':compressorThreshold,'compressorRatio':compressorRatio,'compressorAttack':compressorAttack,'compressorRelease':compressorRelease,'compressorMakeup':compressorMakeup,'reverb':reverb,'reverbPreDelay':reverbPreDelay,'reverbDecay':reverbDecay,'reverbMix':reverbMix,'limiter':limiter,'gate':gate,'gateThreshold':gateThreshold,'gateRange':gateRange,'gateRatio':gateRatio,'gateAttack':gateAttack,'gateRelease':gateRelease,'volumeKeyframes':volumeKeyframes,'effectsBypass':effectsBypass,'effectPreset':effectPreset};
  factory AudioClipV49.fromJson(Map<String,dynamic> x)=>AudioClipV49(id:x['id'],name:x['name'],sourcePath:x['sourcePath']??'',start:(x['start']??0).toDouble(),trimIn:(x['trimIn']??0).toDouble(),trimOut:(x['trimOut']??60).toDouble(),volume:(x['volume']??1).toDouble(),speed:(x['speed']??1).toDouble(),muted:x['muted']??false,fadeIn:(x['fadeIn']??0).toDouble(),fadeOut:(x['fadeOut']??0).toDouble(),pan:(x['pan']??0).toDouble(),eqGain:(x['eqGain']??0).toDouble(),eqLow:(x['eqLow']??x['eqGain']??0).toDouble(),eqMid:(x['eqMid']??x['eqGain']??0).toDouble(),eqHigh:(x['eqHigh']??x['eqGain']??0).toDouble(),compressor:(x['compressor']??0).toDouble(),reverb:(x['reverb']??0).toDouble(),limiter:(x['limiter']??0).toDouble(),gate:(x['gate']??0).toDouble(),compressorThreshold:(x['compressorThreshold'] as num?)?.toDouble(),compressorRatio:(x['compressorRatio'] as num?)?.toDouble(),compressorAttack:(x['compressorAttack'] as num?)?.toDouble(),compressorRelease:(x['compressorRelease'] as num?)?.toDouble(),compressorMakeup:(x['compressorMakeup']??1).toDouble(),reverbPreDelay:(x['reverbPreDelay']??40).toDouble(),reverbDecay:(x['reverbDecay']??0.35).toDouble(),reverbMix:(x['reverbMix']??0.3).toDouble(),gateThreshold:(x['gateThreshold'] as num?)?.toDouble(),gateRange:(x['gateRange']??0.06125).toDouble(),gateRatio:(x['gateRatio']??2).toDouble(),gateAttack:(x['gateAttack']??20).toDouble(),gateRelease:(x['gateRelease']??250).toDouble())..volumeKeyframes=((x['volumeKeyframes']??[]) as List).map((e)=>Map<String,dynamic>.from(e)).toList()..effectsBypass=x['effectsBypass']??false..effectPreset=x['effectPreset']??'Custom';
}
class AudioTrackV49 {
  AudioTrackV49({required this.id,required this.name,this.volume=1,this.pan=0,this.muted=false,this.solo=false,this.locked=false,this.clips=const []});
  final String id; String name; double volume,pan; String bus='Master'; double ducking=0; bool muted,solo,locked; List<AudioClipV49> clips; List<Map<String,dynamic>> volumeKeyframes=[]; List<Map<String,dynamic>> panKeyframes=[];
  Map<String,dynamic> toJson()=>{'id':id,'name':name,'volume':volume,'pan':pan,'muted':muted,'solo':solo,'locked':locked,'bus':bus,'ducking':ducking,'volumeKeyframes':volumeKeyframes,'panKeyframes':panKeyframes,'clips':clips.map((c)=>c.toJson()).toList()};
  factory AudioTrackV49.fromJson(Map<String,dynamic> x)=>AudioTrackV49(id:x['id'],name:x['name'],volume:(x['volume']??1).toDouble(),pan:(x['pan']??0).toDouble(),muted:x['muted']??false,solo:x['solo']??false,locked:x['locked']??false,clips:((x['clips']??[]) as List).map((e)=>AudioClipV49.fromJson(Map<String,dynamic>.from(e))).toList())..volumeKeyframes=((x['volumeKeyframes']??[]) as List).map((e)=>Map<String,dynamic>.from(e)).toList()..panKeyframes=((x['panKeyframes']??[]) as List).map((e)=>Map<String,dynamic>.from(e)).toList();
}

class AudioStudioV57 extends StatefulWidget { final String? creationPreset; const AudioStudioV57({super.key, this.creationPreset}); @override State<AudioStudioV57> createState()=>_AudioStudioV57State(); }
class _AudioStudioV57State extends State<AudioStudioV57> {
  final collabApi=CollaborationApiV57(); final api=AudioApiV52(); final production=CreatorOSProductionApiV63();
  String? creationPreset;
  final Map<String,String> productionAudioAssetIds=<String,String>{};
  bool _presetApplied=false; final recorder=AudioRecorder(); final player=AudioPlayer(); final tracks=<AudioTrackV49>[]; Timer? meterTimer; Timer? ticker; bool recording=false,processing=false,playing=false; bool analyzing=false; String status='Ready'; String projectName='Untitled Audio Project'; String exportFormat='WAV'; String? currentJobId; int selectedTrack=0; int selectedClip=-1; double playhead=0,zoom=1,meterLevel=0,masterGain=1,masterLimiter=.15,targetLufs=-14; final Map<String,double> busGain={'Voice':1,'Music':1,'SFX':1,'Master':1}; final Map<String,double> busPan={'Voice':0,'Music':0,'SFX':0,'Master':0}; final Map<String,bool> busMute={'Voice':false,'Music':false,'SFX':false,'Master':false}; double? lastPeakDb,lastRmsDb,lastLufs,lastLra,lastTruePeak; final Map<String,List<double>> waveforms={}; bool monitorHold=false; double targetTruePeak=-1.0; bool masteringEnabled=true; String loudnessProfile='YouTube'; String preflightStatus='Not checked';
  String sessionName='Untitled Audio Session';
  String sessionId='SESSION-${DateTime.now().millisecondsSinceEpoch}';
  String role='Owner';
  int sessionVersion=1; bool syncBusy=false; bool realtimeConnected=false; bool reconnecting=false; bool dirty=true; bool offlineQueued=false; String lastSyncedFingerprint=''; StreamSubscription<Map<String,dynamic>>? realtimeSub; Timer? presenceTimer; Timer? autosaveTimer; final onlinePresence=<Map<String,dynamic>>[]; Map<String,dynamic>? pendingRemote; bool conflictDialogOpen=false;
  final collaborators=<Map<String,dynamic>>[{'name':'You','role':'Owner','status':'Active'}];
  final comments=<Map<String,dynamic>>[];
  final activity=<Map<String,dynamic>>[];
  final snapshots=<Map<String,dynamic>>[];
  final commentController=TextEditingController();
  final collaboratorController=TextEditingController();

  @override
  void initState() {
    super.initState();
    _addTrack();
    _startRealtime();
    _startPresence();
    _startAutosave();
    creationPreset = widget.creationPreset;
    if (creationPreset != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCreationPreset();
      });
    }
  }

  void _showCreationPreset() {
    if (_presetApplied) return;
    _presetApplied = true;
    final p = creationPreset!;
    final preset = switch (p) {
      'Clean a recording' => 'Clean Voice',
      'Podcast' => 'Podcast',
      'Music / Mix' => 'Music',
      _ => null,
    };
    if (preset != null && active != null) {
      applyEffectPreset(preset);
    }
    if (mounted) setState(() {});
  }

  // Professional non-destructive history. Audio edits are stored as project snapshots.
  final List<Map<String,dynamic>> _undoHistory=<Map<String,dynamic>>[];
  final List<Map<String,dynamic>> _redoHistory=<Map<String,dynamic>>[];
  String _lastHistoryFingerprint='';
  Map<String,dynamic>? _lastHistorySnapshot;
  bool _historyPrimed=false;
  bool _historyApplying=false;
  static const int _maxHistory=100;
  final collaboratorRoleController=TextEditingController(text:'Editor');
  AudioTrackV49? get track=>tracks.isEmpty?null:tracks[math.min(selectedTrack,tracks.length-1)]; AudioClipV49? get active=>track==null||selectedClip<0||selectedClip>=track!.clips.length?null:track!.clips[selectedClip];
  Map<String,dynamic> _historySnapshot()=>jsonDecode(jsonEncode(_projectPayload())) as Map<String,dynamic>;

  void _primeHistory(){
    if(_historyPrimed)return;
    _lastHistorySnapshot=_historySnapshot();
    _lastHistoryFingerprint=jsonEncode(_lastHistorySnapshot);
    _historyPrimed=true;
  }

  void _captureHistory(){
    _primeHistory();
    if(_historyApplying)return;
    final now=_historySnapshot();
    final fp=jsonEncode(now);
    if(fp==_lastHistoryFingerprint)return;
    if(_lastHistorySnapshot!=null){
      _undoHistory.add(_lastHistorySnapshot!);
      if(_undoHistory.length>_maxHistory)_undoHistory.removeAt(0);
    }
    _redoHistory.clear();
    _lastHistorySnapshot=now;
    _lastHistoryFingerprint=fp;
  }

  void _restoreHistorySnapshot(Map<String,dynamic> snapshot){
    final p=Map<String,dynamic>.from(snapshot);
    _historyApplying=true;
    try{
      tracks..clear()..addAll(((p['tracks']??[]) as List).map((x)=>AudioTrackV49.fromJson(Map<String,dynamic>.from(x))));
      final m=Map<String,dynamic>.from(p['master']??{});
      masterGain=(m['gain']??1).toDouble();
      masterLimiter=(m['limiter']??.15).toDouble();
      targetLufs=(m['targetLufs']??-14).toDouble();
      targetTruePeak=(m['targetTruePeak']??-1.0).toDouble();
      masteringEnabled=m['masteringEnabled']??true;
      for(final b in ['Voice','Music','SFX','Master']){
        busGain[b]=(m['busGain']?[b]??1).toDouble();
        busPan[b]=(m['busPan']?[b]??0).toDouble();
        busMute[b]=m['busMute']?[b]??false;
      }
      selectedTrack=tracks.isEmpty?0:math.min(selectedTrack,tracks.length-1);
      selectedClip=(track==null||track!.clips.isEmpty)?-1:math.min(selectedClip,track!.clips.length-1);
      _lastHistorySnapshot=_historySnapshot();
      _lastHistoryFingerprint=jsonEncode(_lastHistorySnapshot);
      dirty=true;
    }finally{_historyApplying=false;}
  }

  void undoEdit(){
    if(_undoHistory.isEmpty){setState(()=>status='Nothing to undo');return;}
    final current=_historySnapshot();
    final target=_undoHistory.removeLast();
    _redoHistory.add(current);
    _restoreHistorySnapshot(target);
    setState(()=>status='Undo • ${_undoHistory.length} step(s) remaining');
  }

  void redoEdit(){
    if(_redoHistory.isEmpty){setState(()=>status='Nothing to redo');return;}
    final current=_historySnapshot();
    final target=_redoHistory.removeLast();
    _undoHistory.add(current);
    _restoreHistorySnapshot(target);
    setState(()=>status='Redo • ${_redoHistory.length} step(s) remaining');
  }

  Future<void> recoverAutosave() async {
    try{
      final sp=await SharedPreferences.getInstance();
      final raw=sp.getString('creatoros_v57_pending_$sessionId');
      if(raw==null){setState(()=>status='No local recovery snapshot found');return;}
      final root=jsonDecode(raw) as Map<String,dynamic>;
      final p=Map<String,dynamic>.from(root['project']??{});
      _restoreHistorySnapshot(p);
      setState(()=>status='Recovered latest offline autosave');
    }catch(e){setState(()=>status='Recovery failed: $e');}
  }

  @override void dispose(){realtimeSub?.cancel();presenceTimer?.cancel();autosaveTimer?.cancel();ticker?.cancel();meterTimer?.cancel();recorder.dispose();player.dispose();commentController.dispose();collaboratorController.dispose();collaboratorRoleController.dispose();super.dispose();}
  Future<void> _startRealtime() async {
    await realtimeSub?.cancel();
    try {
      realtimeSub=collabApi.events(sessionId).listen((event){
        if(!mounted)return;
        setState(()=>realtimeConnected=true);
        final type=event['type']?.toString();
        if(type=='connected'){ final v=(event['session']?['version'] as num?)?.toInt(); if(v!=null && v>sessionVersion)sessionVersion=v; }
        if(type=='session_updated'){ final v=(event['session']?['version'] as num?)?.toInt(); if(v!=null && v>sessionVersion){ pendingRemote=Map<String,dynamic>.from(event['session']); _showRemoteUpdate(v); } }
        if(type=='presence_updated'||type=='presence_left'){ final list=((event['online']??[]) as List).map((x)=>Map<String,dynamic>.from(x)).toList(); setState(()=>onlinePresence..clear()..addAll(list)); }
      }, onError:(_){ if(mounted){setState(()=>realtimeConnected=false); _scheduleReconnect();} }, onDone:(){ if(mounted){setState(()=>realtimeConnected=false); _scheduleReconnect();} });
    } catch (_) { if(mounted){setState(()=>realtimeConnected=false); _scheduleReconnect();} }
  }
  void _scheduleReconnect(){ if(reconnecting)return; reconnecting=true; Future.delayed(const Duration(seconds:3),(){ if(!mounted)return; reconnecting=false; _startRealtime(); }); }
  void _startPresence(){ presenceTimer?.cancel(); presenceTimer=Timer.periodic(const Duration(seconds:8),(_){_sendPresence();}); _sendPresence(); }
  void _startAutosave(){ autosaveTimer?.cancel(); autosaveTimer=Timer.periodic(const Duration(seconds:6),(_){ _autoSaveTick(); }); }
  String _fingerprint()=>jsonEncode({'name':sessionName,'project':_projectPayload(),'collaborators':collaborators,'comments':comments,'snapshots':snapshots});
  Future<void> _autoSaveTick() async { if(syncBusy)return; final fp=_fingerprint(); if(fp==lastSyncedFingerprint)return; dirty=true; if(!realtimeConnected){ try{final sp=await SharedPreferences.getInstance(); await sp.setString('creatoros_v57_pending_$sessionId',fp); if(mounted)setState(()=>offlineQueued=true);}catch(_){ } return; } if(role!='Owner'&&role!='Editor')return; await _syncSession(); }
  Future<void> _sendPresence() async { try{ final d=await collabApi.presence(sessionId,actor:'You',playhead:playhead,selectedTrack:selectedTrack,selectedClip:selectedClip); if(mounted)setState(()=>onlinePresence..clear()..addAll(((d['online']??[]) as List).map((x)=>Map<String,dynamic>.from(x)))); }catch(_){ } }
  Future<void> _showRemoteUpdate(int version) async { if(conflictDialogOpen||!mounted)return; conflictDialogOpen=true; final choice=await showDialog<String>(context:context,barrierDismissible:false,builder:(ctx)=>AlertDialog(title:const Text('Remote changes detected'),content:Text('Another collaborator saved version $version. Choose how to continue.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,'later'),child:const Text('Review later')),OutlinedButton(onPressed:()=>Navigator.pop(ctx,'remote'),child:const Text('Load remote')),FilledButton(onPressed:()=>Navigator.pop(ctx,'merge'),child:const Text('Keep mine & sync'))])); conflictDialogOpen=false; if(choice=='remote')await _pullSession(); else if(choice=='merge')await _syncSession(forceRebase:true); }
  void _addTrack(){tracks.add(AudioTrackV49(id:DateTime.now().microsecondsSinceEpoch.toString(),name:'Track ${tracks.length+1}',clips:[]));}
  Future<void> cleanSelectedAudio() async {
    final c=active;
    if(c==null || c.bytes==null || c.bytes!.isEmpty){setState(()=>status='Select an imported audio clip first');return;}
    final prefs=await SharedPreferences.getInstance();
    final token=prefs.getString('creatoros_token');
    if(token==null || token.isEmpty){setState(()=>status='Sign in required for production audio cleaning');return;}
    final prod=CreatorOSProductionApiV63(token:token);
    try{
      setState(()=>processing=true);
      final uploaded=await prod.uploadAsset(name:c.name,mimeType:'audio/wav',bytes:Uint8List.fromList(c.bytes!));
      final assetId=uploaded['id']?.toString() ?? uploaded['assetId']?.toString();
      if(assetId==null) throw Exception('Production upload did not return an asset id.');
      final job=await prod.cleanAudio(assetId);
      final jobId=job['id']?.toString();
      if(jobId==null) throw Exception('Audio cleaning job was not created.');
      String state='queued';
      Map<String,dynamic>? done;
      while(state=='queued'||state=='running'){
        await Future<void>.delayed(const Duration(seconds:1));
        final current=await prod.job(jobId);
        state=current['status']?.toString()??'running';
        final progress=(current['progress'] as num?)?.toDouble()??0;
        if(mounted)setState(()=>status='Cleaning audio • ${(progress*100).toStringAsFixed(0)}%');
        if(state=='completed'){done=current;break;}
        if(state=='failed'||state=='cancelled') throw Exception('Audio cleaning $state.');
      }
      final url=done?['downloadUrl']?.toString();
      if(url==null||url.isEmpty) throw Exception('Cleaned audio is ready but no download URL was returned.');
      final response=await http.get(Uri.parse(url));
      if(response.statusCode<200||response.statusCode>=300) throw Exception('Cleaned audio download failed (${response.statusCode}).');
      final cleaned=List<int>.from(response.bodyBytes);
      final up=await api.upload(bytes:cleaned,filename:'CreatorOS_Cleaned_${DateTime.now().millisecondsSinceEpoch}.wav');
      final cleanedClip=AudioClipV49(
        id:DateTime.now().microsecondsSinceEpoch.toString(),
        name:'Cleaned • ${c.name}',
        sourcePath:up['sourcePath']?.toString()??'',
        start:c.start,
        trimOut:c.duration,
        bytes:cleaned,
      );
      track!.clips.add(cleanedClip);
      selectedClip=track!.clips.length-1;
      await _loadWaveform(cleanedClip);
      setState(()=>status='Production clean complete • Cleaned clip added');
    }catch(e){if(mounted)setState(()=>status='Audio clean failed: $e');}
    finally{if(mounted)setState(()=>processing=false);}
  }

  Future<double> _resolveAudioDuration(String sourcePath) async {
    AudioPlayer? probe;
    try {
      probe = AudioPlayer();
      await probe.setUrl(api.resolve(sourcePath));
      final d = probe.duration?.inMilliseconds;
      if (d != null && d > 0) return d / 1000.0;
    } catch (_) {
      // Duration metadata can be unavailable for some remote/browser sources.
    } finally {
      await probe?.dispose();
    }
    return 60.0;
  }

  Future<void> importAudio() async {
    final f=await FilePicker.pickFile(type:FileType.custom,allowedExtensions:['mp3','wav','m4a','aac','flac','ogg']);
    if(f==null)return;
    final bytes=await f.readAsBytes();
    setState(()=>status='Uploading ${f.name}…');
    try{
      final up=await api.upload(path:f.path,bytes:bytes,filename:f.name);
      final sourcePath=up['sourcePath']?.toString()??'';
      if(sourcePath.isEmpty) throw Exception('Audio upload did not return a source path.');
      final duration=await _resolveAudioDuration(sourcePath);
      final c=AudioClipV49(
        id:DateTime.now().microsecondsSinceEpoch.toString(),
        name:f.name,
        sourcePath:sourcePath,
        bytes:bytes,
        trimOut:duration,
      );
      track!.clips.add(c);
      selectedClip=track!.clips.length-1;
      setState(()=>status='Imported ${f.name} • ${duration.toStringAsFixed(1)}s');
      _loadWaveform(c);
    }catch(e){setState(()=>status='Import failed: $e');}
  }
  Future<void> toggleRecord() async {
    if(recording){
      final path=await recorder.stop();
      setState(()=>recording=false);
      if(path==null){setState(()=>status='Recording cancelled');return;}
      if(kIsWeb){setState(()=>status='Web recording captured as a browser blob; attach/upload adapter required for server mixdown.');return;}
      try{
        setState(()=>status='Uploading recording…');
        final up=await api.upload(path:path,filename:'voiceover_${DateTime.now().millisecondsSinceEpoch}.wav');
        final sourcePath=up['sourcePath']?.toString()??'';
        if(sourcePath.isEmpty) throw Exception('Recording upload did not return a source path.');
        final duration=await _resolveAudioDuration(sourcePath);
        final c=AudioClipV49(
          id:DateTime.now().microsecondsSinceEpoch.toString(),
          name:'Voiceover Take',
          sourcePath:sourcePath,
          start:playhead,
          trimOut:duration,
        );
        track!.clips.add(c);
        selectedClip=track!.clips.length-1;
        setState(()=>status='Voiceover added at ${_fmt(playhead)} • ${duration.toStringAsFixed(1)}s');
        _loadWaveform(c);
      }catch(e){setState(()=>status='Recording upload failed: $e');}
    }else{
      if(!await recorder.hasPermission()){setState(()=>status='Microphone permission denied');return;}
      String path='';
      if(!kIsWeb){
        final dir=await getTemporaryDirectory();
        path='${dir.path}/creatoros_take_${DateTime.now().millisecondsSinceEpoch}.wav';
      }
      await recorder.start(const RecordConfig(encoder:AudioEncoder.wav,sampleRate:48000,numChannels:2),path:path);
      setState(() { recording=true; status='Recording…'; });
    }
  }
  Future<void> _loadWaveform(AudioClipV49 c) async {
    try { final peaks=await api.waveform(c.sourcePath,samples:240); if(mounted)setState(()=>waveforms[c.id]=peaks); } catch (_) {}
  }
  Future<void> togglePlayback() async {
    final c=active; if(c==null){setState(()=>status='Select a clip to play');return;}
    try {
      if(playing){ await player.pause(); if(mounted)setState(()=>playing=false); return; }
      await player.setUrl(api.resolve(c.sourcePath));
      final start=Duration(milliseconds:((c.trimIn).clamp(0,36000)*1000).round());
      final end=Duration(milliseconds:((c.trimOut).clamp(c.trimIn+0.01,36000)*1000).round());
      await player.setClip(start:start,end:end); await player.setSpeed(c.speed); await player.setVolume(c.muted?0:c.volume.clamp(0,1));
      await player.seek(Duration.zero); await player.play();
      if(mounted)setState(()=>playing=true);
      player.playerStateStream.firstWhere((s)=>s.processingState==ProcessingState.completed).then((_) { if(mounted)setState(()=>playing=false); });
    } catch(e){ if(mounted)setState(()=>status='Playback failed: $e'); }
  }
  void addVolumeKeyframe(){ final c=active; if(c==null)return; final value=c.volume.clamp(0,2); c.volumeKeyframes.add({'time':math.max(0,playhead-c.start),'value':value}); c.volumeKeyframes.sort((a,b)=>(a['time'] as double).compareTo(b['time'] as double)); setState(()=>status='Volume automation keyframe added at ${_fmt(playhead)}'); }
  void addTrackAutomation({required bool pan}) {
    final t=track; if(t==null)return; final list=pan?t.panKeyframes:t.volumeKeyframes; final value=pan?t.pan:t.volume; list.add({'time':math.max(0,playhead),'value':value}); list.sort((a,b)=>(a['time'] as num).compareTo(b['time'] as num)); setState(()=>status='Track ${pan?'pan':'volume'} keyframe added at ${_fmt(playhead)}');
  }

  double _legacyCompressorThreshold(AudioClipV49 c)=>-18-(c.compressor*18);
  double _legacyCompressorRatio(AudioClipV49 c)=>1+(c.compressor*7);
  double _legacyGateThreshold(AudioClipV49 c)=>-60+(c.gate*35);
  void applyEffectPreset(String preset){final c=active;if(c==null)return;final presets=<String,List<double>>{
    'Clean Voice':[0,-1.5,2.0,1.5,0.55,0.35,0.55,0.35],
    'Vocal':[3,1.0,2.5,3.0,0.45,0.12,0.35,0.35],
    'Podcast':[2,0.5,2.0,1.5,0.6,0.08,0.5,0.7],
    'Music':[1,0.5,0.8,1.5,0.35,0.12,0.4,0.15],
    'Master Safe':[0,0,0,0,0.2,0,0.7,0]
  };
  final v=presets[preset]??[0,0,0,0,0,0,0];
  setState((){
    c.effectPreset=preset;c.eqGain=v[0];c.eqLow=v[1];c.eqMid=v[2];c.eqHigh=v[3];c.compressor=v[4];
    c.compressorThreshold=_legacyCompressorThreshold(c);c.compressorRatio=_legacyCompressorRatio(c);
    c.compressorAttack=20;c.compressorRelease=120;c.compressorMakeup=1+v[4]*1.5;
    c.reverb=v[5];c.reverbPreDelay=40+v[5]*180;c.reverbDecay=.15+v[5]*.55;c.reverbMix=Math.max(.05,Math.min(.6,.15+v[5]*.45));c.limiter=v[6];c.gate=v.length>7?v[7]:0;
    c.gateThreshold=_legacyGateThreshold(c);c.gateRange=.06125+(c.gate*.35);c.gateRatio=2+(c.gate*6);
    c.gateAttack=10;c.gateRelease=100;c.effectsBypass=false;status='Effect rack: $preset';
  });}
  Future<void> saveProject() async {final data={'version':57,'projectName':projectName,'tracks':tracks.map((t)=>t.toJson()).toList(),'master':{'gain':masterGain,'limiter':masterLimiter,'targetLufs':targetLufs,'targetTruePeak':targetTruePeak,'masteringEnabled':masteringEnabled,'busGain':busGain,'busPan':busPan,'busMute':busMute},'session':{'id':sessionId,'name':sessionName,'role':role,'collaborators':collaborators,'comments':comments,'activity':activity,'snapshots':snapshots}};final file=await FilePicker.saveFile(dialogTitle:'Save CreatorOS Audio Session',fileName:'${projectName.replaceAll(' ','_')}.creatoros.json',bytes:Uint8List.fromList(utf8.encode(jsonEncode(data))));if(file!=null){activity.insert(0,{'time':DateTime.now().toIso8601String(),'event':'Project saved'});setState(()=>status='Project + collaboration session saved');}}
  Future<void> openProject() async {final r=await FilePicker.pickFile(type:FileType.custom,allowedExtensions:['json']);if(r==null)return;final bytes=await r.readAsBytes();try{final d=jsonDecode(utf8.decode(bytes));if(![50,51,52,53,54,55,56,57].contains((d['version'] as num?)?.toInt()))throw Exception('Unsupported CreatorOS project version');tracks..clear()..addAll((d['tracks'] as List).map((x)=>AudioTrackV49.fromJson(Map<String,dynamic>.from(x))));projectName=d['projectName']??'Untitled Audio Project'; final m=Map<String,dynamic>.from(d['master']??{}); masterGain=(m['gain']??1).toDouble(); masterLimiter=(m['limiter']??.15).toDouble(); targetLufs=(m['targetLufs']??-14).toDouble(); targetTruePeak=(m['targetTruePeak']??-1.0).toDouble(); masteringEnabled=m['masteringEnabled']??true; for(final b in ['Voice','Music','SFX','Master']){busGain[b]=(m['busGain']?[b]??1).toDouble();busPan[b]=(m['busPan']?[b]??0).toDouble();busMute[b]=m['busMute']?[b]??false;} final ss=Map<String,dynamic>.from(d['session']??{});sessionId=ss['id']??sessionId;sessionName=ss['name']??'Untitled Audio Session';role=ss['role']??'Owner';collaborators..clear()..addAll(((ss['collaborators']??[]) as List).map((e)=>Map<String,dynamic>.from(e)));comments..clear()..addAll(((ss['comments']??[]) as List).map((e)=>Map<String,dynamic>.from(e)));activity..clear()..addAll(((ss['activity']??[]) as List).map((e)=>Map<String,dynamic>.from(e)));snapshots..clear()..addAll(((ss['snapshots']??[]) as List).map((e)=>Map<String,dynamic>.from(e)));selectedTrack=0;selectedClip=-1;setState(()=>status='Project + collaboration session opened');}catch(e){setState(()=>status='Open failed: $e');}}
  final Map<String,Map<String,double>> loudnessProfiles={'YouTube':{'lufs':-14,'tp':-1},'Spotify':{'lufs':-14,'tp':-1},'Apple Music':{'lufs':-16,'tp':-1},'Podcast':{'lufs':-16,'tp':-1},'Broadcast':{'lufs':-23,'tp':-1}};
  void applyLoudnessProfile(String name){final p=loudnessProfiles[name]!;setState((){loudnessProfile=name;targetLufs=p['lufs']!;targetTruePeak=p['tp']!;});}
  Future<void> runPreflight() async {final c=active;if(c==null){setState(()=>preflightStatus='Select a clip first');return;} setState(()=>preflightStatus='Checking…'); try{final r=await api.preflight(c.sourcePath,targetLufs:targetLufs,targetTruePeak:targetTruePeak); final ok=r['pass']==true; setState(()=>preflightStatus=ok?'PASS • ${r['message']}':'CHECK • ${r['message']}');}catch(e){setState(()=>preflightStatus='Failed: $e');}}
  Future<void> analyzeSelected() async { final c=active; if(c==null){setState(()=>status='Select a clip first');return;} setState(()=>analyzing=true); try{final a=await api.analyze(c.sourcePath); lastPeakDb=(a['peakDb'] as num?)?.toDouble(); lastRmsDb=(a['rmsDb'] as num?)?.toDouble(); lastLufs=(a['integratedLufs'] as num?)?.toDouble(); lastLra=(a['lra'] as num?)?.toDouble(); lastTruePeak=(a['truePeakDb'] as num?)?.toDouble(); setState(()=>status='Analysis complete • LUFS ${lastLufs?.toStringAsFixed(1) ?? 'n/a'} • Peak ${lastTruePeak?.toStringAsFixed(1) ?? 'n/a'} dBTP');}catch(e){setState(()=>status='Analysis failed: $e');}finally{if(mounted)setState(()=>analyzing=false);}}
  Future<void> mixdown() async {
    if(tracks.every((t)=>t.clips.isEmpty||t.muted)){setState(()=>status='Add an audible clip first');return;}
    setState(()=>processing=true);
    try{
      final prefs=await SharedPreferences.getInstance();
      final token=prefs.getString('creatoros_token');
      final media=tracks.expand((t)=>t.clips).where((c)=>c.bytes!=null&&c.bytes!.isNotEmpty).toList();
      final canUseProduction=token!=null&&token.isNotEmpty&&media.length==tracks.expand((t)=>t.clips).length;
      if(canUseProduction){
        final prod=CreatorOSProductionApiV63(token:token);
        for(final c in media){
          if(productionAudioAssetIds.containsKey(c.id))continue;
          final lower=c.name.toLowerCase();
          final mime=lower.endsWith('.mp3')?'audio/mpeg':lower.endsWith('.m4a')?'audio/mp4':lower.endsWith('.aac')?'audio/aac':lower.endsWith('.flac')?'audio/flac':lower.endsWith('.ogg')?'audio/ogg':'audio/wav';
          setState(()=>status='Uploading ${c.name} for production mix…');
          final uploaded=await prod.uploadAsset(name:c.name,mimeType:mime,bytes:Uint8List.fromList(c.bytes!));
          productionAudioAssetIds[c.id]=String(uploaded['id']??uploaded['assetId']);
        }
        final payloadTracks=tracks.map((t)=>({
          'id':t.id,'name':t.name,'volume':t.volume,'pan':t.pan,'muted':t.muted,'solo':t.solo,'bus':t.bus,'ducking':t.ducking,
          'clips':t.clips.map((c)=>({...c.toJson(),'assetId':productionAudioAssetIds[c.id]})).toList()
        })).toList();
        final j=await prod.mixdownAudio({
          'format':exportFormat,'masterGain':masterGain,'masterLimiter':masterLimiter,'targetLufs':targetLufs,'targetTruePeak':targetTruePeak,
          'masteringEnabled':masteringEnabled,'busGain':busGain,'busPan':busPan,'busMute':busMute,'tracks':payloadTracks
        });
        currentJobId=String(j['id']);
        String state=String(j['status']??'queued');
        while(state=='queued'||state=='running'||state=='processing'){
          await Future.delayed(const Duration(milliseconds:700));
          final p=await prod.job(currentJobId!);state=String(p['status']??'unknown');
          setState(()=>status='Production mixdown: ${state}${(p['progress'] is num)?' • ${(p['progress'] as num).round()}%':''}');
          if(state=='failed'||state=='cancelled')throw Exception(p['output']?['error']??state);
        }
        final done=await prod.job(currentJobId!);
        final url=done['downloadUrl'];if(url==null)throw Exception('Production output URL missing');
        final resp=await http.get(Uri.parse(String(url)));
        if(resp.statusCode>=300)throw Exception('Production download failed (${resp.statusCode})');
        final file=await FilePicker.saveFile(dialogTitle:'Save mixdown',fileName='${projectName.replaceAll(' ','_')}.$exportFormat'.toLowerCase(),bytes:resp.bodyBytes);
        setState(()=>status=file==null?'Save cancelled':'Production mixdown saved');
      }else{
        setState(()=>status=token==null?'Using local render • sign in to use Production Mixdown':'Using local render • project contains media that must be re-imported for cloud mixdown');
        final j=await api.mixdown(format:exportFormat,masterGain:masterGain,masterLimiter:masterLimiter,targetLufs:targetLufs,targetTruePeak:targetTruePeak,masteringEnabled:masteringEnabled,busGain:busGain,busPan:busPan,busMute:busMute,tracks:tracks.map((t)=>{'id':t.id,'name':t.name,'volume':t.volume,'pan':t.pan,'muted':t.muted,'solo':t.solo,'bus':t.bus,'ducking':t.ducking,'clips':t.clips.map((c)=>c.toJson()).toList()}).toList());
        currentJobId=j['id'];String state='queued';
        while(state=='queued'||state=='processing'){await Future.delayed(const Duration(milliseconds:700));final p=await api.job(currentJobId!);state=p['status'];setState(()=>status='Mixdown: ${state}${p['queuePosition']>0?' • queue ${p['queuePosition']}':''}');if(state=='error'||state=='cancelled')throw Exception(p['error']??state);}
        final done=await api.job(currentJobId!);final url=done['downloadUrl'];final resp=await http.get(Uri.parse(api.resolve(url)));if(resp.statusCode>=300)throw Exception('Download failed');
        final file=await FilePicker.saveFile(dialogTitle:'Save mixdown',fileName='${projectName.replaceAll(' ','_')}.$exportFormat'.toLowerCase(),bytes:resp.bodyBytes);setState(()=>status=file==null?'Save cancelled':'Mixdown saved');
      }
    }catch(e){setState(()=>status='Mixdown failed: ${e}');}finally{if(mounted)setState(()=>processing=false);}
  }

  Future<void> cancel() async {if(currentJobId!=null)await api.cancel(currentJobId!);setState(()=>status='Render cancelled');}
  void split(){final c=active;if(c==null)return;_primeHistory();final local=(playhead-c.start).clamp(0,c.duration);if(local<.05||local>c.duration-.05)return;final cut=c.trimIn+local*c.speed;final right=AudioClipV49(id:DateTime.now().microsecondsSinceEpoch.toString(),name:'${c.name} — split',sourcePath:c.sourcePath,start:playhead,trimIn:cut,trimOut:c.trimOut,volume:c.volume,speed:c.speed,muted:c.muted,fadeOut:c.fadeOut,pan:c.pan,eqGain:c.eqGain,compressor:c.compressor,reverb:c.reverb,limiter:c.limiter,gate:c.gate)..volumeKeyframes=c.volumeKeyframes.map((k)=>Map<String,dynamic>.from(k)).toList();c.trimOut=cut;track!.clips.insert(selectedClip+1,right);_captureHistory();setState(()=>status='Split at ${_fmt(playhead)}');}
  void deleteClip(){if(active==null)return;final n=active!.name;_primeHistory();track!.clips.removeAt(selectedClip);selectedClip=track!.clips.isEmpty?-1:math.min(selectedClip,track!.clips.length-1);_captureHistory();setState(()=>status='Deleted $n');}
  void moveClip(AudioClipV49 c,double delta){if(track!.locked)return;c.start=math.max(0,c.start+delta);if(zoom>0&&delta.abs()>0)setState((){});}
  String _fmt(double s){final m=(s~/60).toString().padLeft(2,'0');final sec=(s%60).floor().toString().padLeft(2,'0');return '$m:$sec';}
  void _log(String event){dirty=true;activity.insert(0,{'time':DateTime.now().toIso8601String(),'event':event});if(activity.length>50)activity.removeLast();}
  void _addSnapshot(){snapshots.insert(0,{'id':DateTime.now().millisecondsSinceEpoch.toString(),'time':DateTime.now().toIso8601String(),'label':'Snapshot ${snapshots.length+1}','tracks':tracks.length});_log('Created project snapshot');setState(()=>status='Snapshot created');}
  Future<void> _exportCollaborationManifest() async {final data={'creatoros':'CreatorOS','schema':'V57','sessionId':sessionId,'sessionName':sessionName,'projectName':projectName,'role':role,'collaborators':collaborators,'comments':comments,'activity':activity,'snapshots':snapshots,'exportedAt':DateTime.now().toIso8601String()};final file=await FilePicker.saveFile(dialogTitle:'Export Collaboration Manifest',fileName:'${sessionName.replaceAll(' ','_')}_collaboration.json',bytes:Uint8List.fromList(utf8.encode(jsonEncode(data))));if(file!=null){_log('Exported collaboration manifest');setState(()=>status='Collaboration manifest exported');}}
  void _addCollaborator(){final name=collaboratorController.text.trim();if(name.isEmpty)return;final r=collaboratorRoleController.text.trim().isEmpty?'Editor':collaboratorRoleController.text.trim();collaborators.add({'name':name,'role':r,'status':'Invited'});_log('Invited $name as $r');collaboratorController.clear();setState(()=>status='Invitation staged for $name');}
  void _addComment(){final text=commentController.text.trim();if(text.isEmpty)return;comments.insert(0,{'author':'You','text':text,'time':DateTime.now().toIso8601String(),'resolved':false});_log('Added session comment');commentController.clear();setState(()=>status='Comment added');}
  Future<void> _sessionDialog() async {await showDialog(context:context,builder:(ctx)=>AlertDialog(title:Row(children:[const Icon(Icons.groups_outlined),const SizedBox(width:10),const Text('Collaboration Session')]),content:SizedBox(width:520,child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[TextField(decoration:const InputDecoration(labelText:'Session name'),controller:TextEditingController(text:sessionName),onChanged:(v)=>sessionName=v),const SizedBox(height:12),Text('Session ID: $sessionId',style:const TextStyle(fontSize:11)),const SizedBox(height:16),const Text('Your role',style:TextStyle(fontWeight:FontWeight.w800)),DropdownButton<String>(value:role,items:['Owner','Editor','Commenter','Viewer'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v){if(v!=null)setState(()=>role=v);}),const Divider(),const Text('Collaborators',style:TextStyle(fontWeight:FontWeight.w800)),...collaborators.asMap().entries.map((e)=>ListTile(dense:true,leading:CircleAvatar(child:Text(e.value['name'].toString().substring(0,1).toUpperCase())),title:Text(e.value['name'].toString()),subtitle:Text('${e.value['role']} • ${e.value['status']}'),trailing:e.key==0?const Icon(Icons.workspace_premium,size:18):IconButton(onPressed:()=>setState(()=>collaborators.removeAt(e.key)),icon:const Icon(Icons.remove_circle_outline,size:18)))),Row(children:[Expanded(child:TextField(controller:collaboratorController,decoration:const InputDecoration(labelText:'Add collaborator'))),const SizedBox(width:8),SizedBox(width:105,child:TextField(controller:collaboratorRoleController,decoration:const InputDecoration(labelText:'Role'))),IconButton(onPressed:_addCollaborator,icon:const Icon(Icons.person_add_alt_1))]),const Divider(),const Text('Comments',style:TextStyle(fontWeight:FontWeight.w800)),...comments.take(5).map((c)=>Container(margin:const EdgeInsets.only(top:8),padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:CreatorOSDesign.surface2,borderRadius:10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(c['author'].toString(),style:const TextStyle(fontWeight:FontWeight.w800)),const SizedBox(height:3),Text(c['text'].toString()),const SizedBox(height:3),Text(c['time'].toString(),style:const TextStyle(fontSize:9,color:CreatorOSDesign.muted))]))),Row(children:[Expanded(child:TextField(controller:commentController,decoration:const InputDecoration(labelText:'Add comment'))),IconButton(onPressed:_addComment,icon:const Icon(Icons.send))]),const Divider(),Row(children:[Expanded(child:OutlinedButton.icon(onPressed:_addSnapshot,icon:const Icon(Icons.history),label:Text('Snapshot (${snapshots.length})'))),const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:_exportCollaborationManifest,icon:const Icon(Icons.ios_share),label:const Text('Export Session')))]),if(activity.isNotEmpty)...[const SizedBox(height:12),const Text('Recent activity',style:TextStyle(fontWeight:FontWeight.w800)),...activity.take(5).map((a)=>Padding(padding:const EdgeInsets.only(top:5),child:Text('• ${a['event']}',style:const TextStyle(fontSize:11,color:CreatorOSDesign.muted))))]])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close')),FilledButton(onPressed:(){_log('Updated collaboration session');Navigator.pop(ctx);setState(()=>status='Session settings updated');},child:const Text('Done'))]));}
  Future<void> _syncSession({bool forceRebase=false}) async {
    if(syncBusy)return; if(role!='Owner'&&role!='Editor'){setState(()=>status='Read-only role: $role');return;} setState(()=>syncBusy=true);
    try {
      Map<String,dynamic> remote;
      try { remote=await collabApi.getSession(sessionId); } catch(_){ remote=await collabApi.createSession({'id':sessionId,'name':sessionName,'projectName':projectName,'owner':'You','version':1,'collaborators':collaborators,'comments':comments,'snapshots':snapshots,'project':_projectPayload()}); sessionVersion=1; }
      final remoteVersion=(remote['version'] as num?)?.toInt()??sessionVersion;
      if(!forceRebase && remoteVersion>sessionVersion){ pendingRemote=remote; setState(()=>status='Conflict: remote v$remoteVersion is newer'); setState(()=>syncBusy=false); await _showRemoteUpdate(remoteVersion); return; }
      final updated=await collabApi.updateSession(sessionId,{'name':sessionName,'projectName':projectName,'collaborators':collaborators,'comments':comments,'snapshots':snapshots,'project':_projectPayload()},expectedVersion:remoteVersion,actor:'You');
      sessionVersion=(updated['version'] as num?)?.toInt()??remoteVersion+1; pendingRemote=null; lastSyncedFingerprint=_fingerprint(); dirty=false; offlineQueued=false; try{final sp=await SharedPreferences.getInstance(); await sp.remove('creatoros_v57_pending_$sessionId');}catch(_){ } _log('Session synced • v$sessionVersion'); lastSyncedFingerprint=_fingerprint(); setState(()=>status='Synced • v$sessionVersion');
    } on CollaborationException catch(e){ if(e.statusCode==409 && e.data['session'] is Map){ pendingRemote=Map<String,dynamic>.from(e.data['session']); final v=(pendingRemote!['version'] as num?)?.toInt()??sessionVersion; setState(()=>status='Conflict detected • remote v$v'); setState(()=>syncBusy=false); await _showRemoteUpdate(v); } else { setState(()=>status='Sync failed: ${e.message}'); }
    } catch(e){ setState(()=>status='Sync failed: $e'); } finally{ if(mounted)setState(()=>syncBusy=false); }
  }
  Map<String,dynamic> _projectPayload()=>{'version':57,'tracks':tracks.map((t)=>t.toJson()).toList(),'master':{'gain':masterGain,'limiter':masterLimiter,'targetLufs':targetLufs,'targetTruePeak':targetTruePeak,'masteringEnabled':masteringEnabled,'busGain':busGain,'busPan':busPan,'busMute':busMute}};
  Future<void> _pullSession() async {
    if(syncBusy)return; setState(()=>syncBusy=true);
    try { final d=pendingRemote??await collabApi.getSession(sessionId); pendingRemote=null; sessionVersion=(d['version'] as num?)?.toInt()??1; final p=Map<String,dynamic>.from(d['project']??{}); if(p['tracks'] is List){tracks..clear()..addAll((p['tracks'] as List).map((x)=>AudioTrackV49.fromJson(Map<String,dynamic>.from(x))));} collaborators..clear()..addAll(((d['collaborators']??[]) as List).map((x)=>Map<String,dynamic>.from(x))); comments..clear()..addAll(((d['comments']??[]) as List).map((x)=>Map<String,dynamic>.from(x))); snapshots..clear()..addAll(((d['snapshots']??[]) as List).map((x)=>Map<String,dynamic>.from(x))); setState(()=>status='Remote session loaded • v$sessionVersion'); }
    catch(e){setState(()=>status='Load remote failed: $e');} finally{if(mounted)setState(()=>syncBusy=false);}
  }
  @override
  Widget build(BuildContext context){
    final width=MediaQuery.sizeOf(context).width;
    final compact=width<1180;
    final mobile=width<760;
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;
        final pressed = HardwareKeyboard.instance;
        if (pressed.isControlPressed || pressed.isMetaPressed) {
          if (key == LogicalKeyboardKey.keyZ) {
            if (pressed.isShiftPressed) { redoEdit(); } else { undoEdit(); }
            return KeyEventResult.handled;
          }
        }
        if (key == LogicalKeyboardKey.space) { togglePlayback(); return KeyEventResult.handled; }
        if (key == LogicalKeyboardKey.keyS) { split(); return KeyEventResult.handled; }
        if (key == LogicalKeyboardKey.delete || key == LogicalKeyboardKey.backspace) { deleteClip(); return KeyEventResult.handled; }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
      backgroundColor:CreatorOSDesign.bg,
      appBar:AppBar(
        backgroundColor:CreatorOSDesign.surface,
        title:Text(mobile?'Audio Studio':'Audio Studio • Production',style:const TextStyle(fontWeight:FontWeight.w900)),
        actions:[
          IconButton(tooltip:'Undo',onPressed:_undoHistory.isEmpty?null:undoEdit,icon:const Icon(Icons.undo)),
          IconButton(tooltip:'Redo',onPressed:_redoHistory.isEmpty?null:redoEdit,icon:const Icon(Icons.redo)),
          if(!mobile)IconButton(tooltip:'Recover Autosave',onPressed:recoverAutosave,icon:const Icon(Icons.restore)),
          IconButton(tooltip:'Collaboration Session',onPressed:_sessionDialog,icon:const Icon(Icons.groups_outlined)),
          IconButton(tooltip:'Open Project',onPressed:openProject,icon:const Icon(Icons.folder_open)),
          if(!mobile)IconButton(tooltip:'Save Project',onPressed:saveProject,icon:const Icon(Icons.save_outlined)),
          IconButton(tooltip:recording?'Stop Recording':'Record Voiceover',onPressed:toggleRecord,icon:Icon(recording?Icons.stop_circle:Icons.mic)),
          PopupMenuButton<String>(
            onSelected:(v){
              if(v=='recover') recoverAutosave();
              else if(v=='save') saveProject();
              else if(v=='sync') _syncSession();
              else setState(()=>exportFormat=v);
            },
            itemBuilder:(_)=>[
              const PopupMenuItem(value:'WAV',child:Text('Export WAV')),
              const PopupMenuItem(value:'MP3',child:Text('Export MP3')),
              const PopupMenuItem(value:'M4A',child:Text('Export M4A')),
              const PopupMenuDivider(),
              const PopupMenuItem(value:'recover',child:Text('Recover Autosave')),
              const PopupMenuItem(value:'save',child:Text('Save Project')),
              const PopupMenuItem(value:'sync',child:Text('Sync Session')),
            ],
            child:const Padding(padding:EdgeInsets.all(12),child:Icon(Icons.more_vert)),
          ),
        ],
      ),
      body:mobile
        ? Column(children:[Expanded(child:_workspace()),_mobileInspector(),_bottom()])
        : Column(children:[Expanded(child:Row(children:[Expanded(child:_workspace()),SizedBox(width:compact?280:330,child:_inspector())])),_bottom()]),
      floatingActionButton:FloatingActionButton.extended(onPressed:importAudio,icon:const Icon(Icons.library_add),label:Text(mobile?'Import':'Import Audio')),
    )),
      ),
    );

    );


  }

  Widget _mobileInspector()=>Container(
    constraints:const BoxConstraints(maxHeight:280),
    decoration:BoxDecoration(color:CreatorOSDesign.surface,border:Border(top:BorderSide(color:CreatorOSDesign.border))),
    child:ExpansionTile(title:const Text('Inspector',style:TextStyle(fontWeight:FontWeight.w800)),children:[SizedBox(height:240,child:_inspector())]),
  );
  Widget _workspace()=>Column(children:[Container(height:180,margin:const EdgeInsets.all(16),decoration:BoxDecoration(color:CreatorOSDesign.surface,borderRadius:BorderRadius.circular(20),border:Border.all(color:CreatorOSDesign.border)),child:Column(children:[Padding(padding:const EdgeInsets.all(14),child:Row(children:[const Icon(Icons.graphic_eq,color:CreatorOSDesign.cyan),const SizedBox(width:10),Text('MASTER BUS',style:TextStyle(fontWeight:FontWeight.w900)),const Spacer(),Text(_fmt(playhead),style:const TextStyle(fontFeatures:[FontFeature.tabularFigures()])),IconButton(onPressed:()=>setState(()=>playhead=math.max(0,playhead-1)),icon:const Icon(Icons.skip_previous)),IconButton(onPressed:()=>setState(()=>playhead+=1),icon:const Icon(Icons.skip_next))])),Expanded(child:Row(children:[Expanded(child:CustomPaint(painter:_WavePainter(peaks:active==null?const []:waveforms[active!.id]??const [],color:CreatorOSDesign.violet),child:Container())),SizedBox(width:130,child:_Meter(level:meterLevel))]))])),Expanded(child:_timeline())]);
  Widget _timeline()=>Container(
    margin:const EdgeInsets.fromLTRB(16,0,16,16),
    decoration:BoxDecoration(color:CreatorOSDesign.surface,borderRadius:BorderRadius.circular(20),border:Border.all(color:CreatorOSDesign.border)),
    child:Column(children:[
      Padding(
        padding:const EdgeInsets.fromLTRB(12,10,8,8),
        child:Row(children:[
          const Icon(Icons.multitrack_audio,color:CreatorOSDesign.cyan,size:18),
          const SizedBox(width:8),
          const Text('MULTI-TRACK MIXER',style:TextStyle(fontWeight:FontWeight.w900,fontSize:12)),
          const SizedBox(width:12),
          _toolButton('Add track','Create a new audio track',Icons.add_box_outlined,()=>setState(_addTrack)),
          _toolButton('Split','Split selected clip at playhead',Icons.content_cut,split),
          _toolButton('Delete','Delete selected clip',Icons.delete_outline,deleteClip),
          _toolButton('Move left','Move selected clip 0.1s left',Icons.keyboard_arrow_left,()=>_nudgeSelected(-.1)),
          _toolButton('Move right','Move selected clip 0.1s right',Icons.keyboard_arrow_right,()=>_nudgeSelected(.1)),
          const Spacer(),
          Text('Zoom ${zoom.toStringAsFixed(2)}×',style:const TextStyle(fontSize:10,color:CreatorOSDesign.muted)),
          _toolButton('Zoom out','Timeline zoom out',Icons.zoom_out,()=>setState(()=>zoom=(zoom-.25).clamp(.5,4))),
          _toolButton('Zoom in','Timeline zoom in',Icons.zoom_in,()=>setState(()=>zoom=(zoom+.25).clamp(.5,4))),
        ]),
      ),
      const Divider(height:1),
      Expanded(child:ListView.builder(itemCount:tracks.length,itemBuilder:(ctx,i)=>_trackRow(i)))
    ])
  );

  Widget _toolButton(String label,String hint,IconData icon,VoidCallback onPressed)=>Tooltip(
    message:'$label — $hint',
    child:IconButton(tooltip:label,onPressed:onPressed,icon:Icon(icon,size:19)),
  );

  void _nudgeSelected(double delta){
    final c=active;
    if(c==null||track!.locked)return;
    _primeHistory();
    c.start=math.max(0,c.start+delta);
    _captureHistory();
    setState(()=>dirty=true);
  }
  Widget _trackRow(int i){final t=tracks[i];final selected=i==selectedTrack;return Container(height:112,margin:const EdgeInsets.fromLTRB(8,7,8,0),decoration:BoxDecoration(color:selected?CreatorOSDesign.violet.withOpacity(.08):CreatorOSDesign.surface2,borderRadius:BorderRadius.circular(14),border:Border.all(color:selected?CreatorOSDesign.violet:CreatorOSDesign.border)),child:Row(children:[GestureDetector(onTap:()=>setState(() { selectedTrack=i; selectedClip=-1; }),child:SizedBox(width:170,child:Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Icon(Icons.drag_indicator,color:CreatorOSDesign.muted),Expanded(child:Text(t.name,style:const TextStyle(fontWeight:FontWeight.w800),overflow:TextOverflow.ellipsis)),IconButton(onPressed:()=>setState(()=>t.muted=!t.muted),icon:Icon(t.muted?Icons.volume_off:Icons.volume_up,size:18)),IconButton(onPressed:()=>setState(()=>t.solo=!t.solo),icon:Icon(Icons.headphones,size:18,color:t.solo?CreatorOSDesign.cyan:null))]),Row(children:[Expanded(child:Slider(value:t.volume,min:0,max:2,onChanged:(v)=>setState(()=>t.volume=v))),IconButton(onPressed:()=>setState(()=>t.locked=!t.locked),icon:Icon(t.locked?Icons.lock:Icons.lock_open,size:18))])]))),Expanded(child:Stack(children:[Positioned.fill(child:CustomPaint(painter:_GridPainter())),for(int j=0;j<t.clips.length;j++)_clip(i,t,j)]))]));}
  Widget _clip(int trackIndex,AudioClipV49 c,int j){final is=selectedTrack==trackIndex&&j==selectedClip;final left=c.start*45*zoom;final width=math.max(120,c.duration*45*zoom);return Positioned(left:left+6,top:16,width:width,height:80,child:GestureDetector(onTap:()=>setState(() { selectedTrack=trackIndex; selectedClip=j; }),onHorizontalDragStart:(_){if(!tracks[trackIndex].locked)_primeHistory();},onHorizontalDragUpdate:(d)=>setState(() { if(!tracks[trackIndex].locked) c.start=math.max(0,c.start+d.delta.dx/(45*zoom)); }),onHorizontalDragEnd:(_){if(!tracks[trackIndex].locked){_captureHistory();dirty=true;}},child:Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:is?CreatorOSDesign.violet.withOpacity(.28):CreatorOSDesign.cyan.withOpacity(.12),borderRadius:10,border:Border.all(color:is?CreatorOSDesign.violet:CreatorOSDesign.border)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(c.name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:11)),const Spacer(),CustomPaint(size:Size(width,30),painter:_WavePainter(peaks:waveforms[c.id]??const [],color:CreatorOSDesign.cyan)),Text('${_fmt(c.start)} • ${_fmt(c.duration)}',style:const TextStyle(fontSize:9,color:CreatorOSDesign.muted))]))));}
  Widget _inspector()=>Container(color:CreatorOSDesign.surface,child:SingleChildScrollView(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('MIXER INSPECTOR',style:TextStyle(fontSize:11,fontWeight:FontWeight.w900,color:CreatorOSDesign.muted)),const SizedBox(height:14),if(track!=null)...[Text(track!.name,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w900)),Text('Automation • Gain ${track!.volumeKeyframes.length} • Pan ${track!.panKeyframes.length}',style:const TextStyle(fontSize:11,color:CreatorOSDesign.muted)),_slider('Track Gain',track!.volume,0,2,(v)=>setState(()=>track!.volume=v)),_slider('Track Pan',track!.pan,-1,1,(v)=>setState(()=>track!.pan=v)),DropdownButtonFormField<String>(value:track!.bus,decoration:const InputDecoration(labelText:'Bus',border:OutlineInputBorder()),items:['Master','Voice','Music','SFX'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v){if(v!=null)setState(()=>track!.bus=v);}),_slider('Voice Ducking',track!.ducking,0,1,(v)=>setState(()=>track!.ducking=v)),Row(children:[Expanded(child:OutlinedButton.icon(onPressed:()=>addTrackAutomation(pan:false),icon:const Icon(Icons.show_chart),label:Text('Gain Keyframe'))),const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:()=>addTrackAutomation(pan:true),icon:const Icon(Icons.swap_horiz),label:Text('Pan Keyframe')))]),SwitchListTile(contentPadding:EdgeInsets.zero,value:track!.solo,onChanged:(v)=>setState(()=>track!.solo=v),title:const Text('Solo')),SwitchListTile(contentPadding:EdgeInsets.zero,value:track!.muted,onChanged:(v)=>setState(()=>track!.muted=v),title:const Text('Mute')),const Divider(),const Text('BUS CONSOLE',style:TextStyle(fontSize:11,fontWeight:FontWeight.w900,color:CreatorOSDesign.muted)),...['Voice','Music','SFX','Master'].map((b)=>Padding(padding:const EdgeInsets.only(bottom:8),child:Card(color:CreatorOSDesign.surface2,child:Padding(padding:const EdgeInsets.all(8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(b,style:const TextStyle(fontWeight:FontWeight.w800)),_slider('$b Gain',busGain[b]!,0,2,(v)=>setState(()=>busGain[b]=v)),_slider('$b Pan',busPan[b]!,-1,1,(v)=>setState(()=>busPan[b]=v)),SwitchListTile(contentPadding:EdgeInsets.zero,dense:true,value:busMute[b]!,onChanged:(v)=>setState(()=>busMute[b]=v),title:const Text('Mute'))]))))),const Divider(),const Text('MASTERING & MONITORING',style:TextStyle(fontSize:11,fontWeight:FontWeight.w900,color:CreatorOSDesign.muted)),SwitchListTile(contentPadding:EdgeInsets.zero,value:masteringEnabled,onChanged:(v)=>setState(()=>masteringEnabled=v),title:const Text('Mastering Processing')), DropdownButtonFormField<String>(value:loudnessProfile,decoration:const InputDecoration(labelText:'Loudness Profile',border:OutlineInputBorder()),items:loudnessProfiles.keys.map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v){if(v!=null)applyLoudnessProfile(v);}), _slider('Target LUFS',targetLufs,-24,-8,(v)=>setState(()=>targetLufs=v)), _slider('True Peak Ceiling',targetTruePeak,-3,0,(v)=>setState(()=>targetTruePeak=v)), Row(children:[Expanded(child:OutlinedButton.icon(onPressed:runPreflight,icon:const Icon(Icons.verified_outlined),label:const Text('Preflight'))),const SizedBox(width:8),Expanded(child:Text(preflightStatus,style:const TextStyle(fontSize:11,color:CreatorOSDesign.cyan)))]), Row(children:[Expanded(child:OutlinedButton.icon(onPressed:()=>setState(()=>monitorHold=!monitorHold),icon:Icon(monitorHold?Icons.play_arrow:Icons.pause),label:Text(monitorHold?'Resume Meter':'Hold Meter'))),const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:analyzing?null:analyzeSelected,icon:const Icon(Icons.analytics_outlined),label:const Text('Analyze')))]), if(lastPeakDb!=null)Text('Peak ${lastPeakDb!.toStringAsFixed(1)} dB • RMS ${(lastRmsDb??0).toStringAsFixed(1)} dB',style:const TextStyle(color:CreatorOSDesign.muted,fontSize:11)), if(lastLufs!=null)Text('LUFS ${lastLufs!.toStringAsFixed(1)} • LRA ${(lastLra??0).toStringAsFixed(1)} LU • True Peak ${(lastTruePeak??0).toStringAsFixed(1)} dBTP',style:const TextStyle(color:CreatorOSDesign.cyan,fontSize:11,fontWeight:FontWeight.w700)),const Divider(),const Text('MASTER BUS',style:TextStyle(fontSize:11,fontWeight:FontWeight.w900,color:CreatorOSDesign.muted)),_slider('Master Gain',masterGain,0,2,(v)=>setState(()=>masterGain=v)),_slider('Limiter Response',masterLimiter,0,1,(v)=>setState(()=>masterLimiter=v)),const SizedBox(height:4),const Text('Limiter Response controls the final safety limiter timing. True Peak Ceiling remains the actual output ceiling.',style:TextStyle(fontSize:11,color:CreatorOSDesign.muted)),if(lastPeakDb!=null)Text('Peak ${lastPeakDb!.toStringAsFixed(1)} dB • RMS ${lastRmsDb!.toStringAsFixed(1)} dB',style:const TextStyle(color:CreatorOSDesign.muted,fontSize:11)),const SizedBox(height:6),OutlinedButton.icon(onPressed:analyzing?null:analyzeSelected,icon:Icon(analyzing?Icons.hourglass_top:Icons.analytics_outlined),label:Text(analyzing?'Analyzing…':'Analyze Selected')),const Divider(),if(active!=null)...[Text(active!.name,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w900)),_slider('Clip Volume',active!.volume,0,2,(v)=>setState(()=>active!.volume=v)),_slider('Clip Pan',active!.pan,-1,1,(v)=>setState(()=>active!.pan=v)),_slider('Speed',active!.speed,.25,4,(v)=>setState(()=>active!.speed=v)),_slider('Fade In',active!.fadeIn,0,5,(v)=>setState(()=>active!.fadeIn=v)),_slider('Fade Out',active!.fadeOut,0,5,(v)=>setState(()=>active!.fadeOut=v)),_slider('EQ Low • 120 Hz',active!.eqLow,-12,12,(v)=>setState(()=>active!.eqLow=v)),_slider('EQ Mid • 1 kHz',active!.eqMid,-12,12,(v)=>setState(()=>active!.eqMid=v)),_slider('EQ High • 8 kHz',active!.eqHigh,-12,12,(v)=>setState(()=>active!.eqHigh=v)),_slider('Compression',active!.compressor,0,1,(v)=>setState(()=>{active!.compressor=v;active!.compressorThreshold=_legacyCompressorThreshold(active!);active!.compressorRatio=_legacyCompressorRatio(active!);active!.compressorAttack=20;active!.compressorRelease=120;active!.compressorMakeup=1+v*1.5;})),_slider('Room / Echo',active!.reverb,0,1,(v)=>setState(()=>{active!.reverb=v;active!.reverbPreDelay=40+v*180;active!.reverbDecay=.15+v*.55;active!.reverbMix=math.max(.05,math.min(.6,.15+v*.45));})),_slider('Clip Limiter',active!.limiter,0,1,(v)=>setState(()=>active!.limiter=v)),const SizedBox(height:4),ExpansionTile(tilePadding:EdgeInsets.zero,title:const Text('Advanced Reverb'),subtitle:const Text('Pre-delay, decay and wet gain'),children:[_slider('Pre-delay (ms)',active!.reverbPreDelay,5,500,(v)=>setState(()=>{active!.reverb=v.clamp(0,1).toDouble();active!.reverbPreDelay=v;})),_slider('Decay',active!.reverbDecay,.05,.95,(v)=>setState(()=>{active!.reverb=v.clamp(0,1).toDouble();active!.reverbDecay=v;})),_slider('Wet Gain',active!.reverbMix,0,1,(v)=>setState(()=>{active!.reverb=v.clamp(0,1).toDouble();active!.reverbMix=v;}))],),_slider('Noise Gate',active!.gate,0,1,(v)=>setState(()=>{active!.gate=v;active!.gateThreshold=_legacyGateThreshold(active!);active!.gateRange=.06125+v*.35;active!.gateRatio=2+v*6;active!.gateAttack=10;active!.gateRelease=100;})),const SizedBox(height:4),ExpansionTile(
  tilePadding:EdgeInsets.zero,
  title:const Text('Advanced Dynamics'),
  subtitle:const Text('Threshold, ratio, attack, release and makeup'),
  children:[
    const Align(alignment:Alignment.centerLeft,child:Padding(padding:EdgeInsets.only(bottom:4),child:Text('Compressor',style:TextStyle(fontWeight:FontWeight.w800)))),
    _slider('Comp Threshold',active!.compressorThreshold??_legacyCompressorThreshold(active!),-40,-6,(v)=>setState(()=>{active!.compressor=v.clamp(.01,1).toDouble();active!.compressorThreshold=v;})),
    _slider('Comp Ratio',active!.compressorRatio??_legacyCompressorRatio(active!),1,20,(v)=>setState(()=>{active!.compressor=v.clamp(.01,1).toDouble();active!.compressorRatio=v;})),
    _slider('Comp Attack (ms)',active!.compressorAttack??20,1,200,(v)=>setState(()=>{active!.compressor=v.clamp(.01,1).toDouble();active!.compressorAttack=v;})),
    _slider('Comp Release (ms)',active!.compressorRelease??120,20,1000,(v)=>setState(()=>{active!.compressor=v.clamp(.01,1).toDouble();active!.compressorRelease=v;})),
    _slider('Comp Makeup',active!.compressorMakeup,1,4,(v)=>setState(()=>{active!.compressor=v.clamp(.01,1).toDouble();active!.compressorMakeup=v;})),
    const Align(alignment:Alignment.centerLeft,child:Padding(padding:EdgeInsets.only(top:6,bottom:4),child:Text('Noise Gate',style:TextStyle(fontWeight:FontWeight.w800)))),
    _slider('Gate Threshold',active!.gateThreshold??_legacyGateThreshold(active!),-80,-20,(v)=>setState(()=>{active!.gate=v.clamp(.01,1).toDouble();active!.gateThreshold=v;})),
    _slider('Gate Range',active!.gateRange??0.06125,0,1,(v)=>setState(()=>{active!.gate=v.clamp(.01,1).toDouble();active!.gateRange=v;})),
    _slider('Gate Ratio',active!.gateRatio??2,1,20,(v)=>setState(()=>{active!.gate=v.clamp(.01,1).toDouble();active!.gateRatio=v;})),
    _slider('Gate Attack (ms)',active!.gateAttack??20,1,200,(v)=>setState(()=>{active!.gate=v.clamp(.01,1).toDouble();active!.gateAttack=v;})),
    _slider('Gate Release (ms)',active!.gateRelease??250,20,1000,(v)=>setState(()=>{active!.gate=v.clamp(.01,1).toDouble();active!.gateRelease=v;})),
  ],
),const SizedBox(height:8),const Text('Production mixdown maps these controls to the verified FFmpeg audio engine. Production EQ uses three real bands: 120 Hz low, 1 kHz mid, and 8 kHz high. Room / Echo remains a controlled echo approximation.',style:TextStyle(fontSize:11,color:CreatorOSDesign.muted)),const SizedBox(height:8),DropdownButtonFormField<String>(value:active!.effectPreset,decoration:const InputDecoration(labelText:'Effect Rack Preset',border:OutlineInputBorder()),items:['Custom','Clean Voice','Vocal','Podcast','Music','Master Safe'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v){if(v!=null)applyEffectPreset(v);}),SwitchListTile(contentPadding:EdgeInsets.zero,value:active!.effectsBypass,onChanged:(v)=>setState(()=>active!.effectsBypass=v),title:const Text('Bypass Effects')),Row(children:[Expanded(child:OutlinedButton.icon(onPressed:cleanSelectedAudio,icon:const Icon(Icons.auto_fix_high_outlined),label:const Text('Clean Audio'))),const SizedBox(width:8),Expanded(child:OutlinedButton(onPressed:()=>setState((){active!.effectPreset='Custom';active!.eqGain=0;active!.compressor=0;active!.reverb=0;active!.limiter=0;active!.gate=0;}),child:const Text('Reset')))]),const SizedBox(height:8),FilledButton.icon(onPressed:addVolumeKeyframe,icon:const Icon(Icons.key),label:Text('Add Volume Keyframe (${active!.volumeKeyframes.length})')),SwitchListTile(contentPadding:EdgeInsets.zero,value:active!.muted,onChanged:(v)=>setState(()=>active!.muted=v),title:const Text('Mute Clip'))]else const Text('Select a clip to edit it.',style:TextStyle(color:CreatorOSDesign.muted))]));
  Widget _slider(String label,double value,double min,double max,ValueChanged<double> fn)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(label)),Text(value.toStringAsFixed(2),style:const TextStyle(color:CreatorOSDesign.muted))]),Slider(value:value.clamp(min,max),min:min,max:max,onChanged:fn)]);
  Widget _bottom()=>Container(height:64,color:CreatorOSDesign.surface,child:Row(children:[
    const SizedBox(width:16),Icon(Icons.info_outline,size:18,color:CreatorOSDesign.muted),const SizedBox(width:8),
    Expanded(child:Text('${dirty?'● ':''}$status',maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:dirty?CreatorOSDesign.cyan:CreatorOSDesign.muted,fontWeight:dirty?FontWeight.w700:FontWeight.normal))),
    Tooltip(message:'Keyboard: Space play/pause • S split • Delete remove • Ctrl/Cmd+Z undo • Ctrl/Cmd+Shift+Z redo',child:const Icon(Icons.keyboard_outlined,size:17,color:CreatorOSDesign.muted)),
    const SizedBox(width:10),Text(exportFormat,style:const TextStyle(fontWeight:FontWeight.w800)),const SizedBox(width:10),
    FilledButton.icon(onPressed:processing?cancel:mixdown,icon:Icon(processing?Icons.stop_circle_outlined:Icons.ios_share),label:Text(processing?'Cancel':'Mixdown')),const SizedBox(width:16)
  ]));
}
class _AudioUndoIntent extends Intent { const _AudioUndoIntent(); }
class _AudioRedoIntent extends Intent { const _AudioRedoIntent(); }
class _AudioPlayIntent extends Intent { const _AudioPlayIntent(); }
class _AudioSplitIntent extends Intent { const _AudioSplitIntent(); }
class _AudioDeleteIntent extends Intent { const _AudioDeleteIntent(); }

class _GridPainter extends CustomPainter{ @override void paint(Canvas c,Size s){final p=Paint()..color=CreatorOSDesign.border.withOpacity(.45)..strokeWidth=1;for(double x=0;x<s.width;x+=45){c.drawLine(Offset(x,0),Offset(x,s.height),p);}}@override bool shouldRepaint(covariant _GridPainter o)=>false;}
class _WavePainter extends CustomPainter{_WavePainter({required this.peaks,required this.color});final List<double> peaks;final Color color;@override void paint(Canvas c,Size s){final p=Paint()..strokeWidth=1.2..color=color.withOpacity(.78);if(peaks.isEmpty){c.drawLine(Offset(0,s.height/2),Offset(s.width,s.height/2),p);return;}for(int i=0;i<peaks.length;i++){final x=i*s.width/math.max(1,peaks.length-1);final a=peaks[i].clamp(0,1)*s.height*.46;c.drawLine(Offset(x,s.height/2-a),Offset(x,s.height/2+a),p);}}@override bool shouldRepaint(covariant _WavePainter o)=>o.peaks!=peaks||o.color!=color;}
class _Meter extends StatelessWidget{const _Meter({required this.level});final double level;@override Widget build(BuildContext c)=>Column(mainAxisAlignment:MainAxisAlignment.center,children:[const Text('PEAK',style:TextStyle(fontSize:9,fontWeight:FontWeight.w900,color:CreatorOSDesign.muted)),const SizedBox(height:6),Container(width:12,height:92,decoration:BoxDecoration(border:Border.all(color:CreatorOSDesign.border),borderRadius:BorderRadius.circular(6)),alignment:Alignment.bottomCenter,child:FractionallySizedBox(heightFactor:level.clamp(.02,1),widthFactor:1,child:Container(decoration:BoxDecoration(color:CreatorOSDesign.cyan,borderRadius:BorderRadius.circular(5)))))]);}
