import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class ProcessedPhoto {
  const ProcessedPhoto({
    required this.storedPath,
    required this.extractedText,
  });

  final String storedPath;
  final String extractedText;
}

/// Handles app-private photo storage, EXIF metadata stripping, and on-device
/// ML Kit text recognition. Photos never leave the device.
class PhotoOcrService {
  PhotoOcrService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<List<ProcessedPhoto>> captureFromCamera() async {
    final file = await _picker.pickImage(source: ImageSource.camera);
    if (file == null) return const [];
    return [await processAndStore(file.path)];
  }

  Future<List<ProcessedPhoto>> pickFromGallery() async {
    final files = await _picker.pickMultiImage();
    if (files.isEmpty) return const [];
    final results = <ProcessedPhoto>[];
    for (final file in files) {
      results.add(await processAndStore(file.path));
    }
    return results;
  }

  /// Strips all EXIF/location metadata by decoding & re-encoding pixel data
  /// to a clean JPEG stored in app-private storage, then runs on-device OCR.
  Future<ProcessedPhoto> processAndStore(String sourcePath) async {
    final rawBytes = await File(sourcePath).readAsBytes();
    final strippedBytes = stripExifMetadata(rawBytes);

    final docs = await getApplicationDocumentsDirectory();
    final photoDir = Directory(p.join(docs.path, 'journal_photos'));
    await photoDir.create(recursive: true);

    final destPath = p.join(photoDir.path, '${const Uuid().v4()}.jpg');
    await File(destPath).writeAsBytes(strippedBytes, flush: true);

    final extractedText = await extractTextFromFile(destPath);
    return ProcessedPhoto(storedPath: destPath, extractedText: extractedText);
  }

  /// Decodes raw image bytes and re-encodes as clean JPEG without EXIF/GPS tags.
  static List<int> stripExifMetadata(List<int> inputBytes) {
    final decoded = img.decodeImage(
      inputBytes is Uint8List ? inputBytes : Uint8List.fromList(inputBytes),
    );
    if (decoded == null) {
      throw const FormatException('Could not decode image bytes.');
    }
    decoded.exif.clear();
    return img.encodeJpg(decoded, quality: 88);
  }

  Future<String> extractTextFromFile(String filePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final input = InputImage.fromFilePath(filePath);
      final recognized = await recognizer.processImage(input);
      return recognized.text.trim();
    } catch (_) {
      return '';
    } finally {
      await recognizer.close();
    }
  }
}
