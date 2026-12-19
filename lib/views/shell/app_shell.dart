import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/gradient_background.dart';
import '../../viewmodels/rider_viewmodel.dart';
import '../../viewmodels/tracking_viewmodel.dart';
import '../history/history_view.dart';
import '../home/home_view.dart';
import '../rider/rider_view.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  int _tab = 0;

  static const _tabs = [
    (Icons.delivery_dining_rounded, 'Rider'),
    (Icons.receipt_long_rounded, 'History'),
    (Icons.satellite_alt_rounded, 'Tracking'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The rider may have changed permission in Settings while away.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(trackingViewModelProvider.notifier).refreshPermission();
    }
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg, style: const TextStyle(color: Colors.white)),
          behavior: SnackBarBehavior.floating,
          // Stay above the nav bar (and the pinned delivery button).
          margin: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            _tab == 0 && ref.read(riderViewModelProvider).active != null
                ? 180
                : 100,
          ),
          backgroundColor: context.isDark
              ? const Color(0xFF2A2060)
              : const Color(0xFF1E1B4B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(trackingViewModelProvider.select((s) => s.message), (_, msg) {
      if (msg == null) return;
      _showMessage(msg);
      ref.read(trackingViewModelProvider.notifier).dismissMessage();
    });
    ref.listen(riderViewModelProvider.select((s) => s.message), (_, msg) {
      if (msg == null) return;
      _showMessage(msg);
      ref.read(riderViewModelProvider.notifier).dismissMessage();
    });
    // Jump to the Rider tab when an offer arrives.
    ref.listen(riderViewModelProvider.select((s) => s.offer?.id), (prev, id) {
      if (id != null && prev != id && _tab != 0) setState(() => _tab = 0);
    });

    return Scaffold(
      extendBody: true,
      body: GradientBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _tab,
            children: const [RiderView(), HistoryView(), TrackingView()],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: GlassContainer(
          padding: const EdgeInsets.all(6),
          borderRadius: 26,
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: _NavItem(
                    icon: _tabs[i].$1,
                    label: _tabs[i].$2,
                    selected: i == _tab,
                    onTap: () => setState(() => _tab = i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: selected ? AppColors.brandGradient : null,
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.violet.withValues(alpha: 0.4),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? Colors.white : context.muted,
              ),
              if (selected) ...[
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
