import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/widgets/credit_card_preview.dart';
import '../../core/widgets/loading_button.dart';
import '../../models/user_model.dart';
import '../../providers/app_provider.dart';
import '../wallet/wallet_setup_screen.dart';
import 'add_payment_method_screen.dart';

class PaymentMethodsScreen extends StatefulWidget {
  final VoidCallback? onSkip;
  final VoidCallback? onComplete;
  const PaymentMethodsScreen({super.key, this.onSkip, this.onComplete});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppProvider>().refreshAccountCollections();
    });
  }

  Future<void> _add() async {
    final method = await Navigator.push<PaymentMethodModel>(
      context,
      MaterialPageRoute(builder: (_) => const AddPaymentMethodScreen()),
    );
    if (!mounted) return;
    if (method != null) {
      setState(() {});
      widget.onComplete?.call();
    }
  }

  Future<void> _remove(PaymentMethodModel method) async {
    final app = context.read<AppProvider>();
    final look = ZenjiTheme.of(context);
    final methods = app.user?.paymentMethods ?? const <PaymentMethodModel>[];
    if (methods.length == 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(app.t(
            'Keep at least one payment method. Cash remains available for rides.',
            'Weka angalau njia moja ya malipo. Fedha taslimu bado inapatikana kwa safari.',
          )),
        ),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: look.card,
        title: Text(app.t('Remove payment method?', 'Ondoa njia ya malipo?')),
        content: Text(app.t(
          'You will no longer be able to use this method for rides or wallet top-ups.',
          'Hutaweza kutumia njia hii kwa safari au kuongeza salio la pochi.',
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(app.t('Cancel', 'Ghairi'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.t('Remove', 'Ondoa'), style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await app.removePaymentMethod(method.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setDefault(PaymentMethodModel method) async {
    final app = context.read<AppProvider>();
    if (method.isDefault) return;
    setState(() => _busy = true);
    try {
      await app.setDefaultPaymentMethod(method.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);
    final methods = app.user?.paymentMethods ?? const <PaymentMethodModel>[];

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
          app.t('Payment methods', 'Njia za malipo'),
          style: ZenjiType.text(size: 17, weight: FontWeight.w600, color: look.ink),
        ),
        actions: [
          IconButton(
            onPressed: _busy ? null : _add,
            icon: ZIcon(ZenjiIcons.addCard, color: look.action),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: look.action.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: look.subtle,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(child: ZIcon(ZenjiIcons.verifiedUser, size: 22, color: look.action)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    app.t(
                      'Add and manage the payment methods you trust. Your default method is highlighted.',
                      'Ongeza na simamia njia zako za malipo. Njia ya msingi imeonyeshwa.',
                    ),
                    style: ZenjiType.text(size: 13, weight: FontWeight.w400, color: look.ink, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (methods.isEmpty)
            _empty(app, look)
          else
            Container(
              decoration: BoxDecoration(
                color: look.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: look.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < methods.length; i++) ...[
                    _methodTile(methods[i], look, app),
                    if (i < methods.length - 1)
                      Divider(height: 1, thickness: 1, indent: 68, color: look.line),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 20),
          LoadingButton(
            text: app.t('Add payment method', 'Ongeza njia ya malipo'),
            icon: ZenjiIcons.add,
            isLoading: _busy,
            onPressed: _add,
          ),
          if (widget.onSkip == null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletSetupScreen())),
              style: OutlinedButton.styleFrom(
                foregroundColor: look.action,
                side: BorderSide(color: look.action, width: 1.4),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: ZIcon(ZenjiIcons.wallet, color: look.action),
              label: Text(
                app.t('Top up ZenjiGO Wallet', 'Ongeza salio la ZenjiGO Wallet'),
                style: ZenjiType.text(size: 15, weight: FontWeight.w700, color: look.action),
              ),
            ),
          ],
          if (widget.onSkip != null || widget.onComplete != null) ...[
            const SizedBox(height: 12),
            if (methods.isNotEmpty && widget.onComplete != null)
              FilledButton(
                onPressed: widget.onComplete,
                style: FilledButton.styleFrom(
                  backgroundColor: look.action,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: Text(
                  app.t('Continue to Home', 'Endelea kwenye mwanzo'),
                  style: ZenjiType.text(size: 16, weight: FontWeight.w700, color: Colors.white),
                ),
              ),
            if (widget.onSkip != null)
              TextButton(
                onPressed: widget.onSkip,
                child: Text(
                  app.t('Skip for now', 'Ruka kwa sasa'),
                  style: ZenjiType.text(size: 15, weight: FontWeight.w600, color: look.mist),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _empty(AppProvider app, ZenjiTheme look) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: look.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: look.line),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: look.subtle, borderRadius: BorderRadius.circular(18)),
            child: Center(child: ZIcon(ZenjiIcons.paymentsOutlined, size: 32, color: look.mist)),
          ),
          const SizedBox(height: 14),
          Text(
            app.t('No saved payment methods', 'Hakuna njia za malipo zilizohifadhiwa'),
            style: ZenjiType.text(size: 16, weight: FontWeight.w700, color: look.ink),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            app.t(
              'Add mobile money or a bank card to make booking and wallet top-ups faster.',
              'Ongeza pesa ya simu au kadi ya benki ili kurahisisha safari na kuongeza salio.',
            ),
            textAlign: TextAlign.center,
            style: ZenjiType.meta(look.mist),
          ),
        ],
      ),
    );
  }

  Widget _methodTile(PaymentMethodModel method, ZenjiTheme look, AppProvider app) {
    final isCard = method.type == 'bank';
    final brand = cardBrandFromKey(method.cardBrand);
    final title = isCard
        ? (brand == CardBrand.unknown ? app.t('Bank Card', 'Kadi ya benki') : brand.label)
        : (method.provider ?? 'Mobile Money');
    final holder = (method.cardHolder ?? '').trim();
    final subtitle = isCard
        ? '•••• ${method.cardLast4 ?? '----'}${method.expiry != null ? '  ·  ${method.expiry}' : ''}${holder.isNotEmpty ? '\n${holder.toUpperCase()}' : ''}'
        : (method.accountNumber ?? '');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: look.subtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: ZIcon(isCard ? ZenjiIcons.card : ZenjiIcons.mobileMoney, size: 22, color: look.ink),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: ZenjiType.text(size: 15, weight: FontWeight.w600, color: look.ink),
                      ),
                    ),
                    if (method.isDefault)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: look.action.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          app.t('DEFAULT', 'MSINGI'),
                          style: ZenjiType.text(size: 9, weight: FontWeight.w800, color: look.action),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: ZenjiType.meta(look.mist)),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'default') _setDefault(method);
              if (value == 'remove') _remove(method);
            },
            itemBuilder: (_) => [
              if (!method.isDefault)
                PopupMenuItem(value: 'default', child: Text(app.t('Make default', 'Fanya msingi'))),
              PopupMenuItem(value: 'remove', child: Text(app.t('Remove', 'Ondoa'))),
            ],
            icon: ZIcon(ZenjiIcons.chevron, size: 18, color: look.mist),
          ),
        ],
      ),
    );
  }
}
