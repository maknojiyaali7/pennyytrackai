import '../features/transactions/domain/entities/transaction_entity.dart';
import 'dao.dart';

/// SQLite-backed transaction repository.
class TransactionRepository {
  final DaoHelper _dao;
  double? _balanceCache;

  TransactionRepository({DaoHelper? dao}) : _dao = dao ?? DaoHelper();

  DaoHelper get dao => _dao;

  Future<String> insert(TransactionEntity entity) async {
    await MyDatabase.insert('transactions', _toDatabaseMap(entity));
    _balanceCache = null;
    return entity.id;
  }

  Future<void> update(String id, TransactionEntity updates) async {
    final changed = await MyDatabase.update(
      'transactions',
      id,
      _toDatabaseMap(updates)..['id'] = id,
    );
    if (changed == 0) {
      throw StateError('Transaction $id was not found for update.');
    }
    _balanceCache = null;
  }

  Future<List<TransactionEntity>> getAll() async {
    final data = await MyDatabase.select('transactions');
    return data.map((map) {
      return TransactionEntity.fromJson({
        'id': map['id']?.toString() ?? '',
        'timestamp': map['timestamp']?.toString() ??
            DateTime.now().toIso8601String(),
        'amount': (map['amount'] as num?)?.toDouble() ?? 0.0,
        'categoryName': map['category_name']?.toString() ?? 'General',
        'categoryId': map['category_id']?.toString() ?? '',
        'notes': map['notes']?.toString() ?? '',
        'paymentMethod': map['payment_method']?.toString() ?? 'Cash',
        'location': map['location']?.toString() ?? '',
        'status': map['status']?.toString() ?? 'confirmed',
        'receiptPath': map['receipt_path']?.toString(),
        'aiInsight': map['ai_insight']?.toString(),
      });
    }).toList();
  }

  Future<void> delete(String id) async {
    await MyDatabase.delete('transactions', id);
    _balanceCache = null;
  }

  Future<double> calculateBalance() async {
    if (_balanceCache != null) return _balanceCache!;
    final all = await getAll();
    final total = all.fold<double>(0.0, (sum, transaction) {
      return sum + transaction.amount;
    });
    _balanceCache = total;
    return total;
  }

  Map<String, dynamic> _toDatabaseMap(TransactionEntity entity) {
    return {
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
      'ai_insight': entity.aiInsight,
    };
  }
}
