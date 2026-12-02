import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_notification.dart';
import '../providers/notifications_provider.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../widgets/widgets.dart';

/// Updates inbox — health center messages + rewards.
class NotificationsScreen extends ConsumerStatefulWidget {
  final String? initialTab; // all | facility | rewards

  const NotificationsScreen({super.key, this.initialTab});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  late String _tab;

  @override
  void initState() {
    super.initState();
    _tab = switch (widget.initialTab) {
      'facility' || 'rewards' => widget.initialTab!,
      _ => 'all',
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationsProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);
    final hasUnread = state.unread > 0;

    return Scaffold(
      backgroundColor: context.appCanvas,
      appBar: MomAppBar(
        pageTitle: 'Updates',
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: () =>
                  ref.read(notificationsProvider.notifier).markAllRead(),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.spaceMD,
              AppSpacing.spaceSM,
              AppSpacing.spaceMD,
              0,
            ),
            child: Wrap(
              spacing: AppSpacing.spaceSM,
              runSpacing: AppSpacing.spaceSM,
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _tab == 'all',
                  onTap: () => setState(() => _tab = 'all'),
                ),
                _FilterChip(
                  label: 'Health center',
                  selected: _tab == 'facility',
                  badge: state.facilityUnread,
                  onTap: () => setState(() => _tab = 'facility'),
                ),
                _FilterChip(
                  label: 'Rewards',
                  selected: _tab == 'rewards',
                  onTap: () => setState(() => _tab = 'rewards'),
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody(state)),
        ],
      ),
    );
  }

  List<UserNotification> _filtered(NotificationsState state) {
    if (_tab == 'facility') {
      return state.items.where(isFacilityNotification).toList();
    }
    if (_tab == 'rewards') {
      return state.items.where(isRewardNotification).toList();
    }
    return state.items;
  }

  Widget _buildBody(NotificationsState state) {
    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorState(
        title: state.error!,
        onRetry: () => ref.read(notificationsProvider.notifier).load(),
      );
    }

    final items = _filtered(state);
    if (items.isEmpty) {
      final empty = switch (_tab) {
        'facility' => (
            'No health center messages yet',
            'When your clinic sends an update, it shows up here.',
            Icons.local_hospital_outlined,
          ),
        'rewards' => (
            'No rewards yet',
            'Airtime, discounts, and referral rewards show up here.',
            Icons.card_giftcard_outlined,
          ),
        _ => (
            'No updates yet',
            'Health center messages and rewards will show up here.',
            Icons.mail_outline_rounded,
          ),
      };
      return EmptyState(
        icon: empty.$3,
        title: empty.$1,
        description: empty.$2,
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(notificationsProvider.notifier).load(),
      child: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.spaceMD),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.spaceSM),
        itemBuilder: (context, index) =>
            _NotificationTile(notification: items[index]),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? context.appPrimary.withValues(alpha: 0.12)
          : context.appSurface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? context.appPrimary
                  : context.appInkSubtle.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: selected ? context.appInk : context.appInkSubtle,
                ),
              ),
              if (badge > 0) ...[
                const SizedBox(width: 6),
                Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: context.appPrimary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge > 99 ? '99+' : '$badge',
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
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

class _NotificationTile extends ConsumerWidget {
  final UserNotification notification;

  const _NotificationTile({required this.notification});

  IconData get _icon {
    if (notification.type == 'facility_announcement') {
      return Icons.local_hospital_rounded;
    }
    if (notification.type == 'facility_direct') {
      return Icons.chat_bubble_rounded;
    }
    if (notification.type == 'referral_reward') {
      return Icons.card_giftcard_rounded;
    }
    switch (notification.rewardKind) {
      case 'topup_code':
        return Icons.phone_android_rounded;
      case 'store_discount':
        return Icons.local_offer_rounded;
      default:
        return notification.type == 'reward'
            ? Icons.card_giftcard_rounded
            : Icons.notifications_rounded;
    }
  }

  String? get _facilityCaption {
    if (!isFacilityNotification(notification)) return null;
    final name = notification.payload['facility_name']?.toString().trim();
    final kind =
        notification.type == 'facility_direct' ? 'Direct message' : 'Broadcast';
    if (name != null && name.isNotEmpty) return '$kind · $name';
    return '$kind · Your health center';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = notification.isUnread;
    return AppCard(
      onTap: unread
          ? () => ref
              .read(notificationsProvider.notifier)
              .markRead(notification.id)
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.appPrimary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_icon, color: context.appPrimary, size: 22),
          ),
          const SizedBox(width: AppSpacing.spaceSM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_facilityCaption != null)
                  Text(
                    _facilityCaption!,
                    style: AppTypography.caption
                        .copyWith(color: context.appInkSubtle),
                  ),
                Text(notification.title, style: AppTypography.bodyTextMedium),
                const SizedBox(height: 4),
                Text(
                  notification.body,
                  style: AppTypography.caption
                      .copyWith(color: context.appInkSubtle),
                ),
                if (notification.hasRewardDetail)
                  _RewardDetail(notification: notification),
                const SizedBox(height: 6),
                Text(
                  MaterialLocalizations.of(context)
                      .formatShortDate(notification.createdAt.toLocal()),
                  style: AppTypography.caption
                      .copyWith(color: context.appInkSubtle),
                ),
              ],
            ),
          ),
          if (unread)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 6, left: AppSpacing.spaceXS),
              decoration: BoxDecoration(
                color: context.appPrimary,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}

class _RewardDetail extends StatelessWidget {
  final UserNotification notification;

  const _RewardDetail({required this.notification});

  Future<void> _copyCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Code copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = [notification.value, notification.provider]
        .where((e) => e != null && e.isNotEmpty)
        .join(' · ');
    final code = notification.code;
    final expiresAt = notification.expiresAt;

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.spaceSM),
      padding: const EdgeInsets.all(AppSpacing.spaceSM),
      decoration: BoxDecoration(
        color: context.appPrimary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadius.radiusSmall),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (meta.isNotEmpty)
            Text(meta, style: AppTypography.bodyTextMedium),
          if (code != null) ...[
            if (meta.isNotEmpty) const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    code,
                    style: AppTypography.bodyTextMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _copyCode(context, code),
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                ),
              ],
            ),
          ],
          if (expiresAt != null)
            Text(
              'Expires ${MaterialLocalizations.of(context).formatShortDate(expiresAt.toLocal())}',
              style: AppTypography.caption.copyWith(color: context.appInkSubtle),
            ),
        ],
      ),
    );
  }
}
