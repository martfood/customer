import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

class VendorStatusHelper {
  /// Evaluates whether a vendor is currently open based on Firestore fields
  /// (isOpen, isStoreOpen, storeStatus) and operating hours.
  static bool isStoreOpen(Map<String, dynamic>? data) {
    if (data == null) return true;

    // Direct toggle checks
    if (data['isOpen'] != null) {
      final val = data['isOpen'];
      if (val == false || val == 'false') return false;
    }
    if (data['isStoreOpen'] != null) {
      final val = data['isStoreOpen'];
      if (val == false || val == 'false') return false;
    }
    if (data['storeStatus'] != null) {
      if (data['storeStatus'].toString().toLowerCase() == 'closed') return false;
    }

    // Operating hours check
    final operatingHours = data['operatingHours'] as Map<String, dynamic>?;
    if (operatingHours != null) {
      final now = DateTime.now();
      const weekdayKeys = {
        1: 'Mon',
        2: 'Tue',
        3: 'Wed',
        4: 'Thu',
        5: 'Fri',
        6: 'Sat',
        7: 'Sun',
      };
      final dayKey = weekdayKeys[now.weekday];
      if (dayKey != null) {
        final dayConfig = operatingHours[dayKey] as Map<String, dynamic>?;
        if (dayConfig != null) {
          if (dayConfig['closed'] == true || dayConfig['closed'] == 'true') {
            return false;
          }
          final String? openStr = dayConfig['open'] as String?;
          final String? closeStr = dayConfig['close'] as String?;
          if (openStr != null &&
              openStr.isNotEmpty &&
              closeStr != null &&
              closeStr.isNotEmpty) {
            try {
              final openParts = openStr.split(':');
              final closeParts = closeStr.split(':');
              if (openParts.length >= 2 && closeParts.length >= 2) {
                final openMin =
                    int.parse(openParts[0]) * 60 + int.parse(openParts[1]);
                final closeMin =
                    int.parse(closeParts[0]) * 60 + int.parse(closeParts[1]);
                final nowMin = now.hour * 60 + now.minute;
                if (closeMin >= openMin) {
                  return nowMin >= openMin && nowMin <= closeMin;
                } else {
                  return nowMin >= openMin || nowMin <= closeMin;
                }
              }
            } catch (_) {}
          }
        }
      }
    }

    return true;
  }

  /// Streams real-time open status of a vendor by ID or business name.
  static Stream<bool> streamVendorOpenStatus({
    String? vendorId,
    String? vendorName,
  }) {
    final firestore = FirebaseFirestore.instance;
    if (vendorId != null && vendorId.isNotEmpty) {
      return firestore
          .collection('vendors')
          .doc(vendorId)
          .snapshots()
          .map((snap) => isStoreOpen(snap.data()));
    }

    if (vendorName != null && vendorName.isNotEmpty) {
      return firestore
          .collection('vendors')
          .where('businessName', isEqualTo: vendorName)
          .limit(1)
          .snapshots()
          .map((snap) {
        if (snap.docs.isEmpty) return true;
        return isStoreOpen(snap.docs.first.data());
      });
    }

    return Stream.value(true);
  }

  /// Streams real-time open status for ALL vendors present across a list of cart/order items.
  /// Emits true only if EVERY vendor in the cart is open. Emits false if any is closed.
  static Stream<bool> streamAllVendorsOpenStatus(List<Map<String, dynamic>> items) {
    if (items.isEmpty) return Stream.value(true);

    // Extract unique vendor identifiers
    final Set<String> vendorIds = {};
    final Set<String> vendorNames = {};

    for (final item in items) {
      final vId = item['vendorId']?.toString().trim();
      final vName = (item['restaurant'] ?? item['vendorName'])?.toString().trim();
      if (vId != null && vId.isNotEmpty) {
        vendorIds.add(vId);
      } else if (vName != null && vName.isNotEmpty) {
        vendorNames.add(vName);
      }
    }

    if (vendorIds.isEmpty && vendorNames.isEmpty) {
      return Stream.value(true);
    }

    final streams = <Stream<bool>>[];
    for (final vId in vendorIds) {
      streams.add(streamVendorOpenStatus(vendorId: vId));
    }
    for (final vName in vendorNames) {
      streams.add(streamVendorOpenStatus(vendorName: vName));
    }

    if (streams.length == 1) {
      return streams.first;
    }

    // Combine multiple vendor streams
    late StreamController<bool> controller;
    final List<StreamSubscription> subscriptions = [];
    final Map<int, bool> statusMap = {};

    controller = StreamController<bool>.broadcast(
      onListen: () {
        for (int i = 0; i < streams.length; i++) {
          final index = i;
          statusMap[index] = true; // Initial assumption
          final sub = streams[index].listen(
            (isOpen) {
              statusMap[index] = isOpen;
              final allOpen = statusMap.values.every((v) => v == true);
              if (!controller.isClosed) {
                controller.add(allOpen);
              }
            },
            onError: (err) {
              if (!controller.isClosed) {
                controller.addError(err);
              }
            },
          );
          subscriptions.add(sub);
        }
      },
      onCancel: () {
        for (final sub in subscriptions) {
          sub.cancel();
        }
        subscriptions.clear();
        statusMap.clear();
      },
    );

    return controller.stream;
  }
}
