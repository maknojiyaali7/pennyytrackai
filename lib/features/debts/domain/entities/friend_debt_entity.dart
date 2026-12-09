/// A money lent to or borrowed from another person.
class FriendDebtEntity {
  final String id;
  final String friendName;

  /// Original principal. Always stored as a positive amount.
  final double amount;
  final double repaidAmount;
  final String description;
  final DateTime date;
  final bool isSettled;
  final DebtType type;

  const FriendDebtEntity({
    required this.id,
    required this.friendName,
    required this.amount,
    this.repaidAmount = 0,
    required this.description,
    required this.date,
    this.isSettled = false,
    required this.type,
  });

  bool get isLent => type == DebtType.lent;
  bool get isBorrowed => type == DebtType.borrowed;
  double get principalAmount => amount.abs();
  double get remainingAmount =>
      (principalAmount - repaidAmount).clamp(0.0, principalAmount).toDouble();
  double get absoluteAmount => remainingAmount;

  FriendDebtEntity copyWith({
    String? id,
    String? friendName,
    double? amount,
    double? repaidAmount,
    String? description,
    DateTime? date,
    bool? isSettled,
    DebtType? type,
  }) {
    return FriendDebtEntity(
      id: id ?? this.id,
      friendName: friendName ?? this.friendName,
      amount: amount ?? this.amount,
      repaidAmount: repaidAmount ?? this.repaidAmount,
      description: description ?? this.description,
      date: date ?? this.date,
      isSettled: isSettled ?? this.isSettled,
      type: type ?? this.type,
    );
  }
}

enum DebtType {
  lent,
  borrowed,
}
