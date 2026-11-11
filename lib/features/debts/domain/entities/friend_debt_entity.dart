/// Represents a Lend/Borrow money record with a friend
class FriendDebtEntity {
  final String id;
  final String friendName;
  
  /// Positive if you LENT money (Friend owes you)
  /// Negative if you BORROWED money (You owe friend)
  final double amount;
  
  final String description;
  final DateTime date;
  final bool isSettled;
  final DebtType type;

  const FriendDebtEntity({
    required this.id,
    required this.friendName,
    required this.amount,
    required this.description,
    required this.date,
    this.isSettled = false,
    required this.type,
  });

  bool get isLent => type == DebtType.lent || amount > 0;
  bool get isBorrowed => !isLent;
  double get absoluteAmount => amount.abs();

  FriendDebtEntity copyWith({
    String? id,
    String? friendName,
    double? amount,
    String? description,
    DateTime? date,
    bool? isSettled,
    DebtType? type,
  }) {
    return FriendDebtEntity(
      id: id ?? this.id,
      friendName: friendName ?? this.friendName,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      date: date ?? this.date,
      isSettled: isSettled ?? this.isSettled,
      type: type ?? this.type,
    );
  }
}

enum DebtType {
  lent,     // Money given / Friend owes you
  borrowed, // Money taken / You owe friend
}
