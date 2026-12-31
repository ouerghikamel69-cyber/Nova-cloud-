import 'dart:convert';

/// Serializable, renderer-independent scene document for NOVA Editor.
/// The viewport and GPU renderer are separate platform modules.
class NovaEditorVector3 {
  const NovaEditorVector3(this.x, this.y, this.z);
  final double x, y, z;
  Map<String, Object> toJson() => {'x': x, 'y': y, 'z': z};
  factory NovaEditorVector3.fromJson(Map<String, dynamic> json) =>
      NovaEditorVector3(_number(json['x']), _number(json['y']), _number(json['z']));
}

class NovaEditorTransform {
  const NovaEditorTransform({
    this.position = const NovaEditorVector3(0, 0, 0),
    this.rotation = const NovaEditorVector3(0, 0, 0),
    this.scale = const NovaEditorVector3(1, 1, 1),
  });
  final NovaEditorVector3 position, rotation, scale;
  Map<String, Object> toJson() => {
    'position': position.toJson(),
    'rotation': rotation.toJson(),
    'scale': scale.toJson(),
  };
  factory NovaEditorTransform.fromJson(Map<String, dynamic> json) =>
      NovaEditorTransform(
        position: NovaEditorVector3.fromJson(Map<String, dynamic>.from(json['position'] as Map)),
        rotation: NovaEditorVector3.fromJson(Map<String, dynamic>.from(json['rotation'] as Map)),
        scale: NovaEditorVector3.fromJson(Map<String, dynamic>.from(json['scale'] as Map)),
      );
}

class NovaEditorAsset {
  const NovaEditorAsset({
    required this.id,
    required this.name,
    required this.kind,
    required this.uri,
    this.mimeType = 'application/octet-stream',
  });
  final String id, name, kind, uri, mimeType;
  Map<String, Object> toJson() => {
    'id': id, 'name': name, 'kind': kind, 'uri': uri, 'mimeType': mimeType,
  };
  factory NovaEditorAsset.fromJson(Map<String, dynamic> json) => NovaEditorAsset(
    id: json['id'] as String,
    name: json['name'] as String,
    kind: json['kind'] as String,
    uri: json['uri'] as String,
    mimeType: (json['mimeType'] as String?) ?? 'application/octet-stream',
  );
}

class NovaEditorObject {
  const NovaEditorObject({
    required this.id,
    required this.name,
    required this.assetId,
    this.transform = const NovaEditorTransform(),
    this.visible = true,
  });
  final String id, name, assetId;
  final NovaEditorTransform transform;
  final bool visible;
  NovaEditorObject copyWith({String? name, String? assetId, NovaEditorTransform? transform, bool? visible}) =>
      NovaEditorObject(id: id, name: name ?? this.name, assetId: assetId ?? this.assetId,
        transform: transform ?? this.transform, visible: visible ?? this.visible);
  Map<String, Object> toJson() => {
    'id': id, 'name': name, 'assetId': assetId,
    'transform': transform.toJson(), 'visible': visible,
  };
  factory NovaEditorObject.fromJson(Map<String, dynamic> json) => NovaEditorObject(
    id: json['id'] as String, name: json['name'] as String,
    assetId: json['assetId'] as String,
    transform: NovaEditorTransform.fromJson(Map<String, dynamic>.from(json['transform'] as Map)),
    visible: (json['visible'] as bool?) ?? true,
  );
}

class NovaEditorProject {
  const NovaEditorProject({
    required this.id,
    required this.name,
    required this.version,
    required this.assets,
    required this.objects,
  });
  final String id, name, version;
  final List<NovaEditorAsset> assets;
  final List<NovaEditorObject> objects;

  List<String> validate() {
    final errors = <String>[];
    if (id.trim().isEmpty || name.trim().isEmpty) errors.add('Project id and name are required.');
    if (version != '1.0') errors.add('Unsupported NOVA project version: $version');
    final assetIds = assets.map((a) => a.id).toSet();
    if (assetIds.length != assets.length) errors.add('Asset ids must be unique.');
    final objectIds = objects.map((o) => o.id).toSet();
    if (objectIds.length != objects.length) errors.add('Object ids must be unique.');
    for (final object in objects) {
      if (!assetIds.contains(object.assetId)) {
        errors.add('Object ${object.id} references missing asset ${object.assetId}.');
      }
      final values = [
        object.transform.position.x, object.transform.position.y, object.transform.position.z,
        object.transform.rotation.x, object.transform.rotation.y, object.transform.rotation.z,
        object.transform.scale.x, object.transform.scale.y, object.transform.scale.z,
      ];
      if (values.any((v) => !v.isFinite)) errors.add('Object ${object.id} has non-finite transforms.');
    }
    return errors;
  }

  NovaEditorProject updateObject(String objectId, NovaEditorObject Function(NovaEditorObject) edit) {
    var found = false;
    final updated = objects.map((object) {
      if (object.id != objectId) return object;
      found = true;
      return edit(object);
    }).toList(growable: false);
    if (!found) throw StateError('Object not found: $objectId');
    final next = NovaEditorProject(id: id, name: name, version: version, assets: assets, objects: updated);
    final errors = next.validate();
    if (errors.isNotEmpty) throw StateError(errors.join(' '));
    return next;
  }

  String encode() {
    final errors = validate();
    if (errors.isNotEmpty) throw StateError(errors.join(' '));
    return jsonEncode({
      'format': 'NOVA_SCENE',
      'id': id, 'name': name, 'version': version,
      'assets': assets.map((a) => a.toJson()).toList(),
      'objects': objects.map((o) => o.toJson()).toList(),
    });
  }

  factory NovaEditorProject.decode(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    if (json['format'] != 'NOVA_SCENE') throw const FormatException('Not a NOVA_SCENE document.');
    final project = NovaEditorProject(
      id: json['id'] as String,
      name: json['name'] as String,
      version: json['version'] as String,
      assets: (json['assets'] as List).map((v) => NovaEditorAsset.fromJson(Map<String, dynamic>.from(v as Map))).toList(),
      objects: (json['objects'] as List).map((v) => NovaEditorObject.fromJson(Map<String, dynamic>.from(v as Map))).toList(),
    );
    final errors = project.validate();
    if (errors.isNotEmpty) throw FormatException(errors.join(' '));
    return project;
  }
}

double _number(Object? value) {
  if (value is! num) throw const FormatException('Expected a numeric transform value.');
  final result = value.toDouble();
  if (!result.isFinite) throw const FormatException('Transform values must be finite.');
  return result;
}
