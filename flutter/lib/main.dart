import 'package:flutter/material.dart';
import 'design/creatoros_design_system.dart';
import 'screens/auth_gate_v59.dart';
void main(){runApp(const CreatorOSApp());}
class CreatorOSApp extends StatelessWidget{const CreatorOSApp({super.key});@override Widget build(BuildContext c)=>MaterialApp(debugShowCheckedModeBanner:false,title:'CreatorOS — Create. Enhance. Share.',theme:CreatorOSDesign.dark(),home:const AuthGateV59());}
