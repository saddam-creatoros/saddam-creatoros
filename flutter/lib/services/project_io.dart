import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/editor_state.dart';

class ProjectIO {
  static String encode(EditorState editor, {String resolution='1080p', int fps=30, String quality='High', String format='mp4', String projectName='Untitled Project', String exportName='CreatorOS_Export'}) =>
      editor.saveProjectJson(resolution: resolution, fps: fps, quality: quality, format: format, projectName: projectName, exportName: exportName);

  static Map<String,dynamic> inspect(String raw) => jsonDecode(raw) as Map<String,dynamic>;

  static Future<bool> saveToFile(EditorState editor, {String resolution='1080p', int fps=30, String quality='High', String format='mp4', String projectName='Untitled Project', String exportName='CreatorOS_Export'}) async {
    final raw = encode(editor, resolution: resolution, fps: fps, quality: quality, format: format, projectName: projectName, exportName: exportName);
    final path = await FilePicker.saveFile(
      fileName: 'creatoros_project.creatoros.json',
      bytes: Uint8List.fromList(utf8.encode(raw)),
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    return path != null;
  }

  static Future<String?> openFromFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (files == null || files.files.isEmpty) return null;
    final bytes = await files.files.single.readAsBytes();
    return utf8.decode(bytes);
  }

  static Future<void> autosave(EditorState editor, {String resolution='1080p', int fps=30, String quality='High', String format='mp4', String projectName='Untitled Project', String exportName='CreatorOS_Export'}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('creatoros_v40_autosave', encode(editor, resolution: resolution, fps: fps, quality: quality, format: format, projectName: projectName, exportName: exportName));
  }

  static Future<String?> restoreAutosave() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('creatoros_v40_autosave');
  }

  static Future<void> clearAutosave() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('creatoros_v40_autosave');
  }
}
