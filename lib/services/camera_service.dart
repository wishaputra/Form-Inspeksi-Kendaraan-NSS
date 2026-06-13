import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

class CameraService {
  static final ImagePicker _picker = ImagePicker();

  static Future<String?> takeWatermarkedPhoto(
      double lat, double lng, String address) async {
    // 1. Ambil foto dengan ukuran yang tidak terlalu besar
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1080,
      imageQuality: 80,
    );

    if (photo == null) return null;

    final File imageFile = File(photo.path);
    final Uint8List imageBytes = await imageFile.readAsBytes();

    // 2. Decode image ke memory (sekarang ukurannya sudah lebih kecil krn maxWidth 1080)
    final ui.Codec codec = await ui.instantiateImageCodec(imageBytes);
    final ui.FrameInfo frameInfo = await codec.getNextFrame();
    final ui.Image image = frameInfo.image;

    // 3. Setup Canvas untuk Watermark
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);

    // Gambar aslinya
    canvas.drawImage(image, Offset.zero, Paint());

    // Siapkan teks watermark
    final String timestamp =
        DateFormat('dd-MM-yyyy HH:mm:ss').format(DateTime.now());
    final String watermarkText =
        'Lat: $lat\nLng: $lng\nWaktu: $timestamp\nLokasi: $address';

    // Gambar background hitam transparan untuk teks
    final Paint textBgPaint = Paint()
      ..color = Colors.black.withOpacity(0.5);
    canvas.drawRect(
      Rect.fromLTWH(0, image.height.toDouble() - 120, image.width.toDouble(), 120),
      textBgPaint,
    );

    // Tulis teks menggunakan TextPainter
    final TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: watermarkText,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    );

    textPainter.layout(maxWidth: image.width.toDouble() - 20);
    textPainter.paint(
        canvas, Offset(10, image.height.toDouble() - 110));

    // 4. Selesaikan render gambar
    final ui.Picture picture = recorder.endRecording();
    final ui.Image watermarkedImage =
        await picture.toImage(image.width, image.height);
    final ByteData? byteData =
        await watermarkedImage.toByteData(format: ui.ImageByteFormat.png);
    final Uint8List pngBytes = byteData!.buffer.asUint8List();

    // 5. Kompresi gambar dengan flutter_image_compress untuk RAM rendah
    final Uint8List? compressedBytes = await FlutterImageCompress.compressWithList(
      pngBytes,
      minHeight: 1080,
      minWidth: 1080,
      quality: 70,
      format: CompressFormat.jpeg,
    );

    if (compressedBytes == null) return null;

    // 6. Simpan hasil kompresi ke file temporary
    final Directory tempDir = await getTemporaryDirectory();
    final String fileName =
        'watermarked_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final File finalFile = File('${tempDir.path}/$fileName');
    await finalFile.writeAsBytes(compressedBytes);

    return finalFile.path;
  }
}
