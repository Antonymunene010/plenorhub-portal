import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:universal_html/html.dart' as html;

bool isPngBytes(Uint8List bytes) {
  if (bytes.length < 8) return false;
  return bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47;
}

/// Optimizes image bytes if they exceed standard 2K resolution (2048px) to speed up uploads.
/// Keeps original bytes intact if dimensions are within limits and payload is small.
Future<Uint8List> compressImageBytes(
  Uint8List bytes, {
  int maxDimension = 2048,
  double quality = 0.94,
}) async {
  if (bytes.isEmpty) return bytes;

  if (kIsWeb) {
    try {
      final isPng = isPngBytes(bytes);
      final blob = html.Blob([bytes]);
      final blobUrl = html.Url.createObjectUrlFromBlob(blob);
      final img = html.ImageElement(src: blobUrl);

      final completer = Completer<void>();
      img.onLoad.listen((_) {
        if (!completer.isCompleted) completer.complete();
      });
      img.onError.listen((_) {
        if (!completer.isCompleted) completer.completeError('Failed to load image');
      });

      await completer.future.timeout(const Duration(seconds: 3));

      int width = img.naturalWidth ?? img.width ?? 0;
      int height = img.naturalHeight ?? img.height ?? 0;

      if (width <= 0 || height <= 0) {
        html.Url.revokeObjectUrl(blobUrl);
        return bytes;
      }

      // If dimensions are within 2048px and size is under 2.5MB, keep raw bytes
      if (width <= maxDimension && height <= maxDimension && bytes.length <= 2500000) {
        html.Url.revokeObjectUrl(blobUrl);
        return bytes;
      }

      // Scale proportionally preserving natural aspect ratio
      if (width > maxDimension || height > maxDimension) {
        if (width >= height) {
          height = ((height * maxDimension) / width).round();
          width = maxDimension;
        } else {
          width = ((width * maxDimension) / height).round();
          height = maxDimension;
        }
      }

      final canvas = html.CanvasElement(width: width, height: height);
      canvas.context2D.imageSmoothingEnabled = true;
      canvas.context2D.imageSmoothingQuality = 'high';
      canvas.context2D.drawImageScaled(img, 0, 0, width, height);
      html.Url.revokeObjectUrl(blobUrl);

      final mimeType = isPng ? 'image/png' : 'image/jpeg';
      final dataUrl = isPng ? canvas.toDataUrl('image/png') : canvas.toDataUrl('image/jpeg', quality);
      final commaIndex = dataUrl.indexOf(',');
      if (commaIndex != -1) {
        final base64Str = dataUrl.substring(commaIndex + 1);
        final compressed = base64Decode(base64Str);
        if (compressed.length < bytes.length) {
          return Uint8List.fromList(compressed);
        }
      }
      return bytes;
    } catch (_) {
      return bytes;
    }
  } else {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;

      int width = image.width;
      int height = image.height;
      if (width <= 0 || height <= 0) return bytes;

      if (width <= maxDimension && height <= maxDimension && bytes.length <= 2500000) {
        return bytes;
      }

      if (width > maxDimension || height > maxDimension) {
        int targetWidth;
        int targetHeight;
        if (width >= height) {
          targetHeight = ((height * maxDimension) / width).round();
          targetWidth = maxDimension;
        } else {
          targetWidth = ((width * maxDimension) / height).round();
          targetHeight = maxDimension;
        }
        final scaledCodec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: targetWidth,
          targetHeight: targetHeight,
        );
        final scaledFrame = await scaledCodec.getNextFrame();
        final byteData = await scaledFrame.image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final out = byteData.buffer.asUint8List();
          if (out.length < bytes.length) return out;
        }
      }
      return bytes;
    } catch (_) {
      return bytes;
    }
  }
}
