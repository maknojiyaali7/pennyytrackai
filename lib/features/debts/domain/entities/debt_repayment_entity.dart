class DebtRepaymentEntity {
  final String id;
  final String debtId;
  final double amount;
  final DateTime date;
  final String note;

  const DebtRepaymentEntity({
    required this.id,
    required this.debtId,
    required this.amount,
    required this.date,
    this.note = '',
  });
}
