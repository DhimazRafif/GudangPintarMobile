import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'camera_page.dart';
import 'foto_barang.dart';
import 'model/barang_model.dart';
import 'services/barang_service.dart';

class BarangForm extends StatefulWidget {
  final String username;
  final BarangModel? barang;

  const BarangForm({super.key, required this.username, this.barang});

  @override
  State<BarangForm> createState() => _BarangFormState();
}

class _BarangFormState extends State<BarangForm> {
  static const green = Color(0xFF0E8354);

  final _formKey = GlobalKey<FormState>();

  final _service = BarangService();

  final _nama = TextEditingController();
  final _harga = TextEditingController();
  final _stok = TextEditingController();
  final _batas = TextEditingController();

  int _kategori = 1;

  String? _foto;

  bool _fotoDiubah = false;
  bool _saving = false;

  String? _error;

  bool get _edit => widget.barang != null;

  @override
  void initState() {
    super.initState();

    final barang = widget.barang;

    if (barang != null) {
      _nama.text = barang.name;
      _harga.text = barang.price.toString();
      _stok.text = barang.quantity.toString();
      _batas.text = barang.notificationThreshold.toString();

      _kategori = BarangService.kategori.containsKey(barang.categoryid)
          ? barang.categoryid
          : 3;

      _foto = barang.image;
    } else {
      _stok.text = '0';
      _batas.text = '5';
    }
  }

  Future<void> _ambilFoto() async {
    final hasil = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const CameraPage()),
    );

    if (hasil != null && mounted) {
      setState(() {
        _foto = hasil;
        _fotoDiubah = true;
      });
    }
  }

  Future<void> _simpan() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (_edit) {
        await _service.editBarang(
          docId: widget.barang!.docId!,
          nama: _nama.text,
          harga: int.parse(_harga.text),
          batas: int.parse(_batas.text),
          kategoriId: _kategori,
          username: widget.username,
          fotoDiubah: _fotoDiubah,
          image: _foto,
        );
      } else {
        await _service.tambahBarang(
          nama: _nama.text,
          harga: int.parse(_harga.text),
          stok: int.parse(_stok.text),
          batas: int.parse(_batas.text),
          kategoriId: _kategori,
          username: widget.username,
          image: _foto,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Widget _input(
    String label,
    TextEditingController controller, {
    bool angka = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        enabled: !_saving,
        keyboardType: angka ? TextInputType.number : TextInputType.text,
        inputFormatters: angka
            ? [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(12),
              ]
            : [LengthLimitingTextInputFormatter(100)],
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label wajib diisi';
          }

          if (angka && int.tryParse(value) == null) {
            return 'Masukkan angka yang valid';
          }

          return null;
        },
      ),
    );
  }

  @override
  void dispose() {
    _nama.dispose();
    _harga.dispose();
    _stok.dispose();
    _batas.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _edit ? 'Edit Barang' : 'Tambah Barang',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 120,
                    height: 120,
                    color: const Color(0xFFF3F6F5),
                    child: FotoBarang(image: _foto),
                  ),
                ),
              ),

              TextButton.icon(
                onPressed: _saving ? null : _ambilFoto,
                icon: const Icon(Icons.camera_alt_outlined),
                label: Text(_foto == null ? 'Ambil Foto' : 'Ganti Foto'),
              ),

              if (_foto != null)
                TextButton(
                  onPressed: _saving
                      ? null
                      : () {
                          setState(() {
                            _foto = null;
                            _fotoDiubah = true;
                          });
                        },
                  child: const Text(
                    'Hapus Foto',
                    style: TextStyle(color: Colors.red),
                  ),
                ),

              const SizedBox(height: 12),

              _input('Nama barang', _nama),

              _input('Harga barang (Rp)', _harga, angka: true),

              if (!_edit) _input('Stok awal', _stok, angka: true),

              _input('Batas minimum stok', _batas, angka: true),

              DropdownButtonFormField<int>(
                initialValue: _kategori,
                decoration: InputDecoration(
                  labelText: 'Kategori',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: BarangService.kategori.entries.map((item) {
                  return DropdownMenuItem<int>(
                    value: item.key,
                    child: Text(item.value),
                  );
                }).toList(),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _kategori = value);
                        }
                      },
              ),

              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),

              const SizedBox(height: 24),

              FilledButton(
                onPressed: _saving ? null : _simpan,
                style: FilledButton.styleFrom(
                  backgroundColor: green,
                  minimumSize: const Size.fromHeight(50),
                ),
                child: Text(
                  _saving
                      ? 'Menyimpan...'
                      : _edit
                      ? 'Perbarui'
                      : 'Simpan',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
