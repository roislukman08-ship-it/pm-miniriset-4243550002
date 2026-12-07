// Prototipe Mini Riset: Dialog Konfirmasi vs SnackBar Urungkan (aksi hapus item)
// Cara pakai: ganti seluruh isi lib/main.dart dengan file ini. Tidak perlu paket tambahan.

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

void main() => runApp(const MiniRisetApp());

class MiniRisetApp extends StatelessWidget {
  const MiniRisetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mini Riset Hapus Item',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00695C)),
      ),
      home: const HalamanAwal(),
    );
  }
}

// ---------------------------------------------------------------------------
// Model data
// ---------------------------------------------------------------------------

enum Varian {
  dialog('A', 'Dialog konfirmasi'),
  urungkan('B', 'SnackBar Urungkan');

  const Varian(this.kode, this.nama);
  final String kode, nama;
}

/// Satu set soal: daftar nama (ada pasangan nama mirip) dan 3 nama target.
class SoalSet {
  const SoalSet({required this.daftar, required this.target});
  final List<String> daftar;
  final Set<String> target;
}

// Set 1 dipakai di tahap pertama, Set 2 di tahap kedua (tingkat kesulitan setara).
const soalSet = [
  SoalSet(
    daftar: [
      'Budi Santoso', 'Budi Santosa', 'Siti Aisyah', 'Siti Aisah',
      'Rizky Ramadhan', 'Rizki Ramadan', 'Dewi Lestari', 'Dewi Lestary',
      'Ahmad Fauzi', 'Ahmad Fauzy',
    ],
    target: {'Budi Santoso', 'Siti Aisah', 'Rizki Ramadan'},
  ),
  SoalSet(
    daftar: [
      'Andi Pratama', 'Andy Pratama', 'Nur Hasanah', 'Nur Hasana',
      'Fajar Nugroho', 'Fajar Nugraha', 'Putri Ayu', 'Putri Ayuning',
      'Hendra Wijaya', 'Hendro Wijaya',
    ],
    target: {'Andi Pratama', 'Nur Hasana', 'Fajar Nugraha'},
  ),
];

/// Data hasil satu tahap (satu varian) untuk satu responden.
class HasilTugas {
  HasilTugas(this.varian);

  final Varian varian;
  double detik = 0;
  double sus = 0;
  int salahHapus = 0; // jumlah kejadian menghapus item yang bukan target
  int salahDipulihkan = 0; // salah hapus yang dipulihkan lewat Urungkan (varian B)
  int salahAkhir = 0; // item bukan target yang masih terhapus saat selesai
  int batalDialog = 0; // dialog dibatalkan/ditutup (varian A)
  int urungkanDipakai = 0; // total tombol Urungkan ditekan (varian B)
  int targetTerhapus = 0; // target yang berhasil terhapus (0-3)
}

// ---------------------------------------------------------------------------
// Layar awal: kode responden + urutan varian
// ---------------------------------------------------------------------------

class HalamanAwal extends StatefulWidget {
  const HalamanAwal({super.key});

  @override
  State<HalamanAwal> createState() => _HalamanAwalState();
}

class _HalamanAwalState extends State<HalamanAwal> {
  final _kode = TextEditingController();
  bool _aDulu = true;

  @override
  void dispose() {
    _kode.dispose();
    super.dispose();
  }

  void _mulai() {
    final kode = _kode.text.trim();
    if (kode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi kode responden dulu (mis. R01)')),
      );
      return;
    }
    Navigator.of(context)
        .push(
      MaterialPageRoute(
        builder: (_) => AlurSesi(kode: kode, aDulu: _aDulu),
      ),
    )
        .then((_) {
      if (!mounted) return;
      // Counterbalancing: urutan berganti otomatis untuk responden berikutnya.
      setState(() => _aDulu = !_aDulu);
      _kode.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Mini Riset: Interaksi Hapus')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _kode,
              decoration: const InputDecoration(
                labelText: 'Kode responden (anonim)',
                hintText: 'R01',
                prefixIcon: Icon(Icons.badge_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Text('Urutan varian', style: teks.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('A lalu B')),
                ButtonSegment(value: false, label: Text('B lalu A')),
              ],
              selected: {_aDulu},
              onSelectionChanged: (s) => setState(() => _aDulu = s.first),
            ),
            const SizedBox(height: 8),
            const Text(
              'Urutan berganti otomatis setiap responden selesai. '
              'A = dialog konfirmasi, B = SnackBar Urungkan.',
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _mulai,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Mulai sesi'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Alur sesi: tugas 1 -> SUS 1 -> tugas 2 -> SUS 2 -> ringkasan
// ---------------------------------------------------------------------------

class AlurSesi extends StatefulWidget {
  const AlurSesi({super.key, required this.kode, required this.aDulu});

  final String kode;
  final bool aDulu;

  @override
  State<AlurSesi> createState() => _AlurSesiState();
}

class _AlurSesiState extends State<AlurSesi> {
  int _tahap = 0; // 0 tugas1, 1 sus1, 2 tugas2, 3 sus2, 4 ringkasan

  late final List<HasilTugas> _hasil = widget.aDulu
      ? [HasilTugas(Varian.dialog), HasilTugas(Varian.urungkan)]
      : [HasilTugas(Varian.urungkan), HasilTugas(Varian.dialog)];

  void _lanjut() => setState(() => _tahap++);

  @override
  Widget build(BuildContext context) {
    final i = _tahap ~/ 2; // indeks tahap/varian: 0 atau 1
    final Widget isi;
    switch (_tahap) {
      case 0:
      case 2:
        isi = HalamanTugas(
          key: ValueKey('tugas$i'),
          hasil: _hasil[i],
          soal: soalSet[i],
          onSelesai: _lanjut,
        );
      case 1:
      case 3:
        isi = HalamanSus(
          key: ValueKey('sus$i'),
          hasil: _hasil[i],
          onSelesai: _lanjut,
        );
      default:
        isi = HalamanRingkasan(
          kode: widget.kode,
          aDulu: widget.aDulu,
          hasil: _hasil,
        );
    }
    // Cegah responden menekan Back di tengah sesi.
    return PopScope(canPop: _tahap == 4, child: isi);
  }
}

// ---------------------------------------------------------------------------
// Halaman tugas: hapus 3 peserta target
// ---------------------------------------------------------------------------

class HalamanTugas extends StatefulWidget {
  const HalamanTugas({
    super.key,
    required this.hasil,
    required this.soal,
    required this.onSelesai,
  });

  final HasilTugas hasil;
  final SoalSet soal;
  final VoidCallback onSelesai;

  @override
  State<HalamanTugas> createState() => _HalamanTugasState();
}

class _HalamanTugasState extends State<HalamanTugas> {
  final _jam = Stopwatch();
  late final List<String> _daftar = List.of(widget.soal.daftar);
  final Set<String> _terhapus = {}; // item yang sedang terhapus
  bool _mulai = false;

  bool _target(String nama) => widget.soal.target.contains(nama);

  void _mulaiTugas() {
    setState(() {
      _mulai = true;
      _jam.start();
    });
  }

  void _catatHapus(String nama) {
    _daftar.remove(nama);
    _terhapus.add(nama);
    if (!_target(nama)) widget.hasil.salahHapus++;
  }

  // ----- Varian A: dialog konfirmasi -----
  Future<bool> _konfirmasi(String nama) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus peserta?'),
        content: Text(nama),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) {
      widget.hasil.batalDialog++; // ditutup tanpa memilih juga dihitung batal
      return false;
    }
    return true;
  }

  void _hapusDenganDialog(String nama) {
    setState(() => _catatHapus(nama));
  }

  // ----- Varian B: hapus langsung + SnackBar Urungkan -----
  void _hapusDenganUrungkan(String nama) {
    final indeks = _daftar.indexOf(nama);
    setState(() => _catatHapus(nama));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$nama dihapus'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () {
              setState(() {
                _daftar.insert(indeks.clamp(0, _daftar.length), nama);
                _terhapus.remove(nama);
              });
              widget.hasil.urungkanDipakai++;
              if (!_target(nama)) widget.hasil.salahDipulihkan++;
            },
          ),
        ),
      );
  }

  void _selesai() {
    _jam.stop();
    ScaffoldMessenger.of(context).clearSnackBars();
    final h = widget.hasil;
    h.detik = _jam.elapsedMilliseconds / 1000;
    h.salahAkhir = _terhapus.where((n) => !_target(n)).length;
    h.targetTerhapus = _terhapus.where(_target).length;
    widget.onSelesai();
  }

  @override
  Widget build(BuildContext context) {
    final varian = widget.hasil.varian;
    final warna = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tugas Hapus Peserta')),
      body: SafeArea(
        child: Column(
          children: [
            Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hapus 3 peserta berikut:'),
                    const SizedBox(height: 8),
                    for (final n in widget.soal.target)
                      Text('• $n',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text(
                      'Geser nama ke kiri untuk menghapus. '
                      'Tekan "Selesai" bila sudah.',
                    ),
                  ],
                ),
              ),
            ),
            if (!_mulai)
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: _mulaiTugas,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Mulai'),
                ),
              )
            else ...[
              Expanded(
                child: ListView.builder(
                  itemCount: _daftar.length,
                  itemBuilder: (context, i) {
                    final nama = _daftar[i];
                    return Dismissible(
                      key: ValueKey(nama),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        color: warna.errorContainer,
                        child: const Icon(Icons.delete_outline),
                      ),
                      confirmDismiss: varian == Varian.dialog
                          ? (_) => _konfirmasi(nama)
                          : null,
                      onDismissed: (_) => varian == Varian.dialog
                          ? _hapusDenganDialog(nama)
                          : _hapusDenganUrungkan(nama),
                      child: ListTile(
                        leading: CircleAvatar(child: Text(nama[0])),
                        title: Text(nama),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _selesai,
                    child: const Text('Selesai'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kuesioner SUS (10 pernyataan, skala 1-5)
// ---------------------------------------------------------------------------

const pernyataanSus = [
  'Saya pikir saya akan sering menggunakan sistem ini.',
  'Saya merasa sistem ini terlalu rumit tanpa perlu.',
  'Saya pikir sistem ini mudah digunakan.',
  'Saya pikir saya membutuhkan bantuan orang teknis untuk dapat menggunakan sistem ini.',
  'Saya merasa fungsi-fungsi dalam sistem ini terintegrasi dengan baik.',
  'Saya pikir ada terlalu banyak inkonsistensi dalam sistem ini.',
  'Saya membayangkan kebanyakan orang akan belajar menggunakan sistem ini dengan sangat cepat.',
  'Saya merasa sistem ini sangat merepotkan untuk digunakan.',
  'Saya merasa sangat percaya diri menggunakan sistem ini.',
  'Saya perlu belajar banyak hal sebelum dapat menggunakan sistem ini dengan baik.',
];

class HalamanSus extends StatefulWidget {
  const HalamanSus({super.key, required this.hasil, required this.onSelesai});

  final HasilTugas hasil;
  final VoidCallback onSelesai;

  @override
  State<HalamanSus> createState() => _HalamanSusState();
}

class _HalamanSusState extends State<HalamanSus> {
  final List<int?> _jawab = List.filled(pernyataanSus.length, null);

  bool get _lengkap => _jawab.every((j) => j != null);

  /// Skor SUS: item ganjil (indeks genap) = skor-1, item genap = 5-skor, jumlah x 2,5.
  double _hitungSus() {
    var total = 0;
    for (var i = 0; i < _jawab.length; i++) {
      final j = _jawab[i]!;
      total += i.isEven ? j - 1 : 5 - j;
    }
    return total * 2.5;
  }

  void _lanjut() {
    widget.hasil.sus = _hitungSus();
    widget.onSelesai();
  }

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Kuesioner Kenyamanan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Nilai tiap pernyataan untuk cara menghapus yang baru Anda coba.\n'
              '1 = sangat tidak setuju, 5 = sangat setuju.',
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < pernyataanSus.length; i++) ...[
              Text('${i + 1}. ${pernyataanSus[i]}', style: teks.bodyMedium),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: [
                  for (final n in [1, 2, 3, 4, 5])
                    ButtonSegment(value: n, label: Text('$n')),
                ],
                selected: {if (_jawab[i] != null) _jawab[i]!},
                emptySelectionAllowed: true,
                showSelectedIcon: false,
                onSelectionChanged: (s) =>
                    setState(() => _jawab[i] = s.isEmpty ? null : s.first),
              ),
              const SizedBox(height: 16),
            ],
            FilledButton(
              onPressed: _lengkap ? _lanjut : null,
              child: const Text('Lanjut'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ringkasan + ekspor CSV
// ---------------------------------------------------------------------------

class HalamanRingkasan extends StatelessWidget {
  const HalamanRingkasan({
    super.key,
    required this.kode,
    required this.aDulu,
    required this.hasil,
  });

  final String kode;
  final bool aDulu;
  final List<HasilTugas> hasil;

  String get _csv {
    final b = StringBuffer(
      'kode,urutan,tahap,varian,detik,salah_hapus,salah_dipulihkan,'
      'salah_akhir,batal_dialog,urungkan_dipakai,target_terhapus,sus\n',
    );
    for (var i = 0; i < hasil.length; i++) {
      final h = hasil[i];
      b.writeln([
        kode,
        aDulu ? 'A-B' : 'B-A',
        i + 1,
        h.varian.kode,
        h.detik.toStringAsFixed(1),
        h.salahHapus,
        h.salahDipulihkan,
        h.salahAkhir,
        h.batalDialog,
        h.urungkanDipakai,
        h.targetTerhapus,
        h.sus.toStringAsFixed(1),
      ].join(','));
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Ringkasan $kode'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final h in hasil)
              Card(
                child: ListTile(
                  title: Text('Varian ${h.varian.kode}: ${h.varian.nama}'),
                  subtitle: Text(
                    'Waktu ${h.detik.toStringAsFixed(1)} dtk · '
                    'salah hapus ${h.salahHapus} · '
                    'dipulihkan ${h.salahDipulihkan} · '
                    'salah akhir ${h.salahAkhir}\n'
                    'batal dialog ${h.batalDialog} · '
                    'urungkan ${h.urungkanDipakai} · '
                    'SUS ${h.sus.toStringAsFixed(1)}',
                  ),
                  isThreeLine: true,
                ),
              ),
            const SizedBox(height: 8),
            const Text('Data CSV (salin lalu tempel ke spreadsheet):'),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SelectableText(
                _csv,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: _csv));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('CSV disalin')),
                );
              },
              icon: const Icon(Icons.copy),
              label: const Text('Salin CSV'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Responden baru'),
            ),
          ],
        ),
      ),
    );
  }
}