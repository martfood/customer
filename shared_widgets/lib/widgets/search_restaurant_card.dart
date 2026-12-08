import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme/app_theme.dart';
import 'verification_badge.dart';

class SearchRestaurantCard extends StatelessWidget {
  final String title;
  final String imageUrl;
  final double rating;
  final int reviewsCount;
  final int distanceM;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap;
  final Widget? badge;
  final bool isClosed;
  final bool isVerified;
  final String? deliveryTime;
  final Map<String, dynamic>? vendorData;

  const SearchRestaurantCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.rating,
    required this.reviewsCount,
    required this.distanceM,
    this.isFavorite = false,
    required this.onTap,
    required this.onFavoriteTap,
    this.badge,
    this.isClosed = false,
    this.isVerified = true,
    this.deliveryTime,
    this.vendorData,
  });

  String _formatDistance() {
    if (distanceM <= 0 || distanceM >= 999000) return '';
    if (distanceM < 1000) return '$distanceM m';
    return '${(distanceM / 1000).toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final purpleColor = AppTheme.primaryPurpleFor(isDark);
    final surfaceColor = isDark ? AppTheme.darkSurface : Colors.white;
    final borderColor =
        isDark ? AppTheme.darkBorder : AppTheme.lightInputBorder;
    final primaryTextColor = isDark ? Colors.white : AppTheme.brandBlack;
    final mutedTextColor = AppTheme.mutedTextColorFor(isDark);

    final isTablet = MediaQuery.of(context).size.width >= 600;
    final double cardWidth = isTablet ? 248.w : 264.w;
    final double avatarSize = 44.w;
    final String distanceLabel = _formatDistance();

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
        child: Container(
          width: cardWidth,
          padding: EdgeInsets.all(isTablet ? 10.w : 12.w),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // ── Circular Vendor Logo Avatar (44.w x 44.w) ────────────
                  Stack(
                    children: [
                      ClipOval(
                        child: imageUrl.trim().isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: imageUrl.trim(),
                                width: avatarSize,
                                height: avatarSize,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(
                                  width: avatarSize,
                                  height: avatarSize,
                                  color: isDark
                                      ? AppTheme.darkBorder
                                      : AppTheme.lightInputFill,
                                  child: Icon(
                                    LucideIcons.store,
                                    color: mutedTextColor,
                                    size: 18.sp,
                                  ),
                                ),
                                errorWidget: (_, __, ___) => _FallbackAvatar(
                                  title: title,
                                  size: avatarSize,
                                  color: purpleColor,
                                ),
                              )
                            : _FallbackAvatar(
                                title: title,
                                size: avatarSize,
                                color: purpleColor,
                              ),
                      ),
                      if (isClosed)
                        Positioned.fill(
                          child: ClipOval(
                            child: Container(
                              color: Colors.black.withValues(alpha: 0.55),
                              alignment: Alignment.center,
                              child: Text(
                                'CLOSED',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: AppTypography.font(8),
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(width: 10.w),

                  // ── Vendor Name + Badge + Rating + Time/Distance ─────────
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontSize: AppTypography.font(14.5),
                                  fontWeight: FontWeight.w700,
                                  color: primaryTextColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (vendorData != null) ...[
                              SizedBox(width: 4.w),
                              VerificationBadge(
                                vendorData: vendorData!,
                                size: 14,
                              ),
                            ] else if (isVerified) ...[
                              SizedBox(width: 4.w),
                              Icon(
                                Icons.verified,
                                color: purpleColor,
                                size: 14,
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: 4.h),
                        Row(
                          children: [
                            const Icon(
                              Icons.star,
                              size: 13,
                              color: AppTheme.accentColor,
                            ),
                            SizedBox(width: 3.w),
                            Text(
                              '$rating ($reviewsCount)',
                              style: TextStyle(
                                fontSize: AppTypography.font(11.5),
                                fontWeight: FontWeight.w600,
                                color: mutedTextColor,
                              ),
                            ),
                            SizedBox(width: 6.w),
                            Icon(
                              LucideIcons.clock,
                              size: 12,
                              color: purpleColor,
                            ),
                            SizedBox(width: 3.w),
                            Flexible(
                              child: Text(
                                distanceLabel.isNotEmpty
                                    ? '${deliveryTime ?? '10 - 15 min'} · $distanceLabel'
                                    : (deliveryTime ?? '10 - 15 min'),
                                style: TextStyle(
                                  fontSize: AppTypography.font(11.5),
                                  fontWeight: FontWeight.w600,
                                  color: mutedTextColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),

                  // ── Favorite Heart Icon ──────────────────────────────────
                  GestureDetector(
                    onTap: onFavoriteTap,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: EdgeInsets.all(4.w),
                      child: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? AppTheme.promoRed : mutedTextColor,
                        size: 19,
                      ),
                    ),
                  ),
                ],
              ),
              if (badge != null) ...[
                SizedBox(height: 8.h),
                badge!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FallbackAvatar extends StatelessWidget {
  final String title;
  final double size;
  final Color color;

  const _FallbackAvatar({
    required this.title,
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      color: color,
      alignment: Alignment.center,
      child: Text(
        title.trim().isNotEmpty ? title.trim()[0].toUpperCase() : 'R',
        style: TextStyle(
          color: Colors.white,
          fontSize: AppTypography.font(17),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
