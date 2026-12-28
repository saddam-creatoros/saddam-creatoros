import 'dart:math' as math;

class DesignBounds {
  final double x, y, width, height;
  const DesignBounds(this.x, this.y, this.width, this.height);
  double get right => x + width;
  double get bottom => y + height;
}

/// V28 scene/geometry primitives. UI objects can map into these structures
/// without coupling the rendering engine to Flutter widgets.
class SceneNode {
  final String id;
  final String name;
  final String type;
  final String? parentId;
  final List<String> children;
  final DesignBounds bounds;
  final double rotation;
  const SceneNode({required this.id, required this.name, required this.type, this.parentId, this.children = const [], required this.bounds, this.rotation = 0});
}

class VectorPoint {
  final double x, y;
  final double? inX, inY, outX, outY;
  const VectorPoint(this.x, this.y, {this.inX, this.inY, this.outX, this.outY});
}

class VectorPath {
  final String id;
  final List<VectorPoint> points;
  final bool closed;
  const VectorPath({required this.id, required this.points, this.closed = true});
}

class ConstraintSpec {
  final bool left, right, top, bottom, centerX, centerY, width, height;
  const ConstraintSpec({this.left=false, this.right=false, this.top=false, this.bottom=false, this.centerX=false, this.centerY=false, this.width=false, this.height=false});

  Map<String, dynamic> toJson() => {'left':left,'right':right,'top':top,'bottom':bottom,'centerX':centerX,'centerY':centerY,'width':width,'height':height};
}

class ComponentDefinition {
  final String id;
  final String name;
  final List<String> nodeIds;
  const ComponentDefinition({required this.id, required this.name, required this.nodeIds});
}

class DesignEngine {
  static const schemaVersion = 28;

  static double scaleFor({required double designSize, required double canvasSize}) {
    if (canvasSize <= 0) return 1;
    return designSize / canvasSize;
  }

  static double snap(double value, {double grid = 8}) {
    if (grid <= 0) return value;
    return (value / grid).round() * grid;
  }

  static DesignBounds union(Iterable<DesignBounds> bounds) {
    final list = bounds.toList();
    if (list.isEmpty) return const DesignBounds(0, 0, 0, 0);
    var left = list.first.x;
    var top = list.first.y;
    var right = list.first.right;
    var bottom = list.first.bottom;
    for (final b in list.skip(1)) {
      left = math.min(left, b.x);
      top = math.min(top, b.y);
      right = math.max(right, b.right);
      bottom = math.max(bottom, b.bottom);
    }
    return DesignBounds(left, top, right - left, bottom - top);
  }

  static List<String> validate({required double canvasWidth, required double canvasHeight, required Iterable<DesignBounds> objects}) {
    final errors = <String>[];
    if (canvasWidth <= 0 || canvasHeight <= 0) errors.add('Canvas dimensions must be positive.');
    var i = 0;
    for (final o in objects) {
      if (o.width <= 0 || o.height <= 0) errors.add('Object ${i + 1} has invalid dimensions.');
      if (!o.x.isFinite || !o.y.isFinite || !o.width.isFinite || !o.height.isFinite) errors.add('Object ${i + 1} contains a non-finite transform.');
      i++;
    }
    return errors;
  }

  static List<String> detectSceneCycles(Map<String, String?> parents) {
    final errors = <String>[];
    for (final id in parents.keys) {
      final seen = <String>{};
      var cursor = id;
      while (true) {
        if (!seen.add(cursor)) { errors.add('Scene tree cycle detected at $id.'); break; }
        final parent = parents[cursor];
        if (parent == null) break;
        if (!parents.containsKey(parent)) { errors.add('Missing parent $parent for $cursor.'); break; }
        cursor = parent;
      }
    }
    return errors.toSet().toList();
  }
}
