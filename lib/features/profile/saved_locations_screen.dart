import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/widgets/places_autocomplete_field.dart';
import '../../models/user_model.dart';
import '../../providers/app_provider.dart';

class SavedLocationsScreen extends StatelessWidget {
  const SavedLocationsScreen({super.key});

  ZenjiIconData _icon(String label) {
    switch (label.toLowerCase()) {
      case 'home':
        return ZenjiIcons.homeOutlined;
      case 'work':
        return ZenjiIcons.work;
      case 'hotel':
        return ZenjiIcons.hotel;
      default:
        return ZenjiIcons.locationOutlined;
    }
  }

  Future<void> _remove(BuildContext context, SavedLocationModel location, AppProvider app) async {
    final look = ZenjiTheme.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: look.card,
        title: Text(app.t('Remove location?', 'Ondoa mahali?')),
        content: Text(
          app.t(
            'Remove ${location.label} from saved places?',
            'Ondoa ${location.label} kutoka mahali uliyohifadhi?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(app.t('Cancel', 'Ghairi')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              app.t('Remove', 'Ondoa'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      try {
        await app.removeSavedLocation(location.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(app.t('Location removed.', 'Mahali kumeondolewa.'))),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
          );
        }
      }
    }
  }

  Future<void> _add(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _AddSavedLocationPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);
    final locations = app.user?.savedLocations ?? const <SavedLocationModel>[];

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
          app.t('Saved places', 'Mahali uliyohifadhi'),
          style: ZenjiType.text(size: 17, weight: FontWeight.w600, color: look.ink),
        ),
        actions: [
          IconButton(
            onPressed: () => _add(context),
            tooltip: app.t('Add place', 'Ongeza mahali'),
            icon: ZIcon(ZenjiIcons.locationAdd, color: look.action),
          ),
        ],
      ),
      body: locations.isEmpty
          ? Center(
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
                        child: ZIcon(ZenjiIcons.locationOff, size: 36, color: look.mist),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      app.t('No saved places', 'Hakuna mahali uliyohifadhi'),
                      style: ZenjiType.text(size: 16, weight: FontWeight.w600, color: look.ink),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      app.t('Add home, work, or other places for faster booking.', 'Ongeza nyumbani, kazini, au mahali pengine kwa kuagiza haraka.'),
                      textAlign: TextAlign.center,
                      style: ZenjiType.meta(look.mist),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => _add(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: look.action,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      icon: const ZIcon(ZenjiIcons.add, size: 18, color: Colors.white),
                      label: Text(
                        app.t('Add place', 'Ongeza mahali'),
                        style: ZenjiType.text(size: 15, weight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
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
                      for (var i = 0; i < locations.length; i++) ...[
                        _LocationRow(
                          icon: _icon(locations[i].label),
                          title: locations[i].label,
                          subtitle: locations[i].address,
                          look: look,
                          onDelete: () => _remove(context, locations[i], app),
                        ),
                        if (i < locations.length - 1)
                          Divider(height: 1, thickness: 1, indent: 68, color: look.line),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () => _add(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: look.action,
                    side: BorderSide(color: look.action, width: 1.4),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: ZIcon(ZenjiIcons.add, size: 18, color: look.action),
                  label: Text(
                    app.t('Add place', 'Ongeza mahali'),
                    style: ZenjiType.text(size: 15, weight: FontWeight.w700, color: look.action),
                  ),
                ),
              ],
            ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  const _LocationRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.look,
    required this.onDelete,
  });

  final ZenjiIconData icon;
  final String title;
  final String subtitle;
  final ZenjiTheme look;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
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
            child: Center(child: ZIcon(icon, size: 22, color: look.ink)),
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
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ZenjiType.meta(look.mist),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Remove',
            icon: const ZIcon(ZenjiIcons.deleteOutline, size: 20, color: AppColors.error),
          ),
        ],
      ),
    );
  }
}

class _AddSavedLocationPage extends StatefulWidget {
  const _AddSavedLocationPage();

  @override
  State<_AddSavedLocationPage> createState() => _AddSavedLocationPageState();
}

class _AddSavedLocationPageState extends State<_AddSavedLocationPage> {
  final _addressCtrl = TextEditingController();
  String _label = 'Home';
  double? _lat;
  double? _lng;
  String _display = '';
  bool _saving = false;

  @override
  void dispose() {
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = context.read<AppProvider>();
    if (_lat == null || _lng == null || _display.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(app.t(
            'Select a place from the suggestions first.',
            'Chagua mahali kutoka kwenye mapendekezo kwanza.',
          )),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final user = app.user;
      await app.addSavedLocation(
        SavedLocationModel(
          id: '',
          label: _label,
          address: _display,
          island: user?.island ?? '',
          region: user?.region ?? '',
          district: user?.district ?? '',
          ward: user?.ward ?? '',
          lat: _lat,
          lng: _lng,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t('Location saved.', 'Mahali kumehifadhiwa.'))),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);

    final labelOptions = <String, String>{
      'Home': app.t('Home', 'Nyumbani'),
      'Work': app.t('Work', 'Kazini'),
      'Hotel': app.t('Hotel', 'Hoteli'),
      'Other': app.t('Other', 'Nyingine'),
    };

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
          app.t('Add place', 'Ongeza mahali'),
          style: ZenjiType.text(size: 17, weight: FontWeight.w600, color: look.ink),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text(
            app.t('Label', 'Lebo'),
            style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.mist),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: look.subtle,
              borderRadius: BorderRadius.circular(16),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _label,
                isExpanded: true,
                icon: ZIcon(ZenjiIcons.arrowDown, color: look.mist, size: 20),
                style: ZenjiType.text(size: 15, weight: FontWeight.w500, color: look.ink),
                dropdownColor: look.card,
                items: labelOptions.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _label = v);
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            app.t('Search location', 'Tafuta mahali'),
            style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.mist),
          ),
          const SizedBox(height: 10),
          PlacesAutocompleteField(
            controller: _addressCtrl,
            hint: app.t('Search in Tanzania…', 'Tafuta Tanzania…'),
            onSelected: (sel) {
              setState(() {
                _lat = sel.lat;
                _lng = sel.lng;
                _display = sel.displayName;
                _addressCtrl.text = sel.displayName;
              });
            },
          ),
          if (_display.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: look.action.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  ZIcon(ZenjiIcons.check, size: 20, color: look.action),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _display,
                      style: ZenjiType.text(size: 13, weight: FontWeight.w500, color: look.ink),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              backgroundColor: look.action,
              foregroundColor: Colors.white,
              disabledBackgroundColor: look.action.withValues(alpha: 0.5),
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: _saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(
                    app.t('Save place', 'Hifadhi mahali'),
                    style: ZenjiType.text(size: 16, weight: FontWeight.w700, color: Colors.white),
                  ),
          ),
        ],
      ),
    );
  }
}
