import 'location_point.dart';
import 'tracking_mode.dart';

enum AppLocationPermission {
  unknown,
  denied,
  deniedForever,
  whileInUse,
  always;

  bool get isGranted => this == whileInUse || this == always;

  String get label => switch (this) {
    unknown => 'Not checked',
    denied => 'Denied',
    deniedForever => 'Blocked in settings',
    whileInUse => 'While using app',
    always => 'Always (background)',
  };
}

enum TrackingStatus { idle, starting, tracking, error }

/// Immutable UI state exposed by the TrackingViewModel.
class TrackingState {
  const TrackingState({
    this.status = TrackingStatus.idle,
    this.permission = AppLocationPermission.unknown,
    this.mode = TrackingMode.balanced,
    this.points = const [],
    this.distanceMeters = 0,
    this.startedAt,
    this.stoppedAt,
    this.uploadedCount = 0,
    this.pendingCount = 0,
    this.filteredCount = 0,
    this.isSyncing = false,
    this.lastSyncAt,
    this.message,
  });

  final TrackingStatus status;
  final AppLocationPermission permission;
  final TrackingMode mode;
  final List<LocationPoint> points;
  final double distanceMeters;
  final DateTime? startedAt;
  final DateTime? stoppedAt;
  final int uploadedCount;
  final int pendingCount;

  /// Fixes rejected during processing (poor accuracy).
  final int filteredCount;
  final bool isSyncing;
  final DateTime? lastSyncAt;
  final String? message;

  bool get isTracking => status == TrackingStatus.tracking;
  bool get isBusy => status == TrackingStatus.starting;
  LocationPoint? get current => points.isEmpty ? null : points.last;

  Duration get elapsed {
    if (startedAt == null) return Duration.zero;
    return (stoppedAt ?? DateTime.now()).difference(startedAt!);
  }

  /// Which of the five algorithm steps are complete.
  List<bool> get completedSteps => [
    permission.isGranted,
    isTracking,
    points.isNotEmpty,
    uploadedCount > 0,
    isTracking || stoppedAt != null,
  ];

  TrackingState copyWith({
    TrackingStatus? status,
    AppLocationPermission? permission,
    TrackingMode? mode,
    List<LocationPoint>? points,
    double? distanceMeters,
    DateTime? Function()? startedAt,
    DateTime? Function()? stoppedAt,
    int? uploadedCount,
    int? pendingCount,
    int? filteredCount,
    bool? isSyncing,
    DateTime? Function()? lastSyncAt,
    String? Function()? message,
  }) {
    return TrackingState(
      status: status ?? this.status,
      permission: permission ?? this.permission,
      mode: mode ?? this.mode,
      points: points ?? this.points,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      startedAt: startedAt != null ? startedAt() : this.startedAt,
      stoppedAt: stoppedAt != null ? stoppedAt() : this.stoppedAt,
      uploadedCount: uploadedCount ?? this.uploadedCount,
      pendingCount: pendingCount ?? this.pendingCount,
      filteredCount: filteredCount ?? this.filteredCount,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncAt: lastSyncAt != null ? lastSyncAt() : this.lastSyncAt,
      message: message != null ? message() : this.message,
    );
  }
}
