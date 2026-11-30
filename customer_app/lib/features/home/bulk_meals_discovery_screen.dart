import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_widgets/core/theme/app_theme.dart';
import 'package:shared_widgets/widgets/bulk_order_card.dart';
import 'package:shared_widgets/widgets/skeleton_loader.dart';
import 'package:shared_widgets/widgets/verification_badge.dart';
import '../../core/services/price_helper.dart';
import '../../core/utils/bulk_schedule_helper.dart';

class BulkMealsDiscoveryScreen extends StatefulWidget {
  const BulkMealsDiscoveryScreen({super.key});

  @override
  State<BulkMealsDiscoveryScreen> createState() =>
      _BulkMealsDiscoveryScreenState();
}

class _BulkMealsDiscoveryScreenState extends State<BulkMealsDiscoveryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  Position? _currentPosition;

  Map<String, Map<String, dynamic>> _vendorsMap = {};
  bool _vendorsLoaded = false;
  StreamSubscription<QuerySnapshot>? _vendorsSub;
  late final Stream<QuerySnapshot> _bulkPostsStream;

  @override
  void initState() {
    super.initState();
    _currentPosition = PriceHelper.currentPosition;
    PriceHelper.locationNotifier.addListener(_onLocationChanged);

    _vendorsSub = FirebaseFirestore.instance
        .collection('vendors')
        .where('businessProfile.status', isEqualTo: 'verified')
        .snapshots()
        .listen((snap) {
      final map = <String, Map<String, dynamic>>{};
      for (final doc in snap.docs) {
        map[doc.id] = doc.data();
      }
      if (mounted) {
        setState(() {
          _vendorsMap = map;
          _vendorsLoaded = true;
        });
      }
    });

    _bulkPostsStream = FirebaseFirestore.instance
        .collection('bulkMealPosts')
        .where('inStock', isEqualTo: true)
        .where('visibleOnMenu', isEqualTo: true)
        .snapshots();
  }

  void _onLocationChanged() {
    if (mounted) {
      setState(() {
        _currentPosition = PriceHelper.currentPosition;
      });
    }
  }

  @override
  void dispose() {
    PriceHelper.locationNotifier.removeListener(_onLocationChanged);
    _searchController.dispose();
    _vendorsSub?.cancel();
    super.dispose();
  }

  double? _distanceToVendor(Map<String, dynamic> vendorInfo) {
    final pos = _currentPosition ?? PriceHelper.currentPosition;
    if (pos == null) return null;
    final profile = vendorInfo['businessProfile'] as Map<String, dynamic>?;
    final geoPoint = (profile?['currentvendorLocation'] as GeoPoint?) ??
        (vendorInfo['currentvendorLocation'] as GeoPoint?);
    if (geoPoint == null ||
        (geoPoint.latitude == 0 && geoPoint.longitude == 0)) {
      return null;
    }
    return Geolocator.distanceBetween(
          pos.latitude,
          pos.longitude,
          geoPoint.latitude,
          geoPoint.longitude,
        ) /
        1000.0;
  }

  String _formatNaira(double value) {
    final int whole = value.round();
    final str = whole.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    return '₦$str';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.darkSurface : AppTheme.lightInputFill;
    final surfaceColor = isDark ? AppTheme.darkSurface : AppTheme.lightSurface;
    final cardColor = isDark ? AppTheme.darkSurface : Colors.white;
    final borderColor =
        isDark ? AppTheme.darkBorder : AppTheme.lightInputBorder;
    final primaryText = isDark ? Colors.white : AppTheme.brandBlack;
    final mutedText = AppTheme.mutedTextColorFor(isDark);
    final hintText = AppTheme.hintColorFor(isDark);
    final purple = AppTheme.primaryPurpleFor(isDark);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: primaryText),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Bulk Meals',
          style: TextStyle(
            fontSize: AppTypography.font(AppFontSizes.titleLarge),
            fontWeight: FontWeight.w700,
            color: primaryText,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Responsive.maxContainer(
          context: context,
          maxWidth: 850,
          alignment: Alignment.topCenter,
          child: Column(
            children: [
              // Search Bar
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
                child: Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: borderColor, width: 1),
                    boxShadow: null,
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) =>
                        setState(() => _searchQuery = val.trim().toLowerCase()),
                    style: TextStyle(
                      fontSize: AppTypography.font(AppFontSizes.bodySmall),
                      color: primaryText,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search bulk meals or kitchens...',
                      hintStyle: TextStyle(
                        fontSize: AppTypography.font(AppFontSizes.bodySmall),
                        color: hintText,
                      ),
                      prefixIcon: Icon(
                        LucideIcons.search,
                        size: 18.sp,
                        color: hintText,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                LucideIcons.x,
                                size: 18.sp,
                                color: hintText,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 14.w, vertical: 12.h),
                    ),
                  ),
                ),
              ),

              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _bulkPostsStream,
                  builder: (context, snapshot) {
                    if (!_vendorsLoaded ||
                        (snapshot.connectionState == ConnectionState.waiting &&
                            !snapshot.hasData)) {
                      return ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        itemCount: 3,
                        itemBuilder: (_, __) => Padding(
                          padding: EdgeInsets.only(bottom: 14.h),
                          child: SkeletonLoader.horizontalFoodCard(
                              context: context),
                        ),
                      );
                    }

                    final docs = snapshot.data?.docs ?? [];
                    // Group eligible posts by vendorId
                    final Map<String, List<QueryDocumentSnapshot>> byVendor =
                        {};
                    final Map<String, double> vendorDistances = {};

                    for (final doc in docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final vendorId = (data['vendorId'] ?? '').toString();
                      if (vendorId.isEmpty) continue;
                      final vendorInfo = _vendorsMap[vendorId];
                      if (vendorInfo == null) continue;

                      final bulkSettings = vendorInfo['bulkMealSettings']
                          as Map<String, dynamic>?;
                      final offersBulk =
                          vendorInfo['offersBulkMeals'] == true ||
                              (bulkSettings?['enabled'] == true);
                      if (!offersBulk) continue;

                      final dist = _distanceToVendor(vendorInfo);
                      if (dist == null ||
                          dist > PriceHelper.maxDeliveryDistance) {
                        continue;
                      }

                      final profile = vendorInfo['businessProfile']
                          as Map<String, dynamic>?;
                      final vName = (profile?['businessName'] ??
                              vendorInfo['businessName'] ??
                              data['vendorName'] ??
                              '')
                          .toString()
                          .toLowerCase();
                      final mealName =
                          (data['name'] ?? '').toString().toLowerCase();
                      final mealDesc =
                          (data['description'] ?? '').toString().toLowerCase();

                      if (_searchQuery.isNotEmpty &&
                          !mealName.contains(_searchQuery) &&
                          !mealDesc.contains(_searchQuery) &&
                          !vName.contains(_searchQuery)) {
                        continue;
                      }

                      byVendor.putIfAbsent(vendorId, () => []).add(doc);
                      vendorDistances[vendorId] = dist;
                    }

                    if (byVendor.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.w),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 64.w,
                                height: 64.w,
                                decoration: BoxDecoration(
                                  color: surfaceColor,
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: borderColor, width: 1),
                                ),
                                child: Icon(
                                  LucideIcons.packageOpen,
                                  size: 28.sp,
                                  color: purple,
                                ),
                              ),
                              SizedBox(height: 16.h),
                              Text(
                                _searchQuery.isNotEmpty
                                    ? 'No bulk meals match "$_searchQuery"'
                                    : 'No Bulk Meals Nearby',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: AppTypography.font(
                                      AppFontSizes.titleMedium),
                                  fontWeight: FontWeight.w700,
                                  color: primaryText,
                                ),
                              ),
                              SizedBox(height: 6.h),
                              Text(
                                _searchQuery.isNotEmpty
                                    ? 'Try a different dish or kitchen name.'
                                    : 'No verified kitchens within your delivery zone are offering bulk meals right now.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: AppTypography.font(
                                      AppFontSizes.bodySmall),
                                  color: mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final sortedVendorIds = byVendor.keys.toList()
                      ..sort((a, b) => (vendorDistances[a] ?? 999)
                          .compareTo(vendorDistances[b] ?? 999));

                    final isTablet = MediaQuery.of(context).size.width >= 600;

                    return ListView.separated(
                      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 28.h),
                      itemCount: sortedVendorIds.length,
                      separatorBuilder: (_, __) => SizedBox(height: 16.h),
                      itemBuilder: (context, vIndex) {
                        final vendorId = sortedVendorIds[vIndex];
                        final vendorInfo = _vendorsMap[vendorId]!;
                        final posts = byVendor[vendorId]!;
                        final dist = vendorDistances[vendorId] ?? 0.0;
                        final profile = vendorInfo['businessProfile']
                            as Map<String, dynamic>?;
                        final vName = (profile?['businessName'] ??
                                vendorInfo['businessName'] ??
                                'Kitchen')
                            .toString();

                        final double baseFee =
                            (vendorInfo['deliveryFee'] as num?)?.toDouble() ??
                                (profile?['deliveryFee'] as num?)?.toDouble() ??
                                0.0;
                        final double deliveryFee =
                            PriceHelper.calculateDynamicDeliveryFee(
                                baseFee, dist);

                        final bulkSettings = vendorInfo['bulkMealSettings']
                            as Map<String, dynamic>?;
                        final int defaultPrep =
                            (bulkSettings?['defaultPrepDays'] as num?)
                                    ?.toInt() ??
                                1;

                        return Container(
                          padding: EdgeInsets.all(14.w),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(color: borderColor, width: 1),
                            boxShadow: null,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Vendor Header
                              Row(
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            vName,
                                            style: TextStyle(
                                              fontSize: AppTypography.font(
                                                  AppFontSizes.titleMedium),
                                              fontWeight: FontWeight.w700,
                                              color: primaryText,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        SizedBox(width: 6.w),
                                        VerificationBadge(
                                          vendorData: vendorInfo,
                                          size: 14,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 8.w, vertical: 4.h),
                                    decoration: BoxDecoration(
                                      color: purple.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(20.r),
                                      border: Border.all(
                                        color: purple.withValues(alpha: 0.25),
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      '${dist.toStringAsFixed(1)} km',
                                      style: TextStyle(
                                        fontSize: AppTypography.font(
                                            AppFontSizes.caption),
                                        fontWeight: FontWeight.w700,
                                        color: purple,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 6.h),
                              Wrap(
                                spacing: 12.w,
                                runSpacing: 4.h,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(LucideIcons.truck,
                                          size: 13.sp, color: mutedText),
                                      SizedBox(width: 4.w),
                                      Text(
                                        'Delivery ${_formatNaira(deliveryFee)}',
                                        style: TextStyle(
                                          fontSize: AppTypography.font(
                                              AppFontSizes.caption),
                                          color: mutedText,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(LucideIcons.clock,
                                          size: 13.sp, color: mutedText),
                                      SizedBox(width: 4.w),
                                      Text(
                                        BulkScheduleHelper.formatLeadTimeLabel(
                                            defaultPrep),
                                        style: TextStyle(
                                          fontSize: AppTypography.font(
                                              AppFontSizes.caption),
                                          color: mutedText,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              SizedBox(height: 12.h),

                              // Vendor's Bulk Meal Posts
                              SizedBox(
                                height: isTablet ? 290.h : 284.h,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: posts.length,
                                  itemBuilder: (context, pIndex) {
                                    final postDoc = posts[pIndex];
                                    final data =
                                        postDoc.data() as Map<String, dynamic>;
                                    final postId = postDoc.id;
                                    final title =
                                        (data['name'] ?? 'Bulk Meal').toString();
                                    final photoUrl = (data['photoUrl'] ??
                                            data['imageUrl'] ??
                                            '')
                                        .toString();

                                    final rawOptions = data['quantityOptions']
                                            as List<dynamic>? ??
                                        const [];
                                    double minBasePrice = double.infinity;
                                    double? minPromoPrice;
                                    final List<String> optionLabels = [];

                                    for (final rawOpt in rawOptions) {
                                      if (rawOpt is! Map) continue;
                                      final opt =
                                          Map<String, dynamic>.from(rawOpt);
                                      final label =
                                          (opt['label'] ?? opt['unit'] ?? '')
                                              .toString()
                                              .trim();
                                      if (label.isNotEmpty) {
                                        optionLabels.add(label);
                                      }
                                      final rawPrice =
                                          (opt['price'] as num?)?.toDouble() ??
                                              0.0;
                                      if (rawPrice <= 0) continue;
                                      final markedPrice =
                                          PriceHelper.applyBulkMarkup(rawPrice);
                                      final rawPromo =
                                          (opt['promoPrice'] as num?)
                                              ?.toDouble();
                                      final markedPromo =
                                          (rawPromo != null && rawPromo > 0)
                                              ? PriceHelper.applyBulkMarkup(
                                                  rawPromo)
                                              : null;
                                      if (markedPrice < minBasePrice) {
                                        minBasePrice = markedPrice;
                                        minPromoPrice = markedPromo;
                                      }
                                    }
                                    if (minBasePrice == double.infinity) {
                                      minBasePrice = 0.0;
                                    }

                                    final String unitSummary =
                                        optionLabels.isEmpty
                                            ? ''
                                            : (optionLabels.length <= 2
                                                ? optionLabels.join(' · ')
                                                : '${optionLabels.take(2).join(' · ')} +${optionLabels.length - 2}');

                                    final int prepDays =
                                        (data['prepDaysOverride'] as num?)
                                                ?.toInt() ??
                                            defaultPrep;

                                    return Padding(
                                      padding: EdgeInsets.only(right: 12.w),
                                      child: BulkOrderCard(
                                        title: title,
                                        imageUrl: photoUrl,
                                        startingPrice: minBasePrice,
                                        promoStartingPrice: minPromoPrice,
                                        vendorName: vName,
                                        isVerified: true,
                                        vendorData: vendorInfo,
                                        unitSummary: unitSummary,
                                        leadTimeLabel: BulkScheduleHelper
                                            .formatLeadTimeLabel(prepDays),
                                        onTap: () => context.push(
                                          '/bulk-meal-details/$postId',
                                          extra: {
                                            'postId': postId,
                                            'vendorId': vendorId,
                                          },
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
