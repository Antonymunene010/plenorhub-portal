import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:universal_html/html.dart' as html;
import '../../theme/merchant_theme.dart';

/// Interactive modal dialog allowing merchants to rescale, reposition, and trim white/empty margins from store logos.
class LogoRescaleDialog extends StatefulWidget {
  final Uint8List? initialImageBytes;
  final String? initialImageUrl;
  final String? title;
  final String? subtitle;

  const LogoRescaleDialog({
    super.key,
    this.initialImageBytes,
    this.initialImageUrl,
    this.title,
    this.subtitle,
  });

  static Future<Uint8List?> show(
    BuildContext context, {
    Uint8List? imageBytes,
    String? imageUrl,
    String? title,
    String? subtitle,
  }) {
    return showDialog<Uint8List>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => LogoRescaleDialog(
        initialImageBytes: imageBytes,
        initialImageUrl: imageUrl,
        title: title,
        subtitle: subtitle,
      ),
    );
  }

  @override
  State<LogoRescaleDialog> createState() => _LogoRescaleDialogState();
}

class _LogoRescaleDialogState extends State<LogoRescaleDialog> {
  ui.Image? _uiImage;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  double _scale = 1.0;
  double _offsetX = 0.0;
  double _offsetY = 0.0;
  BoxFit _fit = BoxFit.cover;

  static const double _previewSize = 220.0;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      Uint8List? bytes = widget.initialImageBytes;

      if (bytes == null && widget.initialImageUrl != null) {
        final response = await http.get(Uri.parse(widget.initialImageUrl!));
        if (response.statusCode == 200) {
          bytes = response.bodyBytes;
        } else {
          throw Exception('Failed to download logo image');
        }
      }

      if (bytes == null || bytes.isEmpty) {
        throw Exception('No image provided');
      }

      final image = await _decodeImage(bytes);
      if (mounted) {
        setState(() {
          _uiImage = image;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<ui.Image> _decodeImage(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  Future<void> _pickNewFile() async {
    final input = html.FileUploadInputElement()..accept = 'image/*';
    input.click();

    await input.onChange.first;
    if (input.files?.isEmpty ?? true) return;

    final file = input.files!.first;
    final reader = html.FileReader();
    reader.readAsArrayBuffer(file);
    await reader.onLoadEnd.first;

    final bytes = reader.result as Uint8List?;
    if (bytes != null && mounted) {
      setState(() => _isLoading = true);
      try {
        final image = await _decodeImage(bytes);
        setState(() {
          _uiImage = image;
          _scale = 1.0;
          _offsetX = 0.0;
          _offsetY = 0.0;
          _isLoading = false;
        });
      } catch (e) {
        setState(() {
          _errorMessage = 'Failed to read selected image: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<Uint8List> _exportPng() async {
    if (_uiImage == null) throw Exception('No image loaded');

    final srcW = _uiImage!.width;
    final srcH = _uiImage!.height;
    final maxDim = srcW > srcH ? srcW : srcH;
    final outputWidth = maxDim.clamp(800, 2048);
    final outputHeight = outputWidth;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, outputWidth.toDouble(), outputHeight.toDouble()),
    );

    final ratio = outputWidth / _previewSize;
    final scaledOffsetX = _offsetX * ratio;
    final scaledOffsetY = _offsetY * ratio;

    final srcWidth = _uiImage!.width.toDouble();
    final srcHeight = _uiImage!.height.toDouble();
    final dstWidth = outputWidth.toDouble();
    final dstHeight = outputHeight.toDouble();

    final paint = Paint()
      ..filterQuality = FilterQuality.high
      ..isAntiAlias = true;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, dstWidth, dstHeight));

    double drawWidth = dstWidth;
    double drawHeight = dstHeight;

    if (_fit == BoxFit.cover) {
      final scaleFactor = (dstWidth / srcWidth) > (dstHeight / srcHeight)
          ? (dstWidth / srcWidth)
          : (dstHeight / srcHeight);
      drawWidth = srcWidth * scaleFactor;
      drawHeight = srcHeight * scaleFactor;
    } else if (_fit == BoxFit.contain) {
      final scaleFactor = (dstWidth / srcWidth) < (dstHeight / srcHeight)
          ? (dstWidth / srcWidth)
          : (dstHeight / srcHeight);
      drawWidth = srcWidth * scaleFactor;
      drawHeight = srcHeight * scaleFactor;
    }

    drawWidth *= _scale;
    drawHeight *= _scale;

    final dx = (dstWidth - drawWidth) / 2 + scaledOffsetX;
    final dy = (dstHeight - drawHeight) / 2 + scaledOffsetY;

    canvas.drawImageRect(
      _uiImage!,
      Rect.fromLTWH(0, 0, srcWidth, srcHeight),
      Rect.fromLTWH(dx, dy, drawWidth, drawHeight),
      paint,
    );

    canvas.restore();

    final picture = recorder.endRecording();
    final img = await picture.toImage(outputWidth, outputHeight);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  Future<void> _handleSave() async {
    if (_uiImage == null) return;
    setState(() => _isSaving = true);
    try {
      final bytes = await _exportPng();
      if (mounted) {
        Navigator.pop(context, bytes);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save rescaled logo: $e'),
            backgroundColor: MerchantColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      backgroundColor: isDark ? MerchantColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: MerchantColors.primaryTeal.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.aspect_ratio,
              color: MerchantColors.primaryTeal,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title ?? 'Rescale Store Logo',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                  ),
                ),
                Text(
                  widget.subtitle ?? 'Adjust scale & position to eliminate extra white or empty margin',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white60 : MerchantColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: _isLoading
            ? const SizedBox(
                height: 240,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: MerchantColors.primaryTeal),
                      SizedBox(height: 16),
                      Text('Loading logo for scaling...'),
                    ],
                  ),
                ),
              )
            : _errorMessage != null
                ? SizedBox(
                    height: 200,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 40, color: MerchantColors.error),
                          const SizedBox(height: 8),
                          Text(_errorMessage!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: _pickNewFile,
                            icon: const Icon(Icons.upload_file),
                            label: const Text('Select Image File'),
                          ),
                        ],
                      ),
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 8),
                      // Interactive Preview Frame
                      Center(
                        child: GestureDetector(
                          onPanUpdate: (details) {
                            setState(() {
                              _offsetX += details.delta.dx;
                              _offsetY += details.delta.dy;
                            });
                          },
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: _previewSize,
                                height: _previewSize,
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.black26 : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: MerchantColors.primaryTeal.withValues(alpha: 0.5),
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: CustomPainterWidget(
                                    painter: _LogoPreviewPainter(
                                      image: _uiImage!,
                                      scale: _scale,
                                      offsetX: _offsetX,
                                      offsetY: _offsetY,
                                      fit: _fit,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.open_with, size: 12, color: Colors.white),
                                      SizedBox(width: 4),
                                      Text(
                                        'Drag to Pan',
                                        style: TextStyle(fontSize: 10, color: Colors.white),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Quick Preset Chips
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ActionChip(
                            avatar: const Icon(Icons.crop_free, size: 16),
                            label: const Text('Trim White Margins'),
                            backgroundColor: MerchantColors.primaryTeal.withValues(alpha: 0.12),
                            side: BorderSide.none,
                            onPressed: () {
                              setState(() {
                                _fit = BoxFit.cover;
                                _scale = 1.25;
                                _offsetX = 0;
                                _offsetY = 0;
                              });
                            },
                          ),
                          const SizedBox(width: 8),
                          ActionChip(
                            avatar: const Icon(Icons.fit_screen, size: 16),
                            label: const Text('Reset'),
                            side: BorderSide.none,
                            onPressed: () {
                              setState(() {
                                _fit = BoxFit.cover;
                                _scale = 1.0;
                                _offsetX = 0;
                                _offsetY = 0;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Zoom Scale Slider
                      Row(
                        children: [
                          const Icon(Icons.zoom_in, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Zoom Scale: ${_scale.toStringAsFixed(2)}x',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          Expanded(
                            child: Slider(
                              value: _scale,
                              min: 1.0,
                              max: 3.0,
                              divisions: 40,
                              activeColor: MerchantColors.primaryTeal,
                              onChanged: (val) => setState(() => _scale = val),
                            ),
                          ),
                        ],
                      ),

                      // Horizontal Shift Slider
                      Row(
                        children: [
                          const Icon(Icons.swap_horiz, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Horizontal Shift',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          Expanded(
                            child: Slider(
                              value: _offsetX,
                              min: -150.0,
                              max: 150.0,
                              activeColor: MerchantColors.primaryTeal,
                              onChanged: (val) => setState(() => _offsetX = val),
                            ),
                          ),
                        ],
                      ),

                      // Vertical Shift Slider
                      Row(
                        children: [
                          const Icon(Icons.swap_vert, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Vertical Shift',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          Expanded(
                            child: Slider(
                              value: _offsetY,
                              min: -150.0,
                              max: 150.0,
                              activeColor: MerchantColors.primaryTeal,
                              onChanged: (val) => setState(() => _offsetY = val),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, null),
          style: MerchantButtonStyle.secondary(
            minimumSize: const Size(120, 44),
            borderColor: isDark ? Colors.white30 : Colors.grey.shade400,
            foregroundColor: isDark ? Colors.white70 : MerchantColors.lightTextPrimary,
          ),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: (_isLoading || _uiImage == null || _isSaving) ? null : _handleSave,
          style: MerchantButtonStyle.primary(
            minimumSize: const Size(140, 44),
            backgroundColor: MerchantColors.primaryTeal,
            foregroundColor: Colors.white,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Apply & Save'),
        ),
      ],
    );
  }
}

class CustomPainterWidget extends StatelessWidget {
  final CustomPainter painter;

  const CustomPainterWidget({super.key, required this.painter});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: painter,
      size: Size.infinite,
    );
  }
}

class _LogoPreviewPainter extends CustomPainter {
  final ui.Image image;
  final double scale;
  final double offsetX;
  final double offsetY;
  final BoxFit fit;

  _LogoPreviewPainter({
    required this.image,
    required this.scale,
    required this.offsetX,
    required this.offsetY,
    required this.fit,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final srcWidth = image.width.toDouble();
    final srcHeight = image.height.toDouble();
    final dstWidth = size.width;
    final dstHeight = size.height;

    final paint = Paint()
      ..filterQuality = FilterQuality.high
      ..isAntiAlias = true;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, dstWidth, dstHeight));

    double drawWidth = dstWidth;
    double drawHeight = dstHeight;

    if (fit == BoxFit.cover) {
      final scaleFactor = (dstWidth / srcWidth) > (dstHeight / srcHeight)
          ? (dstWidth / srcWidth)
          : (dstHeight / srcHeight);
      drawWidth = srcWidth * scaleFactor;
      drawHeight = srcHeight * scaleFactor;
    } else if (fit == BoxFit.contain) {
      final scaleFactor = (dstWidth / srcWidth) < (dstHeight / srcHeight)
          ? (dstWidth / srcWidth)
          : (dstHeight / srcHeight);
      drawWidth = srcWidth * scaleFactor;
      drawHeight = srcHeight * scaleFactor;
    }

    drawWidth *= scale;
    drawHeight *= scale;

    final dx = (dstWidth - drawWidth) / 2 + offsetX;
    final dy = (dstHeight - drawHeight) / 2 + offsetY;

    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, srcWidth, srcHeight),
      Rect.fromLTWH(dx, dy, drawWidth, drawHeight),
      paint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LogoPreviewPainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.scale != scale ||
        oldDelegate.offsetX != offsetX ||
        oldDelegate.offsetY != offsetY ||
        oldDelegate.fit != fit;
  }
}
