import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import '../engine/three_d_engine.dart';
import '../design/creatoros_design_system.dart';

class ThreeDStudio extends StatefulWidget {
  final String? creationPreset;
  const ThreeDStudio({super.key, this.creationPreset});
  @override State<ThreeDStudio> createState()=>_ThreeDStudioState();
}
class _ThreeDStudioState extends State<ThreeDStudio>{
  late ThreeDScene scene; String? selected; bool dirty=false; bool showGrid=true; String status='Ready';
  @override void initState(){
    super.initState();
    final p=widget.creationPreset;
    if(p=='Start from scratch'){
      scene=ThreeDScene(objects:[]);
    }else if(p=='3D object'){
      scene=ThreeDScene(objects:[ThreeDObject(id:'cube-1',name:'Cube',type:'cube',transform:const ThreeDTransform(position:Offset(0,0),z:60),material:const Color(0xff7c4dff))]);
    }else{
      scene=ThreeDScene(objects:[
        ThreeDObject(id:'cube-1',name:'Cube',type:'cube',transform:const ThreeDTransform(position:Offset(-100,-20),z:40),material:const Color(0xff7c4dff)),
        ThreeDObject(id:'sphere-1',name:'Sphere',type:'sphere',transform:const ThreeDTransform(position:Offset(90,30),z:120),material:const Color(0xff00d9ff))
      ]);
    }
    if(scene.objects.isNotEmpty) selected=scene.objects.first.id;
  }
  ThreeDObject? get active => selected==null ? null : scene.objects.where((o)=>o.id==selected).isEmpty ? null : scene.objects.firstWhere((o)=>o.id==selected);
  void add(String type){final id=type+'-'+DateTime.now().microsecondsSinceEpoch;final o=ThreeDObject(id:id,name:type[0].toUpperCase()+type.substring(1),type:type,transform:ThreeDTransform(position:Offset.zero,z:0),material:type=='sphere'?const Color(0xff00d9ff):const Color(0xff7c4dff));setState((){scene.objects.add(o);selected=id;dirty=true;status=o.name+' added';});}
  void duplicateSelected(){final o=active;if(o==null)return;final id=o.type+'-copy-'+DateTime.now().microsecondsSinceEpoch;final copy=ThreeDObject(id:id,name:o.name+' Copy',type:o.type,transform:o.transform.copyWith(position:o.transform.position+const Offset(24,24),z:o.transform.z+20),material:o.material,opacity:o.opacity);setState((){scene.objects.add(copy);selected=id;dirty=true;status='Object duplicated';});}
  void deleteSelected(){final o=active;if(o==null)return;setState((){scene.objects.removeWhere((x)=>x.id==o.id);selected=scene.objects.isEmpty?null:scene.objects.last.id;dirty=true;status=o.name+' deleted';});}
  Future<void> renameSelected() async {final o=active;if(o==null)return;final c=TextEditingController(text:o.name);final v=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Rename object'),content:TextField(controller:c,autofocus:true),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:const Text('Rename'))]));c.dispose();if(v!=null&&v.isNotEmpty&&mounted)setState((){o.name=v;dirty=true;status='Object renamed';});}
  void resetCamera()=>setState((){scene.perspective=700;scene.camera=Offset.zero;status='Camera reset';});
  Future<void> openScene() async {try{final r=await FilePicker.pickFiles(type:FileType.custom,allowedExtensions:['json'],withData:true);if(r==null||r.files.single.bytes==null)return;final root=jsonDecode(utf8.decode(r.files.single.bytes!)) as Map<String,dynamic>;final list=((root['objects']??[]) as List).map((raw){final x=Map<String,dynamic>.from(raw as Map);final p=(x['position']??[0,0]) as List;return ThreeDObject(id:x['id']?.toString()??'object-'+DateTime.now().microsecondsSinceEpoch.toString(),name:x['name']?.toString()??'Object',type:x['type']?.toString()??'cube',transform:ThreeDTransform(position:Offset((p[0] as num).toDouble(),(p[1] as num).toDouble()),z:(x['z'] as num?)?.toDouble()??0,rotationZ:(x['rotationZ'] as num?)?.toDouble()??0,scale:(x['scale'] as num?)?.toDouble()??1),material:Color((x['material'] as num?)?.toInt()??Colors.white.value),opacity:(x['opacity'] as num?)?.toDouble()??1);}).toList();final cam=(root['camera'] as List?)??const [0,0];scene=ThreeDScene(objects:list,perspective:(root['perspective'] as num?)?.toDouble()??700,camera:Offset((cam[0] as num?)?.toDouble()??0,(cam[1] as num?)?.toDouble()??0));setState((){selected=scene.objects.isEmpty?null:scene.objects.first.id;dirty=false;status='Scene opened';});}catch(e){if(mounted)setState(()=>status='Open failed: '+e.toString());}}

  Future<void> saveScene() async {
    final bytes=Uint8List.fromList(utf8.encode(jsonEncode(scene.toJson())));
    final saved=await FilePicker.saveFile(dialogTitle:'Save CreatorOS 3D scene',fileName:'creatoros_3d_scene.json',bytes:bytes);
    if(mounted)setState(()=>{status=saved==null?'Save cancelled':'Scene saved';dirty=saved==null?dirty:false;});
  }
  Future<void> shareScene() async {
    final bytes=Uint8List.fromList(utf8.encode(jsonEncode(scene.toJson())));
    await SharePlus.instance.share(ShareParams(files:[XFile.fromData(bytes,name:'creatoros_3d_scene.json',mimeType:'application/json')],text:'CreatorOS 3D scene'));
  }
  Widget _properties(){
    final o=active;
    return Container(width:300,color:CreatorOSDesign.surface,padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[const Expanded(child:Text('3D WORKSPACE',style:TextStyle(fontWeight:FontWeight.w900))),if(dirty)const Tooltip(message:'Unsaved changes',child:Icon(Icons.circle,size:8,color:CreatorOSDesign.warning))]),
      const SizedBox(height:8),
      Row(children:[Expanded(child:Text('Perspective '+scene.perspective.toStringAsFixed(0),style:const TextStyle(fontSize:11,color:CreatorOSDesign.muted))),IconButton(tooltip:'Reset camera',onPressed:resetCamera,icon:const Icon(Icons.center_focus_strong,size:18))]),
      Slider(value:scene.perspective.clamp(300,1200),min:300,max:1200,onChanged:(v)=>setState(()=>scene.perspective=v)),
      Row(children:[FilterChip(label:const Text('Grid'),selected:showGrid,onSelected:(v)=>setState(()=>showGrid=v)),const Spacer(),Text(scene.objects.length.toString()+' objects',style:const TextStyle(fontSize:11,color:CreatorOSDesign.muted))]),
      const Divider(),
      Row(children:[const Expanded(child:Text('Scene Objects',style:TextStyle(fontWeight:FontWeight.w800))),IconButton(tooltip:'Rename',onPressed:o==null?null:renameSelected,icon:const Icon(Icons.drive_file_rename_outline,size:18)),IconButton(tooltip:'Duplicate',onPressed:o==null?null:duplicateSelected,icon:const Icon(Icons.content_copy,size:18)),IconButton(tooltip:'Delete',onPressed:o==null?null:deleteSelected,icon:const Icon(Icons.delete_outline,size:18))]),
      const Text('3D PROPERTIES',style:TextStyle(fontWeight:FontWeight.w800)),const SizedBox(height:18),
      Text('Perspective ${scene.perspective.toStringAsFixed(0)}'),Slider(value:scene.perspective,min:300,max:1200,onChanged:(v)=>setState(()=>scene.perspective=v)),
      const Divider(),const Text('Scene Objects',style:TextStyle(fontWeight:FontWeight.w700)),const SizedBox(height:8),
      Expanded(child:scene.objects.isEmpty?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.view_in_ar_outlined,size:40,color:Colors.white24),const Text('Canvas is empty'),const SizedBox(height:6),const Text('Add a cube or sphere to begin.',style:TextStyle(fontSize:11,color:CreatorOSDesign.muted)),const SizedBox(height:8),OutlinedButton.icon(onPressed:()=>add('cube'),icon:const Icon(Icons.add),label:const Text('Add object'))])):ListView(children:scene.objects.map((o)=>ListTile(dense:true,selected:o.id==selected,leading:Icon(o.type=='sphere'?Icons.circle_outlined:Icons.view_in_ar_outlined,size:18),title:Text(o.name),subtitle:Text(o.type+' • Z '+o.transform.z.toStringAsFixed(0)),onTap:()=>setState(()=>selected=o.id))).toList())),
      if(o!=null)...[
        const Divider(),const Text('Transform',style:TextStyle(fontWeight:FontWeight.w800)),const SizedBox(height:6),
        Text('X '+o.transform.position.dx.toStringAsFixed(1)+'  •  Y '+o.transform.position.dy.toStringAsFixed(1)+'  •  Z '+o.transform.z.toStringAsFixed(1),style:const TextStyle(fontSize:11,color:CreatorOSDesign.muted)),
        Slider(value:o.transform.scale.clamp(.1,10),min:.1,max:10,onChanged:(v)=>setState((){o.transform=o.transform.copyWith(scale:v);dirty=true;status='Scale adjusted';})),
        Text('Scale '+o.transform.scale.toStringAsFixed(2),style:const TextStyle(fontSize:11,color:CreatorOSDesign.muted)),
      ],
      const SizedBox(height:8),Text(status,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11,color:CreatorOSDesign.muted))
    ]));
  }
  @override Widget build(BuildContext context){
    return LayoutBuilder(builder:(context,c){
      final mobile=c.maxWidth<760;
      final preview=Expanded(child:Stack(children:[Positioned.fill(child:CustomPaint(painter:ThreeDPreviewPainter(scene,selectedId:selected,showGrid:showGrid))),if(scene.objects.isEmpty)Positioned.fill(child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.view_in_ar_outlined,size:64,color:Colors.white24),const SizedBox(height:12),const Text('Build your first 3D scene',style:TextStyle(fontSize:20,fontWeight:FontWeight.w800)),const SizedBox(height:6),const Text('Start with a cube or sphere, then adjust the scene.',style:TextStyle(color:Colors.white54)),const SizedBox(height:14),Wrap(spacing:8,children:[FilledButton.icon(onPressed:()=>add('cube'),icon:const Icon(Icons.view_in_ar),label:const Text('Cube')),OutlinedButton.icon(onPressed:()=>add('sphere'),icon:const Icon(Icons.circle_outlined),label:const Text('Sphere'))])])))]));
      final panel=_properties();
      return Scaffold(backgroundColor:const Color(0xff080a0f),appBar:AppBar(title:const Text('CreatorOS • 3D Studio'),backgroundColor:const Color(0xff11141b),actions:[
        IconButton(tooltip:'Open scene',onPressed:openScene,icon:const Icon(Icons.folder_open_outlined)),
        IconButton(tooltip:'Save scene',onPressed:saveScene,icon:const Icon(Icons.save_outlined)),
        IconButton(tooltip:'Share scene',onPressed:shareScene,icon:const Icon(Icons.share_outlined)),
        IconButton(tooltip:'Add cube',onPressed:()=>add('cube'),icon:const Icon(Icons.view_in_ar)),
        IconButton(tooltip:'Add sphere',onPressed:()=>add('sphere'),icon:const Icon(Icons.circle_outlined)),
      ]),body:mobile?Column(children:[preview,SizedBox(height:360,child:panel)]):Row(children:[preview,panel]));
    });
  }
}