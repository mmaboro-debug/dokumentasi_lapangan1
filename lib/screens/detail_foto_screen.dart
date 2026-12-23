import 'dart:io';
import 'package:flutter/material.dart';

import '../models/foto_dokumentasi.dart';

/// Halaman detail foto dokumentasi.
/// Memuat fitur pinch-zoom dan overlay watermark (Latihan 5).
class DetailFotoScreen extends StatefulWidget {
  const DetailFotoScreen({
    super.key,
    required this.foto,
    this.pathFoto,
  });

  final FotoDokumentasi foto;
  final String? pathFoto;

  @override
  State<DetailFotoScreen> createState() => _DetailFotoScreenState();
}

class _DetailFotoScreenState extends State<DetailFotoScreen> {
  final TransformationController _controller = TransformationController();
  bool _sudahDiperbesar = false;

  /// Latihan 5: status tampil/sembunyi overlay teks.
  bool _tampilOverlay = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _alihZoom() {
    setState(() {
      _sudahDiperbesar = !_sudahDiperbesar;
      _controller.value = _sudahDiperbesar
          ? Matrix4.diagonal3Values(2.5, 2.5, 1.0)
          : Matrix4.identity();
    });
  }

  void _toggleOverlay() {
    setState(() {
      _tampilOverlay = !_tampilOverlay;
    });
  }

  String _formatWaktu(DateTime waktu) {
    String dua(int nilai) => nilai.toString().padLeft(2, '0');
    return '${dua(waktu.day)}-${dua(waktu.month)}-${waktu.year} '
        '${dua(waktu.hour)}:${dua(waktu.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final foto = widget.foto;
    final pathFoto = widget.pathFoto ?? foto.pathFoto;

    return Scaffold(
      appBar: AppBar(
        title: Text(foto.judul),
        actions: [
          IconButton(
            tooltip: _tampilOverlay
                ? 'Sembunyikan keterangan'
                : 'Tampilkan keterangan',
            icon: Icon(
              _tampilOverlay
                  ? Icons.closed_caption
                  : Icons.closed_caption_off,
            ),
            onPressed: _toggleOverlay,
          ),
          IconButton(
            tooltip: _sudahDiperbesar ? 'Perkecil' : 'Perbesar',
            icon: Icon(
              _sudahDiperbesar ? Icons.zoom_out : Icons.zoom_in,
            ),
            onPressed: _alihZoom,
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Foto dengan InteractiveViewer (pinch-to-zoom)
          InteractiveViewer(
            transformationController: _controller,
            minScale: 1.0,
            maxScale: 4.0,
            child: Center(
              child: Image.file(
                File(pathFoto),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(Icons.broken_image, size: 64),
                  );
                },
              ),
            ),
          ),

          // Latihan 5: Overlay judul + waktu di bagian bawah foto
          if (_tampilOverlay)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(
                color: Colors.black54, // latar semi-transparan agar kontras
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      foto.judul,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Diambil: ${_formatWaktu(foto.waktuAmbil)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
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