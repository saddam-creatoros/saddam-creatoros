import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../design/creatoros_design_system.dart';
import '../engine/design_engine.dart';
import 'three_d_studio.dart';

class DesignStudio extends StatefulWidget {
  final String? creationPreset;
  const DesignStudio({super.key, this.creationPreset});
  @override State<DesignStudio> createState()=>_DesignStudioState();
}
enum _Kind { text, shape, image }
enum _Crop { cover, contain, fill }
enum _FillType { solid, linear, radial }

class _Asset { final String id,name; final Uint8List bytes; _Asset(this.id,this.name,this.bytes); }

class _DesignObject {
  String id,name; _Kind kind; Offset position; Size size; double rotation,opacity,radius,borderWidth,shadowBlur,shadowOpacity; String? groupId;
  Color color,borderColor,gradientStart,gradientEnd; bool visible,locked,clipped,shadow;
  String text; double fontSize,letterSpacing,lineHeight; FontWeight fontWeight; TextAlign textAlign; IconData shapeIcon; BlendMode blendMode; Uint8List? imageBytes; _Crop crop; _FillType fillType; Offset shadowOffset; List<Offset> vectorPoints; bool componentInstance; bool flipX,flipY;
  _DesignObject({required this.id,required this.name,required this.kind,required this.position,required this.size,this.color=Colors.white,this.rotation=0,this.opacity=1,this.radius=12,this.borderWidth=0,this.shadowBlur=18,this.shadowOpacity=.22,this.borderColor=Colors.white,this.gradientStart=const Color(0xFF8B5CF6),this.gradientEnd=const Color(0xFF06B6D4),this.visible=true,this.locked=false,this.clipped=false,this.shadow=false,this.text='',this.fontSize=32,this.letterSpacing=0,this.lineHeight=1.2,this.fontWeight=FontWeight.w700,this.textAlign=TextAlign.left,this.shapeIcon=Icons.rounded_rectangle,this.blendMode=BlendMode.srcOver,this.imageBytes,this.crop=_Crop.cover,this.fillType=_FillType.solid,this.shadowOffset=const Offset(0,8),this.groupId,this.vectorPoints=const [Offset(0.08,0.5),Offset(0.5,0.08),Offset(0.92,0.5),Offset(0.5,0.92)],this.componentInstance=false,this.flipX=false,this.flipY=false});
  _DesignObject clone({String? newId})=>_DesignObject(id:newId??id,name:name,kind:kind,position:position,size:size,color:color,rotation:rotation,opacity:opacity,radius:radius,borderWidth:borderWidth,shadowBlur:shadowBlur,shadowOpacity:shadowOpacity,borderColor:borderColor,gradientStart:gradientStart,gradientEnd:gradientEnd,visible:visible,locked:locked,clipped:clipped,shadow:shadow,text:text,fontSize:fontSize,letterSpacing:letterSpacing,fontWeight:fontWeight,textAlign:textAlign,shapeIcon:shapeIcon,blendMode:blendMode,imageBytes=imageBytes==null?null:Uint8List.fromList(imageBytes!),crop:crop,fillType:fillType,shadowOffset:shadowOffset,groupId:groupId,vectorPoints:vectorPoints.map((p)=>Offset(p.dx,p.dy)).toList(),componentInstance:componentInstance,lineHeight:lineHeight,flipX:flipX,flipY:flipY);
}

class _History { final List<Map<String,dynamic>> objects; final Set<String> selected; _History(this.objects,this.selected); }

class _DesignStudioState extends State<DesignStudio> {
  double zoom=.78; bool snap=true,grid=false,guides=true,multi=false,smartGuides=true,lockAspect=false,safeArea=true,transparentBackground=false;
  Color backgroundColor=Colors.white;
  double canvasWidth=1920, canvasHeight=1080;
  final GlobalKey _canvasKey=GlobalKey();
  final Set<String> selected={}; final List<_Asset> assets=[]; final List<_DesignObject> objects=[]; final List<_History> undoStack=[]; final List<_History> redoStack=[]; final Map<String,TextEditingController> textControllers={}; final Map<String,List<Map<String,dynamic>>> components={}; String activeBrand='CreatorOS'; Color brandPrimary=CreatorOSDesign.violet, brandAccent=CreatorOSDesign.cyan;
  bool _restoring=false;
  _DesignStudioState(){
    objects.addAll([
    _DesignObject(id:'headline',name:'Headline',kind:_Kind.text,position:const Offset(82,72),size:const Size(540,64),text:'CREATE WITHOUT LIMITS',fontSize:32,fontWeight:FontWeight.w900),
    _DesignObject(id:'subtitle',name:'Subtitle',kind:_Kind.text,position:const Offset(84,145),size:const Size(430,44),text:'Professional design, made simple.',fontSize:17,color:const Color(0xFF334155)),
    _DesignObject(id:'shape',name:'Hero Shape',kind:_Kind.shape,position:const Offset(618,282),size:const Size(122,122),color:CreatorOSDesign.violet,shapeIcon:Icons.circle,fillType:_FillType.linear,shadow:true),
    _DesignObject(id:'logo',name:'Logo',kind:_Kind.text,position:const Offset(84,350),size:const Size(160,40),text:'CreatorOS',fontSize:20,fontWeight:FontWeight.w900,color:const Color(0xFF111827)),
  ]);
  }

  @override
  void initState(){
    super.initState();
    _applyGuidedPreset();
  }

  void _applyGuidedPreset(){
    final p=widget.creationPreset;
    if(p==null)return;
    switch(p){
      case 'YouTube thumbnail':
        _setGuidedTemplate('YouTube Thumbnail');
        break;
      case 'Social media post':
      case 'Advertisement':
        _setGuidedTemplate('Social Post');
        break;
      case 'Poster / Flyer':
        canvasWidth=1920; canvasHeight=1080; backgroundColor=Colors.white;
        objects.clear();
        objects.addAll([
          _DesignObject(id:'poster_title',name:'Poster Headline',kind:_Kind.text,position:const Offset(120,150),size:const Size(1500,140),text:'YOUR EVENT TITLE',fontSize:72,fontWeight:FontWeight.w900,color:const Color(0xFF111827)),
          _DesignObject(id:'poster_sub',name:'Poster Details',kind:_Kind.text,position:const Offset(124,330),size:const Size(1100,90),text:'Date • Time • Location',fontSize:32,color:const Color(0xFF334155)),
          _DesignObject(id:'poster_accent',name:'Accent',kind:_Kind.shape,position:const Offset(124,470),size:const Size(320,18),color:brandPrimary,radius:9),
        ]);
        break;
      case 'Logo / Brand visual':
        canvasWidth=1080; canvasHeight=1080; backgroundColor=Colors.white;
        objects.clear();
        objects.addAll([
          _DesignObject(id:'brand_mark',name:'Brand Mark',kind:_Kind.shape,position:const Offset(390,260),size:const Size(300,300),color:brandPrimary,shapeIcon:Icons.circle,fillType:_FillType.linear,gradientStart:brandPrimary,gradientEnd:brandAccent),
          _DesignObject(id:'brand_name',name:'Brand Name',kind:_Kind.text,position:const Offset(190,620),size:const Size(700,100),text:'YOUR BRAND',fontSize:64,fontWeight:FontWeight.w900,textAlign:TextAlign.center,color:const Color(0xFF111827)),
        ]);
        break;
      case 'Start from scratch':
        objects.clear(); selected.clear(); canvasWidth=1920; canvasHeight=1080; backgroundColor=Colors.white;
        break;
    }
    if(objects.isNotEmpty)selected.add(objects.first.id);
  }

  void _setGuidedTemplate(String name){
    if(name=='YouTube Thumbnail'){
      canvasWidth=1280; canvasHeight=720; backgroundColor=const Color(0xFF0F172A);
      objects.clear();
      objects.addAll([
        _DesignObject(id:'guided_badge',name:'Badge',kind:_Kind.shape,position:const Offset(60,60),size:const Size(260,76),color:brandPrimary,radius:18,shadow:true),
        _DesignObject(id:'guided_title',name:'Thumbnail Title',kind:_Kind.text,position:const Offset(60,190),size:const Size(900,220),text:'THE BIG IDEA',fontSize:92,fontWeight:FontWeight.w900,color:Colors.white),
      ]);
    }else{
      canvasWidth=1080; canvasHeight=1080; backgroundColor=const Color(0xFF0B1020);
      objects.clear();
      objects.addAll([
        _DesignObject(id:'guided_bg',name:'Social Card',kind:_Kind.shape,position:const Offset(0,0),size:const Size(1080,1080),color:brandPrimary,fillType:_FillType.linear,gradientStart:brandPrimary,gradientEnd:brandAccent,radius:0),
        _DesignObject(id:'guided_title',name:'Headline',kind:_Kind.text,position:const Offset(90,120),size:const Size(800,150),text:'YOUR STORY STARTS HERE',fontSize:68,fontWeight:FontWeight.w900,color:Colors.white),
        _DesignObject(id:'guided_sub',name:'Subtitle',kind:_Kind.text,position:const Offset(94,290),size:const Size(700,80),text:'Create something people remember.',fontSize:28,color:Colors.white),
      ]);
    }
  }
  _DesignObject? get active=>selected.isEmpty?null:objects.where((o)=>selected.contains(o.id)).cast<_DesignObject?>().firstWhere((o)=>o!=null,orElse:()=>null);
  List<_DesignObject> get actives=>objects.where((o)=>selected.contains(o.id)).toList();
  @override void dispose(){for(final c in textControllers.values)c.dispose();super.dispose();}

  List<Map<String,dynamic>> _serializeObjects(){return objects.map((o)=>{'id':o.id,'name':o.name,'kind':o.kind.name,'x':o.position.dx,'y':o.position.dy,'w':o.size.width,'h':o.size.height,'rotation':o.rotation,'opacity':o.opacity,'radius':o.radius,'borderWidth':o.borderWidth,'shadowBlur':o.shadowBlur,'shadowOpacity':o.shadowOpacity,'color':o.color.value,'borderColor':o.borderColor.value,'gradientStart':o.gradientStart.value,'gradientEnd':o.gradientEnd.value,'visible':o.visible,'locked':o.locked,'clipped':o.clipped,'shadow':o.shadow,'text':o.text,'fontSize':o.fontSize,'letterSpacing':o.letterSpacing,'lineHeight':o.lineHeight,'fontWeight':o.fontWeight.value,'flipX':o.flipX,'flipY':o.flipY,'textAlign':o.textAlign.name,'shapeIcon':o.shapeIcon.codePoint,'blendMode':o.blendMode.name,'crop':o.crop.name,'fillType':o.fillType.name,'shadowDx':o.shadowOffset.dx,'shadowDy':o.shadowOffset.dy,'groupId':o.groupId,'vectorPoints':o.vectorPoints.map((p)=>[p.dx,p.dy]).toList(),'componentInstance':o.componentInstance,'imageBytes':o.imageBytes==null?null:base64Encode(o.imageBytes!)}).toList();}
  void _pushHistory(){if(_restoring)return;undoStack.add(_History(_serializeObjects(),Set.of(selected)));if(undoStack.length>40)undoStack.removeAt(0);redoStack.clear();}
  _DesignObject _fromMap(Map<String,dynamic> m){final kind=_Kind.values.byName(m['kind']);final o=_DesignObject(id:m['id'],name:m['name'],kind:kind,position:Offset((m['x'] as num).toDouble(),(m['y'] as num).toDouble()),size:Size((m['w'] as num).toDouble(),(m['h'] as num).toDouble()),rotation:(m['rotation'] as num).toDouble(),opacity:(m['opacity'] as num).toDouble(),radius:(m['radius'] as num).toDouble(),borderWidth:(m['borderWidth'] as num).toDouble(),shadowBlur:(m['shadowBlur'] as num).toDouble(),shadowOpacity:(m['shadowOpacity'] as num).toDouble(),color:Color(m['color'] as int),borderColor:Color(m['borderColor'] as int),gradientStart:Color(m['gradientStart'] as int),gradientEnd:Color(m['gradientEnd'] as int),visible:m['visible'],locked:m['locked'],clipped:m['clipped'],shadow:m['shadow'],text:m['text']??'',fontSize:(m['fontSize'] as num).toDouble(),letterSpacing:(m['letterSpacing'] as num).toDouble(),fontWeight:FontWeight.values.firstWhere((w)=>w.value==m['fontWeight'],orElse:()=>FontWeight.w700),textAlign:TextAlign.values.byName(m['textAlign']),lineHeight:(m['lineHeight'] as num?)?.toDouble()??1.2,flipX:m['flipX']==true,flipY:m['flipY']==true,shapeIcon:IconData(m['shapeIcon'],fontFamily:'MaterialIcons'),blendMode:BlendMode.values.byName(m['blendMode']),crop:_Crop.values.byName(m['crop']),fillType:_FillType.values.byName(m['fillType']),shadowOffset:Offset((m['shadowDx'] as num).toDouble(),(m['shadowDy'] as num).toDouble()),groupId:m['groupId'] as String?,vectorPoints:((m['vectorPoints'] as List?)??const []).map((p)=>Offset((p[0] as num).toDouble(),(p[1] as num).toDouble())).toList().isEmpty?[const Offset(.08,.5),const Offset(.5,.08),const Offset(.92,.5),const Offset(.5,.92)]:((m['vectorPoints'] as List).map((p)=>Offset((p[0] as num).toDouble(),(p[1] as num).toDouble())).toList()),componentInstance:m['componentInstance']==true,imageBytes:m['imageBytes']==null?null:base64Decode(m['imageBytes']));return o;}
  void _restore(_History h){_restoring=true;setState((){objects..clear()..addAll(h.objects.map(_fromMap));selected..clear()..addAll(h.selected);});_restoring=false;}
  void _undo(){if(undoStack.isEmpty)return;final current=_History(_serializeObjects(),Set.of(selected));redoStack.add(current);final h=undoStack.removeLast();_restore(h);}
  void _redo(){if(redoStack.isEmpty)return;final current=_History(_serializeObjects(),Set.of(selected));undoStack.add(current);final h=redoStack.removeLast();_restore(h);}
  Offset _snap(Offset p){if(!snap)return p;const g=8.0;return Offset((p.dx/g).round()*g,(p.dy/g).round()*g);}
  Offset _smartSnap(_DesignObject o,Offset p){if(!smartGuides)return p;const tol=7.0;double x=p.dx,y=p.dy;for(final a in objects.where((a)=>a.id!=o.id&&a.visible)){final xs=[a.position.dx,a.position.dx+a.size.width/2,a.position.dx+a.size.width],ys=[a.position.dy,a.position.dy+a.size.height/2,a.position.dy+a.size.height],ox=[p.dx,p.dx+o.size.width/2,p.dx+o.size.width],oy=[p.dy,p.dy+o.size.height/2,p.dy+o.size.height];for(var i=0;i<3;i++)for(var j=0;j<3;j++){if((ox[i]-xs[j]).abs()<tol)x+=xs[j]-ox[i];if((oy[i]-ys[j]).abs()<tol)y+=ys[j]-oy[i];}}return Offset(x,y);}
  void _select(String id){setState((){if(multi){selected.contains(id)?selected.remove(id):selected.add(id);}else{selected..clear()..add(id);}});}
  void _move(_DesignObject o,Offset d){if(o.locked)return;_pushHistory();final p=_smartSnap(o,_snap(o.position+d));setState(()=>o.position=p);}
  void _resize(_DesignObject o,Offset d){if(o.locked)return;_pushHistory();setState(()=>o.size=Size((o.size.width+d.dx).clamp(24.0,760.0),(o.size.height+d.dy).clamp(24.0,500.0)));}
  void _rotate(_DesignObject o,double dx){if(o.locked)return;_pushHistory();setState(()=>o.rotation+=dx/120);}
  void _duplicate(){if(actives.isEmpty)return;_pushHistory();setState((){final ns=actives.map((o)=>o.clone(newId:'${o.id}_copy_${DateTime.now().microsecondsSinceEpoch}')).toList();for(final n in ns)n.position+=const Offset(24,24);objects.insertAll(0,ns);selected..clear()..addAll(ns.map((o)=>o.id));});}
  void _delete(){if(actives.isEmpty)return;_pushHistory();setState((){objects.removeWhere((o)=>selected.contains(o.id));selected.clear();});}
  void _reorder(_DesignObject o,int delta){final i=objects.indexOf(o),j=i+delta;if(i<0||j<0||j>=objects.length)return;_pushHistory();setState((){final x=objects.removeAt(i);objects.insert(j,x);});}
  void _align(String mode){if(actives.length<2)return;_pushHistory();setState((){final left=actives.map((o)=>o.position.dx).reduce(math.min),top=actives.map((o)=>o.position.dy).reduce(math.min),right=actives.map((o)=>o.position.dx+o.size.width).reduce(math.max),bottom=actives.map((o)=>o.position.dy+o.size.height).reduce(math.max);for(final o in actives){if(mode=='left')o.position=Offset(left,o.position.dy);if(mode=='center')o.position=Offset((left+right-o.size.width)/2,o.position.dy);if(mode=='right')o.position=Offset(right-o.size.width,o.position.dy);if(mode=='top')o.position=Offset(o.position.dx,top);if(mode=='middle')o.position=Offset(o.position.dx,(top+bottom-o.size.height)/2);if(mode=='bottom')o.position=Offset(o.position.dx,bottom-o.size.height);}});}
  void _distribute(String axis){if(actives.length<3)return;_pushHistory();setState((){final list=[...actives]..sort((a,b)=>(axis=='x'?a.position.dx:a.position.dy).compareTo(axis=='x'?b.position.dx:b.position.dy));final first=axis=='x'?list.first.position.dx:list.first.position.dy,last=axis=='x'?list.last.position.dx:list.last.position.dy,step=(last-first)/(list.length-1);for(var i=1;i<list.length-1;i++){final o=list[i];o.position=axis=='x'?Offset(first+step*i,o.position.dy):Offset(o.position.dx,first+step*i);}});}
  Future<void> _importImages() async {final r=await FilePicker.pickFiles(type:FileType.image);if(r==null||r.files.isEmpty)return;final picked=<Map<String,dynamic>>[];for(final f in r.files){picked.add({'name':f.name,'bytes':await f.readAsBytes()});}if(!mounted)return;_pushHistory();setState((){for(final item in picked){final name=item['name'] as String;final b=item['bytes'] as Uint8List;assets.add(_Asset('asset_${DateTime.now().microsecondsSinceEpoch}',name,b));final o=_DesignObject(id:'img_${DateTime.now().microsecondsSinceEpoch}',name:name,kind:_Kind.image,position:const Offset(280,220),size:const Size(260,170),imageBytes:b,shadow:true);objects.insert(0,o);selected..clear()..add(o.id);}});}
  void _addText(){_pushHistory();final o=_DesignObject(id:'text_${DateTime.now().microsecondsSinceEpoch}',name:'Text',kind:_Kind.text,position:const Offset(180,210),size:const Size(320,64),text:'New text',fontSize:32);setState((){objects.insert(0,o);selected..clear()..add(o.id);});}
  Future<void> _showTemplates() async {
    final choice=await showModalBottomSheet<String>(context:context,backgroundColor:CreatorOSDesign.surface,isScrollControlled:true,builder:(c)=>SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Templates',style:TextStyle(fontSize:20,fontWeight:FontWeight.w800)),const SizedBox(height:14),Wrap(spacing:10,runSpacing:10,children:[_templateCard(c,'Social Post','1080 × 1080',Icons.grid_view_rounded),_templateCard(c,'Story','1080 × 1920',Icons.phone_android),_templateCard(c,'YouTube Thumbnail','1280 × 720',Icons.play_circle_outline),_templateCard(c,'Presentation','1920 × 1080',Icons.slideshow)]),const SizedBox(height:8)]))));
    if(choice==null)return; _applyTemplate(choice);
  }
  Widget _templateCard(BuildContext c,String name,String size,IconData icon)=>InkWell(onTap:()=>Navigator.pop(c,name),child:Container(width:150,padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:CreatorOSDesign.background,borderRadius:BorderRadius.circular(14),border:Border.all(color:CreatorOSDesign.border)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:CreatorOSDesign.violet),const SizedBox(height:10),Text(name,style:const TextStyle(fontWeight:FontWeight.w700)),const SizedBox(height:3),Text(size,style:const TextStyle(fontSize:11,color:CreatorOSDesign.muted))])));
  void _applyTemplate(String name){_pushHistory();setState((){objects.clear();selected.clear();if(name=='Social Post'){canvasWidth=1080;canvasHeight=1080;backgroundColor=const Color(0xFF0B1020);objects.addAll([_DesignObject(id:'t_bg',name:'Gradient Card',kind:_Kind.shape,position:const Offset(0,0),size:const Size(1080,1080),color:brandPrimary,fillType:_FillType.linear,gradientStart:brandPrimary,gradientEnd:brandAccent,radius:0),_DesignObject(id:'t_title',name:'Headline',kind:_Kind.text,position:const Offset(90,120),size:const Size(800,150),text:'YOUR STORY STARTS HERE',fontSize:68,fontWeight:FontWeight.w900,color:Colors.white),_DesignObject(id:'t_sub',name:'Subtitle',kind:_Kind.text,position:const Offset(94,290),size:const Size(700,80),text:'Create something people remember.',fontSize:28,color:Colors.white)]);}else if(name=='Story'){canvasWidth=1080;canvasHeight=1920;backgroundColor=const Color(0xFF111827);objects.addAll([_DesignObject(id:'s_title',name:'Story Headline',kind:_Kind.text,position:const Offset(70,1320),size:const Size(900,180),text:'MAKE IT YOURS.',fontSize:82,fontWeight:FontWeight.w900,color:Colors.white),_DesignObject(id:'s_shape',name:'Accent',kind:_Kind.shape,position:const Offset(70,1510),size:const Size(240,18),color:brandAccent,radius:9)]);}else if(name=='YouTube Thumbnail'){canvasWidth=1280;canvasHeight=720;backgroundColor=const Color(0xFF0F172A);objects.addAll([_DesignObject(id:'y_badge',name:'Badge',kind:_Kind.shape,position:const Offset(60,60),size:const Size(260,76),color:brandPrimary,radius:18,shadow:true),_DesignObject(id:'y_text',name:'Thumbnail Title',kind:_Kind.text,position:const Offset(60,190),size:const Size(900,220),text:'THE BIG IDEA',fontSize:92,fontWeight:FontWeight.w900,color:Colors.white)]);}else{canvasWidth=1920;canvasHeight=1080;backgroundColor=Colors.white;objects.addAll([_DesignObject(id:'p_title',name:'Slide Title',kind:_Kind.text,position:const Offset(120,110),size:const Size(1500,110),text:'CreatorOS Presentation',fontSize:58,fontWeight:FontWeight.w900,color:const Color(0xFF111827)),_DesignObject(id:'p_line',name:'Accent Line',kind:_Kind.shape,position:const Offset(120,250),size:const Size(260,12),color:brandPrimary,radius:6)]);}selected.add(objects.first.id);});}
  Future<void> _showBrandKit() async {await showModalBottomSheet(context:context,backgroundColor:CreatorOSDesign.surface,builder:(c)=>StatefulBuilder(builder:(c,set)=>SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Brand Kit',style:TextStyle(fontSize:20,fontWeight:FontWeight.w800)),const SizedBox(height:12),Text('Active brand: $activeBrand',style:const TextStyle(color:CreatorOSDesign.muted)),const SizedBox(height:12),Wrap(spacing:10,children:[_brandSwatch(c,set,'Violet',CreatorOSDesign.violet),_brandSwatch(c,set,'Cyan',CreatorOSDesign.cyan),_brandSwatch(c,set,'Emerald',const Color(0xFF10B981)),_brandSwatch(c,set,'Orange',const Color(0xFFF59E0B)),_brandSwatch(c,set,'Red',const Color(0xFFEF4444))]),const SizedBox(height:16),OutlinedButton.icon(onPressed:(){setState((){activeBrand='CreatorOS';brandPrimary=CreatorOSDesign.violet;brandAccent=CreatorOSDesign.cyan;});},icon:const Icon(Icons.auto_awesome),label:const Text('Apply CreatorOS palette'))])))));}
  Widget _brandSwatch(BuildContext c,StateSetter set,String name,Color color)=>InkWell(onTap:(){set((){activeBrand=name;brandPrimary=color;brandAccent=Colors.white;});},child:Column(children:[Container(width:42,height:42,decoration:BoxDecoration(color:color,shape:BoxShape.circle)),const SizedBox(height:4),Text(name,style:const TextStyle(fontSize:11))]));
  Future<void> _showComponents() async {if(actives.isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Select objects first to save a reusable component.')));return;}final name=await showDialog<String>(context:context,builder:(c){final ctl=TextEditingController(text:'Component ${components.length+1}');return AlertDialog(title:const Text('Save component'),content:TextField(controller:ctl,decoration:const InputDecoration(labelText:'Component name')),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,ctl.text.trim()),child:const Text('Save'))] );});if(name==null||name.isEmpty)return;components[name]=actives.map((o)=>_serializeObject(o)).toList();setState((){});}
  Map<String,dynamic> _serializeObject(_DesignObject o)=>_serializeObjects().firstWhere((m)=>m['id']==o.id);
  void _insertComponent(String name){final data=components[name];if(data==null)return;_pushHistory();setState((){final ns=data.map((m)=>_fromMap(Map<String,dynamic>.from(m))).toList();final stamp=DateTime.now().microsecondsSinceEpoch;for(final o in ns){o.id='${o.id}_$stamp';o.position+=const Offset(40,40);}objects.insertAll(0,ns);selected..clear()..addAll(ns.map((o)=>o.id));});}
  Future<void> _showDesignTools() async {
    await showModalBottomSheet<void>(
      context:context,backgroundColor:CreatorOSDesign.surface,isScrollControlled:true,
      builder:(ctx)=>SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:Wrap(spacing:10,runSpacing:10,children:[
        const SizedBox(width:340,child:Text('Design Tool Center',style:TextStyle(fontSize:21,fontWeight:FontWeight.w900))),
        const SizedBox(width:340,child:Text('Fast access to the tools already backed by the canvas engine.',style:TextStyle(color:CreatorOSDesign.muted))),
        _designToolButton(ctx,'Add text',Icons.text_fields,_addText),
        _designToolButton(ctx,'Elements',Icons.category_outlined,_showElements),
        _designToolButton(ctx,'Import image',Icons.image_outlined,_importImages),
        _designToolButton(ctx,'Templates',Icons.grid_view_rounded,_showTemplates),
        _designToolButton(ctx,'Brand kit',Icons.palette_outlined,_showBrandKit),
        _designToolButton(ctx,'Components',Icons.widgets_outlined,_showComponents),
        _designToolButton(ctx,'3D Studio',Icons.view_in_ar_outlined,()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const ThreeDStudio()))),
        _designToolButton(ctx,'Export PNG',Icons.image_outlined,_exportPng),
        _designToolButton(ctx,'Export SVG',Icons.code,_exportSvg),
      ]))),
    );
  }
  Widget _designToolButton(BuildContext ctx,String label,IconData icon,VoidCallback action)=>SizedBox(width:170,child:OutlinedButton.icon(onPressed:(){Navigator.pop(ctx);action();},icon:Icon(icon,size:18),label:Text(label)));
  Future<void> _showElements() async {final shape=await showModalBottomSheet<IconData>(context:context,backgroundColor:CreatorOSDesign.surface,builder:(c)=>SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:Wrap(spacing:12,runSpacing:12,children:[Icons.circle,Icons.square,Icons.change_history,Icons.star,Icons.favorite,Icons.hexagon,Icons.pentagon,Icons.diamond,Icons.arrow_forward,Icons.local_fire_department,Icons.bolt,Icons.cloud,Icons.play_arrow,Icons.check_circle].map((i)=>IconButton(onPressed:()=>Navigator.pop(c,i),icon:Icon(i,size:32),tooltip:i.toString())).toList()))));if(shape==null)return;_pushHistory();final o=_DesignObject(id:'vector_${DateTime.now().microsecondsSinceEpoch}',name:'Vector Shape',kind:_Kind.shape,position:const Offset(360,220),size:const Size(150,150),color:brandPrimary,shapeIcon:shape,fillType:_FillType.linear,gradientStart:brandPrimary,gradientEnd:brandAccent,shadow:true);setState((){objects.insert(0,o);selected..clear()..add(o.id);});}

void _resetVector(_DesignObject o){_pushHistory();setState(()=>o.vectorPoints=[const Offset(.08,.5),const Offset(.5,.08),const Offset(.92,.5),const Offset(.5,.92)]);}
  void _moveVectorNode(_DesignObject o,int index,Offset delta){if(o.locked||index<0||index>=o.vectorPoints.length)return;_pushHistory();final p=o.vectorPoints[index];setState(()=>o.vectorPoints[index]=Offset((p.dx+delta.dx/o.size.width).clamp(0.0,1.0),(p.dy+delta.dy/o.size.height).clamp(0.0,1.0)));}
  Widget _vectorControls(_DesignObject o)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const SizedBox(height:12),Row(children:[const Expanded(child:Text('Vector Nodes',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800))),Text('${o.vectorPoints.length} nodes',style:const TextStyle(fontSize:11,color:CreatorOSDesign.muted))]),const SizedBox(height:8),Wrap(spacing:6,runSpacing:6,children:List.generate(o.vectorPoints.length,(i)=>OutlinedButton(onPressed:(){_moveVectorNode(o,i,const Offset(0,-4));},child:Text('N${i+1}')))),const SizedBox(height:6),OutlinedButton.icon(onPressed:()=>_resetVector(o),icon:const Icon(Icons.refresh,size:16),label:const Text('Reset path'))]);
  void _addShape(){_pushHistory();final o=_DesignObject(id:'shape_${DateTime.now().microsecondsSinceEpoch}',name:'Vector Shape',kind:_Kind.shape,position:const Offset(360,220),size:const Size(140,140),color:CreatorOSDesign.violet,shadow:true);setState((){objects.insert(0,o);selected..clear()..add(o.id);});}
  Future<void> _saveProject() async {final validation=DesignEngine.validate(canvasWidth:canvasWidth,canvasHeight:canvasHeight,objects:objects.map((o)=>DesignBounds(o.position.dx,o.position.dy,o.size.width,o.size.height)));if(validation.isNotEmpty){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(validation.first)));return;}final data=jsonEncode({'version':DesignEngine.schemaVersion,'engine':'CreatorOS Design Engine','width':canvasWidth,'height':canvasHeight,'background':backgroundColor.value,'transparentBackground':transparentBackground,'objects':_serializeObjects()});await FilePicker.saveFile(fileName:'creatoros_design.json',bytes:Uint8List.fromList(utf8.encode(data)));}
  Future<void> _loadProject() async {final r=await FilePicker.pickFile(type:FileType.custom,allowedExtensions:['json']);if(r==null)return;final bytes=await r.readAsBytes();final map=jsonDecode(utf8.decode(bytes)) as Map<String,dynamic>;final list=(map['objects'] as List).cast<Map<String,dynamic>>();_pushHistory();_restoring=true;setState((){objects..clear()..addAll(list.map(_fromMap));selected..clear();if(map['background'] is int)backgroundColor=Color(map['background'] as int);if(map['width'] is num)canvasWidth=(map['width'] as num).toDouble();if(map['height'] is num)canvasHeight=(map['height'] as num).toDouble();if(map['transparentBackground'] is bool)transparentBackground=map['transparentBackground'] as bool;if(objects.isNotEmpty)selected.add(objects.first.id);});_restoring=false;}
  void _nudge(double dx,double dy){if(actives.isEmpty)return;_pushHistory();setState((){for(final o in actives){if(!o.locked)o.position=_snap(o.position+Offset(dx,dy));}});}
  void _selectAll(){setState((){selected..clear()..addAll(objects.where((o)=>o.visible&&!o.locked).map((o)=>o.id));multi=true;});}
  void _group(){if(actives.length<2)return;_pushHistory();final gid='group_${DateTime.now().microsecondsSinceEpoch}';setState((){for(final o in actives)o.groupId=gid;});}
  void _ungroup(){final groups=actives.map((o)=>o.groupId).whereType<String>().toSet();if(groups.isEmpty)return;_pushHistory();setState((){for(final o in objects){if(o.groupId!=null&&groups.contains(o.groupId))o.groupId=null;}});}
  void _toggleGroupSelection(_DesignObject o){if(o.groupId==null){_select(o.id);return;}final members=objects.where((x)=>x.groupId==o.groupId&&x.visible).map((x)=>x.id);setState((){selected..clear()..addAll(members);multi=true;});}

  Future<void> _exportPng() async {
    final boundary=_canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if(boundary==null)return;
    final scale=await showModalBottomSheet<double>(
      context:context,
      backgroundColor:CreatorOSDesign.surface,
      builder:(c)=>SafeArea(child:Padding(
        padding:const EdgeInsets.all(20),
        child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('Export PNG',style:TextStyle(fontSize:20,fontWeight:FontWeight.w800)),
          const SizedBox(height:6),
          Text('${canvasWidth.round()} × ${canvasHeight.round()} canvas',style:const TextStyle(color:CreatorOSDesign.muted)),
          const SizedBox(height:16),
          Wrap(spacing:10,children:[
            _exportScale(c,1.0,'1× Standard'),
            _exportScale(c,2.0,'2× High'),
            _exportScale(c,4.0,'4× Ultra'),
          ]),
          const SizedBox(height:8),
        ]),
      )),
    );
    if(scale==null)return;
    final image=await boundary.toImage(pixelRatio:scale);
    final data=await image.toByteData(format:ui.ImageByteFormat.png);
    if(data==null){image.dispose();return;}
    final suffix=scale==1?'1x':scale==2?'2x':'4x';
    await FilePicker.saveFile(fileName:'creatoros_design_$suffix.png',bytes:data.buffer.asUint8List());
    image.dispose();
  }

  Widget _exportScale(BuildContext c,double scale,String label)=>OutlinedButton.icon(
    onPressed:()=>Navigator.pop(c,scale),
    icon:const Icon(Icons.image_outlined,size:18),
    label:Text(label),
  );
  String _svgEscape(String value)=>value.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;').replaceAll("'",'&apos;');
  String _svgColor(Color c)=>'#${c.value.toRadixString(16).padLeft(8,'0').substring(2)}';
  Future<void> _exportSvg() async {
    final defs=StringBuffer(), body=StringBuffer();
    for(final o in objects.where((x)=>x.visible)){
      final gid='g_${o.id.replaceAll(RegExp(r'[^A-Za-z0-9_]'),'_')}';
      String fill=_svgColor(o.color);
      if(o.fillType!=_FillType.solid){
        if(o.fillType==_FillType.linear){defs.writeln('<linearGradient id="$gid" x1="0%" y1="0%" x2="100%" y2="100%">');} else {defs.writeln('<radialGradient id="$gid" cx="50%" cy="50%" r="70%">');}
        defs.writeln('<stop offset="0%" stop-color="${_svgColor(o.gradientStart)}"/><stop offset="100%" stop-color="${_svgColor(o.gradientEnd)}"/>');
        defs.writeln(o.fillType==_FillType.linear?'</linearGradient>':'</radialGradient>'); fill='url(#$gid)';
      }
      final transform='translate(${o.position.dx.toStringAsFixed(2)} ${o.position.dy.toStringAsFixed(2)}) rotate(${(o.rotation*180/math.pi).toStringAsFixed(2)} ${(o.size.width/2).toStringAsFixed(2)} ${(o.size.height/2).toStringAsFixed(2)})';
      if(o.kind==_Kind.image && o.imageBytes!=null){
        body.writeln('<image x="0" y="0" width="${o.size.width}" height="${o.size.height}" preserveAspectRatio="xMidYMid slice" opacity="${o.opacity}" href="data:image/png;base64,${base64Encode(o.imageBytes!)}" transform="$transform"/>');
      } else if(o.kind==_Kind.text){
        body.writeln('<text x="${o.size.width/2}" y="${o.size.height/2+o.fontSize/3}" text-anchor="middle" font-family="Arial, sans-serif" font-size="${o.fontSize}" font-weight="${o.fontWeight.value}" letter-spacing="${o.letterSpacing}" fill="${_svgColor(o.color)}" opacity="${o.opacity}" transform="$transform">${_svgEscape(o.text)}</text>');
      } else {
        final stroke=o.borderWidth>0?' stroke="${_svgColor(o.borderColor)}" stroke-width="${o.borderWidth.toStringAsFixed(2)}"':'';
        body.writeln('<rect x="0" y="0" width="${o.size.width}" height="${o.size.height}" rx="${o.radius}" fill="$fill" opacity="${o.opacity}"$stroke transform="$transform"/>');
      }
    }
    final svg='<svg xmlns="http://www.w3.org/2000/svg" width="$canvasWidth" height="$canvasHeight" viewBox="0 0 $canvasWidth $canvasHeight"><defs>$defs</defs><rect width="100%" height="100%" fill="${_svgColor(backgroundColor)}"/>$body</svg>';
    await FilePicker.saveFile(fileName:'creatoros_design.svg',bytes:Uint8List.fromList(utf8.encode(svg)));
  }

  void _setPreset(String preset){_pushHistory();setState((){if(preset=='landscape'){canvasWidth=1920;canvasHeight=1080;}else if(preset=='square'){canvasWidth=1080;canvasHeight=1080;}else if(preset=='portrait'){canvasWidth=1080;canvasHeight=1920;}else{canvasWidth=1080;canvasHeight=1350;}});}
  void _setBackground(Color c){_pushHistory();setState(()=>backgroundColor=c);}


  @override Widget build(BuildContext context)=>Shortcuts(shortcuts:<ShortcutActivator,Intent>{const SingleActivator(LogicalKeyboardKey.delete):const DeleteIntent(),const SingleActivator(LogicalKeyboardKey.keyD,control:true):const DuplicateIntent(),const SingleActivator(LogicalKeyboardKey.keyZ,control:true):const UndoIntent(),const SingleActivator(LogicalKeyboardKey.keyZ,control:true,shift:true):const RedoIntent(),const SingleActivator(LogicalKeyboardKey.keyA,control:true):const SelectAllIntent(),const SingleActivator(LogicalKeyboardKey.keyG,control:true):const GroupIntent(),const SingleActivator(LogicalKeyboardKey.keyG,control:true,shift:true):const UngroupIntent(),const SingleActivator(LogicalKeyboardKey.arrowLeft):const NudgeLeftIntent(),const SingleActivator(LogicalKeyboardKey.arrowRight):const NudgeRightIntent(),const SingleActivator(LogicalKeyboardKey.arrowUp):const NudgeUpIntent(),const SingleActivator(LogicalKeyboardKey.arrowDown):const NudgeDownIntent()},child:Actions(actions:<Type,Action<Intent>>{DeleteIntent:CallbackAction<DeleteIntent>(onInvoke:(_)=>_delete()),DuplicateIntent:CallbackAction<DuplicateIntent>(onInvoke:(_)=>_duplicate()),UndoIntent:CallbackAction<UndoIntent>(onInvoke:(_)=>_undo()),RedoIntent:CallbackAction<RedoIntent>(onInvoke:(_)=>_redo()),SelectAllIntent:CallbackAction<SelectAllIntent>(onInvoke:(_)=>_selectAll()),GroupIntent:CallbackAction<GroupIntent>(onInvoke:(_)=>_group()),UngroupIntent:CallbackAction<UngroupIntent>(onInvoke:(_)=>_ungroup()),NudgeLeftIntent:CallbackAction<NudgeLeftIntent>(onInvoke:(_)=>_nudge(-1,0)),NudgeRightIntent:CallbackAction<NudgeRightIntent>(onInvoke:(_)=>_nudge(1,0)),NudgeUpIntent:CallbackAction<NudgeUpIntent>(onInvoke:(_)=>_nudge(0,-1)),NudgeDownIntent:CallbackAction<NudgeDownIntent>(onInvoke:(_)=>_nudge(0,1))},child:Scaffold(backgroundColor:CreatorOSDesign.bg,body:SafeArea(child:Row(children:[_leftRail(),Expanded(child:Column(children:[_topBar(),Expanded(child:Row(children:[Expanded(child:_workspace()),_rightPanel()]))]))])))));
  Widget _leftRail()=>Container(width:230,color:CreatorOSDesign.surface,child:Column(children:[const SizedBox(height:16),const Padding(padding:EdgeInsets.symmetric(horizontal:18),child:Row(children:[Icon(Icons.auto_awesome,color:CreatorOSDesign.violet),SizedBox(width:10),Text('CreatorOS',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800))])),const SizedBox(height:20),_section('CREATE',[_nav(Icons.text_fields,'Text',_addText),_nav(Icons.image_outlined,'Assets',_importImages),_nav(Icons.category_outlined,'Elements',_showElements),_nav(Icons.auto_awesome,'Smart tools',_showDesignTools)]),_section('DESIGN',[_nav(Icons.layers_outlined,'Layers',(){setState((){});}),_nav(Icons.view_in_ar_outlined,'3D Studio',(){Navigator.of(context).push(MaterialPageRoute(builder:(_)=>const ThreeDStudio()));}),_nav(Icons.grid_view_rounded,'Templates',_showTemplates),_nav(Icons.palette_outlined,'Brand Kit',_showBrandKit),_nav(Icons.widgets_outlined,'Components',_showComponents)]),const Spacer(),_nav(Icons.settings_outlined,'Settings',(){}),const SizedBox(height:12)]));
  Widget _section(String t,List<Widget> c)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Padding(padding:const EdgeInsets.fromLTRB(18,12,18,7),child:Text(t,style:const TextStyle(fontSize:10,fontWeight:FontWeight.w800,letterSpacing:1.3,color:CreatorOSDesign.muted))),...c]);
  Widget _nav(IconData i,String t,VoidCallback f)=>ListTile(dense:true,leading:Icon(i,size:19),title:Text(t),onTap:f);
  Widget _topBar()=>Container(height:66,padding:const EdgeInsets.symmetric(horizontal:18),decoration:const BoxDecoration(border:Border(bottom:BorderSide(color:CreatorOSDesign.border))),child:Row(children:[const Text('Untitled Design',style:TextStyle(fontSize:17,fontWeight:FontWeight.w700)),const SizedBox(width:12),Text('${canvasWidth.round()} × ${canvasHeight.round()}',style:const TextStyle(color:CreatorOSDesign.muted,fontSize:12)),const Spacer(),IconButton(onPressed:_undo,tooltip:'Undo',icon:const Icon(Icons.undo)),IconButton(onPressed:_redo,tooltip:'Redo',icon:const Icon(Icons.redo)),IconButton(onPressed:_duplicate,tooltip:'Duplicate',icon:const Icon(Icons.copy_outlined)),IconButton(onPressed:_delete,tooltip:'Delete',icon:const Icon(Icons.delete_outline)),IconButton(onPressed:actives.length>1?_group:null,tooltip:'Group',icon:const Icon(Icons.group_work_outlined)),IconButton(onPressed:actives.any((o)=>o.groupId!=null)?_ungroup:null,tooltip:'Ungroup',icon:const Icon(Icons.workspaces_outlined)),const SizedBox(width:8),OutlinedButton.icon(onPressed:_loadProject,icon:const Icon(Icons.folder_open,size:17),label:const Text('Open')),const SizedBox(width:6),OutlinedButton.icon(onPressed:_saveProject,icon:const Icon(Icons.save_outlined,size:17),label:const Text('Save')),const SizedBox(width:6),PopupMenuButton<String>(onSelected:(v){if(v=='png')_exportPng();if(v=='svg')_exportSvg();},itemBuilder:(_)=>const [PopupMenuItem(value:'png',child:Text('Export PNG')),PopupMenuItem(value:'svg',child:Text('Export SVG'))],child:FilledButton.icon(onPressed:_exportPng,icon:const Icon(Icons.file_download_outlined,size:17),label:const Text('Export')))]));
  Widget _workspace()=>Column(children:[Expanded(child:Container(color:const Color(0xFF0C0D12),child:Stack(children:[if(grid)Positioned.fill(child:CustomPaint(painter:_GridPainter())),if(guides)const Positioned.fill(child:IgnorePointer(child:CustomPaint(painter:_GuidePainter()))),Center(child:Transform.scale(scale:zoom,child:RepaintBoundary(key:_canvasKey,child:_canvas())))]))),Container(height:54,padding:const EdgeInsets.symmetric(horizontal:18),decoration:const BoxDecoration(color:CreatorOSDesign.surface,border:Border(top:BorderSide(color:CreatorOSDesign.border))),child:Row(children:[IconButton(onPressed:()=>setState(()=>zoom=(zoom-.08).clamp(.3,2.0)),icon:const Icon(Icons.remove)),SizedBox(width:54,child:Center(child:Text('${(zoom*100).round()}%'))),IconButton(onPressed:()=>setState(()=>zoom=(zoom+.08).clamp(.3,2.0)),icon:const Icon(Icons.add)),const SizedBox(width:12),FilterChip(label:const Text('Multi'),selected:multi,onSelected:(v)=>setState(()=>multi=v)),FilterChip(label:const Text('Snap'),selected:snap,onSelected:(v)=>setState(()=>snap=v)),FilterChip(label:const Text('Grid'),selected:grid,onSelected:(v)=>setState(()=>grid=v)),FilterChip(label:const Text('Guides'),selected:smartGuides,onSelected:(v)=>setState(()=>smartGuides=v)),FilterChip(label:const Text('Safe Area'),selected:safeArea,onSelected:(v)=>setState(()=>safeArea=v)),FilterChip(label:const Text('Transparent'),selected:transparentBackground,onSelected:(v)=>setState(()=>transparentBackground=v)),const Spacer(),IconButton(tooltip:'Fit canvas',onPressed:()=>setState(()=>zoom=.78),icon:const Icon(Icons.fit_screen)),PopupMenuButton<String>(tooltip:'Canvas preset',onSelected:_setPreset,itemBuilder:(_)=>const [PopupMenuItem(value:'landscape',child:Text('16:9 • 1920×1080')),PopupMenuItem(value:'square',child:Text('1:1 • 1080×1080')),PopupMenuItem(value:'portrait',child:Text('9:16 • 1080×1920')),PopupMenuItem(value:'social',child:Text('4:5 • 1080×1350'))],child:const Icon(Icons.aspect_ratio)),const SizedBox(width:12),Text('${selected.length} selected • 8px grid',style:const TextStyle(fontSize:12,color:CreatorOSDesign.muted))]))]);
  Widget _canvas()=>Container(width:820,height:460,decoration:BoxDecoration(color:transparentBackground?Colors.transparent:backgroundColor,borderRadius:BorderRadius.circular(4),boxShadow:[BoxShadow(color:Colors.black.withOpacity(.55),blurRadius:36)]),child:Stack(children:[if(transparentBackground)Positioned.fill(child:CustomPaint(painter:_CheckerPainter())),Positioned(left:54,top:48,right:54,child:Container(height:128,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF7C3AED),Color(0xFF06B6D4)]),borderRadius:BorderRadius.circular(22)))),...objects.where((o)=>o.visible).map(_objectWidget),if(safeArea)Positioned.fill(child:IgnorePointer(child:CustomPaint(painter:_SafeAreaPainter())))]));
  Widget _objectWidget(_DesignObject o){final sel=selected.contains(o.id);return Positioned(left:o.position.dx,top:o.position.dy,width:o.size.width,height:o.size.height,child:GestureDetector(onTap:()=>_toggleGroupSelection(o),onPanUpdate:(d)=>_move(o,d),child:Transform.rotate(angle:o.rotation,child:Opacity(opacity:o.opacity,child:Stack(clipBehavior:Clip.none,children:[_content(o),if(sel)Positioned.fill(child:Container(decoration:BoxDecoration(border:Border.all(color:CreatorOSDesign.violet,width:2)))),if(sel)Positioned(right:-8,bottom:-8,child:GestureDetector(onPanUpdate:(d)=>_resize(o,d),child:Container(width:16,height:16,decoration:const BoxDecoration(color:CreatorOSDesign.violet,shape:BoxShape.circle)))),if(sel&&o.kind==_Kind.shape&&o.vectorPoints.isNotEmpty)...o.vectorPoints.asMap().entries.map((e)=>Positioned(left:e.value.dx*o.size.width-6,top:e.value.dy*o.size.height-6,child:GestureDetector(onPanUpdate:(d)=>_moveVectorNode(o,e.key,d),child:Container(width:12,height:12,decoration:const BoxDecoration(color:Colors.white,shape:BoxShape.circle,border:Border.fromBorderSide(BorderSide(color:CreatorOSDesign.violet,width:2))))))),if(sel)Positioned(left:-7,top:-30,child:GestureDetector(onPanUpdate:(d)=>_rotate(o,d.dx),child:Container(width:14,height:14,decoration:const BoxDecoration(color:CreatorOSDesign.cyan,shape:BoxShape.circle))))])))));}
  Widget _content(_DesignObject o){final deco=BoxDecoration(gradient:o.fillType==_FillType.solid?null:(o.fillType==_FillType.linear?LinearGradient(colors:[o.gradientStart,o.gradientEnd]):RadialGradient(colors:[o.gradientStart,o.gradientEnd])),color:o.fillType==_FillType.solid?o.color:null,border:o.borderWidth>0?Border.all(color:o.borderColor,width:o.borderWidth):null,borderRadius:BorderRadius.circular(o.radius),boxShadow:o.shadow?[BoxShadow(color:Colors.black.withOpacity(o.shadowOpacity),blurRadius:o.shadowBlur,offset:o.shadowOffset)]:null);if(o.kind==_Kind.image&&o.imageBytes!=null){Widget image=Image.memory(o.imageBytes!,fit:o.crop==_Crop.cover?BoxFit.cover:o.crop==_Crop.contain?BoxFit.contain:BoxFit.fill);image=Transform.scale(scaleX:o.flipX?-1:1,scaleY:o.flipY?-1:1,child:image);image=o.clipped?ClipOval(child:image):ClipRRect(borderRadius:BorderRadius.circular(o.radius),child:image);return Container(decoration:deco,clipBehavior:Clip.antiAlias,child:image);}if(o.kind==_Kind.shape)return Container(decoration:deco,child:CustomPaint(painter:_VectorShapePainter(o.vectorPoints,Colors.white.withOpacity(.85)),child:const SizedBox.expand()));return Container(decoration:deco,alignment:Alignment.center,padding:const EdgeInsets.all(6),child:Text(o.text,textAlign:o.textAlign,style:TextStyle(color:o.color,fontSize:o.fontSize,fontWeight:o.fontWeight,letterSpacing:o.letterSpacing,height:o.lineHeight,shadows:o.shadow?[Shadow(color:Colors.black.withOpacity(o.shadowOpacity),blurRadius:o.shadowBlur,offset:o.shadowOffset)]:null)));}
  Widget _rightPanel()=>Container(width:350,color:CreatorOSDesign.surface,child:Column(children:[const SizedBox(height:52,child:Row(children:[Expanded(child:Center(child:Text('Design',style:TextStyle(fontWeight:FontWeight.w800)))),Expanded(child:Center(child:Text('Animate',style:TextStyle(color:CreatorOSDesign.muted))))])),Expanded(child:ListView(padding:const EdgeInsets.all(18),children:[_assetsPanel(),const SizedBox(height:18),_componentsPanel(),const SizedBox(height:18),_sceneTree(),const SizedBox(height:18),_layers(),const SizedBox(height:18),_alignPanel(),const SizedBox(height:18),_groupPanel(),const SizedBox(height:18),_properties(),const SizedBox(height:18),_appearance()]))]));
  Widget _assetsPanel()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[const Expanded(child:Text('Asset Library',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800))),IconButton(onPressed:_importImages,icon:const Icon(Icons.add_photo_alternate_outlined))]),if(assets.isEmpty)const Text('Import images to build a reusable session library.',style:TextStyle(color:CreatorOSDesign.muted,fontSize:12)) else SizedBox(height:72,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:assets.length,separatorBuilder:(_,__)=>const SizedBox(width:8),itemBuilder:(c,i)=>GestureDetector(onTap:(){final a=assets[i];_pushHistory();final o=_DesignObject(id:'img_${DateTime.now().microsecondsSinceEpoch}',name:a.name,kind:_Kind.image,position:const Offset(300,240),size:const Size(260,170),imageBytes:a.bytes,shadow:true);setState((){objects.insert(0,o);selected..clear()..add(o.id);});},child:ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.memory(assets[i].bytes,width:88,height:64,fit:BoxFit.cover))))) ]);
  Widget _componentsPanel()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[const Expanded(child:Text('Reusable Components',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800))),IconButton(onPressed:_showComponents,icon:const Icon(Icons.add_box_outlined))]),if(components.isEmpty)const Text('Save selected objects as reusable components.',style:TextStyle(color:CreatorOSDesign.muted,fontSize:12)) else ...components.keys.map((name)=>ListTile(contentPadding:EdgeInsets.zero,dense:true,leading:const Icon(Icons.widgets_outlined,size:18),title:Text(name),trailing:IconButton(onPressed:()=>_insertComponent(name),icon:const Icon(Icons.add_circle_outline))))]);
  Widget _sceneTree()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[const Expanded(child:Text('Scene Tree',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800))),Text('${objects.length} nodes',style:const TextStyle(fontSize:11,color:CreatorOSDesign.muted))]),
    const SizedBox(height:6),
    Container(decoration:BoxDecoration(color:CreatorOSDesign.bg,borderRadius:BorderRadius.circular(12)),padding:const EdgeInsets.symmetric(vertical:6),child:Column(children:objects.map((o){final depth=o.groupId==null?0:1;return Padding(padding:EdgeInsets.only(left:8.0+depth*16),child:ListTile(contentPadding:const EdgeInsets.only(right:6),dense:true,visualDensity:VisualDensity.compact,selected:selected.contains(o.id),leading:Icon(o.groupId==null?Icons.layers_outlined:Icons.subdirectory_arrow_right,size:16),title:Text(o.name,maxLines:1,overflow:TextOverflow.ellipsis),subtitle:Text(o.kind.name,style:const TextStyle(fontSize:10,color:CreatorOSDesign.muted)),trailing:Icon(o.locked?Icons.lock_outline:Icons.drag_indicator,size:15,color:CreatorOSDesign.muted),onTap:()=>_select(o.id)));}).toList()))
  ]);

  Widget _layers()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[const Expanded(child:Text('Layers',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800))),IconButton(onPressed:active==null?null:()=>_reorder(active!,1),icon:const Icon(Icons.keyboard_arrow_up)),IconButton(onPressed:active==null?null:()=>_reorder(active!,-1),icon:const Icon(Icons.keyboard_arrow_down))]),const SizedBox(height:6),...objects.map((o)=>ListTile(contentPadding:EdgeInsets.zero,dense:true,selected:selected.contains(o.id),leading:Icon(o.kind==_Kind.image?Icons.image_outlined:o.kind==_Kind.shape?Icons.category_outlined:Icons.text_fields,size:18),title:Text(o.name,maxLines:1,overflow:TextOverflow.ellipsis),trailing:Wrap(spacing:0,children:[IconButton(visualDensity:VisualDensity.compact,onPressed:()=>setState(()=>o.visible=!o.visible),icon:Icon(o.visible?Icons.visibility_outlined:Icons.visibility_off_outlined,size:17)),IconButton(visualDensity:VisualDensity.compact,onPressed:()=>setState(()=>o.locked=!o.locked),icon:Icon(o.locked?Icons.lock_outline:Icons.lock_open,size:17))]),onTap:()=>_select(o.id)))]);
  Widget _alignPanel()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Align & Distribute',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800)),const SizedBox(height:9),Wrap(spacing:6,runSpacing:6,children:[_tool('←',()=>_align('left')),_tool('↔',()=>_align('center')),_tool('→',()=>_align('right')),_tool('↑',()=>_align('top')),_tool('↕',()=>_align('middle')),_tool('↓',()=>_align('bottom')),_tool('≡',()=>_distribute('x')),_tool('⋮',()=>_distribute('y'))])]);
  Widget _tool(String t,VoidCallback f)=>OutlinedButton(onPressed:f,child:Text(t,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w800)));
  Widget _groupPanel()=>Row(children:[Expanded(child:OutlinedButton.icon(onPressed:actives.length>1?_group:null,icon:const Icon(Icons.group_work_outlined,size:17),label:const Text('Group'))),const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:actives.any((o)=>o.groupId!=null)?_ungroup:null,icon:const Icon(Icons.workspaces_outlined,size:17),label:const Text('Ungroup')))]);
  void _setObjX(_DesignObject o,String v){_pushHistory();setState(()=>o.position=Offset(double.tryParse(v)??o.position.dx,o.position.dy));}
  void _setObjY(_DesignObject o,String v){_pushHistory();setState(()=>o.position=Offset(o.position.dx,double.tryParse(v)??o.position.dy));}
  void _setObjW(_DesignObject o,String v){_pushHistory();setState(()=>o.size=Size((double.tryParse(v)??o.size.width).clamp(24,760),o.size.height));}
  void _setObjH(_DesignObject o,String v){_pushHistory();setState(()=>o.size=Size(o.size.width,(double.tryParse(v)??o.size.height).clamp(24,500)));}
  void _setObjRotation(_DesignObject o,String v){_pushHistory();setState(()=>o.rotation=(double.tryParse(v)??0)*math.pi/180);}
  void _setObjOpacity(_DesignObject o,String v){_pushHistory();setState(()=>o.opacity=((double.tryParse(v)??100)/100).clamp(0,1));}
  void _setObjRadius(_DesignObject o,String v){_pushHistory();setState(()=>o.radius=(double.tryParse(v)??o.radius).clamp(0,80));}

  Widget _properties(){
    final o=active;
    if(o==null)return const Text('Select an object to edit',style:TextStyle(color:CreatorOSDesign.muted));
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Transform',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800)),
      const SizedBox(height:10),
      Row(children:[Expanded(child:_field('X',o.position.dx.toStringAsFixed(0),(v)=>_setObjX(o,v))),const SizedBox(width:8),Expanded(child:_field('Y',o.position.dy.toStringAsFixed(0),(v)=>_setObjY(o,v)))]),
      Row(children:[Expanded(child:_field('W',o.size.width.toStringAsFixed(0),(v)=>_setObjW(o,v))),const SizedBox(width:8),Expanded(child:_field('H',o.size.height.toStringAsFixed(0),(v)=>_setObjH(o,v)))]),
      Row(children:[Expanded(child:_field('Rotation',(o.rotation*180/math.pi).toStringAsFixed(1),(v)=>_setObjRotation(o,v))),const SizedBox(width:8),Expanded(child:_field('Opacity',(o.opacity*100).toStringAsFixed(0),(v)=>_setObjOpacity(o,v)))]),
      _field('Corner radius',o.radius.toStringAsFixed(0),(v)=>_setObjRadius(o,v)),
      if(o.kind==_Kind.image)_imageControls(o),
      if(o.kind==_Kind.text)_textControls(o),
      if(o.kind==_Kind.shape)_vectorControls(o),
      const SizedBox(height:10),
      DropdownButtonFormField<BlendMode>(value:o.blendMode,decoration:const InputDecoration(labelText:'Blend mode',isDense:true),items:const [BlendMode.srcOver,BlendMode.multiply,BlendMode.screen,BlendMode.overlay,BlendMode.darken,BlendMode.lighten].map((b)=>DropdownMenuItem(value:b,child:Text(b.name))).toList(),onChanged:(v){_pushHistory();setState(()=>o.blendMode=v??BlendMode.srcOver);}),
    ]);
  }

  Widget _imageControls(_DesignObject o)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[DropdownButtonFormField<_Crop>(value:o.crop,decoration:const InputDecoration(labelText:'Image crop',isDense:true),items:const [_Crop.cover,_Crop.contain,_Crop.fill].map((x)=>DropdownMenuItem(value:x,child:Text(x.name))).toList(),onChanged:(v){_pushHistory();setState(()=>o.crop=v??_Crop.cover);}),SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Circle clip'),value:o.clipped,onChanged:(v){_pushHistory();setState(()=>o.clipped=v);}),const SizedBox(height:4),Row(children:[Expanded(child:OutlinedButton.icon(onPressed:(){_pushHistory();setState(()=>o.flipX=!o.flipX);},icon:const Icon(Icons.flip),label:const Text('Flip H'))),const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:(){_pushHistory();setState(()=>o.flipY=!o.flipY);},icon:const Icon(Icons.flip_camera_android),label:const Text('Flip V'))),])]);
  Widget _textControls(_DesignObject o){
    final c=textControllers.putIfAbsent(o.id,()=>TextEditingController(text:o.text));
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const SizedBox(height:10),
      TextField(controller:c,onChanged:(v){o.text=v;setState((){});},decoration:const InputDecoration(labelText:'Text',isDense:true)),
      const SizedBox(height:8),
      Row(children:[Expanded(child:_field('Size',o.fontSize.toStringAsFixed(0),(v){_pushHistory();setState(()=>o.fontSize=(double.tryParse(v)??o.fontSize).clamp(6,240));})),const SizedBox(width:8),Expanded(child:_field('Spacing',o.letterSpacing.toStringAsFixed(1),(v){_pushHistory();setState(()=>o.letterSpacing=double.tryParse(v)??o.letterSpacing);})),]),
      _field('Line height',o.lineHeight.toStringAsFixed(2),(v){_pushHistory();setState(()=>o.lineHeight=(double.tryParse(v)??1.2).clamp(.6,3));}),
      DropdownButtonFormField<FontWeight>(value:o.fontWeight,decoration:const InputDecoration(labelText:'Weight',isDense:true),items:const [FontWeight.w400,FontWeight.w500,FontWeight.w600,FontWeight.w700,FontWeight.w800,FontWeight.w900].map((w)=>DropdownMenuItem(value:w,child:Text('${w.value}'))).toList(),onChanged:(v){_pushHistory();setState(()=>o.fontWeight=v??o.fontWeight);}),
      const SizedBox(height:8),
      Row(children:[const Text('Align',style:TextStyle(fontSize:12,color:CreatorOSDesign.muted)),const SizedBox(width:8),IconButton(tooltip:'Left',onPressed:(){_pushHistory();setState(()=>o.textAlign=TextAlign.left);},icon:const Icon(Icons.format_align_left,size:18)),IconButton(tooltip:'Center',onPressed:(){_pushHistory();setState(()=>o.textAlign=TextAlign.center);},icon:const Icon(Icons.format_align_center,size:18)),IconButton(tooltip:'Right',onPressed:(){_pushHistory();setState(()=>o.textAlign=TextAlign.right);},icon:const Icon(Icons.format_align_right,size:18))]),
      Row(children:[Expanded(child:OutlinedButton(onPressed:(){_pushHistory();setState(()=>o.text=o.text.toUpperCase());},child:const Text('UPPERCASE'))),const SizedBox(width:8),Expanded(child:OutlinedButton(onPressed:(){_pushHistory();setState(()=>o.text=o.text.toLowerCase());},child:const Text('lowercase')))]),
    ]);
  }
  Widget _appearance(){final o=active;if(o==null)return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Canvas',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800)),const SizedBox(height:10),Wrap(spacing:8,children:[Colors.white,Color(0xFF0F172A),Color(0xFFF1F5F9),Color(0xFFEDE9FE),Color(0xFF111827)].map((c)=>GestureDetector(onTap:()=>_setBackground(c),child:Container(width:30,height:30,decoration:BoxDecoration(color:c,shape:BoxShape.circle,border:Border.all(color:Colors.white24))))).toList())]);final cs=[const Color(0xFF8B5CF6),const Color(0xFF22D3EE),const Color(0xFF111827),const Color(0xFFF59E0B),const Color(0xFFEF4444),Colors.white,Colors.black];return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Appearance',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800)),const SizedBox(height:12),Wrap(spacing:8,children:cs.map((c)=>GestureDetector(onTap:(){_pushHistory();setState(()=>o.color=c);},child:Container(width:30,height:30,decoration:BoxDecoration(color:c,shape:BoxShape.circle,border:Border.all(color:Colors.white24))))).toList()),const SizedBox(height:12),DropdownButtonFormField<_FillType>(value:o.fillType,decoration:const InputDecoration(labelText:'Fill',isDense:true),items:const [_FillType.solid,_FillType.linear,_FillType.radial].map((x)=>DropdownMenuItem(value:x,child:Text(x.name))).toList(),onChanged:(v){_pushHistory();setState(()=>o.fillType=v??_FillType.solid);}),const SizedBox(height:8),_field('Border width',o.borderWidth.toStringAsFixed(0),(v){_pushHistory();setState(()=>o.borderWidth=(double.tryParse(v)??0).clamp(0,20));}),_field('Shadow blur',o.shadowBlur.toStringAsFixed(0),(v){_pushHistory();setState(()=>o.shadowBlur=(double.tryParse(v)??18).clamp(0,80));}),SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Shadow'),value:o.shadow,onChanged:(v){_pushHistory();setState(()=>o.shadow=v);}),SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Mask / Clip'),value:o.clipped,onChanged:(v){_pushHistory();setState(()=>o.clipped=v);})]);}
  Widget _field(String label,String value,ValueChanged<String> onChanged)=>TextField(key:ValueKey('$label-$value'),controller:TextEditingController(text:value),onSubmitted:onChanged,decoration:InputDecoration(labelText:label,isDense:true));
}
class _VectorShapePainter extends CustomPainter{
  final List<Offset> points; final Color color; _VectorShapePainter(this.points,this.color);
  @override void paint(Canvas c,Size s){if(points.length<3)return;final path=Path()..moveTo(points.first.dx*s.width,points.first.dy*s.height);for(final p in points.skip(1))path.lineTo(p.dx*s.width,p.dy*s.height);path.close();c.drawPath(path,Paint()..color=color);} @override bool shouldRepaint(covariant _VectorShapePainter old)=>old.points!=points||old.color!=color;
}
class _CheckerPainter extends CustomPainter{
  @override void paint(Canvas c,Size s){final p=Paint();const a=Color(0xFFEEF0F4),b=Color(0xFFDDE1E8);const z=16.0;for(double y=0;y<s.height;y+=z)for(double x=0;x<s.width;x+=z){p.color=(((x/z).floor()+(y/z).floor())%2==0)?a:b;c.drawRect(Rect.fromLTWH(x,y,z,z),p);}}
  @override bool shouldRepaint(covariant CustomPainter old)=>false;
}
class _SafeAreaPainter extends CustomPainter{
  @override void paint(Canvas c,Size s){final p=Paint()..color=const Color(0x664C51BF)..style=PaintingStyle.stroke..strokeWidth=1;final r=Rect.fromLTWH(s.width*.07,s.height*.08,s.width*.86,s.height*.84);c.drawRect(r,p);final q=Rect.fromLTWH(s.width*.12,s.height*.13,s.width*.76,s.height*.74);p.color=const Color(0x4434D399);c.drawRect(q,p);}
  @override bool shouldRepaint(covariant CustomPainter old)=>false;
}
class _GridPainter extends CustomPainter{@override void paint(Canvas c,Size s){final p=Paint()..color=const Color(0x141FFFFFF);for(double x=0;x<s.width;x+=24)c.drawLine(Offset(x,0),Offset(x,s.height),p);for(double y=0;y<s.height;y+=24)c.drawLine(Offset(0,y),Offset(s.width,y),p);}@override bool shouldRepaint(covariant CustomPainter old)=>false;}
class _GuidePainter extends CustomPainter{@override void paint(Canvas c,Size s){final p=Paint()..color=const Color(0x226C63FF)..strokeWidth=1;c.drawLine(Offset(s.width/2,0),Offset(s.width/2,s.height),p);c.drawLine(Offset(0,s.height/2),Offset(s.width,s.height/2),p);}@override bool shouldRepaint(covariant CustomPainter old)=>false;}
class DeleteIntent extends Intent{const DeleteIntent();} class DuplicateIntent extends Intent{const DuplicateIntent();} class UndoIntent extends Intent{const UndoIntent();} class RedoIntent extends Intent{const RedoIntent();}
