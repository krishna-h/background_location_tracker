import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass.dart';
import '../../../viewmodels/tracking_viewmodel.dart';
import 'section_title.dart';

/// "The Algorithm Flow" — the five steps, lighting up live as each completes.
class FlowCard extends ConsumerWidget {
  const FlowCard({super.key});

  static const _steps = [
    (
      Icons.location_on_rounded,
      'Request Permission',
      'Foreground & background location access',
    ),
    (
      Icons.settings_rounded,
      'Start Location Service',
      'Configure accuracy & update interval',
    ),
    (
      Icons.satellite_alt_rounded,
      'Get Location Updates',
      'GPS, Wi-Fi, cell tower',
    ),
    (
      Icons.cloud_upload_rounded,
      'Process the Data',
      'Filter, batch & send to server',
    ),
    (
      Icons.battery_charging_full_rounded,
      'Manage Resources',
      'Handle battery & stop when not needed',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trackingViewModelProvider);
    final done = state.completedSteps;

    final details = [
      state.permission.label,
      state.isTracking ? 'Running · ${state.mode.label} mode' : 'Stopped',
      state.points.isEmpty
          ? 'Waiting for first fix'
          : '${state.points.length} updates received',
      '${state.uploadedCount} sent · ${state.pendingCount} queued',
      state.mode.description.split('.').first,
    ];

    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(
            icon: Icons.account_tree_rounded,
            title: 'The Algorithm Flow',
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _steps.length; i++)
            _StepRow(
              index: i + 1,
              icon: _steps[i].$1,
              title: _steps[i].$2,
              subtitle: done[i] ? details[i] : _steps[i].$3,
              done: done[i],
              isLast: i == _steps.length - 1,
            ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.index,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.isLast,
  });

  final int index;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool done;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final inactive = context.onSurface.withValues(
      alpha: context.isDark ? 0.12 : 0.08,
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              const SizedBox(height: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: done ? AppColors.brandGradient : null,
                  color: done ? null : inactive,
                  boxShadow: done
                      ? [
                          BoxShadow(
                            color: AppColors.violet.withValues(alpha: 0.5),
                            blurRadius: 10,
                          ),
                        ]
                      : null,
                ),
                child: done
                    ? const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: Colors.white,
                      )
                    : Text(
                        '$index',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: context.muted,
                        ),
                      ),
              ),
              if (!isLast)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: done ? AppColors.brandGradient : null,
                      color: done ? null : inactive,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: context.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(fontSize: 12, color: context.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    icon,
                    size: 22,
                    color: done ? AppColors.cyan : context.muted,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
