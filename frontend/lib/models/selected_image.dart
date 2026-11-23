import 'dart:typed_data';

class SelectedImage {
  const SelectedImage({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  String? get extension {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? null : name.substring(dot + 1);
  }
}
