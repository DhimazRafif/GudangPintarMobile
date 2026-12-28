import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'model/barang_model.dart';
import 'services/firestore_service.dart';

const Color _primaryGreen = Color(0xFF0E8354);

class TransaksiPage extends StatefulWidget {
  final String searchQuery;

  const TransaksiPage({super.key, required this.searchQuery});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  final FirestoreService _service = FirestoreService();
  late final Stream<QuerySnapshot> _barangStream = _service.getBarangStream();

  String _formatRupiah(int price) {
    final str = price.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp$buffer';
  }

  Future<void> _openTransactionSheet(
    List<BarangModel> barangList, {
    required bool isStockIn,
  }) async {
    if (barangList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada data barang untuk ditransaksikan.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final updatedCount = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _TransaksiFormSheet(
        barangList: barangList,
        isStockIn: isStockIn,
        service: _service,
        formatRupiah: _formatRupiah,
      ),
    );

    if (updatedCount != null && updatedCount > 0 && mounted) {
      final jenis = isStockIn ? 'stok masuk' : 'stok keluar';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Transaksi $jenis berhasil ($updatedCount barang diperbarui).',
          ),
          backgroundColor: _primaryGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _barangStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: _primaryGreen),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Gagal memuat data barang: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        final activeBarang =
            docs
                .map(
                  (doc) => BarangModel.fromFirestore(
                    doc.data() as Map<String, dynamic>,
                    doc.id,
                  ),
                )
                .toList()
              ..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              );

        final query = widget.searchQuery.trim().toLowerCase();
        final filtered = activeBarang.where((item) {
          if (query.isEmpty) return true;
          final supplierText = (item.supplier ?? '').toLowerCase();
          return item.name.toLowerCase().contains(query) ||
              supplierText.contains(query) ||
              item.kategoriNama.toLowerCase().contains(query);
        }).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Menu Transaksi',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Kelola dan catat arus keluar-masuk barang secara real-time.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: _cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pilih Jenis Transaksi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pilih transaksi untuk membuka formulir.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: _primaryGreen,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => _openTransactionSheet(
                                activeBarang,
                                isStockIn: true,
                              ),
                              icon: const Icon(Icons.add_box_outlined, size: 18),
                              label: const Text(
                                'Stok Masuk',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => _openTransactionSheet(
                                activeBarang,
                                isStockIn: false,
                              ),
                              icon: const Icon(
                                Icons.indeterminate_check_box_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                'Stok Keluar',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Daftar Barang',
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
                      '${filtered.length} barang',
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
                    'Barang tidak ditemukan.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                )
              else
                ...filtered.map(_buildBarangItemCard),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBarangItemCard(BarangModel item) {
    final bool isHabis = item.alertState == 'Stok Habis';
    final bool isMenipis = item.alertState == 'Menipis';
    final Color badgeColor = isHabis
        ? Colors.red
        : isMenipis
        ? Colors.orange
        : _primaryGreen;
    final supplierName = (item.supplier != null && item.supplier!.isNotEmpty)
        ? item.supplier!
        : '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.alertState,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Supplier: $supplierName  •  ${item.kategoriNama}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatRupiah(item.price),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              Text(
                'Stok: ${item.quantity} unit',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isHabis ? Colors.red : _primaryGreen,
                ),
              ),
            ],
          ),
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

class _TransaksiFormSheet extends StatefulWidget {
  final List<BarangModel> barangList;
  final bool isStockIn;
  final FirestoreService service;
  final String Function(int) formatRupiah;

  const _TransaksiFormSheet({
    required this.barangList,
    required this.isStockIn,
    required this.service,
    required this.formatRupiah,
  });

  @override
  State<_TransaksiFormSheet> createState() => _TransaksiFormSheetState();
}

class _TransaksiFormSheetState extends State<_TransaksiFormSheet> {
  final TextEditingController _searchController = TextEditingController();
  final Map<String, bool> _selected = {};
  final Map<String, TextEditingController> _qtyControllers = {};
  String _query = '';
  bool _isSaving = false;
  String? _errorMessage;

  Color get _accentColor => widget.isStockIn ? _primaryGreen : Colors.red;

  @override
  void initState() {
    super.initState();
    for (final item in widget.barangList) {
      final id = item.docId;
      if (id == null) continue;
      _selected[id] = false;
      _qtyControllers[id] = TextEditingController(text: '0');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    for (final controller in _qtyControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int _getQty(String docId) {
    final text = _qtyControllers[docId]?.text.trim() ?? '';
    return int.tryParse(text) ?? 0;
  }

  void _setQty(BarangModel item, int value) {
    final id = item.docId!;
    int clamped = value < 0 ? 0 : value;
    if (!widget.isStockIn && clamped > item.quantity) {
      clamped = item.quantity;
    }

    setState(() {
      _qtyControllers[id]!.text = '$clamped';
      _qtyControllers[id]!.selection = TextSelection.fromPosition(
        TextPosition(offset: _qtyControllers[id]!.text.length),
      );
      _selected[id] = clamped > 0;
      _errorMessage = null;
    });
  }

  void _toggleSelected(BarangModel item, bool checked) {
    final id = item.docId!;
    if (!widget.isStockIn && item.quantity <= 0) return;

    setState(() {
      _selected[id] = checked;
      if (checked) {
        if (_getQty(id) <= 0) {
          _qtyControllers[id]!.text = '1';
        }
      } else {
        _qtyControllers[id]!.text = '0';
      }
      _errorMessage = null;
    });
  }

  int get _selectedCount =>
      _selected.entries.where((e) => e.value && _getQty(e.key) > 0).length;

  int get _totalUnits {
    int total = 0;
    for (final entry in _selected.entries) {
      if (entry.value) {
        total += _getQty(entry.key);
      }
    }
    return total;
  }

  String? _validateItem(BarangModel item) {
    final id = item.docId;
    if (id == null || !(_selected[id] ?? false)) return null;

    final qty = _getQty(id);
    if (qty <= 0) {
      return 'Jumlah harus lebih dari 0';
    }
    if (!widget.isStockIn && qty > item.quantity) {
      return 'Melebihi stok saat ini (${item.quantity})';
    }
    return null;
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;

    final payload = <String, int>{};
    for (final item in widget.barangList) {
      final id = item.docId;
      if (id == null || !(_selected[id] ?? false)) continue;

      final itemError = _validateItem(item);
      if (itemError != null) {
        setState(() => _errorMessage = '${item.name}: $itemError');
        return;
      }
      payload[id] = _getQty(id);
    }

    if (payload.isEmpty) {
      setState(
        () => _errorMessage = 'Pilih minimal 1 barang dengan jumlah > 0.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.service.processStockTransaction(
        itemQuantities: payload,
        isStockIn: widget.isStockIn,
      );
      if (!mounted) return;
      Navigator.pop(context, payload.length);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final sheetHeight = MediaQuery.of(context).size.height * 0.88;

    final filtered = widget.barangList.where((item) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      final supplierText = (item.supplier ?? '').toLowerCase();
      return item.name.toLowerCase().contains(q) ||
          supplierText.contains(q) ||
          item.kategoriNama.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      widget.isStockIn
                          ? Icons.add_box_outlined
                          : Icons.indeterminate_check_box_outlined,
                      color: _accentColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isStockIn
                              ? 'Transaksi Stok Masuk'
                              : 'Transaksi Stok Keluar',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: _accentColor,
                          ),
                        ),
                        Text(
                          widget.isStockIn
                              ? 'Pilih barang & masukkan jumlah stok masuk.'
                              : 'Pilih barang & masukkan jumlah stok keluar.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _query = val.trim()),
                decoration: InputDecoration(
                  hintText: 'Cari barang atau supplier...',
                  hintStyle: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 14,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: Colors.grey.shade500,
                    size: 20,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF3F6F5),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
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
                    borderSide: BorderSide(color: _accentColor, width: 1.5),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pilih Barang & Ubah Kuantitas',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    '$_selectedCount dipilih (${widget.isStockIn ? '+' : '-'}$_totalUnits unit)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _selectedCount > 0
                          ? _accentColor
                          : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: Colors.grey.shade200),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'Barang tidak ditemukan.',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _buildSelectableCard(filtered[index]),
                    ),
            ),
            if (_errorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                color: Colors.red.withValues(alpha: 0.1),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Batal'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 46,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _accentColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _isSaving ? null : _handleSave,
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Simpan Transaksi',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectableCard(BarangModel item) {
    final id = item.docId!;
    final isChecked = _selected[id] ?? false;
    final isOutOfStock = !widget.isStockIn && item.quantity <= 0;
    final qty = _getQty(id);
    final itemError = _validateItem(item);
    final newQty = widget.isStockIn ? item.quantity + qty : item.quantity - qty;
    final supplierName = (item.supplier != null && item.supplier!.isNotEmpty)
        ? item.supplier!
        : '-';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isOutOfStock
            ? Colors.grey.shade100
            : isChecked
            ? _accentColor.withValues(alpha: 0.05)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: itemError != null
              ? Colors.red
              : isChecked
              ? _accentColor
              : Colors.grey.shade200,
          width: isChecked || itemError != null ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: isChecked,
                  activeColor: _accentColor,
                  onChanged: isOutOfStock
                      ? null
                      : (val) => _toggleSelected(item, val ?? false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: isOutOfStock
                            ? Colors.grey.shade500
                            : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Supplier: $supplierName  •  ${widget.formatRupiah(item.price)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          'Stok saat ini: ${item.quantity}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isOutOfStock
                                ? Colors.red
                                : Colors.grey.shade700,
                          ),
                        ),
                        if (isChecked && itemError == null && qty > 0) ...[
                          const SizedBox(width: 8),
                          Text(
                            '→ $newQty',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _accentColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isOutOfStock)
            const Padding(
              padding: EdgeInsets.only(left: 34, top: 6),
              child: Text(
                'Stok habis, tidak bisa dikurangi.',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
            )
          else ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 34),
              child: Row(
                children: [
                  Text(
                    'Jumlah:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const Spacer(),
                  _stepperButton(
                    icon: Icons.remove,
                    onTap: qty > 0 ? () => _setQty(item, qty - 1) : null,
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 68,
                    height: 36,
                    child: TextField(
                      controller: _qtyControllers[id],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF3F6F5),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: _accentColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                      onChanged: (val) {
                        final parsed = int.tryParse(val.trim()) ?? 0;
                        setState(() {
                          _selected[id] = parsed > 0;
                          _errorMessage = null;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  _stepperButton(
                    icon: Icons.add,
                    onTap: (!widget.isStockIn && qty >= item.quantity)
                        ? null
                        : () => _setQty(item, qty + 1),
                  ),
                ],
              ),
            ),
            if (itemError != null)
              Padding(
                padding: const EdgeInsets.only(left: 34, top: 6),
                child: Text(
                  itemError,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _stepperButton({required IconData icon, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: onTap == null ? Colors.grey.shade100 : const Color(0xFFF3F6F5),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: onTap == null ? Colors.grey.shade200 : Colors.grey.shade300,
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: onTap == null ? Colors.grey.shade400 : Colors.black87,
        ),
      ),
    );
  }
}
