import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show SynchronousFuture, VoidCallback;
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show BuildContext, InheritedWidget;

/// Carries the cumulative uniform reference-canvas scale to optical surfaces.
///
/// This is separate from device pixel ratio: asset resolution and the
/// original logical decoration geometry remain unchanged.
class OpticalRasterScale extends InheritedWidget {
  /// Supplies the effective scale for descendant optical surfaces.
  const OpticalRasterScale({
    super.key,
    required this.scale,
    required super.child,
  });

  /// Logical reference units to displayed logical pixels.
  final double scale;

  /// Returns the enclosing canvas scale, or one outside a canvas.
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OpticalRasterScale>()?.scale ??
      1.0;

  @override
  bool updateShouldNotify(OpticalRasterScale oldWidget) =>
      oldWidget.scale != scale;
}

/// Internal, opt-in bitmap wrapper for the package's static optical layers.
///
/// Flutter's ImageCache owns and shares the completed images. Each live
/// painter holds only its own stream listener and ImageInfo reference.
class OpticalRasterDecoration extends Decoration {
  /// Wraps a static, structurally comparable decoration.
  const OpticalRasterDecoration(this.delegate, {this.rasterScale = 1});

  /// Original vector decoration used for rasterization and fallback.
  final Decoration delegate;

  /// Uniform display scale applied only to the bitmap dimensions.
  final double rasterScale;

  /// Selects the appropriate raster scale without changing the vector geometry.
  OpticalRasterDecoration atScale(double scale) => scale == rasterScale
      ? this
      : OpticalRasterDecoration(delegate, rasterScale: scale);

  static int _requests = 0;
  static int _builds = 0;
  static int _completed = 0;
  static int _failures = 0;
  static int _bytes = 0;

  /// Process-lifetime activity counters; bytes are cumulative, not resident.
  static ({int requests, int builds, int completed, int failures, int bytes})
  get stats => (
    requests: _requests,
    builds: _builds,
    completed: _completed,
    failures: _failures,
    bytes: _bytes,
  );

  @override
  EdgeInsetsGeometry get padding => delegate.padding;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _OpticalRasterPainter(delegate, rasterScale, onChanged);

  @override
  bool operator ==(Object other) =>
      other is OpticalRasterDecoration &&
      delegate == other.delegate &&
      rasterScale == other.rasterScale;

  @override
  int get hashCode =>
      Object.hash(OpticalRasterDecoration, delegate, rasterScale);
}

// Configuration includes logical size, device pixel ratio, bundle, locale,
// text direction and platform. The decoration has structural equality.
typedef _RasterKey = ({
  Decoration decoration,
  ImageConfiguration configuration,
  int width,
  int height,
});

_RasterKey? _key(
  Decoration decoration,
  ImageConfiguration configuration,
  double rasterScale,
) {
  final size = configuration.size;
  final dpr = configuration.devicePixelRatio ?? 1.0;
  if (size == null || size.isEmpty || !size.isFinite || dpr <= 0) {
    return null;
  }
  final w = size.width * dpr * rasterScale;
  final h = size.height * dpr * rasterScale;
  // Avoid allocating large offscreen render targets. Keep the vector fallback
  // for oversized panels rather than silently lowering their resolution.
  if (!w.isFinite || !h.isFinite || w <= 0 || h <= 0 || w > 2048 || h > 2048) {
    return null;
  }
  final width = w.ceil();
  final height = h.ceil();
  if (width * height > 1024 * 1024) return null; // 4 MiB RGBA per layer.
  return (
    decoration: decoration,
    configuration: configuration,
    width: width,
    height: height,
  );
}

class _OpticalRasterProvider extends ImageProvider<_RasterKey> {
  const _OpticalRasterProvider(this.key);

  final _RasterKey key;

  @override
  Future<_RasterKey> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(key);

  @override
  ImageStreamCompleter loadImage(_RasterKey key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(_render(key));

  // Render the original decoration, including its rounded mask and border,
  // at device resolution. The existing grain must be decoded before recording.
  Future<ImageInfo> _render(_RasterKey key) async {
    OpticalRasterDecoration._builds++;
    ImageStream? textureStream;
    ImageStreamListener? textureListener;
    BoxPainter? painter;
    ui.Picture? picture;
    try {
      final decoration = key.decoration;
      final texture = decoration is BoxDecoration ? decoration.image : null;
      if (texture != null) {
        final ready = Completer<void>();
        textureStream = texture.image.resolve(key.configuration);
        textureListener = ImageStreamListener(
          (image, synchronousCall) {
            image.dispose();
            if (!ready.isCompleted) ready.complete();
          },
          onError: (error, stackTrace) {
            if (!ready.isCompleted) ready.completeError(error, stackTrace);
          },
        );
        // Keep the texture stream live while the original BoxPainter resolves
        // the same image. Its listener can then receive the decoded image
        // synchronously during display-list recording.
        textureStream.addListener(textureListener);
        await ready.future;
      }

      final size = key.configuration.size!;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.scale(key.width / size.width, key.height / size.height);
      try {
        painter = decoration.createBoxPainter(() {});
        painter.paint(canvas, Offset.zero, key.configuration);
      } catch (_) {
        recorder.endRecording().dispose();
        rethrow;
      }
      final recorded = recorder.endRecording();
      picture = recorded;
      final image = await recorded.toImage(key.width, key.height);
      OpticalRasterDecoration._completed++;
      OpticalRasterDecoration._bytes += key.width * key.height * 4;
      return ImageInfo(
        image: image,
        scale: key.configuration.devicePixelRatio ?? 1.0,
      );
    } catch (_) {
      OpticalRasterDecoration._failures++;
      rethrow;
    } finally {
      painter?.dispose();
      picture?.dispose();
      if (textureListener != null) {
        textureStream?.removeListener(textureListener);
      }
    }
  }
}

class _OpticalRasterPainter extends BoxPainter {
  _OpticalRasterPainter(this.delegate, this.rasterScale, super.onChanged);

  final Decoration delegate;
  final double rasterScale;
  _RasterKey? _currentKey;
  ImageStream? _stream;
  ImageStreamListener? _listener;
  ImageInfo? _image;
  BoxPainter? _fallback;

  // Removing our listener does not cancel another painter's shared request.
  // ImageInfo is a reference owned by this listener, not the cache's image.
  void _releaseImage() {
    final listener = _listener;
    if (listener != null) _stream?.removeListener(listener);
    _stream = null;
    _listener = null;
    _image?.dispose();
    _image = null;
  }

  void _resolve(_RasterKey? key) {
    _releaseImage();
    _currentKey = key;
    if (key == null) return;
    OpticalRasterDecoration._requests++;
    final stream = _OpticalRasterProvider(key).resolve(key.configuration);
    final listener = ImageStreamListener(
      (image, synchronousCall) {
        // A resize or disposal may supersede a pending request. Never
        // retain or display an image from the superseded configuration.
        if (_currentKey != key) {
          image.dispose();
          return;
        }
        _image?.dispose();
        _image = image;
        _fallback?.dispose();
        _fallback = null;
        if (!synchronousCall) onChanged?.call();
      },
      // Leave the current key selected after failure: repainting the same
      // configuration must not repeatedly attempt the failed rasterization.
      onError: (error, stackTrace) {},
    );
    _stream = stream;
    _listener = listener;
    stream.addListener(listener);
  }

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final key = _key(delegate, configuration, rasterScale);
    if (key != _currentKey) _resolve(key);
    final image = _image?.image;
    if (image != null) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        offset & configuration.size!,
        Paint()..filterQuality = FilterQuality.low,
      );
      return;
    }
    // The original decoration handles loading, resizing and unsupported
    // dimensions seamlessly. Never display a stale cached image.
    final fallback = _fallback ??= delegate.createBoxPainter(() {
      onChanged?.call();
    });
    fallback.paint(canvas, offset, configuration);
  }

  @override
  void dispose() {
    _currentKey = null;
    _releaseImage();
    _fallback?.dispose();
    super.dispose();
  }
}
