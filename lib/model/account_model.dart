class AccountModel {
  final int id;
  final String username;
  final String password;
  final String role;

  const AccountModel({
    required this.id,
    required this.username,
    required this.password,
    required this.role,
  });
}

const List<AccountModel> defaultAccounts = [
  AccountModel(
    id: 1,
    username: 'sitikhadijah',
    password: 'admin123',
    role: 'Admin',
  ),
  AccountModel(id: 2, username: 'dhimaz', password: 'user123', role: 'Pegawai'),
];

// List of all accounts
final List<AccountModel> accounts = List.of(defaultAccounts);
