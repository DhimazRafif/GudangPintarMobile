import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'model/account_model.dart';
import 'services/firestore_service.dart';

const Color _primaryGreen = Color(0xFF0E8354);

class KelolaAkunPage extends StatefulWidget {
  final String currentUsername;
  final String searchQuery;

  const KelolaAkunPage({
    super.key,
    required this.currentUsername,
    required this.searchQuery,
  });

  @override
  State<KelolaAkunPage> createState() => _KelolaAkunPageState();
}

class _KelolaAkunPageState extends State<KelolaAkunPage> {
  final FirestoreService _service = FirestoreService();
  late final Stream<QuerySnapshot> _usersStream = _service.getUsersStream();
  List<AccountModel> _accounts = [];

  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
      if (mounted) _showMessage(success);
    } catch (e) {
      if (mounted) _showMessage('Gagal menyimpan: $e');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: _primaryGreen),
    );
  }

  Future<void> _openForm([AccountModel? account]) async {
    final result = await showDialog<AccountModel>(
      context: context,
      builder: (context) => _AkunFormDialog(
        account: account,
        accounts: _accounts,
        isSelf: account?.username == widget.currentUsername,
      ),
    );
    if (result == null || !mounted) return;

    await _run(
      () => account == null
          ? _service.addUser(result.toMap())
          : _service.updateUser(account.docId, result.toMap()),
      account == null ? 'Akun ditambahkan.' : 'Akun diperbarui.',
    );
  }

  Future<void> _confirmDelete(AccountModel account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Hapus akun?'),
        content: Text('Akun "${account.username}" tidak bisa masuk lagi.'),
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

    await _run(() => _service.deleteUser(account.docId), 'Akun dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _usersStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Gagal memuat akun: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: _primaryGreen),
          );
        }
        _accounts = snapshot.data!.docs
            .map(
              (doc) => AccountModel.fromFirestore(
                doc.data() as Map<String, dynamic>,
                doc.id,
              ),
            )
            .toList();
        return _buildContent();
      },
    );
  }

  Widget _buildContent() {
    final query = widget.searchQuery.toLowerCase();
    final filtered = _accounts
        .where((a) => a.username.toLowerCase().contains(query))
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kelola Akun',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Atur akun dan hak akses pengguna toko.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _summaryCard(Icons.admin_panel_settings, 'Admin'),
              ),
              const SizedBox(width: 12),
              Expanded(child: _summaryCard(Icons.badge, 'Pegawai')),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _primaryGreen,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => _openForm(),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text(
                'Tambah Akun',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            Text(
              'Akun tidak ditemukan.',
              style: TextStyle(color: Colors.grey.shade600),
            )
          else
            ...filtered.map(_accountCard),
        ],
      ),
    );
  }

  Widget _summaryCard(IconData icon, String role) {
    return Container(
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
            child: Icon(icon, color: Colors.black87, size: 26),
          ),
          const SizedBox(height: 12),
          Text(
            '${_accounts.where((a) => a.role == role).length}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            role,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _accountCard(AccountModel account) {
    final isSelf = account.username == widget.currentUsername;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSelf ? '${account.username} (Anda)' : account.username,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: account.role == 'Admin'
                        ? _primaryGreen
                        : Colors.blueGrey,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    account.role,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Ubah',
            icon: const Icon(Icons.edit_outlined, color: _primaryGreen),
            onPressed: () => _openForm(account),
          ),
          IconButton(
            tooltip: isSelf ? 'Akun sendiri tidak bisa dihapus' : 'Hapus',
            icon: const Icon(Icons.delete_outline),
            color: Colors.red,
            onPressed: isSelf ? null : () => _confirmDelete(account),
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

class _AkunFormDialog extends StatefulWidget {
  final AccountModel? account;
  final List<AccountModel> accounts;
  final bool isSelf;

  const _AkunFormDialog({
    this.account,
    required this.accounts,
    required this.isSelf,
  });

  @override
  State<_AkunFormDialog> createState() => _AkunFormDialogState();
}

class _AkunFormDialogState extends State<_AkunFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _usernameController = TextEditingController(
    text: widget.account?.username,
  );
  final _passwordController = TextEditingController();
  late String _role = widget.account?.role ?? 'Pegawai';
  bool get _isEdit => widget.account != null;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final password = _passwordController.text;

    Navigator.pop(
      context,
      AccountModel(
        docId: widget.account?.docId ?? '',
        username: _usernameController.text.trim(),
        password: password.isEmpty ? widget.account!.password : password,
        role: _role,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      title: Text(_isEdit ? 'Ubah Akun' : 'Tambah Akun'),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _usernameController,
                  readOnly: widget.isSelf,
                  decoration: _decoration('Nama pengguna'),
                  validator: (value) {
                    final name = value?.trim() ?? '';
                    if (name.isEmpty) return 'Nama pengguna wajib diisi';
                    final taken = widget.accounts.any(
                      (a) =>
                          a.username == name &&
                          a.docId != widget.account?.docId,
                    );
                    return taken ? 'Nama pengguna sudah dipakai' : null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: _decoration(
                    _isEdit ? 'Kata sandi baru (opsional)' : 'Kata sandi',
                  ),
                  validator: (value) {
                    final text = value ?? '';
                    if (_isEdit && text.isEmpty) return null;
                    return text.length < 6 ? 'Minimal 6 karakter' : null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _role,
                  decoration: _decoration('Role'),
                  items: const [
                    DropdownMenuItem(value: 'Admin', child: Text('Admin')),
                    DropdownMenuItem(value: 'Pegawai', child: Text('Pegawai')),
                  ],
                  // Role akun sendiri dikunci agar selalu ada Admin.
                  onChanged: widget.isSelf
                      ? null
                      : (value) => setState(() => _role = value!),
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
