import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers/providers.dart';
import '../data/models/location_point.dart';
import '../data/models/tracking_mode.dart';
import '../data/models/tracking_state.dart';
import '../data/repositories/location_repository.dart';
import '../data/services/location_service.dart';

final trackingViewModelProvider =
    NotifierProvider<TrackingViewModel, TrackingState>(TrackingViewModel.new);

/// Orchestrates the 5-step background-location algorithm for the view.
class TrackingViewModel extends Notifier<TrackingState> {
  /// Fixes worse than this are dropped during processing.
  static const double maxAcceptedAccuracy = 50;

  /// Keep the in-memory trail bounded.
  static const int maxTrailPoints = 2000;

  late LocationService _service;
  late LocationRepository _repository;
  StreamSubscription<LocationPoint>? _subscription;

  /// Attached to every uploaded point (set by the rider flow).
  Map<String, Object?> _uploadTags = const {};

  void setUploadTags(Map<String, Object?> tags) => _uploadTags = tags;

  @override
  TrackingState build() {
    _service = ref.watch(locationServiceProvider);
    _repository = ref.watch(locationRepositoryProvider);
    ref.onDispose(() => _subscription?.cancel());
    Future.microtask(refreshPermission);
    return const TrackingState();
  }

  // ── Step 1: permissions ────────────────────────────────────────────────
  Future<void> refreshPermission() async {
    final permission = await _service.checkPermission();
    if (!ref.mounted) return;
    state = state.copyWith(permission: permission);
  }

  Future<bool> requestPermission() async {
    final permission = await _service.requestPermission();
    if (!ref.mounted) return false;
    state = state.copyWith(
      permission: permission,
      message: () => switch (permission) {
        AppLocationPermission.deniedForever =>
          'Location is blocked. Enable it in Settings.',
        AppLocationPermission.denied => 'Location permission denied.',
        AppLocationPermission.whileInUse => 'Granted while in use. Choose "Allow all the time" for full background tracking.',
        _ => null,
      },
    );
    return permission.isGranted;
  }

  Future<void> openSettings() => _service.openAppSettings();

  // ── Steps 2 & 3: start service, receive updates ────────────────────────
  Future<void> start() async {
    if (state.isTracking || state.isBusy) return;
    state = state.copyWith(
      status: TrackingStatus.starting,
      message: () => null,
    );

    if (!await _service.isServiceEnabled()) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: TrackingStatus.error,
        message: () => 'Location services are off. Turn on GPS to continue.',
      );
      await _service.openLocationSettings();
      return;
    }

    if (!state.permission.isGranted && !await requestPermission()) {
      if (!ref.mounted) return;
      state = state.copyWith(status: TrackingStatus.idle);
      return;
    }
    if (!ref.mounted) return;

    _repository.clear();
    state = state.copyWith(
      points: const [],
      distanceMeters: 0,
      filteredCount: 0,
      uploadedCount: 0,
      pendingCount: 0,
      startedAt: () => DateTime.now(),
      stoppedAt: () => null,
      lastSyncAt: () => null,
    );
    _subscribe();
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    if (!ref.mounted) return;
    state = state.copyWith(
      status: TrackingStatus.idle,
      stoppedAt: () => DateTime.now(),
    );
    await syncNow(); // Don't lose the tail of the trip.
  }

  Future<void> toggle() => state.isTracking ? stop() : start();

  // ── Step 5: battery / interval management ──────────────────────────────
  void setMode(TrackingMode mode) {
    if (mode == state.mode) return;
    state = state.copyWith(mode: mode);
    // Re-subscribe so the OS applies the new accuracy/interval immediately.
    if (state.isTracking) _subscribe();
  }

  void _subscribe() {
    _subscription?.cancel();
    _subscription = _service
        .positionStream(state.mode)
        .listen(
          _onLocation,
          onError: (Object e) {
            state = state.copyWith(
              status: TrackingStatus.error,
              message: () => 'Location stream error: $e',
            );
          },
        );
    state = state.copyWith(status: TrackingStatus.tracking);
  }

  // ── Step 4: process & send ─────────────────────────────────────────────
  void _onLocation(LocationPoint point) {
    if (point.accuracy > maxAcceptedAccuracy) {
      state = state.copyWith(filteredCount: state.filteredCount + 1);
      return;
    }

    final previous = state.current;
    final added = previous == null
        ? 0.0
        : LocationService.distanceBetween(previous, point);

    final trail = [...state.points, point];
    if (trail.length > maxTrailPoints) trail.removeAt(0);

    _repository.add(point, tags: _uploadTags);
    state = state.copyWith(
      points: trail,
      distanceMeters: state.distanceMeters + added,
      pendingCount: _repository.pendingCount,
    );

    if (_repository.shouldFlush) syncNow();
  }

  Future<void> syncNow() async {
    if (state.isSyncing || _repository.pendingCount == 0) return;
    state = state.copyWith(isSyncing: true);
    try {
      final sent = await _repository.flush();
      if (!ref.mounted) return;
      state = state.copyWith(
        uploadedCount: state.uploadedCount + sent,
        lastSyncAt: () => DateTime.now(),
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(message: () => 'Sync failed, will retry: $e');
    } finally {
      if (ref.mounted) {
        state = state.copyWith(
          isSyncing: false,
          pendingCount: _repository.pendingCount,
        );
      }
    }
  }

  void dismissMessage() => state = state.copyWith(message: () => null);
}
