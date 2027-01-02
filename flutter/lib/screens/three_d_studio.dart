import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import '../engine/three_d_engine.dart';

class ThreeDStudio extends StatefulWidget {
  final String? creationPreset;
  const ThreeDStudio({super.key, this.creationPreset});
  @override State<ThreeDStudio> createState()=>_ThreeDStudioState();
}
class _ThreeDStudioState extends State<ThreeDStudio>{
  late ThreeDScene scene; String? selected;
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
  void add(String type){final id='${type}-${DateTime.now().microsecondsSinceEpoch}';setState(()=>scene.objects.add(ThreeDObject(id:id,name:type[0].toUpperCase()+type.substring(1),type:type,transform:ThreeDTransform(position:Offset.zero,z:0),material:type=='sphere'?const Color(0xff00d9ff):const Color(0xff7c4dff))));}
  Future<void> saveScene() async {
    final bytes=Uint8List.fromList(utf8.encode(jsonEncode(scene.toJson())));
    await FilePicker.saveFile(fileName:'creatoros_3d_scene.json',bytes:bytes);
    if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('3D scene saved.')));
  }
  Future<void> shareScene() async {
    final bytes=Uint8List.fromList(utf8.encode(jsonEncode(scene.toJson())));
    await SharePlus.instance.share(ShareParams(files:[XFile.fromData(bytes,name:'creatoros_3d_scene.json',mimeType:'application/json')],text:'CreatorOS 3D scene'));
  }
  Widget _properties(){
    return Container(width:260,color:const Color(0xff11141b),padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('3D PROPERTIES',style:TextStyle(fontWeight:FontWeight.w800)),const SizedBox(height:18),
      Text('Perspective ${scene.perspective.toStringAsFixed(0)}'),Slider(value:scene.perspective,min:300,max:1200,onChanged:(v)=>setState(()=>scene.perspective=v)),
      const Divider(),const Text('Scene Objects',style:TextStyle(fontWeight:FontWeight.w700)),const SizedBox(height:8),
      Expanded(child:ListView(children:scene.objects.map((o)=>ListTile(dense:true,selected:o.id==selected,title:Text(o.name),subtitle:Text('${o.type} • Z ${o.transform.z.toStringAsFixed(0)}'),onTap:()=>setState(()=>selected=o.id))).toList())),
      const SizedBox(height:8),const Text('V30 3D foundation',style:TextStyle(color:Colors.white54))
    ]));
  }
  @override Widget build(BuildContext context){
    return LayoutBuilder(builder:(context,c){
      final mobile=c.maxWidth<760;
      final preview=Expanded(child:CustomPaint(painter:ThreeDPreviewPainter(scene,selectedId:selected),child:GestureDetector(onTapDown:(d){setState(()=>selected=scene.objects.isEmpty?null:scene.objects.first.id);},child:const SizedBox.expand())));
      final panel=_properties();
      return Scaffold(backgroundColor:const Color(0xff080a0f),appBar:AppBar(title:const Text('CreatorOS • 3D Studio'),backgroundColor:const Color(0xff11141b),actions:[
        IconButton(tooltip:'Save scene',onPressed:saveScene,icon:const Icon(Icons.save_outlined)),
        IconButton(tooltip:'Share scene',onPressed:shareScene,icon:const Icon(Icons.share_outlined)),
        IconButton(tooltip:'Add cube',onPressed:()=>add('cube'),icon:const Icon(Icons.view_in_ar)),
        IconButton(tooltip:'Add sphere',onPressed:()=>add('sphere'),icon:const Icon(Icons.circle_outlined)),
      ]),body:mobile?Column(children:[preview,SizedBox(height:250,child:panel)]):Row(children:[preview,panel]));
    });
  }
}