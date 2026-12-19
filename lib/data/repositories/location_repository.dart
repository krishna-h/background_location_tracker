import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/location_point.dart';

/// The server boundary. Swap [MockLocationApi] for a real HTTP client
/// (dio/http) that POSTs the batch to your backend.
/// Each item is a point's JSON plus tags (e.g. rider id, order id, stage).
abstract interface class LocationApi {
  Future<void> uploadBatch(List<Map<String, Object?>> batch);
}

class MockLocationApi implements LocationApi {
  @override
  Future<void> uploadBatch(List<Map<String, Object?>> batch) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    debugPrint('[MockLocationApi] POST /locations ${jsonEncode(batch)}');
  }
}

/// Step 4: buffers processed points and sends them in batches, which is far
/// cheaper on radio/battery than one request per fix. Failed batches stay
/// in the buffer and are retried on the next flush.
class LocationRepository {
  LocationRepository(this._api, {this.batchSize = 5});

  final LocationApi _api;
  final int batchSize;
  final List<Map<String, Object?>> _buffer = [];
  bool _flushing = false;

  int get pendingCount => _buffer.length;
  bool get shouldFlush => _buffer.length >= batchSize;

  void add(LocationPoint point, {Map<String, Object?> tags = const {}}) =>
      _buffer.add({...point.toJson(), ...tags});

  /// Uploads everything buffered. Returns how many points were sent.
  Future<int> flush() async {
    if (_flushing || _buffer.isEmpty) return 0;
    _flushing = true;
    final batch = List<Map<String, Object?>>.of(_buffer);
    try {
      await _api.uploadBatch(batch);
      _buffer.removeRange(0, batch.length);
      return batch.length;
    } finally {
      _flushing = false;
    }
  }

  void clear() => _buffer.clear();
}
