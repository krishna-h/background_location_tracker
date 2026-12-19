import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass.dart';
import '../../../viewmodels/theme_viewmodel.dart';

class HomeHeader extends ConsumerWidget {
  const HomeHeader({
    super.key,
    this.overline = 'Background',
    this.title = 'Location Tracker',
    this.icon = Icons.near_me_rounded,
  });

  final String overline;
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeViewModelProvider);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.violet.withValues(alpha: 0.45),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                overline,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: context.muted,
                ),
              ),
              ShaderMask(
                shaderCallback: (r) => AppColors.brandGradient.createShader(r),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ),
        ),
        GlassSegmented<ThemeMode>(
          compact: true,
          values: const [ThemeMode.light, ThemeMode.system, ThemeMode.dark],
          selected: themeMode,
          onChanged: ref.read(themeViewModelProvider.notifier).setMode,
          labelOf: (m) => switch (m) {
            ThemeMode.light => 'Light mode',
            ThemeMode.dark => 'Dark mode',
            ThemeMode.system => 'System theme',
          },
          iconOf: (m) => switch (m) {
            ThemeMode.light => Icons.light_mode_rounded,
            ThemeMode.dark => Icons.dark_mode_rounded,
            ThemeMode.system => Icons.brightness_auto_rounded,
          },
        ),
      ],
    );
  }
}
