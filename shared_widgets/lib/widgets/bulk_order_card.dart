import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme/app_theme.dart';
import 'verification_badge.dart';

class BulkOrderCard extends StatelessWidget {
  final String title;
  final String imageUrl;
  final double startingPrice;
  final double? promoStartingPrice;
  final String? vendorName;
  final bool isVerified;
  final Map<String, dynamic>? vendorData;
  final String unitSummary;
  final String leadTimeLabel;
  final bool isClosed;
  final VoidCallback onTap;
  final double? width;

  const BulkOrderCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.startingPrice,
    this.promoStartingPrice,
    this.vendorName,
    this.isVerified = true,
    this.vendorData,
    this.unitSummary = '',
    this.leadTimeLabel = '',
    this.isClosed = false,
    required this.onTap,
    this.width,
  });

  /// Formats price with thousand-separator commas e.g. ₦2,500
  String _priceLabel(double val) {
    final int kobo = ((val % 1) * 100).round();
    final String whole = val.toInt().toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    return kobo > 0 ? '₦$whole.${kobo.toString().padLeft(2, '0')}' : '₦$whole';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final purpleColor = AppTheme.primaryPurpleFor(isDark);
    final surfaceColor = isDark ? AppTheme.darkSurface : AppTheme.lightSurface;
    final borderColor =
        isDark ? AppTheme.darkBorder : AppTheme.lightInputBorder;
    final primaryTextColor = isDark ? Colors.white : AppTheme.brandBlack;
    final mutedTextColor = AppTheme.mutedTextColorFor(isDark);
    final hintTextColor = AppTheme.hintColorFor(isDark);

    final isFullWidth = width == double.infinity;
    final isTablet = MediaQuery.of(context).size.shortestSide >= 600 ||
        MediaQuery.of(context).size.width >= 600;
    final double cardWidth = width ?? (isTablet ? 204.w : 240.w);

    final bool hasPromo = promoStartingPrice != null &&
        promoStartingPrice! > 0 &&
        startingPrice > promoStartingPrice!;
    final double effectivePrice =
        hasPromo ? promoStartingPrice! : startingPrice;

    final String trimmedSummary = unitSummary.trim();
    final String trimmedLeadTime = leadTimeLabel.trim();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isClosed
            ? () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Ordering is disabled as this store is currently closed'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            : onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Stack(
          children: [
            Container(
              width: cardWidth,
              padding: isFullWidth
                  ? EdgeInsets.all(12.w)
                  : (isTablet
                      ? EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h)
                      : EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h)),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Food Image + Top-Left BULK / Unit Summary Pill ───────
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12.r),
                          child: AspectRatio(
                            aspectRatio: isFullWidth ? (16 / 9) : (4 / 3),
                            child: CachedNetworkImage(
                              imageUrl: imageUrl,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                width: double.infinity,
                                color: isDark
                                    ? AppTheme.darkBorder
                                    : AppTheme.lightInputFill,
                                child: Icon(
                                  LucideIcons.image,
                                  color: hintTextColor,
                                  size: isTablet ? 22.sp : 20.sp,
                                ),
                              ),
                              errorWidget: (_, __, ___) => Container(
                                width: double.infinity,
                                color: purpleColor,
                                alignment: Alignment.center,
                                child: Text(
                                  title.trim().isNotEmpty
                                      ? title.trim()[0].toUpperCase()
                                      : 'B',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: AppTypography.font(
                                        AppFontSizes.headlineMedium),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8.h,
                          left: 8.w,
                          right: 8.w,
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 8.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppTheme.darkSurface
                                        .withValues(alpha: 0.92)
                                    : Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(20.r),
                                border: Border.all(color: borderColor, width: 1),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'BULK',
                                    style: TextStyle(
                                      fontSize: AppTypography.font(
                                          AppFontSizes.caption),
                                      fontWeight: FontWeight.w800,
                                      color: purpleColor,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  if (trimmedSummary.isNotEmpty) ...[
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 5.w),
                                      child: Text(
                                        '·',
                                        style: TextStyle(
                                          fontSize: AppTypography.font(
                                              AppFontSizes.caption),
                                          fontWeight: FontWeight.w700,
                                          color: mutedTextColor,
                                        ),
                                      ),
                                    ),
                                    Flexible(
                                      child: Text(
                                        trimmedSummary,
                                        style: TextStyle(
                                          fontSize: AppTypography.font(
                                              AppFontSizes.caption),
                                          fontWeight: FontWeight.w600,
                                          color: primaryTextColor,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: isFullWidth ? 8.h : 6.h),

                    // ── Vendor Subline with Verification Badge ───────────────
                    if (vendorName != null && vendorName!.isNotEmpty) ...[
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              vendorName!,
                              style: TextStyle(
                                fontSize:
                                    AppTypography.font(AppFontSizes.caption),
                                color: mutedTextColor,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (vendorData != null) ...[
                            SizedBox(width: 4.w),
                            VerificationBadge(
                              vendorData: vendorData!,
                              size: isFullWidth ? 13 : (isTablet ? 12 : 11),
                            ),
                          ] else if (isVerified) ...[
                            SizedBox(width: 4.w),
                            Icon(
                              Icons.verified,
                              color: Colors.blue,
                              size: isFullWidth ? 14 : (isTablet ? 12 : 11),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: isFullWidth ? 4.h : 2.h),
                    ],

                    // ── Bold Meal Title ──────────────────────────────────────
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: AppTypography.font(isFullWidth
                            ? AppFontSizes.titleMedium
                            : AppFontSizes.titleSmall),
                        fontWeight: FontWeight.w700,
                        color: primaryTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: isFullWidth ? 4.h : 3.h),

                    // ── "From ₦..." Starting Price (+ Strikethrough if Promo) ──
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hasPromo) ...[
                          Text(
                            'From ${_priceLabel(startingPrice)}',
                            style: TextStyle(
                              fontSize:
                                  AppTypography.font(AppFontSizes.caption),
                              fontWeight: FontWeight.w600,
                              color: hintTextColor,
                              decoration: TextDecoration.lineThrough,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 1.h),
                        ],
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                'From ${_priceLabel(effectivePrice)}',
                                style: TextStyle(
                                  fontSize: AppTypography.font(isFullWidth
                                      ? AppFontSizes.titleMedium
                                      : AppFontSizes.bodyMedium),
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? Colors.white : purpleColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (hasPromo) ...[
                              SizedBox(width: 6.w),
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 5.w, vertical: 2.h),
                                decoration: BoxDecoration(
                                  color: AppTheme.promoRed,
                                  borderRadius: BorderRadius.circular(4.r),
                                ),
                                child: Text(
                                  '${(((startingPrice - promoStartingPrice!) / startingPrice) * 100).round()}% OFF',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: AppTypography.font(
                                        AppFontSizes.caption),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),

                    // ── Bottom Hairline-Separated Lead-Time Footer ───────────
                    if (trimmedLeadTime.isNotEmpty) ...[
                      Padding(
                        padding: EdgeInsets.symmetric(
                            vertical: isFullWidth ? 8.h : 6.h),
                        child: Container(
                          height: 1,
                          color: borderColor,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            LucideIcons.clock,
                            size: isFullWidth ? 14 : 13,
                            color: purpleColor,
                          ),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              trimmedLeadTime,
                              style: TextStyle(
                                fontSize:
                                    AppTypography.font(AppFontSizes.caption),
                                color: mutedTextColor,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (isClosed)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Center(
                    child: Text(
                      'CLOSED',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: AppTypography.font(AppFontSizes.bodySmall),
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
