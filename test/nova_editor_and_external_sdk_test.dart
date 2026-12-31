import 'package:flutter_test/flutter_test.dart';
import 'package:nova_cloud/editor/nova_game_editor_core.dart';
import 'package:nova_cloud/engine/nova_external_game_sdk.dart';
import 'dart:typed_data';

void main() {
  group('NOVA Editor scene core', () {
    test('round-trips a valid project', () {
      const project = NovaEditorProject(
        id: 'demo', name: 'Demo Scene', version: '1.0',
        assets: [NovaEditorAsset(id: 'mesh-1', name: 'Cube', kind: 'mesh', uri: 'assets/cube.glb')],
        objects: [NovaEditorObject(id: 'object-1', name: 'Cube', assetId: 'mesh-1')],
      );
      final decoded = NovaEditorProject.decode(project.encode());
      expect(decoded.name, 'Demo Scene');
      expect(decoded.objects.single.assetId, 'mesh-1');
    });

    test('rejects objects with missing assets', () {
      const project = NovaEditorProject(
        id: 'demo', name: 'Demo', version: '1.0',
        assets: [], objects: [NovaEditorObject(id: 'o1', name: 'Missing', assetId: 'missing')],
      );
      expect(project.validate(), isNotEmpty);
      expect(() => project.encode(), throwsStateError);
    });

    test('updates transforms immutably', () {
      const project = NovaEditorProject(
        id: 'demo', name: 'Demo', version: '1.0',
        assets: [NovaEditorAsset(id: 'a', name: 'Mesh', kind: 'mesh', uri: 'mesh.glb')],
        objects: [NovaEditorObject(id: 'o', name: 'Mesh', assetId: 'a')],
      );
      final changed = project.updateObject('o', (object) => object.copyWith(
        transform: const NovaEditorTransform(position: NovaEditorVector3(1, 2, 3)),
      ));
      expect(changed.objects.single.transform.position.y, 2);
      expect(project.objects.single.transform.position.y, 0);
    });
  });

  group('External game SDK contract', () {
    test('validates frame dimensions and byte stride', () {
      expect(() => NovaGameFrame(
        pixels: Uint8List(8), width: 2, height: 2, rowStrideBytes: 8, timestampMicros: 1,
      ).validate(), returnsNormally);
      expect(() => NovaGameFrame(
        pixels: Uint8List(4), width: 2, height: 2, rowStrideBytes: 8, timestampMicros: 1,
      ).validate(), throwsArgumentError);
    });
  });
}
