import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/tanzania_time.dart';
import '../../providers/app_provider.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppProvider>().refreshWallet();
    });
  }

  ZenjiIconData _iconFor(String type) {
    switch (type) {
      case 'topup':
        return ZenjiIcons.add;
      case 'tip':
        return ZenjiIcons.charity;
      default:
        return ZenjiIcons.car;
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);
    final tx = app.transactions;

    return Scaffold(
      backgroundColor: look.paper,
      appBar: AppBar(
        backgroundColor: look.paper,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: ZIcon(ZenjiIcons.arrowBack, color: look.ink),
        ),
        title: Text(
          app.t('Transaction history', 'Historia ya malipo'),
          style: ZenjiType.text(size: 17, weight: FontWeight.w600, color: look.ink),
        ),
      ),
      body: RefreshIndicator(
        color: look.action,
        onRefresh: () => context.read<AppProvider>().refreshWallet(),
        child: tx.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.22),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: look.subtle,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Center(
                              child: ZIcon(ZenjiIcons.receipt, size: 36, color: look.mist),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            app.t('No transactions yet', 'Hakuna miamala bado'),
                            style: ZenjiType.text(size: 16, weight: FontWeight.w600, color: look.ink),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            app.t(
                              'Top-ups and ride payments will show up here.',
                              'Kuongeza salio na malipo ya safari yataonekana hapa.',
                            ),
                            textAlign: TextAlign.center,
                            style: ZenjiType.meta(look.mist),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: look.card,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: look.line),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < tx.length; i++) ...[
                          _TxRow(
                            icon: _iconFor(tx[i].type),
                            title: tx[i].title,
                            subtitle: [
                              TanzaniaTime.format(tx[i].createdAt),
                              if ((tx[i].paymentMethod ?? '').isNotEmpty) tx[i].paymentMethod!,
                            ].join(' · '),
                            amount: tx[i].amount,
                            look: look,
                          ),
                          if (i < tx.length - 1)
                            Divider(height: 1, thickness: 1, indent: 68, color: look.line),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _TxRow extends StatelessWidget {
  const _TxRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.look,
  });

  final ZenjiIconData icon;
  final String title;
  final String subtitle;
  final double amount;
  final ZenjiTheme look;

  @override
  Widget build(BuildContext context) {
    final credit = amount >= 0;
    final amountColor = credit ? AppColors.success : AppColors.error;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: amountColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: ZIcon(icon, size: 22, color: amountColor)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: ZenjiType.text(size: 15, weight: FontWeight.w600, color: look.ink),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: ZenjiType.meta(look.mist)),
              ],
            ),
          ),
          Text(
            '${credit ? '+' : '-'}${formatTzs(amount.abs())}',
            style: ZenjiType.text(size: 14, weight: FontWeight.w700, color: amountColor),
          ),
        ],
      ),
    );
  }
}
