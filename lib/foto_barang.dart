import 'dart:convert';

import 'package:flutter/material.dart';

class FotoBarang extends StatelessWidget {
  final String? image;

  const FotoBarang({super.key, required this.image});

  Widget _placeholder() {
    return const Center(
      child: Icon(Icons.image_outlined, size: 40, color: Colors.black38),
    );
  }

  @override
  Widget build(BuildContext context) {
    final foto = image;

    if (foto == null || foto.isEmpty) {
      return _placeholder();
    }

    // Menampilkan foto lama berupa URL
    if (foto.startsWith('https://') || foto.startsWith('http://')) {
      return Image.network(
        foto,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, error, stackTrace) {
          return _placeholder();
        },
      );
    }

    // Menampilkan foto hasil kamera
    try {
      return Image.memory(
        base64Decode(foto),
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, error, stackTrace) {
          return _placeholder();
        },
      );
    } catch (e) {
      return _placeholder();
    }
  }
}
