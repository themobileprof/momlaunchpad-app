import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/notifications_provider.dart';
import '../screens/notifications_screen.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import 'app_button.dart';
import 'glass_container.dart';

/// Home card when there are unread health-center inbox messages.
class FacilityInboxBanner extends ConsumerWidget {
  const FacilityInboxBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(notificationsProvider).facilityUnread;
    if (count <= 0) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.spaceMD,
        AppSpacing.spaceMD,
        AppSpacing.spaceMD,
        0,
      ),
      child: GlassContainer(
        opacity: 0.92,
        padding: const EdgeInsets.all(AppSpacing.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.local_hospital_outlined,
                    color: context.appAccent, size: 22),
                const SizedBox(width: AppSpacing.spaceSM),
                Expanded(
                  child: Text(
                    'Health center',
                    style: AppTypography.bodyTextMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.spaceSM),
            Text(
              count == 1
                  ? 'You have a new message from your health center'
                  : 'You have $count new messages from your health center',
              style: AppTypography.bodyText.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Open Updates to read broadcasts and notes from your clinic.',
              style: AppTypography.caption.copyWith(color: context.appInkSubtle),
            ),
            const SizedBox(height: AppSpacing.spaceMD),
            AppButton(
              label: 'Read messages',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const NotificationsScreen(initialTab: 'facility'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
