import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mirrorline/core/data/models/call_event.dart';
import 'package:mirrorline/core/data/models/notification_event.dart';
import 'package:mirrorline/core/data/models/sms_message.dart';
import 'package:mirrorline/features/calls/call_facade.dart';
import 'package:mirrorline/features/notifications/notification_facade.dart';
import 'package:mirrorline/features/sms/sms_facade.dart';
import 'package:mirrorline/shared/pagination/paginated_list_state.dart';

/// One entry in the unified Home Feed -- wraps a call, SMS or mirrored
/// notification event so the feed can merge and sort all three by
/// timestamp without caring which kind each one is.
sealed class HomeFeedItem {
  DateTime get timestamp;

  String get id;
}

class CallFeedItem extends HomeFeedItem {
  final CallEvent event;

  CallFeedItem(this.event);

  @override
  DateTime get timestamp => event.timestamp;

  @override
  String get id => event.id;
}

class SmsFeedItem extends HomeFeedItem {
  final SmsMessage message;

  SmsFeedItem(this.message);

  @override
  DateTime get timestamp => message.timestamp;

  @override
  String get id => message.id;
}

class NotificationFeedItem extends HomeFeedItem {
  final NotificationEvent event;

  NotificationFeedItem(this.event);

  @override
  DateTime get timestamp => event.timestamp;

  @override
  String get id => event.id;
}

/// Merges callFacadeProvider + smsFacadeProvider + notificationFacadeProvider
/// into one chronological stream, newest first. Read-only by design (see
/// HomeFeedScreen) -- this is a flat view for browsing, not a place to
/// mutate any of the three underlying lists.
final homeFeedProvider = Provider<List<HomeFeedItem>>((ref) {
  final calls = ref.watch(callFacadeProvider);
  final sms = ref.watch(smsFacadeProvider);
  final notifications = ref.watch(notificationFacadeProvider);

  final items = <HomeFeedItem>[
    ...calls.map(CallFeedItem.new),
    ...sms.map(SmsFeedItem.new),
    ...notifications.map(NotificationFeedItem.new),
  ];
  items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
  return items;
});

/// Paginated home feed: fetches 25 from each source in parallel,
/// merges by timestamp DESC, truncates to 25. loadMore advances
/// all 3 offsets and re-merges.
final homeFeedPaginatedProvider =
    StateNotifierProvider<HomeFeedPaginated, PaginatedListState<HomeFeedItem>>((
      ref,
    ) {
      final notifier = HomeFeedPaginated(ref);
      Future.microtask(() => notifier.loadInitial());
      ref.listen(callFacadeProvider, (before, after) {
        if (before != null && after.length < before.length) {
          notifier.afterDeletion();
        } else {
          unawaited(notifier.refresh());
        }
      });
      ref.listen(smsFacadeProvider, (before, after) {
        if (before != null && after.length < before.length) {
          notifier.afterDeletion();
        } else {
          unawaited(notifier.refresh());
        }
      });
      ref.listen(notificationFacadeProvider, (before, after) {
        if (before != null && after.length < before.length) {
          notifier.afterDeletion();
        } else {
          unawaited(notifier.refresh());
        }
      });
      return notifier;
    });

class HomeFeedPaginated
    extends StateNotifier<PaginatedListState<HomeFeedItem>> {
  HomeFeedPaginated(this.ref) : super(PaginatedListState<HomeFeedItem>());

  final Ref ref;
  int _revision = 0;
  bool _usingSnapshot = false;

  // A fresh database page cannot say which old rows were deleted. Rebase
  // pagination on the complete facade lists after an explicit deletion.
  void afterDeletion({bool more = false}) {
    if (!mounted) return;
    _usingSnapshot = true;
    ++_revision;
    final all = _mergeAndSort(
      ref.read(callFacadeProvider),
      ref.read(smsFacadeProvider),
      ref.read(notificationFacadeProvider),
    );
    final count =
        (state.items.length < kDefaultPageSize
            ? kDefaultPageSize
            : state.items.length) +
        (more ? kDefaultPageSize : 0);
    state = PaginatedListState<HomeFeedItem>(
      items: all.take(count).toList(),
      hasLoadedInitial: true,
      hasReachedEnd: all.length <= count,
    );
  }

  Future<void> loadInitial() async {
    if (!mounted || state.isLoading) return;
    final request = ++_revision;
    state = state.copyWith(isLoading: true);
    try {
      final since = yesterdayStart();
      final callFuture = ref
          .read(callFacadeProvider.notifier)
          .loadRecent(limit: kDefaultPageSize, since: since);
      final smsFuture = ref
          .read(smsFacadeProvider.notifier)
          .loadRecent(limit: kDefaultPageSize, since: since);
      final notifFuture = ref
          .read(notificationFacadeProvider.notifier)
          .loadRecent(limit: kDefaultPageSize, since: since);

      final calls = await callFuture;
      final sms = await smsFuture;
      final notifications = await notifFuture;
      if (!mounted || request != _revision) return;

      final merged = _mergeAndSort(calls, sms, notifications);
      final visible = merged.length > kDefaultPageSize
          ? kDefaultPageSize
          : merged.length;
      final hasMore =
          calls.length >= kDefaultPageSize ||
          sms.length >= kDefaultPageSize ||
          notifications.length >= kDefaultPageSize;
      state = PaginatedListState<HomeFeedItem>(
        items: merged.sublist(0, visible),
        isLoading: false,
        hasReachedEnd: !hasMore && visible == merged.length,
        pageOffset: 0,
      );
      _callOffset = calls.length;
      _smsOffset = sms.length;
      _notifOffset = notifications.length;
    } catch (e) {
      if (!mounted || request != _revision) return;
      state = state.copyWith(isLoading: false);
      rethrow;
    }
  }

  Future<void> loadMore() async {
    if (!mounted || state.isLoading || state.hasReachedEnd) return;
    if (_usingSnapshot) {
      afterDeletion(more: true);
      return;
    }
    final request = ++_revision;
    state = state.copyWith(isLoading: true);
    try {
      final callFuture = ref
          .read(callFacadeProvider.notifier)
          .loadOlder(limit: kDefaultPageSize, offset: _callOffset);
      final smsFuture = ref
          .read(smsFacadeProvider.notifier)
          .loadOlder(limit: kDefaultPageSize, offset: _smsOffset);
      final notifFuture = ref
          .read(notificationFacadeProvider.notifier)
          .loadOlder(limit: kDefaultPageSize, offset: _notifOffset);

      final calls = await callFuture;
      final sms = await smsFuture;
      final notifications = await notifFuture;
      if (!mounted || request != _revision) return;

      final merged = _mergeAndSort(calls, sms, notifications);
      final combined = [...state.items, ...merged]
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      final visible = combined.length > kDefaultPageSize * 2
          ? kDefaultPageSize * 2
          : combined.length;
      final hasReachedEnd =
          calls.length < kDefaultPageSize &&
          sms.length < kDefaultPageSize &&
          notifications.length < kDefaultPageSize;
      state = PaginatedListState<HomeFeedItem>(
        items: combined.sublist(0, visible),
        isLoading: false,
        hasReachedEnd: hasReachedEnd,
        pageOffset: 0,
      );
      _callOffset += calls.length;
      _smsOffset += sms.length;
      _notifOffset += notifications.length;
    } catch (e) {
      if (!mounted || request != _revision) return;
      state = state.copyWith(isLoading: false);
      rethrow;
    }
  }

  List<HomeFeedItem> _mergeAndSort(
    List<CallEvent> calls,
    List<SmsMessage> sms,
    List<NotificationEvent> notifications,
  ) {
    final items = <HomeFeedItem>[
      ...calls.map(CallFeedItem.new),
      ...sms.map(SmsFeedItem.new),
      ...notifications.map(NotificationFeedItem.new),
    ];
    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items;
  }

  /// Re-fetches the recent window from all three sources and merges any
  /// new items into the already-loaded list (deduped by id) so live
  /// updates from the socket appear without an app restart.
  Future<void> refresh() async {
    if (!mounted) return;
    if (_usingSnapshot) {
      afterDeletion();
      return;
    }
    final request = ++_revision;
    state = state.copyWith(isLoading: true);
    try {
      final since = yesterdayStart();
      final callFuture = ref
          .read(callFacadeProvider.notifier)
          .loadRecent(limit: kDefaultPageSize, since: since);
      final smsFuture = ref
          .read(smsFacadeProvider.notifier)
          .loadRecent(limit: kDefaultPageSize, since: since);
      final notifFuture = ref
          .read(notificationFacadeProvider.notifier)
          .loadRecent(limit: kDefaultPageSize, since: since);

      final calls = await callFuture;
      final sms = await smsFuture;
      final notifications = await notifFuture;
      if (!mounted || request != _revision) return;

      final fresh = _mergeAndSort(calls, sms, notifications);
      final merged = dedupeById([...fresh, ...state.items], (i) => i.id)
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      state = PaginatedListState<HomeFeedItem>(
        items: merged,
        isLoading: false,
        hasReachedEnd: state.hasReachedEnd,
        pageOffset: state.pageOffset,
      );
    } catch (e) {
      if (!mounted || request != _revision) return;
      state = state.copyWith(isLoading: false);
      rethrow;
    }
  }

  int _callOffset = 0;
  int _smsOffset = 0;
  int _notifOffset = 0;
}
