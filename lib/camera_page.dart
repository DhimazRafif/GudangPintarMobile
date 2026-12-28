import 'dart:convert';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

// Mengompres foto sebelum disimpan
String kompresFoto(Uint8List bytes) {
  final gambar = img.decodeImage(bytes);

  if (gambar == null) {
    throw Exception('Foto tidak dapat diproses.');
  }

  final asli = img.bakeOrientation(gambar);

  final kecil = asli.width > asli.height
      ? img.copyResize(asli, width: 600)
      : img.copyResize(asli, height: 600);

  for (final kualitas in [70, 55, 40, 25]) {
    final hasil = img.encodeJpg(kecil, quality: kualitas);

    if (hasil.length <= 200 * 1024) {
      return base64Encode(hasil);
    }
  }

  throw Exception('Foto terlalu besar.');
}

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> with WidgetsBindingObserver {
  CameraController? _controller;

  List<CameraDescription> _cameras = [];

  int _index = 0;
  int _request = 0;

  bool _loading = true;
  bool _mengambil = false;

  String? _error;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  Future<void> _initCamera() async {
    final request = ++_request;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final lama = _controller;
      _controller = null;

      await lama?.dispose();

      final cameras = await availableCameras();

      if (!mounted || request != _request) return;

      if (cameras.isEmpty) {
        throw Exception('Kamera tidak tersedia.');
      }

      _cameras = cameras;
      _index = _index % cameras.length;

      final controller = CameraController(
        cameras[_index],
        ResolutionPreset.medium,
        enableAudio: false,
      );

      _controller = controller;

      await controller.initialize();

      if (!mounted || request != _request) return;

      setState(() {
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;

      setState(() {
        _loading = false;
        _error = 'Kamera gagal dibuka. Periksa izin kamera.\n$e';
      });
    }
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;

    if (_mengambil || controller == null || !controller.value.isInitialized) {
      return;
    }

    setState(() {
      _mengambil = true;
    });

    try {
      final foto = await controller.takePicture();

      final bytes = await foto.readAsBytes();

      final hasil = await compute(kompresFoto, bytes);

      if (!mounted) return;

      Navigator.pop(context, hasil);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _mengambil = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _gantiKamera() async {
    if (_cameras.length < 2 || _loading || _mengambil) {
      return;
    }

    final arah = _cameras[_index].lensDirection;

    final indexBaru = _cameras.indexWhere(
      (camera) => camera.lensDirection != arah,
    );

    if (indexBaru < 0) return;

    _index = indexBaru;

    await _initCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      if (_loading) return;

      _request++;

      final controller = _controller;
      _controller = null;

      controller?.dispose();

      if (mounted) {
        setState(() => _loading = true);
      }
    } else if (state == AppLifecycleState.resumed && _controller == null) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    _request++;

    WidgetsBinding.instance.removeObserver(this);

    _controller?.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Foto Barang'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                    TextButton(
                      onPressed: _initCamera,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(child: Center(child: CameraPreview(_controller!))),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        const SizedBox(width: 48),
                        IconButton(
                          onPressed: _mengambil ? null : _ambilFoto,
                          icon: _mengambil
                              ? const CircularProgressIndicator()
                              : const Icon(
                                  Icons.camera,
                                  color: Colors.white,
                                  size: 70,
                                ),
                        ),
                        IconButton(
                          onPressed: _gantiKamera,
                          icon: const Icon(
                            Icons.flip_camera_android,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
