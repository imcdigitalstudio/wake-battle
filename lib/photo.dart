import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;

/// One photo in the editor: the original picture, the cutout mask from the server,
/// and the person's Erase / Restore touch-ups.
class Item {
  Item(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
  ui.Image? original;
  ui.Image? mask;
  Rect box = const Rect.fromLTWH(0, 0, 1, 1); // the product's bounds, 0..1 of the photo
  final List<Stroke> strokes = [];
  String? error;
  bool busy = false;
  bool sample = false;
  bool get ready => original != null && mask != null && error == null;
}

enum Brush { erase, restore }

/// A brush stroke in photo space (0..1). The radius is a share of the photo's width.
class Stroke {
  Stroke(this.brush, this.radius);
  final Brush brush;
  final double radius;
  final List<Offset> points = [];
}

Future<ui.Image> decodeImage(Uint8List bytes, {int? maxSide}) async {
  final buf = await ui.ImmutableBuffer.fromUint8List(bytes);
  final desc = await ui.ImageDescriptor.encoded(buf);
  int? tw, th;
  if (maxSide != null && (desc.width > maxSide || desc.height > maxSide)) {
    if (desc.width >= desc.height) {
      tw = maxSide;
    } else {
      th = maxSide;
    }
  }
  final codec = await desc.instantiateCodec(targetWidth: tw, targetHeight: th);
  return (await codec.getNextFrame()).image;
}

/// The photo as the server wants it: JPEG, at most 1536 px, as a data URL (runs off the main thread).
Future<String> uploadData(Uint8List bytes) => compute(_upload, bytes);

String _upload(Uint8List bytes) {
  var im = img.decodeImage(bytes);
  if (im == null) throw const FormatException('That file is not a photo we can read.');
  im = img.bakeOrientation(im);
  final side = im.width > im.height ? im.width : im.height;
  if (side > 1536) {
    im = im.width >= im.height ? img.copyResize(im, width: 1536, interpolation: img.Interpolation.average) : img.copyResize(im, height: 1536, interpolation: img.Interpolation.average);
  }
  if (im.hasAlpha) {
    final flat = img.Image(width: im.width, height: im.height)..clear(img.ColorRgb8(255, 255, 255));
    img.compositeImage(flat, im);
    im = flat;
  }
  return 'data:image/jpeg;base64,${base64Encode(img.encodeJpg(im, quality: 90))}';
}

class MaskResult {
  MaskResult(this.rgba, this.width, this.height, this.box);
  final Uint8List rgba;
  final int width, height;
  final Rect box;
}

/// Cleans the cutout's edges like the website does (drops the faint halo) and finds the product's bounds.
Future<MaskResult> cleanMask(Uint8List png) => compute(_cleanMask, png);

MaskResult _cleanMask(Uint8List png) {
  final im0 = img.decodePng(png) ?? img.decodeImage(png);
  if (im0 == null) throw const FormatException('Unexpected answer from the cutout service.');
  final im = im0.numChannels == 4 && im0.bitsPerChannel == 8 ? im0 : im0.convert(numChannels: 4, format: img.Format.uint8);
  final w = im.width, h = im.height;
  final src = im.getBytes(order: img.ChannelOrder.rgba);
  final out = Uint8List(w * h * 4);
  var x0 = w, y0 = h, x1 = -1, y1 = -1;
  for (var y = 0, i = 0; y < h; y++) {
    for (var x = 0; x < w; x++, i += 4) {
      var a = ((src[i + 3] - 8) * 255) ~/ 247;
      if (a < 0) a = 0;
      if (a > 255) a = 255;
      out[i] = 255;
      out[i + 1] = 255;
      out[i + 2] = 255;
      out[i + 3] = a;
      if (a > 24) {
        if (x < x0) x0 = x;
        if (x > x1) x1 = x;
        if (y < y0) y0 = y;
        if (y > y1) y1 = y;
      }
    }
  }
  if (x1 < x0) return MaskResult(out, w, h, Rect.zero);
  return MaskResult(out, w, h, Rect.fromLTRB(x0 / w, y0 / h, (x1 + 1) / w, (y1 + 1) / h));
}

Future<ui.Image> imageFromRgba(Uint8List rgba, int w, int h) {
  final c = Completer<ui.Image>();
  ui.decodeImageFromPixels(rgba, w, h, ui.PixelFormat.rgba8888, c.complete);
  return c.future;
}

/// Encodes a finished picture. JPG has no see-through parts, so a clear background becomes white.
Future<Uint8List> encodeJpg(Uint8List rgba, int w, int h) => compute(_jpg, (rgba, w, h));

Uint8List _jpg((Uint8List, int, int) a) {
  final (rgba, w, h) = a;
  final im = img.Image.fromBytes(width: w, height: h, bytes: rgba.buffer, numChannels: 4, order: img.ChannelOrder.rgba);
  final flat = img.Image(width: w, height: h)..clear(img.ColorRgb8(255, 255, 255));
  img.compositeImage(flat, im);
  return img.encodeJpg(flat, quality: 92);
}
