import 'package:image_picker/image_picker.dart';

class CameraService {
  final ImagePicker _picker = ImagePicker();

  /// Opens the camera; returns the temporary file path, or null if cancelled.
  Future<String?> takePicture() async {
    final shot = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      imageQuality: 85,
    );
    return shot?.path;
  }
}