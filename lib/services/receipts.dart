import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

Future<String?> captureReceipt(ImageSource source) async {
  final shot = await ImagePicker().pickImage(source: source, imageQuality: 80);
  if (shot == null) return null;
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/receipts');
  await dir.create(recursive: true);
  return (await File(shot.path).copy('${dir.path}/${const Uuid().v4()}.jpg')).path;
}
