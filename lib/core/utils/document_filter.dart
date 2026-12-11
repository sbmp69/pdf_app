import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum DocumentFilterType {
  original('Original'),
  magicColor('Magic Color'),
  bwDocument('B&W'),
  grayscale('Grayscale');

  final String label;
  const DocumentFilterType(this.label);
}

class DocumentFilter {
  static Future<String> applyFilter(
    String sourcePath,
    DocumentFilterType filter,
  ) async {
    if (filter == DocumentFilterType.original) {
      return sourcePath;
    }

    final bytes = await File(sourcePath).readAsBytes();
    final filteredBytes = await compute(_processImage, {
      'bytes': bytes,
      'filterIndex': filter.index,
    });

    if (filteredBytes == null) return sourcePath;

    final tempDir = await getTemporaryDirectory();
    final outPath =
        '${tempDir.path}/filtered_${filter.name}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(outPath).writeAsBytes(filteredBytes);
    return outPath;
  }

  static Uint8List? _processImage(Map<String, dynamic> params) {
    final Uint8List bytes = params['bytes'] as Uint8List;
    final filter = DocumentFilterType.values[params['filterIndex'] as int];

    img.Image? decoded = img.decodeImage(bytes);
    if (decoded == null) return null;

    switch (filter) {
      case DocumentFilterType.original:
        return bytes;
      case DocumentFilterType.magicColor:
        decoded = img.adjustColor(
          decoded,
          contrast: 1.35,
          brightness: 1.08,
          saturation: 1.15,
        );
        break;
      case DocumentFilterType.bwDocument:
        decoded = img.grayscale(decoded);
        decoded = img.adjustColor(
          decoded,
          contrast: 1.6,
          brightness: 1.1,
        );
        break;
      case DocumentFilterType.grayscale:
        decoded = img.grayscale(decoded);
        decoded = img.adjustColor(decoded, contrast: 1.15);
        break;
    }

    return Uint8List.fromList(img.encodeJpg(decoded, quality: 90));
  }
}
