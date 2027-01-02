import 'dart:convert';
import 'package:flutter/foundation.dart';

enum TrackKind { video, audio, text, overlay }
enum BlendMode { normal, screen, multiply, overlay, lighten, darken }

class EditorClip {
  final String id;
  String name;
  final TrackKind kind;
  final Duration sourceDuration;
  Duration start;
  Duration trimIn;
  Duration trimOut;
  double speed;
  bool muted;
  String? linkedClipId;
  String? sourcePath;
  String text;
  double fontSize;
  double x = 0;
  double y = 0;
  double width = 1;
  double height = 1;
  double opacity = 1;
  double volume = 1;
  String transitionIn = 'none';
  String transitionOut = 'none';
  double transitionInDuration = .35;
  double transitionOutDuration = .35;
  BlendMode blendMode = BlendMode.normal;
  double brightness = 0;
  double contrast = 1;
  double saturation = 1;
  double rotation = 0;
  final Map<String, Map<String, double>> keyframes = {};

  EditorClip({
    required this.id,
    required this.name,
    required this.kind,
    required this.sourceDuration,
    this.start = Duration.zero,
    Duration? trimIn,
    Duration? trimOut,
    this.speed = 1,
    this.muted = false,
    this.linkedClipId,
    this.sourcePath,
    this.text = '',
    this.fontSize = 48,
    this.x = 0, this.y = 0, this.width = 1, this.height = 1,
    this.opacity = 1, this.volume = 1, this.transitionIn = 'none', this.transitionOut = 'none',
    this.transitionInDuration = .35, this.transitionOutDuration = .35,
  }) : trimIn = trimIn ?? Duration.zero,
       trimOut = trimOut ?? sourceDuration;

  Duration get sourceLength => trimOut - trimIn;
  Duration get timelineDuration => Duration(microseconds: (sourceLength.inMicroseconds / speed).round());
  Duration get end => start + timelineDuration;

  EditorClip clone() => EditorClip(
    id: id, name: name, kind: kind, sourceDuration: sourceDuration,
    start: start, trimIn: trimIn, trimOut: trimOut, speed: speed,
    muted: muted, linkedClipId: linkedClipId, sourcePath: sourcePath, text: text, fontSize: fontSize,
    x: x, y: y, width: width, height: height, opacity: opacity, volume: volume, transitionIn: transitionIn, transitionOut: transitionOut, transitionInDuration: transitionInDuration, transitionOutDuration: transitionOutDuration, blendMode: blendMode, brightness: brightness, contrast: contrast, saturation: saturation, rotation: rotation, keyframes: {for (final e in keyframes.entries) e.key: Map<String,double>.from(e.value)},
  );

  Map<String,dynamic> toJson() => {
    'id': id, 'name': name, 'kind': kind.name,
    'sourceDurationUs': sourceDuration.inMicroseconds,
    'startUs': start.inMicroseconds, 'trimInUs': trimIn.inMicroseconds,
    'trimOutUs': trimOut.inMicroseconds, 'speed': speed, 'muted': muted,
    'linkedClipId': linkedClipId, 'sourcePath': sourcePath, 'text': text, 'fontSize': fontSize,
    'x': x, 'y': y, 'width': width, 'height': height, 'opacity': opacity, 'volume': volume, 'transitionIn': transitionIn, 'transitionOut': transitionOut, 'transitionInDuration': transitionInDuration, 'transitionOutDuration': transitionOutDuration, 'blendMode': blendMode.name, 'brightness': brightness, 'contrast': contrast, 'saturation': saturation, 'rotation': rotation, 'keyframes': keyframes,
  };

  factory EditorClip.fromJson(Map<String,dynamic> j) => EditorClip(
    id: j['id'], name: j['name'], kind: TrackKind.values.byName(j['kind']),
    sourceDuration: Duration(microseconds: j['sourceDurationUs']),
    start: Duration(microseconds: j['startUs']),
    trimIn: Duration(microseconds: j['trimInUs']),
    trimOut: Duration(microseconds: j['trimOutUs']),
    speed: (j['speed'] as num).toDouble(), muted: j['muted'] ?? false,
    linkedClipId: j['linkedClipId'], sourcePath: j['sourcePath'], text: j['text'] ?? '', fontSize: (j['fontSize'] as num?)?.toDouble() ?? 48,
    x: (j['x'] as num?)?.toDouble() ?? 0, y: (j['y'] as num?)?.toDouble() ?? 0, width: (j['width'] as num?)?.toDouble() ?? 1, height: (j['height'] as num?)?.toDouble() ?? 1,
    opacity: (j['opacity'] as num?)?.toDouble() ?? 1, volume: (j['volume'] as num?)?.toDouble() ?? 1, transitionIn: j['transitionIn'] ?? 'none', transitionOut: j['transitionOut'] ?? 'none', transitionInDuration: (j['transitionInDuration'] as num?)?.toDouble() ?? .35, transitionOutDuration: (j['transitionOutDuration'] as num?)?.toDouble() ?? .35, blendMode: BlendMode.values.firstWhere((v)=>v.name==(j['blendMode']??'normal'), orElse:()=>BlendMode.normal), brightness: (j['brightness'] as num?)?.toDouble() ?? 0, contrast: (j['contrast'] as num?)?.toDouble() ?? 1, saturation: (j['saturation'] as num?)?.toDouble() ?? 1, rotation: (j['rotation'] as num?)?.toDouble() ?? 0, keyframes: (j['keyframes'] as Map?)?.map((k,v)=>MapEntry(k.toString(), Map<String,double>.from((v as Map).map((a,b)=>MapEntry(a.toString(), (b as num).toDouble()))))) ?? {},
  );
}

class EditorTrack {
  final String id;
  String name;
  TrackKind kind;
  bool locked;
  bool visible;
  double height;
  final List<EditorClip> clips;
  EditorTrack({required this.id,required this.name,required this.kind,this.locked=false,this.visible=true,this.height=76,List<EditorClip>? clips}) : clips=clips??[];
  EditorTrack clone()=>EditorTrack(id:id,name:name,kind:kind,locked:locked,visible:visible,height:height,clips:clips.map((e)=>e.clone()).toList());
  Map<String,dynamic> toJson()=>{'id':id,'name':name,'kind':kind.name,'locked':locked,'visible':visible,'height':height,'clips':clips.map((e)=>e.toJson()).toList()};
  factory EditorTrack.fromJson(Map<String,dynamic> j)=>EditorTrack(id:j['id'],name:j['name'],kind:TrackKind.values.byName(j['kind']),locked:j['locked']??false,visible:j['visible']??true,height:(j['height'] as num?)?.toDouble()??76,clips:(j['clips'] as List? ?? []).map((e)=>EditorClip.fromJson(Map<String,dynamic>.from(e))).toList());
}

class EditorSnapshot { final List<EditorTrack> tracks; final Duration playhead; EditorSnapshot(this.tracks,this.playhead); }

class EditorState extends ChangeNotifier {
  final List<EditorTrack> tracks=[
    EditorTrack(id:'v1',name:'Video 1',kind:TrackKind.video),
    EditorTrack(id:'a1',name:'Audio 1',kind:TrackKind.audio),
    EditorTrack(id:'t1',name:'Text / Captions',kind:TrackKind.text),
    EditorTrack(id:'o1',name:'Overlay',kind:TrackKind.overlay),
  ];
  final List<EditorSnapshot> _undo=[], _redo=[];
  String? selectedClipId, selectedTrackId;
  Duration playhead=Duration.zero;
  double pixelsPerSecond=90;
  bool rippleMode=false, snapping=true;

  EditorClip? get selectedClip => _find(selectedClipId);
  EditorTrack? get selectedTrack => selectedTrackId==null?null:tracks.where((t)=>t.id==selectedTrackId).firstOrNull;
  Duration get projectDuration { var max=Duration.zero; for(final t in tracks){for(final c in t.clips){if(c.end>max)max=c.end;}} return max+const Duration(seconds:2); }
  void checkpoint(){_undo.add(EditorSnapshot(tracks.map((t)=>t.clone()).toList(),playhead));if(_undo.length>100)_undo.removeAt(0);_redo.clear();}
  void _restore(EditorSnapshot s){tracks..clear()..addAll(s.tracks.map((t)=>t.clone()));playhead=s.playhead;notifyListeners();}
  void undo(){if(_undo.isEmpty)return;_redo.add(EditorSnapshot(tracks.map((t)=>t.clone()).toList(),playhead));_restore(_undo.removeLast());}
  void redo(){if(_redo.isEmpty)return;_undo.add(EditorSnapshot(tracks.map((t)=>t.clone()).toList(),playhead));_restore(_redo.removeLast());}
  void select(String id,String track){selectedClipId=id;selectedTrackId=track;notifyListeners();}
  void setPlayhead(Duration d){playhead=d<Duration.zero?Duration.zero:d;notifyListeners();}
  void setZoom(double v){pixelsPerSecond=v.clamp(30,240);notifyListeners();}
  void toggleRipple(){rippleMode=!rippleMode;notifyListeners();}
  void toggleSnapping(){snapping=!snapping;notifyListeners();}
  void setTrackHeight(String id,double h){tracks.firstWhere((t)=>t.id==id).height=h.clamp(54,150);notifyListeners();}
  void setTrackLocked(String id,bool v){tracks.firstWhere((t)=>t.id==id).locked=v;notifyListeners();}
  void setTrackVisible(String id,bool v){tracks.firstWhere((t)=>t.id==id).visible=v;notifyListeners();}

  void addClip(EditorClip c,String trackId){final t=tracks.firstWhere((t)=>t.id==trackId);addClipAt(c,trackId,_nextStart(t));}
  void addClipAt(EditorClip c,String trackId,Duration start){final t=tracks.firstWhere((t)=>t.id==trackId);if(t.locked)return;checkpoint();c.start=start<Duration.zero?Duration.zero:start;t.clips.add(c);_resolve(t,c.id);select(c.id,t.id);}
  Duration _nextStart(EditorTrack t)=>t.clips.isEmpty?Duration.zero:t.clips.map((c)=>c.end).reduce((a,b)=>a>b?a:b);

  Duration snapStart(EditorTrack t,Duration requested,Duration duration,String movingId){if(!snapping)return requested<Duration.zero?Duration.zero:requested;var best=requested;var bestAbs=const Duration(milliseconds:121);void test(Duration c){final d=(c-requested).abs();if(d<bestAbs){best=c;bestAbs=d;}}test(playhead);for(final c in t.clips){if(c.id==movingId)continue;test(c.start);test(c.end);test(c.end-duration);}return best<Duration.zero?Duration.zero:best;}

  EditorClip? _linkedClip(EditorClip c)=>c.linkedClipId==null?null:_find(c.linkedClipId);
  EditorClip? findLinkCandidate(EditorClip c){
    final opposite=c.kind==TrackKind.video?TrackKind.audio:TrackKind.video;
    final candidates=tracks.where((t)=>t.kind==opposite).expand((t)=>t.clips).where((x)=>x.id!=c.id).toList();
    if(candidates.isEmpty)return null;
    candidates.sort((a,b)=>(a.start-c.start).abs().compareTo((b.start-c.start).abs()));
    final best=candidates.first;
    return (best.start-c.start).abs()<=const Duration(milliseconds:500)?best:null;
  }
  void linkClips(String firstId,String secondId){
    final a=_find(firstId),b=_find(secondId);
    if(a==null||b==null||a.id==b.id)return;
    checkpoint();
    if(a.linkedClipId!=null){final old=_find(a.linkedClipId);if(old!=null)old.linkedClipId=null;}
    if(b.linkedClipId!=null){final old=_find(b.linkedClipId);if(old!=null)old.linkedClipId=null;}
    a.linkedClipId=b.id;b.linkedClipId=a.id;
    notifyListeners();
  }
  void unlinkSelected(){
    final c=selectedClip;if(c==null)return;
    final other=_linkedClip(c);if(other==null)return;
    checkpoint();c.linkedClipId=null;other.linkedClipId=null;notifyListeners();
  }
  void moveClipFromStart(String id,String targetTrack,Duration requested){
    final found=_findWithTrack(id);if(found==null)return;
    final src=found.$1,c=found.$2;final dst=tracks.firstWhere((t)=>t.id==targetTrack);
    if(src.locked||dst.locked)return;
    final oldStart=c.start;
    final start=snapStart(dst,requested,c.timelineDuration,id);
    final delta=start-oldStart;
    checkpoint();
    if(src.id!=dst.id)src.clips.remove(c);
    c.start=start;
    if(!dst.clips.contains(c))dst.clips.add(c);
    _resolve(dst,c.id);
    final linked=_linkedClip(c);
    if(linked!=null){
      final linkedTrack=_findWithTrack(linked.id)?.$1;
      if(linkedTrack!=null&&!linkedTrack.locked){
        linked.start=linked.start+delta;
        if(linked.start<Duration.zero)linked.start=Duration.zero;
        _resolve(linkedTrack,linked.id);
      }
    }
    selectedTrackId=dst.id;notifyListeners();
  }
  void beginMove(){checkpoint();}
  void duplicateSelected(){
    final f=_findWithTrack(selectedClipId);
    if(f==null||f.$1.locked)return;
    checkpoint();
    final src=f.$1, original=f.$2;
    final copy=original.clone()..id='${original.id}_copy_${DateTime.now().microsecondsSinceEpoch}'..name='${original.name} Copy'..start=original.end+const Duration(milliseconds:80);
    src.clips.add(copy);
    selectedClipId=copy.id;
    selectedTrackId=src.id;
    notifyListeners();
  }
  void nudgeSelected(Duration delta){
    final f=_findWithTrack(selectedClipId);
    if(f==null||f.$1.locked)return;
    final linked=_linkedClip(f.$2);final lf=linked==null?null:_findWithTrack(linked.id);
    if(lf?.$1.locked==true)return;
    checkpoint();
    final c=f.$2;final actualStart=c.start+delta;
    final applied=actualStart<Duration.zero?Duration.zero-c.start:delta;
    c.start=c.start+applied;
    if(c.start<Duration.zero)c.start=Duration.zero;
    if(linked!=null){linked.start+=applied;if(linked.start<Duration.zero)linked.start=Duration.zero;}
    notifyListeners();
  }
  void trimSelectedLeft(Duration delta)=>trimLeftBy(selectedClipId??'',delta);
  void trimSelectedRight(Duration delta)=>trimRightBy(selectedClipId??'',delta);
  void _resolve(EditorTrack t,String moving){t.clips.sort((a,b)=>a.start.compareTo(b.start));for(var i=1;i<t.clips.length;i++){final prev=t.clips[i-1],cur=t.clips[i];if(cur.start<prev.end&&cur.id!=moving)cur.start=prev.end;}}

  void trimLeftBy(String id,Duration delta){
    final f=_findWithTrack(id);if(f==null||f.$1.locked)return;
    final c=f.$2;final sourceDelta=Duration(microseconds:(delta.inMicroseconds*c.speed).round());
    final next=c.trimIn+sourceDelta;if(next<Duration.zero||next>=c.trimOut)return;
    final linked=_linkedClip(c);final linkedTrack=linked==null?null:_findWithTrack(linked.id)?.$1;
    if(linked!=null&&linkedTrack?.locked==true)return;
    checkpoint();c.trimIn=next;c.start+=delta;if(c.start<Duration.zero)c.start=Duration.zero;
    if(linked!=null){linked.start+=delta;if(linked.start<Duration.zero)linked.start=Duration.zero;final lSource=Duration(microseconds:(delta.inMicroseconds*linked.speed).round());final lNext=linked.trimIn+lSource;if(lNext>=Duration.zero&&lNext<linked.trimOut)linked.trimIn=lNext;}
    notifyListeners();
  }
  void trimRightBy(String id,Duration delta){
    final f=_findWithTrack(id);if(f==null||f.$1.locked)return;
    final c=f.$2;final sourceDelta=Duration(microseconds:(delta.inMicroseconds*c.speed).round());
    final next=c.trimOut+sourceDelta;if(next<=c.trimIn||next>c.sourceDuration)return;
    final linked=_linkedClip(c);final linkedTrack=linked==null?null:_findWithTrack(linked.id)?.$1;
    if(linked!=null&&linkedTrack?.locked==true)return;
    checkpoint();c.trimOut=next;
    if(linked!=null){final lSource=Duration(microseconds:(delta.inMicroseconds*linked.speed).round());final lNext=linked.trimOut+lSource;if(lNext>linked.trimIn&&lNext<=linked.sourceDuration)linked.trimOut=lNext;}
    notifyListeners();
  }
  void splitSelected(){
    final id=selectedClipId;if(id==null)return;final f=_findWithTrack(id);if(f==null)return;
    final t=f.$1,c=f.$2;final local=playhead-c.start;
    if(local<=Duration.zero||local>=c.timelineDuration||t.locked)return;
    final linked=_linkedClip(c);final lf=linked==null?null:_findWithTrack(linked.id);
    if(linked!=null&&lf?.$1.locked==true)return;
    checkpoint();
    final sourceOffset=Duration(microseconds:(local.inMicroseconds*c.speed).round());
    final split=c.trimIn+sourceOffset;
    final left=c.clone()..trimOut=split;
    final right=c.clone()..id='${c.id}_b'..trimIn=split..start=c.start+left.timelineDuration..name='${c.name} (2)';
    final i=t.clips.indexOf(c);t.clips..removeAt(i)..insert(i,right)..insert(i,left);
    if(linked!=null&&lf!=null){
      final lt=lf.$1,lc=lf.$2;
      final linkedLocal=playhead-lc.start;
      if(linkedLocal>Duration.zero&&linkedLocal<lc.timelineDuration){
        final linkedOffset=Duration(microseconds:(linkedLocal.inMicroseconds*lc.speed).round());
        final linkedSplit=lc.trimIn+linkedOffset;
        final lleft=lc.clone()..trimOut=linkedSplit..linkedClipId=left.id;
        final lright=lc.clone()..id='${lc.id}_b'..trimIn=linkedSplit..start=lc.start+lleft.timelineDuration..name='${lc.name} (2)'..linkedClipId=right.id;
        left.linkedClipId=lleft.id;right.linkedClipId=lright.id;
        final li=lt.clips.indexOf(lc);lt.clips..removeAt(li)..insert(li,lright)..insert(li,lleft);
      }
    }
    selectedClipId=right.id;notifyListeners();
  }
  void _rippleShiftAfter(Duration cutEnd,Duration amount,{Set<String> excludedIds=const {}}){
    if(amount<=Duration.zero)return;
    for(final t in tracks){
      if(t.locked)continue;
      for(final c in t.clips){
        if(excludedIds.contains(c.id))continue;
        if(c.start>=cutEnd){
          c.start-=amount;
          if(c.start<Duration.zero)c.start=Duration.zero;
        }
      }
      _resolve(t,'');
    }
  }

  void deleteSelected(){
    final id=selectedClipId;if(id==null)return;
    final f=_findWithTrack(id);if(f==null||f.$1.locked)return;
    final selected=f.$2;
    final linked=_linkedClip(selected);
    final lf=linked==null?null:_findWithTrack(linked.id);
    if(lf!=null&&lf.$1.locked)return;

    checkpoint();
    final cutStart=selected.start;
    final cutDuration=selected.timelineDuration;
    final cutEnd=cutStart+cutDuration;

    f.$1.clips.remove(selected);
    if(linked!=null&&lf!=null){
      lf.$1.clips.remove(linked);
      linked.linkedClipId=null;
    }
    selected.linkedClipId=null;

    if(rippleMode){
      // Ripple is a timeline operation, not a single-track operation:
      // remove the selected interval and close the same gap on every
      // unlocked track. This keeps independent music/SFX/text/overlay
      // content aligned with the edited story.
      _rippleShiftAfter(cutEnd,cutDuration);
    }

    selectedClipId=null;
    selectedTrackId=null;
    notifyListeners();
  }
  void setSpeed(double v){
    final c=selectedClip;if(c==null)return;final next=v.clamp(.25,4);
    final linked=_linkedClip(c);final lf=linked==null?null:_findWithTrack(linked.id);
    if(lf?.$1.locked==true)return;
    checkpoint();c.speed=next;
    if(linked!=null)linked.speed=next;
    notifyListeners();
  }
  void setVolume(double v){final c=selectedClip;if(c==null)return;checkpoint();c.volume=v.clamp(0,2);notifyListeners();}
  void toggleMute(){final c=selectedClip;if(c==null)return;checkpoint();c.muted=!c.muted;notifyListeners();}
  void setTransform({double? x,double? y,double? width,double? height,double? opacity}){final c=selectedClip;if(c==null)return;checkpoint();if(x!=null)c.x=x.clamp(0,1);if(y!=null)c.y=y.clamp(0,1);if(width!=null)c.width=width.clamp(.05,1);if(height!=null)c.height=height.clamp(.05,1);if(opacity!=null)c.opacity=opacity.clamp(0,1);notifyListeners();}
  void setTransitionIn(String v){final c=selectedClip;if(c==null)return;checkpoint();c.transitionIn=v;notifyListeners();}
  void setTransitionOut(String v){final c=selectedClip;if(c==null)return;checkpoint();c.transitionOut=v;notifyListeners();}
  void setTransitionInDuration(double v){final c=selectedClip;if(c==null)return;checkpoint();c.transitionInDuration=v.clamp(.05,2);notifyListeners();}
  void setTransitionOutDuration(double v){final c=selectedClip;if(c==null)return;checkpoint();c.transitionOutDuration=v.clamp(.05,2);notifyListeners();}
  bool applyCrossDissolveToNext([double duration=.5]){
    final f=_findWithTrack(selectedClipId);
    if(f==null||f.$1.locked||f.$2.kind!=TrackKind.video)return false;
    final track=f.$1,c=f.$2;
    final videos=track.clips.where((x)=>x.kind==TrackKind.video).toList()..sort((a,b)=>a.start.compareTo(b.start));
    final i=videos.indexWhere((x)=>x.id==c.id);
    if(i<0||i>=videos.length-1)return false;
    final next=videos[i+1];
    final gap=(next.start-c.end).inMilliseconds.abs();
    if(gap>60)return false;
    final maxDuration=(c.timelineDuration<next.timelineDuration?c.timelineDuration:next.timelineDuration).inMicroseconds/2e6;
    final d=duration.clamp(.05,maxDuration.clamp(.05,2.0));
    checkpoint();
    c.transitionOut='cross_dissolve';
    c.transitionOutDuration=d;
    next.transitionIn='cross_dissolve';
    next.transitionInDuration=d;
    notifyListeners();
    return true;
  }

  void clearCrossDissolve(){
    final c=selectedClip;
    if(c==null)return;
    final f=_findWithTrack(c.id);
    checkpoint();
    if(c.transitionOut=='cross_dissolve')c.transitionOut='none';
    if(c.transitionIn=='cross_dissolve')c.transitionIn='none';
    if(f!=null){
      final videos=f.$1.clips.where((x)=>x.kind==TrackKind.video).toList()..sort((a,b)=>a.start.compareTo(b.start));
      final i=videos.indexWhere((x)=>x.id==c.id);
      if(i>0&&videos[i-1].transitionOut=='cross_dissolve')videos[i-1].transitionOut='none';
      if(i<videos.length-1&&videos[i+1].transitionIn=='cross_dissolve')videos[i+1].transitionIn='none';
    }
    notifyListeners();
  }
  void setColorGrade({double? brightness,double? contrast,double? saturation}){final c=selectedClip;if(c==null)return;checkpoint();if(brightness!=null)c.brightness=brightness.clamp(-1,1);if(contrast!=null)c.contrast=contrast.clamp(.2,2);if(saturation!=null)c.saturation=saturation.clamp(0,2);notifyListeners();}
  void setRotation(double v){final c=selectedClip;if(c==null)return;checkpoint();c.rotation=v;notifyListeners();}
  void setBlendMode(BlendMode v){final c=selectedClip;if(c==null)return;checkpoint();c.blendMode=v;notifyListeners();}
  void toggleKeyframe(String property){final c=selectedClip;if(c==null)return;checkpoint();final k=playhead.inMicroseconds.toString();final map=c.keyframes.putIfAbsent(property,()=>{});if(map.containsKey(k)){map.remove(k);}else{map[k]=_propertyValue(c,property);}notifyListeners();}
  double _propertyValue(EditorClip c,String p)=>switch(p){'x'=>c.x,'y'=>c.y,'width'=>c.width,'height'=>c.height,'opacity'=>c.opacity,'rotation'=>c.rotation,'scale'=>c.width,_=>0};
  void linkSelectedTo(String otherId){final c=selectedClip,o=_find(otherId);if(c==null||o==null)return;checkpoint();c.linkedClipId=o.id;o.linkedClipId=c.id;notifyListeners();}
  EditorClip? _find(String? id){if(id==null)return null;for(final t in tracks){for(final c in t.clips){if(c.id==id)return c;}}return null;}
  (EditorTrack,EditorClip)? _findWithTrack(String? id){if(id==null)return null;for(final t in tracks){for(final c in t.clips){if(c.id==id)return(t,c);}}return null;}
  String saveProjectJson({String resolution='1080p', int fps=30, String quality='High', String format='mp4', String projectName='Untitled Project', String exportName='CreatorOS_Export'})=>jsonEncode({'version':40,'project':{'name':projectName},'export':{'resolution':resolution,'fps':fps,'quality':quality,'format':format,'name':exportName},'playheadUs':playhead.inMicroseconds,'pixelsPerSecond':pixelsPerSecond,'rippleMode':rippleMode,'snapping':snapping,'tracks':tracks.map((t)=>t.toJson()).toList()} );
  void loadProjectJson(String raw){final j=jsonDecode(raw);final version=(j['version'] as num?)?.toInt() ?? 1;if(version>40)throw FormatException('Project version $version is newer than this CreatorOS build.');final loaded=(j['tracks'] as List).map((e)=>EditorTrack.fromJson(Map<String,dynamic>.from(e))).toList();checkpoint();tracks..clear()..addAll(loaded);playhead=Duration(microseconds:j['playheadUs']??0);pixelsPerSecond=(j['pixelsPerSecond'] as num?)?.toDouble()??90;rippleMode=j['rippleMode']??false;snapping=j['snapping']??true;selectedClipId=null;selectedTrackId=null;notifyListeners();}
}
