import 'package:shopfinder/app/data/models/redeem_request_model.dart';
import 'package:shopfinder/app/data/models/referal_model.dart';

enum HistoryType { earning, redeem }

class CombinedHistoryItem {
  final HistoryType type;
  final DateTime date;

  // Common
  final double amount;
  final String status;

  // Earning fields
  final ReferralEarning? earning;

  // Redeem fields
  final RedeemRequestModel? redeem;

  CombinedHistoryItem({
    required this.type,
    required this.date,
    required this.amount,
    required this.status,
    this.earning,
    this.redeem,
  });
}
