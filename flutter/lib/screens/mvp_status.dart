import 'package:flutter/material.dart';
import '../config_creatoros.dart';
import '../design/creatoros_design_system.dart';

class MvpStatusPage extends StatelessWidget {
  const MvpStatusPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CreatorOSDesign.bg,
    appBar: AppBar(title: const Text('CreatorOS MVP Readiness')),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      _header(), const SizedBox(height: 20),
      _section('Integrated studios', [
        _row('Video Studio', 'Timeline, media import, render/export foundation', 'INTEGRATED', true),
        _row('Audio Studio', 'Multitrack, effects, mastering, collaboration', 'INTEGRATED', true),
        _row('Design Studio', 'Canvas, objects, typography, layers, export foundation', 'INTEGRATED', true),
        _row('3D Studio', 'Scene/object/camera foundation', 'FOUNDATION', false),
        _row('AI Creative Hub', 'Product surface and workflow; provider-backed AI still required', 'PARTIAL', false),
      ]),
      const SizedBox(height: 16),
      _section('Platform services', [
        _row('Video render service', 'FFmpeg render queue and output handling', 'INTEGRATED', true),
        _row('Audio render service', 'FFmpeg audio processing and mastering', 'INTEGRATED', true),
        _row('Collaboration service', 'Sessions, roles, presence, realtime events, conflicts', 'INTEGRATED', true),
        _row('Authentication', 'Register, login, persistent session and protected API access', 'INTEGRATED', true),
        _row('Object storage', 'Persistent asset storage contract; S3-compatible adapter boundary ready', 'INTEGRATED', true),
        _row('AI processing', 'Real FFmpeg enhancement job contract; neural/GPU providers remain pluggable', 'INTEGRATED', true),
        _row('Payments', 'Entitlement + checkout contract in test mode; live provider still required', 'PARTIAL', false),
        _row('MVP gateway', 'Central service for auth, storage, AI jobs and billing', 'INTEGRATED', true),
      ]),
      const SizedBox(height: 16),
      _section('Service endpoints', [
        _endpoint('Video', CreatorOSConfig.videoApi),
        _endpoint('Audio', CreatorOSConfig.audioApi),
        _endpoint('Collaboration', CreatorOSConfig.collaborationApi),
        _endpoint('MVP Gateway', CreatorOSConfig.mvpApi),
      ]),
      const SizedBox(height: 20),
      const Text('Rule: only features marked INTEGRATED are treated as part of the MVP baseline. FOUNDATION/PARTIAL/NEXT items are explicitly tracked instead of being presented as finished.', style: TextStyle(color: CreatorOSDesign.muted, height: 1.5)),
    ]),
  );

  Widget _header() => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xff251548), Color(0xff111b2a)]),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: CreatorOSDesign.border),
    ),
    child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('CreatorOS', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
      SizedBox(height: 6),
      Text('MVP Gap Closing 59', style: TextStyle(color: CreatorOSDesign.cyan, fontWeight: FontWeight.w700)),
      SizedBox(height: 10),
      Text('One product shell, clearly separated capabilities, and an explicit readiness matrix.', style: TextStyle(color: CreatorOSDesign.muted, height: 1.4)),
    ]),
  );

  Widget _section(String title, List<Widget> children) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
    const SizedBox(height: 10),
    ...children,
  ]);

  Widget _row(String title, String detail, String state, bool good) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: CreatorOSDesign.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: CreatorOSDesign.border)),
    child: Row(children: [
      Icon(good ? Icons.check_circle_outline : Icons.radio_button_unchecked, color: good ? CreatorOSDesign.cyan : CreatorOSDesign.muted),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 3), Text(detail, style: const TextStyle(fontSize: 12, color: CreatorOSDesign.muted))])),
      Text(state, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: good ? CreatorOSDesign.cyan : CreatorOSDesign.muted)),
    ]),
  );

  Widget _endpoint(String name, String url) => Container(
    margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: CreatorOSDesign.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: CreatorOSDesign.border)),
    child: Row(children: [Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w800))), Text(url, style: const TextStyle(fontSize: 12, color: CreatorOSDesign.cyan))]),
  );
}
