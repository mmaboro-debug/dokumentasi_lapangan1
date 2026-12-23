import 'package:dokumentasi_lapangan1/services/kamera_preview_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

/// Layar utama: galeri foto dokumentasi lapangan.
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  /// Latihan 2: id foto yang sedang terpilih.
  final Set<String> _terpilih = {};

  /// Latihan 3: pencarian dan pengurutan.
  final TextEditingController _cariController = TextEditingController();
  String _kataKunci = '';
  String _urutan = 'terbaru'; // terbaru | terlama | az | za

  bool get _modeSeleksi => _terpilih.isNotEmpty;

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  void _togglePilih(String id) {
    setState(() {
      if (_terpilih.contains(id)) {
        _terpilih.remove(id);
      } else {
        _terpilih.add(id);
      }
    });
  }

  void _batalSeleksi() {
    setState(() => _terpilih.clear());
  }

  /// Latihan 3: filter dan urutkan pada salinan daftar.
  List<FotoDokumentasi> _siapkanDaftarTampil(
    List<FotoDokumentasi> daftarAsli,
  ) {
    final hasil = daftarAsli.where((foto) {
      return _kataKunci.isEmpty ||
          foto.judul.toLowerCase().contains(_kataKunci.toLowerCase());
    }).toList();

    switch (_urutan) {
      case 'terlama':
        hasil.sort((a, b) => a.waktuAmbil.compareTo(b.waktuAmbil));
        break;
      case 'az':
        hasil.sort(
          (a, b) => a.judul.toLowerCase().compareTo(b.judul.toLowerCase()),
        );
        break;
      case 'za':
        hasil.sort(
          (a, b) => b.judul.toLowerCase().compareTo(a.judul.toLowerCase()),
        );
        break;
      case 'terbaru':
      default:
        hasil.sort((a, b) => b.waktuAmbil.compareTo(a.waktuAmbil));
        break;
    }
    return hasil;
  }

  PopupMenuButton<String> _menuUrutkan() {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.sort),
      tooltip: 'Urutkan',
      initialValue: _urutan,
      onSelected: (nilai) => setState(() => _urutan = nilai),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'terbaru', child: Text('Terbaru')),
        PopupMenuItem(value: 'terlama', child: Text('Terlama')),
        PopupMenuItem(value: 'az', child: Text('Judul A–Z')),
        PopupMenuItem(value: 'za', child: Text('Judul Z–A')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final sedangMemuat = context.watch<DokumentasiProvider>().sedangMemuat;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        leading: _modeSeleksi
            ? IconButton(
                icon: const Icon(Icons.close),
                tooltip: 'Batal seleksi',
                onPressed: _batalSeleksi,
              )
            : null,
        title: Text(
          _modeSeleksi
              ? '${_terpilih.length} dipilih'
              : 'Dokumentasi Lapangan',
        ),
        actions: [
          if (_modeSeleksi) ...[
            if (_terpilih.length == 1)
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Ubah Judul',
                onPressed: () {
                  final provider = context.read<DokumentasiProvider>();
                  final id = _terpilih.first;
                  final foto = provider.daftarFoto.firstWhere(
                    (f) => f.id == id,
                  );
                  _dialogUbahJudul(context, foto);
                },
              ),
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Hapus terpilih',
              onPressed: () => _hapusTerpilih(context),
            ),
          ] else
            _menuUrutkan(),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _cariController,
              decoration: InputDecoration(
                hintText: 'Cari judul foto...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _kataKunci.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          _cariController.clear();
                          setState(() => _kataKunci = '');
                        },
                      ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (nilai) {
                setState(() => _kataKunci = nilai.trim());
              },
            ),
          ),
          Expanded(
            child: Consumer<DokumentasiProvider>(
              builder: (context, provider, child) {
                if (provider.kosong) return const EmptyState();

                final tampil = _siapkanDaftarTampil(provider.daftarFoto);
                if (tampil.isEmpty) {
                  return const Center(
                    child: Text('Foto tidak ditemukan.'),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: tampil.length,
                  itemBuilder: (context, indeks) {
                    final foto = tampil[indeks];
                    return _itemGaleri(context, provider, foto);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: _modeSeleksi
          ? null
          : FloatingActionButton(
              onPressed: sedangMemuat
                  ? null
                  : () => _tampilkanPilihanSumber(context),
              tooltip: 'Tambah foto',
              child: sedangMemuat
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.add_a_photo),
            ),
    );
  }

  Widget _itemGaleri(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    final terpilih = _terpilih.contains(foto.id);

    return Dismissible(
      key: ValueKey(foto.id),
      direction: _modeSeleksi
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasiHapus(context, foto),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        _terpilih.remove(foto.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Foto "${foto.judul}" dihapus')),
        );
      },
      child: FotoCard(
        foto: foto,
        modeSeleksi: _modeSeleksi,
        terpilih: terpilih,
        onTap: () {
          if (_modeSeleksi) {
            _togglePilih(foto.id);
          } else {
            _bukaDetail(context, foto);
          }
        },
        onLongPress: () => _togglePilih(foto.id),
      ),
    );
  }

  void _bukaDetail(BuildContext context, FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(
          foto: foto,
          pathFoto: foto.pathFoto,
        ),
      ),
    );
  }

  Future<void> _hapusTerpilih(BuildContext context) async {
    if (_terpilih.isEmpty) return;

    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto Terpilih'),
        content: Text('Hapus ${_terpilih.length} foto yang dipilih?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin == true && context.mounted) {
      context.read<DokumentasiProvider>().hapusBanyak(Set.of(_terpilih));
      _batalSeleksi();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto terpilih berhasil dihapus')),
      );
    }
  }

  Future<bool> _konfirmasiHapus(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${foto.judul}" dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  /// Dialog Ubah Judul (Latihan 1) dengan validasi kosong.
  Future<void> _dialogUbahJudul(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final provider = context.read<DokumentasiProvider>();
    final controller = TextEditingController(text: foto.judul);
    String? pesanError;

    final judulBaru = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Ubah Judul Foto'),
              content: TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Judul',
                  hintText: 'Masukkan judul baru',
                  errorText: pesanError,
                ),
                onChanged: (_) {
                  if (pesanError != null) {
                    setStateDialog(() => pesanError = null);
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal'),
                ),
                TextButton(
                  onPressed: () {
                    final teks = controller.text.trim();
                    if (teks.isEmpty) {
                      setStateDialog(() {
                        pesanError = 'Judul tidak boleh kosong';
                      });
                      return;
                    }
                    Navigator.pop(ctx, teks);
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    Future.delayed(const Duration(milliseconds: 500), controller.dispose);

    if (judulBaru != null && judulBaru.isNotEmpty && context.mounted) {
      provider.ubahJudul(foto.id, judulBaru);
      _batalSeleksi();
    }
  }

  void _tampilkanPilihanSumber(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Kamera Langsung (Live Preview)'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const KameraPreviewScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahFoto(
    BuildContext context, {
    required bool dariKamera,
  }) async {
    final status = dariKamera
        ? await mintaIzinKamera()
        : await mintaIzinGaleri();
    if (!context.mounted) return;

    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }

    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan(context);
      return;
    }

    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan(BuildContext context) async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }
}