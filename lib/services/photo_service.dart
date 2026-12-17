import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Takes the proof-of-delivery photo. An interface so tests can use a fake.
abstract class PhotoService {
  /// Returns the path of the saved photo, or null if the courier cancelled.
  Future<String?> takePhoto(int orderId);
}

class CameraPhotoService implements PhotoService {
  final _picker = ImagePicker();

  @override
  Future<String?> takePhoto(int orderId) async {
    final shot = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1280,
      imageQuality: 70,
    );
    if (shot == null) return null;
    // The picker writes into the cache folder, which Android may clear:
    // copy the photo into the app's documents folder to keep it.
    final dir = await getApplicationDocumentsDirectory();
    final target = p.join(
      dir.path,
      'delivery_${orderId}_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await File(shot.path).copy(target);
    return target;
  }
}
