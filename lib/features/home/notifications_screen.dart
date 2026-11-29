import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/rider_api.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/utils/tanzania_time.dart';
import '../../providers/app_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loading = true;
  String? _error;
  List<_NotifItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await RiderApi.notifications();
      if (!mounted) return;
      final parsed = raw.map(_NotifItem.fromDynamic).whereType<_NotifItem>().toList();
      parsed.sort((a, b) {
        final aAt = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bAt = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bAt.compareTo(aAt);
      });
      setState(() {
        _items = parsed;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _onTap(_NotifItem item) async {
    if (item.id == null || item.isRead) return;
    setState(() {
      _items = [
        for (final n in _items)
          if (n.id == item.id) n.copyWith(isRead: true) else n,
      ];
    });
    try {
      await RiderApi.markNotificationRead(item.id!);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _items = [
          for (final n in _items)
            if (n.id == item.id) n.copyWith(isRead: false) else n,
        ];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);
    final unread = _items.where((n) => !n.isRead).length;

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
          app.t('Notifications', 'Arifa'),
          style: ZenjiType.text(size: 17, weight: FontWeight.w600, color: look.ink),
        ),
        actions: [
          if (!_loading)
            IconButton(
              onPressed: _load,
              tooltip: app.t('Refresh', 'Onyesha upya'),
              icon: ZIcon(ZenjiIcons.refresh, color: look.ink),
            ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: look.action))
          : _error != null
              ? _ErrorState(message: _error!, onRetry: _load, look: look, app: app)
              : RefreshIndicator(
                  color: look.action,
                  onRefresh: _load,
                  child: _items.isEmpty
                      ? _EmptyState(look: look, app: app)
                      : ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                          children: [
                            if (unread > 0) ...[
                              Text(
                                app.t(
                                  unread == 1 ? '1 unread' : '$unread unread',
                                  unread == 1 ? '1 haijasomwa' : '$unread hazijasomwa',
                                ),
                                style: ZenjiType.meta(look.mist),
                              ),
                              const SizedBox(height: 12),
                            ],
                            ..._groupedSections(app, look),
                          ],
                        ),
                ),
    );
  }

  List<Widget> _groupedSections(AppProvider app, ZenjiTheme look) {
    final now = TanzaniaTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));

    final today = <_NotifItem>[];
    final yesterday = <_NotifItem>[];
    final earlier = <_NotifItem>[];

    for (final item in _items) {
      final at = item.createdAt == null ? null : TanzaniaTime.toEat(item.createdAt!);
      if (at == null) {
        earlier.add(item);
      } else if (!at.isBefore(todayStart)) {
        today.add(item);
      } else if (!at.isBefore(yesterdayStart)) {
        yesterday.add(item);
      } else {
        earlier.add(item);
      }
    }

    final sections = <Widget>[];
    void addSection(String title, List<_NotifItem> items) {
      if (items.isEmpty) return;
      if (sections.isNotEmpty) sections.add(const SizedBox(height: 20));
      sections.add(
        Text(
          title,
          style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.mist),
        ),
      );
      sections.add(const SizedBox(height: 10));
      sections.add(
        Container(
          decoration: BoxDecoration(
            color: look.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: look.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                _NotifRow(
                  item: items[i],
                  look: look,
                  onTap: () => _onTap(items[i]),
                ),
                if (i < items.length - 1)
                  Divider(height: 1, thickness: 1, indent: 68, color: look.line),
              ],
            ],
          ),
        ),
      );
    }

    addSection(app.t('Today', 'Leo'), today);
    addSection(app.t('Yesterday', 'Jana'), yesterday);
    addSection(app.t('Earlier', 'Awali'), earlier);
    return sections;
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.look, required this.app});

  final ZenjiTheme look;
  final AppProvider app;

  @override
  Widget build(BuildContext context) {
    return ListView(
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
                    child: ZIcon(ZenjiIcons.notifications, size: 36, color: look.mist),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  app.t('No notifications yet', 'Hakuna arifa bado'),
                  style: ZenjiType.text(size: 16, weight: FontWeight.w600, color: look.ink),
                ),
                const SizedBox(height: 6),
                Text(
                  app.t(
                    'Ride updates, offers, and account alerts will show up here.',
                    'Taarifa za safari, ofa, na arifa za akaunti zitaonekana hapa.',
                  ),
                  textAlign: TextAlign.center,
                  style: ZenjiType.meta(look.mist),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
    required this.look,
    required this.app,
  });

  final String message;
  final VoidCallback onRetry;
  final ZenjiTheme look;
  final AppProvider app;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: look.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: ZIcon(ZenjiIcons.cloudOff, size: 36, color: look.error),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              app.t('Couldn’t load notifications', 'Imeshindwa kupakia arifa'),
              textAlign: TextAlign.center,
              style: ZenjiType.text(size: 16, weight: FontWeight.w600, color: look.ink),
            ),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: ZenjiType.meta(look.mist)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: look.action,
                foregroundColor: look.onAction,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(app.t('Try again', 'Jaribu tena')),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotifRow extends StatelessWidget {
  const _NotifRow({
    required this.item,
    required this.look,
    required this.onTap,
  });

  final _NotifItem item;
  final ZenjiTheme look;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = item.accent(look);
    final timeLabel = item.relativeTime();

    return Material(
      color: item.isRead ? Colors.transparent : look.action.withValues(alpha: 0.04),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(child: ZIcon(item.icon, size: 22, color: accent)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: ZenjiType.text(
                              size: 15,
                              weight: item.isRead ? FontWeight.w600 : FontWeight.w700,
                              color: look.ink,
                            ),
                          ),
                        ),
                        if (!item.isRead) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 5),
                            decoration: BoxDecoration(
                              color: look.action,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (item.body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: ZenjiType.text(
                          size: 13,
                          weight: FontWeight.w400,
                          height: 1.35,
                          color: look.mist,
                        ),
                      ),
                    ],
                    if (timeLabel.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(timeLabel, style: ZenjiType.meta(look.mist)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotifItem {
  const _NotifItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  final String? id;
  final String title;
  final String body;
  final String type;
  final bool isRead;
  final DateTime? createdAt;

  _NotifItem copyWith({bool? isRead}) {
    return _NotifItem(
      id: id,
      title: title,
      body: body,
      type: type,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  ZenjiIconData get icon {
    switch (type) {
      case 'ride':
      case 'trip':
        return ZenjiIcons.car;
      case 'promo':
      case 'offer':
      case 'promotion':
        return ZenjiIcons.offers;
      case 'wallet':
      case 'payment':
      case 'topup':
        return ZenjiIcons.wallet;
      case 'chat':
      case 'message':
        return ZenjiIcons.chat;
      case 'security':
      case 'account':
        return ZenjiIcons.shield;
      default:
        return ZenjiIcons.notificationsActive;
    }
  }

  Color accent(ZenjiTheme look) {
    switch (type) {
      case 'ride':
      case 'trip':
        return look.action;
      case 'promo':
      case 'offer':
      case 'promotion':
        return look.lagoon;
      case 'wallet':
      case 'payment':
      case 'topup':
        return look.success;
      case 'security':
      case 'account':
        return look.error;
      default:
        return look.action;
    }
  }

  String relativeTime() {
    if (createdAt == null) return '';
    final now = TanzaniaTime.now();
    final at = TanzaniaTime.toEat(createdAt!);
    final diff = now.difference(at);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return TanzaniaTime.format(createdAt, withTime: false);
  }

  static _NotifItem? fromDynamic(dynamic raw) {
    if (raw is! Map) {
      final text = raw?.toString().trim() ?? '';
      if (text.isEmpty) return null;
      return _NotifItem(
        id: null,
        title: text,
        body: '',
        type: 'system',
        isRead: true,
        createdAt: null,
      );
    }

    final map = Map<String, dynamic>.from(raw);
    final title = _pick(map, const ['title', 'subject', 'heading']).trim();
    final body = _pick(map, const ['body', 'message', 'text', 'description', 'content']).trim();
    final fallback = title.isNotEmpty ? title : body;
    if (fallback.isEmpty) return null;

    final idRaw = map['id'] ?? map['_id'] ?? map['notificationId'];
    final type = _pick(map, const ['type', 'category', 'kind']).trim().toLowerCase();
    final readRaw = map['read'] ?? map['isRead'] ?? map['is_read'] ?? map['seen'];
    final isRead = readRaw == true ||
        readRaw == 1 ||
        (readRaw is String && (readRaw.toLowerCase() == 'true' || readRaw == '1'));

    DateTime? createdAt;
    final timeRaw = map['createdAt'] ??
        map['created_at'] ??
        map['timestamp'] ??
        map['sentAt'] ??
        map['sent_at'] ??
        map['date'];
    if (timeRaw is DateTime) {
      createdAt = timeRaw;
    } else if (timeRaw != null) {
      try {
        createdAt = DateTime.parse(timeRaw.toString().replaceFirst(' ', 'T'));
      } catch (_) {
        createdAt = null;
      }
    }

    return _NotifItem(
      id: idRaw?.toString(),
      title: title.isNotEmpty ? title : 'Update',
      body: title.isNotEmpty ? body : '',
      type: type.isEmpty ? 'system' : type,
      isRead: isRead,
      createdAt: createdAt,
    );
  }

  static String _pick(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value != null && value.toString().trim().isNotEmpty) return value.toString();
    }
    return '';
  }
}
