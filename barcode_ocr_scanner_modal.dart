import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/ocr_date_parser.dart';
import '../services/preferences_service.dart';

Future<String?> scanBarcode(BuildContext context) {
  var done = false;
  return Navigator.push<String>(context, MaterialPageRoute(builder: (page) => Scaffold(
      appBar: AppBar(title: const Text('Point at the barcode')),
      body: MobileScanner(onDetect: (capture) {
        final code = capture.barcodes.firstOrNull?.rawValue;
        if (done || code == null) return;
        done = true;
        Navigator.pop(page, code);
      }))));
}

Future<String?> lookupProduct(String code) async {
  try {
    final r = await http.get(
        Uri.parse('https://world.openfoodfacts.org/api/v2/product/$code.json'),
        headers: {'User-Agent': 'ExpiryRadar/1.0'}).timeout(const Duration(seconds: 4));
    final name = jsonDecode(r.body)['product']?['product_name'] as String?;
    return (name?.isEmpty ?? true) ? null : name;
  } catch (_) {
    return null;
  }
}

Future<List<DateTime>> readExpiryDates() async {
  final shot = await ImagePicker().pickImage(source: ImageSource.camera);
  if (shot == null) return [];
  final ocr = TextRecognizer();
  try {
    final result = await ocr.processImage(InputImage.fromFilePath(shot.path));
    return parseDates(result.text, dmy: Prefs.dmy);
  } finally {
    await ocr.close();
  }
}
