import 'package:flutter/material.dart';

import '../controllers/queue_controller.dart';
import '../models/billing_products.dart';
import '../services/subscription_service.dart';

/// Resolves to true when the sheet closed because the subscription is active.
Future<bool> showPaywall(
  BuildContext context,
  QueueController controller,
) async {
  final unlocked = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => PaywallSheet(controller: controller),
  );
  return unlocked == true;
}

class PaywallSheet extends StatefulWidget {
  const PaywallSheet({required this.controller, super.key});

  final QueueController controller;

  @override
  State<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<PaywallSheet> {
  String? _notice;

  @override
  void initState() {
    super.initState();
    widget.controller.refreshPrices();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final busy = widget.controller.purchaseBusy;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Antrian besar butuh langganan',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Rentang 1-10 dan 1-20 gratis. Rentang 1-100 dan 1-1000 terbuka dengan langganan bulanan atau tahunan.',
              ),
              const SizedBox(height: 16),
              _PlanButton(
                plan: SubscriptionPlan.monthly,
                price: widget.controller.priceFor(SubscriptionPlan.monthly),
                busy: busy,
                onPressed: () => _buy(SubscriptionPlan.monthly),
              ),
              const SizedBox(height: 8),
              _PlanButton(
                plan: SubscriptionPlan.yearly,
                price: widget.controller.priceFor(SubscriptionPlan.yearly),
                busy: busy,
                onPressed: () => _buy(SubscriptionPlan.yearly),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: busy ? null : _restore,
                child: const Text('Pulihkan pembelian'),
              ),
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context, false),
                child: const Text('Nanti saja'),
              ),
              if (_notice != null) ...[
                const SizedBox(height: 8),
                Text(
                  _notice!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _buy(SubscriptionPlan plan) async {
    final outcome = await widget.controller.purchase(plan);
    if (!mounted) return;
    _showOutcome(outcome, purchase: true);
  }

  Future<void> _restore() async {
    final outcome = await widget.controller.restorePurchases();
    if (!mounted) return;
    _showOutcome(outcome, purchase: false);
  }

  void _showOutcome(PurchaseOutcome outcome, {required bool purchase}) {
    if (!mounted) return;
    if (outcome == PurchaseOutcome.success) {
      // The caller shows the unlocked state; a SnackBar here would cover the
      // start screen's bottom button.
      Navigator.pop(context, true);
      return;
    }
    final message = switch (outcome) {
      PurchaseOutcome.success => null,
      PurchaseOutcome.cancelled => null,
      PurchaseOutcome.pending =>
        'Pembayaran tertunda. Langganan menyala setelah lunas.',
      PurchaseOutcome.unavailable =>
        'Langganan belum tersedia. Cek koneksi dan ID produk di toko.',
      PurchaseOutcome.error =>
        purchase
            ? 'Pembelian gagal. Coba lagi.'
            : 'Tidak menemukan langganan aktif.',
    };
    setState(() => _notice = message);
  }
}

class _PlanButton extends StatelessWidget {
  const _PlanButton({
    required this.plan,
    required this.price,
    required this.busy,
    required this.onPressed,
  });

  final SubscriptionPlan plan;
  final String? price;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final detail = price ?? 'Harga dari toko';
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      child: Text('${plan.title} · $detail'),
    );
  }
}
