import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/transaction_model.dart';
import '../services/auth_service.dart';
import '../services/db_service.dart';

class AppProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final DbService _dbService = DbService();

  User? _user;
  User? get user => _user;

  List<TransactionModel> _transactions = [];
  List<TransactionModel> get transactions => _transactions;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  double _monthlyBudget = 10000.0;
  double get monthlyBudget => _monthlyBudget;

  AppProvider() {
    _init();
  }

  void _init() {
    _authService.authStateChanges.listen((user) {
      _user = user;
      if (user != null) {
        _subscribeToTransactions();
      } else {
        _transactions = [];
        notifyListeners();
      }
    });
  }

  void _subscribeToTransactions() {
    _dbService.getTransactionsStream().listen((data) {
      _transactions = data;
      notifyListeners();
    });
  }

  // Calculated getters
  double get totalBalance {
    return _transactions.fold(0, (sum, item) {
      if (item.type == TransactionType.income) {
        return sum + item.amount;
      } else {
        return sum - item.amount;
      }
    });
  }

  double get totalIncome {
    return _transactions
        .where((item) => item.type == TransactionType.income)
        .fold(0, (sum, item) => sum + item.amount);
  }

  double get totalExpense {
    return _transactions
        .where((item) => item.type == TransactionType.expense)
        .fold(0, (sum, item) => sum + item.amount);
  }

  // Actions
  Future<String?> login(String email, String password) async {
    _setLoading(true);
    try {
      await _authService.signInWithEmailAndPassword(email, password);
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> signUp(String email, String password) async {
    _setLoading(true);
    try {
      await _authService.signUpWithEmailAndPassword(email, password);
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logOut() async {
    await _authService.signOut();
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    await _dbService.addTransaction(transaction);
  }
  
  Future<void> deleteTransaction(String id) async {
    await _dbService.deleteTransaction(id);
  }

  void setBudget(double amount) {
    _monthlyBudget = amount;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
