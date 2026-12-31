import 'dart:typed_data';

/// NOVA's opt-in integration contract for games that explicitly embed the SDK
/// or expose a supported engine plugin. This is not a process-injection API.
enum NovaGameIntegrationKind { embeddedSdk, enginePlugin, captureOnly }

enum NovaGameIntegrationState { unavailable, detected, ready, running, failed }

class NovaGameDescriptor {
  const NovaGameDescriptor({
    required this.id,
    required this.title,
    required this.engine,
    required this.integrationKind,
    required this.version,
  });

  final String id;
  final String title;
  final String engine;
  final NovaGameIntegrationKind integrationKind;
  final String version;
}

class NovaGameRenderCapabilities {
  const NovaGameRenderCapabilities({
    this.frameGeneration = false,
    this.superResolution = false,
    this.rayTracing = false,
    this.antiAliasing = false,
    this.framePacing = false,
  });

  final bool frameGeneration;
  final bool superResolution;
  final bool rayTracing;
  final bool antiAliasing;
  final bool framePacing;

  bool get hasAnyProcessing =>
      frameGeneration || superResolution || rayTracing || antiAliasing || framePacing;
}

class NovaGameFrame {
  const NovaGameFrame({
    required this.pixels,
    required this.width,
    required this.height,
    required this.rowStrideBytes,
    required this.timestampMicros,
  });

  /// RGBA8 frame supplied by the game's own render integration.
  final Uint8List pixels;
  final int width;
  final int height;
  final int rowStrideBytes;
  final int timestampMicros;

  void validate() {
    if (width <= 0 || height <= 0) {
      throw ArgumentError('Frame dimensions must be positive.');
    }
    if (rowStrideBytes < width * 4) {
      throw ArgumentError('RGBA row stride is smaller than width * 4.');
    }
    if (pixels.length < rowStrideBytes * height) {
      throw ArgumentError('Frame buffer is shorter than its declared dimensions.');
    }
    if (timestampMicros < 0) {
      throw ArgumentError('Frame timestamp cannot be negative.');
    }
  }
}

class NovaGameRenderRequest {
  const NovaGameRenderRequest({
    required this.gameId,
    required this.frame,
    required this.requested,
  });

  final String gameId;
  final NovaGameFrame frame;
  final NovaGameRenderCapabilities requested;
}

class NovaGameRenderResult {
  const NovaGameRenderResult({
    required this.frame,
    required this.executed,
    required this.backendId,
    required this.processingMicros,
    this.notes = const [],
  });

  final NovaGameFrame frame;
  final NovaGameRenderCapabilities executed;
  final String backendId;
  final int processingMicros;
  final List<String> notes;
}

/// Implemented by an SDK/plugin hosted by the game or its engine.
/// The game owns frame acquisition, GPU resources, synchronization and present.
abstract interface class NovaExternalGameAdapter {
  String get id;
  NovaGameDescriptor get game;
  NovaGameIntegrationState get state;
  NovaGameRenderCapabilities get validatedCapabilities;

  Future<void> initialize();
  Future<NovaGameRenderResult> processFrame(NovaGameRenderRequest request);
  Future<void> dispose();
}

/// Registry never advertises an effect unless an installed adapter validates it.
class NovaExternalGameRegistry {
  final Map<String, NovaExternalGameAdapter> _adapters = {};

  void register(NovaExternalGameAdapter adapter) {
    final id = adapter.game.id.trim();
    if (id.isEmpty || id.length > 128) {
      throw ArgumentError.value(adapter.game.id, 'game.id', 'Invalid game id.');
    }
    if (_adapters.containsKey(id)) {
      throw StateError('An adapter is already registered for $id.');
    }
    _adapters[id] = adapter;
  }

  NovaExternalGameAdapter? adapterFor(String gameId) => _adapters[gameId];

  List<NovaGameDescriptor> get supportedGames => _adapters.values
      .where((adapter) => adapter.state == NovaGameIntegrationState.ready ||
          adapter.state == NovaGameIntegrationState.running)
      .map((adapter) => adapter.game)
      .toList(growable: false);

  Future<NovaGameRenderResult> process(NovaGameRenderRequest request) async {
    request.frame.validate();
    final adapter = _adapters[request.gameId];
    if (adapter == null || adapter.state != NovaGameIntegrationState.ready &&
        adapter.state != NovaGameIntegrationState.running) {
      throw StateError('No ready, opted-in NOVA adapter for ${request.gameId}.');
    }
    final supported = adapter.validatedCapabilities;
    if (request.requested.frameGeneration && !supported.frameGeneration ||
        request.requested.superResolution && !supported.superResolution ||
        request.requested.rayTracing && !supported.rayTracing ||
        request.requested.antiAliasing && !supported.antiAliasing ||
        request.requested.framePacing && !supported.framePacing) {
      throw UnsupportedError('Requested effect is not validated by this game adapter.');
    }
    final result = await adapter.processFrame(request);
    result.frame.validate();
    if (result.processingMicros < 0) {
      throw StateError('Adapter returned an invalid processing duration.');
    }
    return result;
  }

  Future<void> disposeAll() async {
    for (final adapter in _adapters.values) {
      await adapter.dispose();
    }
    _adapters.clear();
  }
}
