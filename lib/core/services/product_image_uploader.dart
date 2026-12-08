import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:image_picker/image_picker.dart';

abstract interface class ProductImageUploader {
  Future<String?> pickAndUpload();
}

class CloudinaryProductImageUploader implements ProductImageUploader {
  final CloudinaryPublic _cloudinary;
  final ImagePicker _imagePicker;

  CloudinaryProductImageUploader({
    CloudinaryPublic? cloudinary,
    ImagePicker? imagePicker,
  }) : _cloudinary =
           cloudinary ?? CloudinaryPublic('sbh0cavx', 'aquera', cache: false),
       _imagePicker = imagePicker ?? ImagePicker();

  @override
  Future<String?> pickAndUpload() async {
    final image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (image == null) return null;

    try {
      final response = await _cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          image.path,
          folder: 'aquera/products',
          resourceType: CloudinaryResourceType.Image,
        ),
      );
      if (response.secureUrl.isEmpty) {
        throw const ProductImageUploadException(
          'Cloudinary did not return a secure image URL.',
        );
      }
      return response.secureUrl;
    } on CloudinaryException catch (error) {
      throw ProductImageUploadException(
        error.message ?? 'Cloudinary could not upload this image.',
      );
    }
  }
}

class ProductImageUploadException implements Exception {
  final String message;

  const ProductImageUploadException(this.message);

  @override
  String toString() => message;
}
