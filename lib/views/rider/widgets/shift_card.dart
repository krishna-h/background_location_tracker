import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass.dart';
import '../../../viewmodels/rider_viewmodel.dart';
import '../../home/widgets/formatters.dart';

/// Online / offline switch with the shift timer.
class ShiftCard extends ConsumerStatefulWidget {
  const ShiftCard({super.key});

  @override
  ConsumerState<ShiftCard> createState() => _ShiftCardState();
}

class _ShiftCardState extends ConsumerState<ShiftCard> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (ref.read(riderViewModelProvider).isOnline) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(riderViewModelProvider);
    final online = s.isOnline;
    final color = online ? AppColors.green : context.muted;
    final since = s.shiftStartedAt;

    return GlassContainer(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      tint: online ? AppColors.green : null,
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: online
                  ? [BoxShadow(color: color, blurRadius: 10)]
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  online ? "You're online" : "You're offline",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: context.onSurface,
                  ),
                ),
                Text(
                  online && since != null
                      ? 'On shift ${formatDuration(DateTime.now().difference(since))}'
                      : 'Go online to receive delivery requests',
                  style: TextStyle(fontSize: 12, color: context.muted),
                ),
              ],
            ),
          ),
          GlassButton(
            size: GlassButtonSize.small,
            loading: s.isGoingOnline,
            gradient: online ? AppColors.stopGradient : AppColors.brandGradient,
            icon: Icons.power_settings_new_rounded,
            label: online ? 'Go offline' : 'Go online',
            onPressed: ref.read(riderViewModelProvider.notifier).toggleOnline,
          ),
        ],
      ),
    );
  }
}
