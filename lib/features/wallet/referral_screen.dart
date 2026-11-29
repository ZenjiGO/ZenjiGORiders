import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../providers/app_provider.dart';

class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});

  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  final _codeCtrl = TextEditingController();
  bool _loading = true;
  bool _applying = false;
  String? _error;
  List<Map<String, dynamic>> _promos = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await context.read<AppProvider>().promos();
      if (!mounted) return;
      setState(() {
        _promos = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
        _promos = const [];
      });
    }
  }

  Future<void> _applyCode() async {
    final app = context.read<AppProvider>();
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t('Enter a promo code', 'Weka nambari ya ofa'))),
      );
      return;
    }
    setState(() => _applying = true);
    try {
      await app.applyPromo(code);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t('Promo applied', 'Ofa imetumika'))),
      );
      _codeCtrl.clear();
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  String _promoTitle(Map<String, dynamic> p) {
    return (p['title'] ?? p['name'] ?? p['code'] ?? 'Promo').toString();
  }

  String _promoSubtitle(Map<String, dynamic> p) {
    final parts = <String>[];
    final code = (p['code'] ?? '').toString();
    final desc = (p['description'] ?? p['details'] ?? '').toString();
    if (code.isNotEmpty) parts.add(code);
    if (desc.isNotEmpty) parts.add(desc);
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);
    final pending = app.pendingPromoCode;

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
          app.t('Promotions', 'Ofa'),
          style: ZenjiType.text(size: 17, weight: FontWeight.w600, color: look.ink),
        ),
      ),
      body: RefreshIndicator(
        color: look.action,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: ZenjiColors.ink,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(
                      child: ZIcon(ZenjiIcons.gift, size: 24, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.t('Save on your next ride', 'Punguza bei ya safari ijayo'),
                          style: ZenjiType.text(size: 16, weight: FontWeight.w700, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          app.t(
                            'Apply a promo code or pick an offer below.',
                            'Tumia nambari ya ofa au chagua ofa hapa chini.',
                          ),
                          style: ZenjiType.text(
                            size: 13,
                            weight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (pending != null && pending.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: look.action.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    ZIcon(ZenjiIcons.offerApplied, size: 22, color: look.action),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        app.t('Active: $pending', 'Inatumika: $pending'),
                        style: ZenjiType.text(size: 14, weight: FontWeight.w600, color: look.ink),
                      ),
                    ),
                    TextButton(
                      onPressed: () => app.clearPromo(),
                      child: Text(
                        app.t('Clear', 'Futa'),
                        style: ZenjiType.text(size: 13, weight: FontWeight.w700, color: AppColors.error),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            Text(
              app.t('Have a code?', 'Una nambari?'),
              style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.mist),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-_]'))],
                    style: ZenjiType.text(size: 15, weight: FontWeight.w600, color: look.ink),
                    decoration: InputDecoration(
                      hintText: app.t('Enter promo code', 'Weka nambari ya ofa'),
                      filled: true,
                      fillColor: look.subtle,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: look.action, width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _applying ? null : _applyCode,
                  style: FilledButton.styleFrom(
                    backgroundColor: look.action,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: look.action.withValues(alpha: 0.5),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: _applying
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          app.t('Apply', 'Tumia'),
                          style: ZenjiType.text(size: 14, weight: FontWeight.w700, color: Colors.white),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              app.t('Available offers', 'Ofa zinazopatikana'),
              style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.mist),
            ),
            const SizedBox(height: 10),
            if (_loading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator(color: look.action)),
              )
            else if (_error != null && _promos.isEmpty)
              _emptyCard(
                look,
                icon: ZenjiIcons.cloudOff,
                title: app.t('Could not load offers', 'Imeshindikana kupakia ofa'),
                subtitle: _error!,
              )
            else if (_promos.isEmpty)
              _emptyCard(
                look,
                icon: ZenjiIcons.giftOutlined,
                title: app.t('No offers right now', 'Hakuna ofa kwa sasa'),
                subtitle: app.t(
                  'Check back later, or enter a promo code above.',
                  'Rudi baadaye, au weka nambari ya ofa hapo juu.',
                ),
              )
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
                    for (var i = 0; i < _promos.length; i++) ...[
                      _PromoRow(
                        title: _promoTitle(_promos[i]),
                        subtitle: _promoSubtitle(_promos[i]),
                        look: look,
                        onTap: () {
                          final code = (_promos[i]['code'] ?? '').toString();
                          if (code.isEmpty) return;
                          _codeCtrl.text = code;
                          _applyCode();
                        },
                      ),
                      if (i < _promos.length - 1)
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

  Widget _emptyCard(
    ZenjiTheme look, {
    required ZenjiIconData icon,
    required String title,
    required String subtitle,
  }) {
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
            child: Center(child: ZIcon(icon, size: 32, color: look.mist)),
          ),
          const SizedBox(height: 14),
          Text(title, style: ZenjiType.text(size: 16, weight: FontWeight.w700, color: look.ink), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(subtitle, textAlign: TextAlign.center, style: ZenjiType.meta(look.mist)),
        ],
      ),
    );
  }
}

class _PromoRow extends StatelessWidget {
  const _PromoRow({
    required this.title,
    required this.subtitle,
    required this.look,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final ZenjiTheme look;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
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
              child: Center(child: ZIcon(ZenjiIcons.gift, size: 22, color: look.ink)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ZenjiType.text(size: 15, weight: FontWeight.w600, color: look.ink)),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: ZenjiType.meta(look.mist)),
                  ],
                ],
              ),
            ),
            ZIcon(ZenjiIcons.chevron, size: 18, color: look.mist),
          ],
        ),
      ),
    );
  }
}
