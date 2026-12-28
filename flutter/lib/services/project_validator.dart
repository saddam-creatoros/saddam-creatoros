import '../models/editor_state.dart';

class ProjectValidation {
  final List<String> errors;
  final List<String> warnings;
  const ProjectValidation({this.errors = const [], this.warnings = const []});
  bool get isValid => errors.isEmpty;
}

class ProjectValidator {
  static ProjectValidation validate(EditorState e, {String resolution='1080p', int fps=30, String quality='High'}) {
    final errors=<String>[]; final warnings=<String>[]; final ids=<String>{};
    final allowedRes={'720p','1080p','4K'}; final allowedQ={'Standard','High','Ultra'};
    if(!allowedRes.contains(resolution)) errors.add('Unsupported export resolution: $resolution');
    if(fps < 1 || fps > 120) errors.add('FPS must be between 1 and 120');
    if(!allowedQ.contains(quality)) errors.add('Unsupported export quality: $quality');
    var videoCount=0;
    for(final t in e.tracks){
      if(t.height < 54 || t.height > 150) warnings.add('Track ${t.name} has an unusual height.');
      for(final c in t.clips){
        if(!ids.add(c.id)) errors.add('Duplicate clip id: ${c.id}');
        if(c.sourceDuration <= Duration.zero) errors.add('${c.name}: invalid source duration.');
        if(c.trimIn < Duration.zero || c.trimOut > c.sourceDuration || c.trimIn >= c.trimOut) errors.add('${c.name}: invalid trim range.');
        if(c.speed < .25 || c.speed > 4) errors.add('${c.name}: speed is outside 0.25x–4x.');
        if(c.kind == TrackKind.video){videoCount++; if(c.sourcePath == null || c.sourcePath!.isEmpty) errors.add('${c.name}: missing uploaded media.');}
        if(c.kind == TrackKind.audio && (c.sourcePath == null || c.sourcePath!.isEmpty)) warnings.add('${c.name}: audio source is missing and will be skipped.');
        if(c.width <= 0 || c.height <= 0) errors.add('${c.name}: invalid transform dimensions.');
        if(c.opacity < 0 || c.opacity > 1) errors.add('${c.name}: opacity must be 0–1.');
        if(c.volume < 0 || c.volume > 2) errors.add('${c.name}: volume must be 0–2.');
      }
    }
    if(videoCount == 0) errors.add('Import at least one video clip before exporting.');
    if(e.projectDuration > const Duration(hours: 4)) warnings.add('Project is longer than 4 hours; render may require significant storage and processing time.');
    if(e.tracks.expand((t)=>t.clips).length > 300) warnings.add('Large project: consider splitting the edit into smaller sections for stability.');
    return ProjectValidation(errors: errors, warnings: warnings);
  }
}
