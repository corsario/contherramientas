import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Elige una foto de la galería o la cámara y la copia a la carpeta de la app.
class FotoServicio {
  FotoServicio._();

  static Future<String?> elegirYGuardar({
    required String carpeta,
    required ImageSource origen,
  }) async {
    final picker = ImagePicker();
    final archivo = await picker.pickImage(
      source: origen,
      maxWidth: 1600,
      imageQuality: 82,
    );
    if (archivo == null) return null;

    final base = await getApplicationDocumentsDirectory();
    final directorio = Directory(p.join(base.path, 'fotos', carpeta));
    await directorio.create(recursive: true);

    var extension = p.extension(archivo.path).toLowerCase();
    if (extension.isEmpty || extension.length > 6) extension = '.jpg';
    final destino = p.join(
      directorio.path,
      '${DateTime.now().microsecondsSinceEpoch}$extension',
    );
    await File(archivo.path).copy(destino);
    return destino;
  }
}
