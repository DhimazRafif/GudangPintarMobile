import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final CollectionReference usersRef = FirebaseFirestore.instance.collection(
    'users',
  );
  final CollectionReference barangRef = FirebaseFirestore.instance.collection(
    'barang',
  );

  Future<dynamic> loginUser(String username, String password) async {
    final query = await usersRef
        .where('username', isEqualTo: username)
        .where('password', isEqualTo: password)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;

    final doc = query.docs.first;
    final data = doc.data() as Map<String, dynamic>;
    data['docId'] = doc.id;
    return data;
  }

  Stream<QuerySnapshot> getBarangStream() {
    return barangRef.where('isActive', isEqualTo: 1).snapshots();
  }

  Stream<QuerySnapshot> getUsersStream() => usersRef.snapshots();

  Future<void> addUser(Map<String, dynamic> data) => usersRef.add(data);

  Future<void> updateUser(String docId, Map<String, dynamic> data) =>
      usersRef.doc(docId).update(data);

  Future<void> deleteUser(String docId) => usersRef.doc(docId).delete();
}
