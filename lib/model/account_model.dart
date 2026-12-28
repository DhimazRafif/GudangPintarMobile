class AccountModel {
  final String docId;
  final String username;
  final String password;
  final String role;

  const AccountModel({
    required this.docId,
    required this.username,
    required this.password,
    required this.role,
  });

  factory AccountModel.fromFirestore(Map<String, dynamic> data, String docId) {
    return AccountModel(
      docId: docId,
      username: data['username'] ?? '',
      password: data['password'] ?? '',
      role: data['role'] == 'Admin' ? 'Admin' : 'Pegawai',
    );
  }

  Map<String, dynamic> toMap() {
    return {'username': username, 'password': password, 'role': role};
  }
}
