import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass.dart';
import '../../../viewmodels/tracking_viewmodel.dart';
import 'formatters.dart';
import 'section_title.dart';

/// Step 4 — batched upload to the server.
class SyncCard extends ConsumerWidget {
  const SyncCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(trackingViewModelProvider);

    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            icon: Icons.cloud_sync_rounded,
            title: 'Server Sync',
            trailing: GlassButton(
              size: GlassButtonSize.small,
              icon: Icons.sync_rounded,
              label: 'Sync now',
              loading: s.isSyncing,
              onPressed: s.pendingCount == 0
                  ? null
                  : ref.read(trackingViewModelProvider.notifier).syncNow,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _metric(
                context,
                '${s.uploadedCount}',
                'Uploaded',
                AppColors.green,
              ),
              _metric(context, '${s.pendingCount}', 'Queued', AppColors.amber),
              _metric(
                context,
                s.lastSyncAt == null ? '—' : formatClock(s.lastSyncAt!),
                'Last sync',
                AppColors.cyan,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metric(
    BuildContext context,
    String value,
    String label,
    Color color,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 12, color: context.muted)),
        ],
      ),
    );
  }
}
