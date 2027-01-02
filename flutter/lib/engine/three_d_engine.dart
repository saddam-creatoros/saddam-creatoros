import 'dart:math' as math;
import 'package:flutter/material.dart';

class ThreeDTransform {
  final Offset position;
  final double z;
  final double rotationX;
  final double rotationY;
  final double rotationZ;
  final double scale;
  const ThreeDTransform({this.position=Offset.zero,this.z=0,this.rotationX=0,this.rotationY=0,this.rotationZ=0,this.scale=1});
  ThreeDTransform copyWith({Offset? position,double? z,double? rotationX,double? rotationY,double? rotationZ,double? scale})=>ThreeDTransform(position:position??this.position,z:z??this.z,rotationX:rotationX??this.rotationX,rotationY:rotationY??this.rotationY,rotationZ:rotationZ??this.rotationZ,scale:scale??this.scale);
}

class ThreeDObject {
  final String id;
  final String name;
  final String type;
  ThreeDTransform transform;
  Color material;
  double opacity;
  ThreeDObject({required this.id,required this.name,required this.type,this.transform=const ThreeDTransform(),this.material=Colors.white,this.opacity=1});
}

class ThreeDScene {
  final List<ThreeDObject> objects;
  double perspective;
  Offset camera;
  ThreeDScene({List<ThreeDObject>? objects,this.perspective=700,this.camera=Offset.zero}):objects=objects??[];

  Map<String,dynamic> toJson()=>{'perspective':perspective,'camera':[camera.dx,camera.dy],'objects':objects.map((o)=>{'id':o.id,'name':o.name,'type':o.type,'position':[o.transform.position.dx,o.transform.position.dy],'z':o.transform.z,'rotationX':o.transform.rotationX,'rotationY':o.transform.rotationY,'rotationZ':o.transform.rotationZ,'scale':o.transform.scale,'material':o.material.value,'opacity':o.opacity}).toList()};
}

Offset project3D(Offset p,double z,{double perspective=700,Offset camera=Offset.zero}){
  final factor=perspective/(perspective+z);
  return Offset((p.dx-camera.dx)*factor+camera.dx,(p.dy-camera.dy)*factor+camera.dy);
}

class ThreeDPreviewPainter extends CustomPainter {
  final ThreeDScene scene;
  final String? selectedId;
  final bool showGrid;
  ThreeDPreviewPainter(this.scene,{this.selectedId,this.showGrid=true});
  @override void paint(Canvas canvas,Size size){
    final bg=Paint()..color=const Color(0xff0b0d12); canvas.drawRect(Offset.zero&size,bg);
    final center=Offset(size.width/2,size.height/2);
    final grid=Paint()..color=const Color(0xff202530)..strokeWidth=1;
    if(showGrid){
      for(double x=center.dx%32;x<size.width;x+=32) canvas.drawLine(Offset(x,0),Offset(x,size.height),grid);
      for(double y=center.dy%32;y<size.height;y+=32) canvas.drawLine(Offset(0,y),Offset(size.width,y),grid);
    }
    for(final o in scene.objects){
      final p=project3D(o.transform.position,perspective:scene.perspective,camera:scene.camera);
      final screen=center+p;
      final s=90*o.transform.scale*(scene.perspective/(scene.perspective+o.transform.z));
      final paint=Paint()..color=o.material.withOpacity(o.opacity)..style=PaintingStyle.fill;
      canvas.save(); canvas.translate(screen.dx,screen.dy); canvas.rotate(o.transform.rotationZ*math.pi/180);
      if(o.type=='sphere'){
        canvas.drawCircle(Offset.zero,s/2,paint);
        final hi=Paint()..color=Colors.white.withOpacity(.16);canvas.drawCircle(Offset(-s*.14,-s*.16),s*.18,hi);
      } else {
        final r=Rect.fromCenter(center:Offset.zero,width:s,height:s*.72);
        canvas.drawRRect(RRect.fromRectAndRadius(r,const Radius.circular(12)),paint);
        final edge=Paint()..color=Colors.white.withOpacity(.18)..style=PaintingStyle.stroke..strokeWidth=2;canvas.drawRRect(RRect.fromRectAndRadius(r,const Radius.circular(12)),edge);
      }
      if(o.id==selectedId){final sel=Paint()..color=Colors.cyanAccent..style=PaintingStyle.stroke..strokeWidth=2;canvas.drawRect(Rect.fromCenter(center:Offset.zero,width:s+16,height:s*.72+16),sel);}
      canvas.restore();
    }
  }
  @override bool shouldRepaint(covariant ThreeDPreviewPainter old)=>true;
}
