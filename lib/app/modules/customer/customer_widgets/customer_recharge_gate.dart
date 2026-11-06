import 'package:flutter/material.dart';

import '../../../data/services/firestore_service.dart';

/// Blocks direct links and any customer route that skips the saved-item tap
/// guard. This deliberately does not modify saved products or bookmarks.
class CustomerRechargeGate extends StatefulWidget {
  final String? shopId;
  final bool productDeleted;
  final Widget child;

  const CustomerRechargeGate({
    super.key,
    required this.shopId,
    required this.child,
    this.productDeleted = false,
  });

  @override
  State<CustomerRechargeGate> createState() => _CustomerRechargeGateState();
}

class _CustomerRechargeGateState extends State<CustomerRechargeGate> {
  late Future<bool> _isActive = _checkEligibility();

  Future<bool> _checkEligibility() async {
    if (widget.productDeleted) return false;
    try {
      return await FirestoreService().hasActiveCustomerRecharge(widget.shopId);
    } catch (_) {
      return false; // Fail closed when status is unknown.
    }
  }

  @override
  void didUpdateWidget(covariant CustomerRechargeGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shopId != widget.shopId ||
        oldWidget.productDeleted != widget.productDeleted) {
      _isActive = _checkEligibility();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isActive,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data != true) {
          return Scaffold(
            appBar: AppBar(title: const Text('Unavailable')),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'This shop or product is currently unavailable. '
                  'Saved items will remain in your profile.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        return widget.child;
      },
    );
  }
}
