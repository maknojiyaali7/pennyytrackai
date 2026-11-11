import '../features/transactions/domain/entities/transaction_entity.dart';
import 'dao.dart';

/// Implementation of the PennyTrackAI transaction repository
class TransactionRepository {
  final DaoHelper _dao;
  double? _balanceCache;

  TransactionRepository({DaoHelper? dao}) : _dao = dao ?? DaoHelper();

  DaoHelper get dao => _dao;

  /// Insert a transaction and return its ID
  Future<String> insert(TransactionEntity entity) async {
    await MyDatabase.insert('transactions', {
      'id': entity.id,
      'timestamp': entity.timestamp.toIso8601String(),
      'amount': entity.amount,
      'category_name': entity.categoryName,
      'category_id': entity.categoryId,
      'notes': entity.notes,
      'payment_method': entity.paymentMethod,
      'location': entity.location,
      'status': entity.status.name,
      'receipt_path': entity.receiptPath,
    });
    _balanceCache = null;
    return entity.id;
  }

  /// Update a transaction by its ID
  Future<void> update(String id, TransactionEntity updates) async {
    await MyDatabase.update('transactions', id, {
      'id': id,
      'timestamp': updates.timestamp.toIso8601String(),
      'amount': updates.amount,
      'category_name': updates.categoryName,
      'category_id': updates.categoryId,
      'notes': updates.notes,
      'payment_method': updates.paymentMethod,
      'location': updates.location,
      'status': updates.status.name,
      'receipt_path': updates.receiptPath,
    });
    _balanceCache = null;
  }

  /// Get all transactions
  Future<List<TransactionEntity>> getAll() async {
    try {
      final data = await MyDatabase.select('transactions');
      return data.map((map) => TransactionEntity.fromJson({
        'id': map['id']?.toString() ?? '',
        'timestamp': map['timestamp']?.toString() ?? DateTime.now().toIso8601String(),
        'amount': (map['amount'] as num?)?.toDouble() ?? 0.0,
        'categoryName': map['category_name']?.toString() ?? 'General',
        'categoryId': map['category_id']?.toString() ?? '',
        'notes': map['notes']?.toString() ?? '',
        'paymentMethod': map['payment_method']?.toString() ?? 'Cash',
        'location': map['location']?.toString() ?? '',
        'status': map['status']?.toString() ?? 'confirmed',
        'receiptPath': map['receipt_path']?.toString(),
      })).toList();
    } catch (_) {
      return [];
    }
  }

  /// Delete a transaction by its ID
  Future<void> delete(String id) async {
    await MyDatabase.delete('transactions', id);
    _balanceCache = null;
  }

  /// Calculate total balance from all transactions
  Future<double> calculateBalance() async {
    if (_balanceCache != null) {
      return _balanceCache!;
    }
    final all = await getAll();
    final total = all.fold<double>(0.0, (sum, t) => sum + t.amount);
    _balanceCache = total;
    return total;
  }
}
