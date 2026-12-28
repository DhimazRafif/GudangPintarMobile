import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'model/supplier_model.dart';
import 'services/firestore_service.dart';

const Color _primaryGreen = Color(0xFF0E8354);

class SupplierPage extends StatefulWidget {
  final bool isAdmin;
  final String searchQuery;

  const SupplierPage({
    super.key,
    required this.isAdmin,
    required this.searchQuery,
  });

  @override
  State<SupplierPage> createState() => _SupplierPageState();
}

class _SupplierPageState extends State<SupplierPage> {
  final FirestoreService _service = FirestoreService();
  final _addFormKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  late final Stream<QuerySnapshot> _suppliersStream = _service
      .getSuppliersStream();
  List<SupplierModel> _suppliers = [];
  bool _isAdding = false;

  @override
  void dispose() {
    _namaController.dispose();
    super.dispose();
  }

  void _showMessage(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? Colors.red : _primaryGreen,
      ),
    );
  }

  Future<void> _handleAddSupplier() async {
    if (!widget.isAdmin || _isAdding) return;
    if (!_addFormKey.currentState!.validate()) return;

    setState(() => _isAdding = true);

    try {
      final nama = _namaController.text.trim();
      final kode = SupplierModel.generateNextCode(_suppliers);
      final newSupplier = SupplierModel(docId: '', kode: kode, nama: nama);

      await _service.addSupplier(newSupplier.toMap());
      if (!mounted) return;

      _namaController.clear();
      FocusScope.of(context).unfocus();
      _showMessage('Pemasok "$nama" ($kode) ditambahkan.');
    } catch (e) {
      if (mounted) _showMessage('Gagal menambah pemasok: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  Future<void> _openEditDialog(SupplierModel supplier) async {
    if (!widget.isAdmin) return;

    final updatedName = await showDialog<String>(
      context: context,
      builder: (context) =>
          _SupplierEditDialog(supplier: supplier, suppliers: _suppliers),
    );
    if (updatedName == null || !mounted) return;

    try {
      await _service.updateSupplier(supplier.docId, {
        'kode': supplier.kode,
        'nama': updatedName,
      });
      if (mounted) _showMessage('Pemasok diperbarui.');
    } catch (e) {
      if (mounted) _showMessage('Gagal memperbarui pemasok: $e', isError: true);
    }
  }

  Future<void> _confirmDelete(SupplierModel supplier) async {
    if (!widget.isAdmin) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Hapus pemasok?'),
        content: Text(
          'Pemasok "${supplier.nama}" (${supplier.kode}) akan dihapus dari daftar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _service.deleteSupplier(supplier.docId);
      if (mounted) _showMessage('Pemasok dihapus.');
    } catch (e) {
      if (mounted) _showMessage('Gagal menghapus pemasok: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _suppliersStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Gagal memuat data pemasok: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: _primaryGreen),
          );
        }

        _suppliers =
            snapshot.data!.docs
                .map(
                  (doc) => SupplierModel.fromFirestore(
                    doc.data() as Map<String, dynamic>,
                    doc.id,
                  ),
                )
                .toList()
              ..sort(
                (a, b) => a.kode.toLowerCase().compareTo(b.kode.toLowerCase()),
              );

        return _buildContent();
      },
    );
  }

  Widget _buildContent() {
    final query = widget.searchQuery.trim().toLowerCase();
    final filtered = _suppliers.where((supplier) {
      if (query.isEmpty) return true;
      return supplier.nama.toLowerCase().contains(query) ||
          supplier.kode.toLowerCase().contains(query);
    }).toList();

    final nextCode = SupplierModel.generateNextCode(_suppliers);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kelola Pemasok',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Atur daftar pemasok barang di toko.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          _buildSummaryCard(_suppliers.length),
          const SizedBox(height: 16),
          if (widget.isAdmin) ...[
            _buildAddSupplierCard(nextCode),
            const SizedBox(height: 16),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blueGrey.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.blueGrey.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: Colors.blueGrey.shade700,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Mode lihat saja. Hanya Admin yang dapat menambah, mengubah, atau menghapus pemasok.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blueGrey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Daftar Pemasok',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _primaryGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${filtered.length} pemasok',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: _cardDecoration(),
              alignment: Alignment.center,
              child: Text(
                _suppliers.isEmpty
                    ? 'Belum ada data pemasok.'
                    : 'Pemasok tidak ditemukan.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            )
          else
            ...filtered.map(_supplierCard),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(int count) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: _primaryGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_shipping,
              color: Colors.black87,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Total Pemasok',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildAddSupplierCard(String nextCode) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Form(
        key: _addFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tambah Pemasok',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _primaryGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Kode: $nextCode',
                    style: const TextStyle(
                      color: _primaryGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Nama pemasok',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _namaController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'Contoh: PT Sumber Segar',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                filled: true,
                fillColor: const Color(0xFFF3F6F5),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: _primaryGreen,
                    width: 1.5,
                  ),
                ),
              ),
              validator: (value) {
                final name = value?.trim() ?? '';
                if (name.isEmpty) return 'Nama pemasok wajib diisi';
                final exists = _suppliers.any(
                  (s) => s.nama.toLowerCase() == name.toLowerCase(),
                );
                if (exists) return 'Nama pemasok sudah ada';
                return null;
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _isAdding ? null : _handleAddSupplier,
                icon: _isAdding
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add),
                label: const Text(
                  'Tambah Pemasok',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _supplierCard(SupplierModel supplier) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _primaryGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  supplier.kode.isEmpty ? '-' : supplier.kode,
                  style: const TextStyle(
                    color: _primaryGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _primaryGreen.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Text(
                  'P',
                  style: TextStyle(
                    color: _primaryGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            supplier.nama,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Colors.black87,
            ),
          ),
          if (widget.isAdmin) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _primaryGreen,
                      side: const BorderSide(color: _primaryGreen),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => _openEditDialog(supplier),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Ubah'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => _confirmDelete(supplier),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.grey.shade200),
    );
  }
}

class _SupplierEditDialog extends StatefulWidget {
  final SupplierModel supplier;
  final List<SupplierModel> suppliers;

  const _SupplierEditDialog({required this.supplier, required this.suppliers});

  @override
  State<_SupplierEditDialog> createState() => _SupplierEditDialogState();
}

class _SupplierEditDialogState extends State<_SupplierEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _kodeController = TextEditingController(
    text: widget.supplier.kode,
  );
  late final _namaController = TextEditingController(
    text: widget.supplier.nama,
  );

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _namaController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      title: const Text('Ubah Pemasok'),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _kodeController,
                  readOnly: true,
                  decoration: _decoration('Kode pemasok'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _namaController,
                  textCapitalization: TextCapitalization.words,
                  decoration: _decoration('Nama pemasok'),
                  validator: (value) {
                    final name = value?.trim() ?? '';
                    if (name.isEmpty) return 'Nama pemasok wajib diisi';
                    final taken = widget.suppliers.any(
                      (s) =>
                          s.nama.toLowerCase() == name.toLowerCase() &&
                          s.docId != widget.supplier.docId,
                    );
                    return taken ? 'Nama pemasok sudah ada' : null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: _primaryGreen),
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF3F6F5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}
