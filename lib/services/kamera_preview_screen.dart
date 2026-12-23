import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

/// Latihan 4: halaman pratinjau kamera langsung (live preview).
class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _sedangMenyiapkan = true;
  bool _memprosesFoto = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _siapkanKamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _siapkanKamera() async {
    setState(() {
      _sedangMenyiapkan = true;
      _pesanError = null;
    });

    final status = await mintaIzinKamera();
    if (!mounted) return;

    if (status == StatusIzin.ditolakPermanen) {
      setState(() {
        _sedangMenyiapkan = false;
        _pesanError =
            'Izin kamera ditolak permanen. Buka Pengaturan aplikasi untuk mengaktifkan izin kamera.';
      });
      return;
    }

    if (status == StatusIzin.ditolak) {
      setState(() {
        _sedangMenyiapkan = false;
        _pesanError = 'Izin kamera ditolak. Aplikasi memerlukan izin kamera untuk pratinjau langsung.';
      });
      return;
    }

    try {
      final daftarKamera = await availableCameras();
      if (daftarKamera.isEmpty) {
        setState(() {
          _sedangMenyiapkan = false;
          _pesanError = 'Tidak ada kamera yang tersedia pada perangkat ini.';
        });
        return;
      }

      // Pilih kamera belakang bila tersedia.
      final kameraBelakang = daftarKamera.firstWhere(
        (kamera) => kamera.lensDirection == CameraLensDirection.back,
        orElse: () => daftarKamera.first,
      );

      final controller = CameraController(
        kameraBelakang,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _sedangMenyiapkan = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sedangMenyiapkan = false;
        _pesanError = 'Gagal membuka kamera: $e';
      });
    }
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (_memprosesFoto) return;

    setState(() => _memprosesFoto = true);

    try {
      final XFile hasil = await controller.takePicture();
      if (!mounted) return;

      context
          .read<DokumentasiProvider>()
          .tambahFoto(FotoDokumentasi.dariPath(hasil.path));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto dari kamera langsung ditambahkan')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    } finally {
      if (mounted) setState(() => _memprosesFoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kamera Langsung'),
      ),
      body: _bangunBody(),
      floatingActionButton: _controller != null && !_memprosesFoto
          ? FloatingActionButton(
              onPressed: _ambilFoto,
              tooltip: 'Ambil foto',
              child: const Icon(Icons.camera_alt),
            )
          : null,
    );
  }

  Widget _bangunBody() {
    if (_sedangMenyiapkan) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Menyiapkan kamera...'),
          ],
        ),
      );
    }

    if (_pesanError != null) {
      final permanen = _pesanError!.contains('permanen');
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.no_photography, size: 64),
              const SizedBox(height: 12),
              Text(
                _pesanError!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (permanen)
                ElevatedButton(
                  onPressed: bukaPengaturanAplikasi,
                  child: const Text('Buka Pengaturan'),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _siapkanKamera,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const Center(child: Text('Kamera belum siap.'));
    }

    return Center(
      child: CameraPreview(controller),
    );
  }
}