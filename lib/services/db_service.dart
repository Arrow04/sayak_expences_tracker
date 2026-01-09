import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DbService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _userId => _auth.currentUser?.uid;

  // Collection reference
  CollectionReference get _transactionsRef {
    if (_userId == null) throw Exception('User not authenticated');
    return _firestore
        .collection('users')
        .doc(_userId)
        .collection('transactions');
  }

  // Add Transaction
  Future<void> addTransaction(TransactionModel transaction) async {
    await _transactionsRef.add(transaction.toMap());
  }

  // Get Transactions Stream
  Stream<List<TransactionModel>> getTransactionsStream() {
    if (_userId == null) return const Stream.empty();
    
    return _transactionsRef
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return TransactionModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
    });
  }

  // Delete Transaction
  Future<void> deleteTransaction(String id) async {
    await _transactionsRef.doc(id).delete();
  }
  
  // Update Transaction
  Future<void> updateTransaction(TransactionModel transaction) async {
    await _transactionsRef.doc(transaction.id).update(transaction.toMap());
  }
}
