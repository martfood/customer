import '../home/restaurant_food_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_widgets/core/theme/app_theme.dart';
import 'package:shared_widgets/widgets/verification_badge.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/widgets/guest_auth_prompt_sheet.dart';
import '../../core/utils/vendor_status_helper.dart';

class MyCartScreen extends StatefulWidget {
  final bool embedded;

  const MyCartScreen({super.key, this.embedded = false});

  @override
  State<MyCartScreen> createState() => _MyCartScreenState();
}

class _MyCartScreenState extends State<MyCartScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  int _selectedTab = 0; // 0 = Regular, 1 = Bulk Meals

  Future<void> _updateQuantity(String docId, int newQuantity) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore
          .collection('customers')
          .doc(user.uid)
          .collection('cart')
          .doc(docId)
          .update({'quantity': newQuantity});
    }
  }

  Future<void> _removeItem(String docId) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore
          .collection('customers')
          .doc(user.uid)
          .collection('cart')
          .doc(docId)
          .delete();
    }
  }

  Future<void> _updateBulkQuantity(String docId, int newQuantity) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore
          .collection('customers')
          .doc(user.uid)
          .collection('bulkCart')
          .doc(docId)
          .update({'quantity': newQuantity});
    }
  }

  Future<void> _removeBulkItem(String docId) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore
          .collection('customers')
          .doc(user.uid)
          .collection('bulkCart')
          .doc(docId)
          .delete();
    }
  }

  Future<void> _navigateToVendorScreen(
    BuildContext context,
    Map<String, dynamic> item,
  ) async {
    String? vendorId = (item['vendorId'] ?? item['restaurantId'])?.toString();

    // If vendorId is missing or empty, look it up by post name or vendor business name
    if (vendorId == null || vendorId.isEmpty || vendorId == 'null') {
      final title = item['title']?.toString() ?? '';
      final restaurant = item['restaurant']?.toString() ?? '';

      // 1. Try querying the post directly in resturantPosts or sourceCollection
      if (title.isNotEmpty) {
        final sourceColl =
            item['sourceCollection']?.toString() ?? 'resturantPosts';
        try {
          final postSnap = await _firestore
              .collection(sourceColl)
              .where('name', isEqualTo: title)
              .limit(1)
              .get();
          if (postSnap.docs.isNotEmpty) {
            final pData = postSnap.docs.first.data();
            final vId = pData['vendorId']?.toString();
            if (vId != null && vId.isNotEmpty) {
              vendorId = vId;
            }
          }
        } catch (e) {
          debugPrint('Error finding vendor by post: $e');
        }
      }

      // 2. Try querying vendors by businessName
      if ((vendorId == null || vendorId.isEmpty) && restaurant.isNotEmpty) {
        try {
          final vendorSnap = await _firestore
              .collection('vendors')
              .where('businessProfile.businessName', isEqualTo: restaurant)
              .limit(1)
              .get();
          if (vendorSnap.docs.isNotEmpty) {
            vendorId = vendorSnap.docs.first.id;
          }
        } catch (e) {
          debugPrint('Error finding vendor by businessName: $e');
        }
      }
    }

    if (vendorId != null &&
        vendorId.isNotEmpty &&
        vendorId != 'null' &&
        context.mounted) {
      context.push('/vendor/$vendorId');
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not locate vendor page for this item.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<bool?> _showDeleteConfirmationBottomSheet(
    BuildContext context,
    String itemTitle,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppTheme.darkSurface : Colors.white;
    final border = isDark ? AppTheme.darkBorder : AppTheme.lightInputBorder;
    final textClr = isDark ? Colors.white : const Color(0xFF15161A);
    final mutedClr = AppTheme.mutedTextColorFor(isDark);

    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
            border: Border.all(color: border, width: 1),
            boxShadow: null,
          ),
          padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 28.h),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[700] : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
                SizedBox(height: 20.h),
                Container(
                  width: 56.w,
                  height: 56.w,
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.trash2,
                    color: Colors.red,
                    size: 26.sp,
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Remove from Cart?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.headlineSmall),
                    fontWeight: FontWeight.w800,
                    color: textClr,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Are you sure you want to remove "$itemTitle" from your cart?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                    fontWeight: FontWeight.w500,
                    color: mutedClr,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 24.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: isDark ? Colors.white : textClr,
                          side: BorderSide(color: border, width: 1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18.r),
                          ),
                          padding: EdgeInsets.symmetric(vertical: 14.h),
                          elevation: 0,
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize:
                                AppTypography.font(AppFontSizes.bodyMedium),
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : textClr,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18.r),
                          ),
                          padding: EdgeInsets.symmetric(vertical: 14.h),
                          elevation: 0,
                        ),
                        child: Text(
                          'Remove',
                          style: TextStyle(
                            fontSize:
                                AppTypography.font(AppFontSizes.bodyMedium),
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor =
        isDark ? AppTheme.darkSurface : AppTheme.lightInputFill;
    final surfaceColor = isDark ? AppTheme.darkSurface : Colors.white;
    final primaryTextColor = isDark ? Colors.white : const Color(0xFF15161A);
    final purpleColor = AppTheme.primaryPurpleFor(isDark);
    final borderColor =
        isDark ? AppTheme.darkBorder : AppTheme.lightInputBorder;
    final user = _auth.currentUser;

    if (user == null) {
      const guestBody = GuestPlaceholderView(
        icon: LucideIcons.shoppingBag,
        title: 'Sign In to View Cart',
        subtitle:
            'Sign in or register an account to add items and view your cart.',
        primaryButtonText: 'Sign In',
      );
      if (widget.embedded) {
        return guestBody;
      }
      return Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          scrolledUnderElevation: 0,
          backgroundColor: backgroundColor,
          elevation: 0,
          leading: Padding(
            padding: EdgeInsets.all(8.w),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: borderColor,
                  width: 1,
                ),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.arrow_back, color: purpleColor, size: 20.sp),
                onPressed: () => context.pop(),
              ),
            ),
          ),
          centerTitle: true,
          title: Text(
            'My Cart',
            style: TextStyle(
              color: purpleColor,
              fontSize: AppTypography.font(AppFontSizes.displaySmall),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        body: guestBody,
      );
    }

    final cartBody = StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('customers')
          .doc(user.uid)
          .collection('cart')
          .orderBy('addedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        return StreamBuilder<QuerySnapshot>(
          stream: _firestore
              .collection('customers')
              .doc(user.uid)
              .collection('bulkCart')
              .snapshots(),
          builder: (context, bulkSnapshot) {
            final regularCount = (snapshot.data?.docs ?? []).fold<int>(
              0,
              (acc, d) =>
                  acc +
                  (((d.data() as Map<String, dynamic>)['quantity'] ?? 1)
                          as num)
                      .toInt(),
            );
            final bulkCount = (bulkSnapshot.data?.docs ?? []).fold<int>(
              0,
              (acc, d) =>
                  acc +
                  (((d.data() as Map<String, dynamic>)['quantity'] ?? 1)
                          as num)
                      .toInt(),
            );

            return Column(
              children: [
                _buildSegmentedCartToggle(
                  isDark: isDark,
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  purpleColor: purpleColor,
                  primaryTextColor: primaryTextColor,
                  regularCount: regularCount,
                  bulkCount: bulkCount,
                ),
                Expanded(
                  child: _selectedTab == 1
                      ? _buildBulkMealsTab(
                          context: context,
                          bulkSnapshot: bulkSnapshot,
                          isDark: isDark,
                          surfaceColor: surfaceColor,
                          borderColor: borderColor,
                          purpleColor: purpleColor,
                          primaryTextColor: primaryTextColor,
                        )
                      : _buildRegularCartContent(
                          context: context,
                          snapshot: snapshot,
                          isDark: isDark,
                          surfaceColor: surfaceColor,
                          borderColor: borderColor,
                          purpleColor: purpleColor,
                          primaryTextColor: primaryTextColor,
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    if (widget.embedded) {
      return cartBody;
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: backgroundColor,
        elevation: 0,
        leading: Padding(
          padding: EdgeInsets.all(8.w),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: borderColor,
                width: 1,
              ),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: Icon(Icons.arrow_back, color: purpleColor, size: 20.sp),
              onPressed: () => context.pop(),
            ),
          ),
        ),
        centerTitle: true,
        title: Text(
          'My Cart',
          style: TextStyle(
            color: purpleColor,
            fontSize: AppTypography.font(AppFontSizes.displaySmall),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: cartBody,
    );
  }

  Widget _buildSegmentedCartToggle({
    required bool isDark,
    required Color surfaceColor,
    required Color borderColor,
    required Color purpleColor,
    required Color primaryTextColor,
    required int regularCount,
    required int bulkCount,
  }) {
    final mutedColor = AppTheme.mutedTextColorFor(isDark);
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 8.h),
      child: Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: null,
        ),
        child: Row(
          children: [
            _buildSegmentButton(
              label: 'Regular',
              count: regularCount,
              isSelected: _selectedTab == 0,
              purpleColor: purpleColor,
              primaryTextColor: primaryTextColor,
              mutedColor: mutedColor,
              onTap: () => setState(() => _selectedTab = 0),
            ),
            SizedBox(width: 4.w),
            _buildSegmentButton(
              label: 'Bulk Meals',
              count: bulkCount,
              isSelected: _selectedTab == 1,
              purpleColor: purpleColor,
              primaryTextColor: primaryTextColor,
              mutedColor: mutedColor,
              onTap: () => setState(() => _selectedTab = 1),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentButton({
    required String label,
    required int count,
    required bool isSelected,
    required Color purpleColor,
    required Color primaryTextColor,
    required Color mutedColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 8.w),
          decoration: BoxDecoration(
            color: isSelected ? purpleColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: AppTypography.font(AppFontSizes.bodySmall),
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : primaryTextColor,
                ),
              ),
              if (count > 0) ...[
                SizedBox(width: 6.w),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.22)
                        : purpleColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: AppTypography.font(AppFontSizes.caption),
                      fontWeight: FontWeight.w800,
                      color: isSelected ? Colors.white : purpleColor,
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

  String _formatBulkNaira(double value) {
    final int whole = value.round();
    final str = whole.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    return '₦$str';
  }

  Widget _buildBulkMealsTab({
    required BuildContext context,
    required AsyncSnapshot<QuerySnapshot> bulkSnapshot,
    required bool isDark,
    required Color surfaceColor,
    required Color borderColor,
    required Color purpleColor,
    required Color primaryTextColor,
  }) {
    if (bulkSnapshot.connectionState == ConnectionState.waiting &&
        !bulkSnapshot.hasData) {
      return Center(child: CircularProgressIndicator(color: purpleColor));
    }

    final docs = bulkSnapshot.data?.docs ?? [];
    if (docs.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72.w,
                height: 72.w,
                decoration: BoxDecoration(
                  color: purpleColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(24.r),
                ),
                child: Icon(
                  LucideIcons.package,
                  size: 32.sp,
                  color: purpleColor,
                ),
              ),
              SizedBox(height: 20.h),
              Text(
                'Your bulk cart is empty',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppTypography.font(AppFontSizes.headlineSmall),
                  fontWeight: FontWeight.w800,
                  color: primaryTextColor,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'Order pots, trays & liters in bulk for scheduled delivery.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                  color: AppTheme.mutedTextColorFor(isDark),
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                ),
              ),
              SizedBox(height: 24.h),
              ElevatedButton(
                onPressed: () => context.push('/bulk-meals'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: purpleColor,
                  foregroundColor: Colors.white,
                  padding:
                      EdgeInsets.symmetric(horizontal: 28.w, vertical: 16.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Explore Bulk Meals',
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final bulkItems = docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      data['id'] = doc.id;
      return data;
    }).toList();

    final double subtotal = bulkItems.fold<double>(
      0.0,
      (acc, item) =>
          acc +
          ((item['price'] ?? 0.0) as num).toDouble() *
              ((item['quantity'] ?? 1) as num).toInt(),
    );
    final int totalQuantity = bulkItems.fold<int>(
      0,
      (acc, item) => acc + ((item['quantity'] ?? 1) as num).toInt(),
    );
    final mutedTextColor = AppTheme.mutedTextColorFor(isDark);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
            children: [
              ...bulkItems.map((item) {
                final docId = item['id'].toString();
                final title = (item['title'] ?? 'Bulk Meal').toString();
                final restaurant =
                    (item['restaurant'] ?? item['vendorName'] ?? 'Kitchen')
                        .toString();
                final optionLabel = (item['optionLabel'] ?? '').toString();
                final unit = (item['unit'] ?? '').toString();
                final imageUrl = (item['imageUrl'] ?? '').toString();
                final double unitPrice =
                    ((item['price'] ?? 0.0) as num).toDouble();
                final int qty = ((item['quantity'] ?? 1) as num).toInt();
                final double lineTotal = unitPrice * qty;

                return Container(
                  margin: EdgeInsets.only(bottom: 12.h),
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: borderColor, width: 1),
                    boxShadow: null,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12.r),
                        child: CachedNetworkImage(
                          imageUrl: imageUrl,
                          width: 68.w,
                          height: 68.w,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            width: 68.w,
                            height: 68.w,
                            color: isDark
                                ? AppTheme.darkBorder
                                : AppTheme.lightInputFill,
                          ),
                          errorWidget: (_, __, ___) => Container(
                            width: 68.w,
                            height: 68.w,
                            color: purpleColor.withValues(alpha: 0.12),
                            child:
                                Icon(LucideIcons.package, color: purpleColor),
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      fontSize: AppTypography.font(
                                          AppFontSizes.titleSmall),
                                      fontWeight: FontWeight.w700,
                                      color: primaryTextColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: Icon(
                                    LucideIcons.trash2,
                                    size: 16.sp,
                                    color: mutedTextColor,
                                  ),
                                  onPressed: () async {
                                    final confirm =
                                        await _showDeleteConfirmationBottomSheet(
                                            context, title);
                                    if (confirm == true) {
                                      await _removeBulkItem(docId);
                                    }
                                  },
                                ),
                              ],
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              restaurant,
                              style: TextStyle(
                                fontSize:
                                    AppTypography.font(AppFontSizes.caption),
                                color: mutedTextColor,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (optionLabel.isNotEmpty || unit.isNotEmpty) ...[
                              SizedBox(height: 4.h),
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 8.w, vertical: 3.h),
                                decoration: BoxDecoration(
                                  color: purpleColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8.r),
                                ),
                                child: Text(
                                  [
                                    if (optionLabel.isNotEmpty) optionLabel,
                                    if (unit.isNotEmpty) unit,
                                  ].join(' · '),
                                  style: TextStyle(
                                    fontSize: AppTypography.font(
                                        AppFontSizes.caption),
                                    color: purpleColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                            SizedBox(height: 8.h),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatBulkNaira(lineTotal),
                                  style: TextStyle(
                                    fontSize: AppTypography.font(
                                        AppFontSizes.titleSmall),
                                    fontWeight: FontWeight.w800,
                                    color: primaryTextColor,
                                  ),
                                ),
                                Row(
                                  children: [
                                    InkWell(
                                      onTap: () async {
                                        if (qty <= 1) {
                                          final confirm =
                                              await _showDeleteConfirmationBottomSheet(
                                                  context, title);
                                          if (confirm == true) {
                                            await _removeBulkItem(docId);
                                          }
                                        } else {
                                          await _updateBulkQuantity(
                                              docId, qty - 1);
                                        }
                                      },
                                      borderRadius: BorderRadius.circular(8.r),
                                      child: Container(
                                        width: 28.w,
                                        height: 28.w,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(8.r),
                                          border: Border.all(
                                              color: borderColor, width: 1),
                                        ),
                                        child: Icon(
                                          LucideIcons.minus,
                                          size: 14.sp,
                                          color: primaryTextColor,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 10.w),
                                      child: Text(
                                        '$qty',
                                        style: TextStyle(
                                          fontSize: AppTypography.font(
                                              AppFontSizes.bodySmall),
                                          fontWeight: FontWeight.w700,
                                          color: primaryTextColor,
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () =>
                                          _updateBulkQuantity(docId, qty + 1),
                                      borderRadius: BorderRadius.circular(8.r),
                                      child: Container(
                                        width: 28.w,
                                        height: 28.w,
                                        decoration: BoxDecoration(
                                          color: purpleColor,
                                          borderRadius:
                                              BorderRadius.circular(8.r),
                                        ),
                                        child: Icon(
                                          LucideIcons.plus,
                                          size: 14.sp,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              SizedBox(height: 6.h),
              OutlinedButton.icon(
                onPressed: () => context.push('/bulk-meals'),
                icon: Icon(LucideIcons.plus, size: 16.sp, color: purpleColor),
                label: Text(
                  'Add more items',
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.bodySmall),
                    fontWeight: FontWeight.w700,
                    color: purpleColor,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  elevation: 0,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  side: BorderSide(color: borderColor, width: 1),
                  backgroundColor: surfaceColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
          decoration: BoxDecoration(
            color: surfaceColor,
            border: Border(top: BorderSide(color: borderColor, width: 1)),
            boxShadow: null,
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () =>
                    context.push('/checkout', extra: {'isBulkMode': true}),
                style: ElevatedButton.styleFrom(
                  backgroundColor: purpleColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28.r),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  elevation: 0,
                ),
                child: Text(
                  'Proceed to Checkout ($totalQuantity) · ${_formatBulkNaira(subtotal)}',
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.titleSmall),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRegularCartContent({
    required BuildContext context,
    required AsyncSnapshot<QuerySnapshot> snapshot,
    required bool isDark,
    required Color surfaceColor,
    required Color borderColor,
    required Color purpleColor,
    required Color primaryTextColor,
  }) {
    if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: purpleColor));
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 72.w,
                      height: 72.w,
                      decoration: BoxDecoration(
                        color: purpleColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                      child: Icon(
                        Icons.shopping_bag_outlined,
                        size: 32.sp,
                        color: purpleColor,
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Text(
                      "Your cart is empty",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize:
                            AppTypography.font(AppFontSizes.headlineSmall),
                        fontWeight: FontWeight.w800,
                        color: primaryTextColor,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      "Add meals, groceries, or pharmacy items and they will appear here for checkout.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                        color: AppTheme.mutedTextColorFor(isDark),
                        fontWeight: FontWeight.w500,
                        height: 1.45,
                      ),
                    ),
                    SizedBox(height: 24.h),
                    ElevatedButton(
                      onPressed: () => context.go('/home'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: purpleColor,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          horizontal: 28.w,
                          vertical: 16.h,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18.r),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Explore Restaurants',
                        style: TextStyle(
                          fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final cartItems = docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            return data;
          }).toList();

          final bool hasMultipleItems = cartItems.length >= 2;
          final double subtotal = cartItems.fold<double>(
            0.0,
            (acc, item) =>
                acc +
                ((item['price'] ?? 0.0) as num).toDouble() *
                    ((item['quantity'] ?? 1) as num).toInt(),
          );
          final int totalQuantity = cartItems.fold<int>(
            0,
            (acc, item) => acc + ((item['quantity'] ?? 1) as num).toInt(),
          );

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
                  itemCount: cartItems.length,
                  itemBuilder: (context, index) {
                    final item = cartItems[index];
                    final isLastItem = index == cartItems.length - 1;
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => RestaurantFoodDetailsScreen(
                              title: item['title']?.toString() ?? 'Food Item',
                              vendorId: item['vendorId']?.toString(),
                              docId: item['productId']?.toString() ??
                                  item['foodId']?.toString(),
                              sourceCollection:
                                  item['sourceCollection']?.toString(),
                              isEditingCartItem: true,
                              cartDocId: item['id']?.toString(),
                            ),
                          ),
                        );
                      },
                      child: _buildCartItem(
                        context,
                        item,
                        isDark,
                        surfaceColor,
                        borderColor,
                        purpleColor,
                        showCheckoutButton: !hasMultipleItems,
                        isLastItem: isLastItem,
                      ),
                    );
                  },
                ),
              ),
              if (hasMultipleItems)
                StreamBuilder<bool>(
                  stream: VendorStatusHelper.streamAllVendorsOpenStatus(cartItems),
                  initialData: true,
                  builder: (context, openSnap) {
                    final isAllOpen = openSnap.data ?? true;
                    return Container(
                      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        border: Border(
                            top: BorderSide(color: borderColor, width: 1)),
                      ),
                      child: SafeArea(
                        top: false,
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isAllOpen
                                ? () => context.push('/checkout')
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isAllOpen
                                  ? purpleColor
                                  : (isDark
                                      ? const Color(0xFF374151)
                                      : const Color(0xFFE5E7EB)),
                              foregroundColor: isAllOpen
                                  ? Colors.white
                                  : (isDark
                                      ? const Color(0xFF9CA3AF)
                                      : const Color(0xFF6B7280)),
                              disabledBackgroundColor: isDark
                                  ? const Color(0xFF374151)
                                  : const Color(0xFFE5E7EB),
                              disabledForegroundColor: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : const Color(0xFF6B7280),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18.r),
                              ),
                              padding: EdgeInsets.symmetric(
                                  vertical: 16.h, horizontal: 20.w),
                              elevation: 0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  isAllOpen
                                      ? 'Checkout ($totalQuantity item${totalQuantity > 1 ? 's' : ''})'
                                      : 'Checkout (Store Closed)',
                                  style: TextStyle(
                                    fontSize: AppTypography.font(
                                        AppFontSizes.bodyMedium),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '₦${subtotal.toInt().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
                                  style: TextStyle(
                                    fontSize: AppTypography.font(
                                        AppFontSizes.bodyMedium),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
  }

  Widget _buildCartItem(
    BuildContext context,
    Map<String, dynamic> item,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color purpleColor, {
    required bool showCheckoutButton,
    bool isLastItem = false,
  }) {
    final docId = item['id'];
    final imageUrl = item['imageUrl'] ?? '';
    final title = item['title'] ?? 'Food Item';
    final restaurant = item['restaurant'] ?? 'MartFood';
    final price = (item['price'] ?? 0.0).toDouble();
    final quantity = item['quantity'] ?? 1;
    final selectedChoices = item['selectedChoices'] as List<dynamic>? ?? [];
    final selectedAddOns = item['selectedAddOns'] as List<dynamic>? ?? [];
    final primaryTextColor = isDark ? Colors.white : Colors.black87;

    return StreamBuilder<bool>(
      stream: VendorStatusHelper.streamVendorOpenStatus(
        vendorId: item['vendorId']?.toString(),
        vendorName: restaurant,
      ),
      initialData: true,
      builder: (context, openSnap) {
        final bool isOpen = openSnap.data ?? true;
        return Dismissible(
          key: Key(docId),
          direction: DismissDirection.endToStart,
          confirmDismiss: (direction) async {
            final confirmed =
                await _showDeleteConfirmationBottomSheet(context, title);
            return confirmed == true;
          },
          onDismissed: (direction) async {
            await _removeItem(docId);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$title removed from cart'),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
          background: Container(
            margin: EdgeInsets.only(bottom: 16.h),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(24.r),
            ),
            alignment: Alignment.centerRight,
            padding: EdgeInsets.only(right: 24.w),
            child:
                const Icon(LucideIcons.trash2, color: Colors.white, size: 28),
          ),
          child: Container(
            margin: EdgeInsets.only(bottom: 16.h),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                color: borderColor,
                width: 1,
              ),
              boxShadow: null,
            ),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Row(
                    children: [
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18.r),
                            child: imageUrl.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: imageUrl,
                                    width: 92.w,
                                    height: 92.w,
                                    fit: BoxFit.cover,
                                    errorWidget: (_, __, ___) => Container(
                                      width: 92.w,
                                      height: 92.w,
                                      color: isDark
                                          ? Colors.grey[800]
                                          : Colors.grey[300],
                                      child: Icon(Icons.fastfood,
                                          color: Colors.grey, size: 24.sp),
                                    ),
                                  )
                                : Container(
                                    width: 92.w,
                                    height: 92.w,
                                    color: isDark
                                        ? Colors.grey[800]
                                        : Colors.grey[300],
                                    child: Icon(Icons.fastfood,
                                        color: Colors.grey, size: 24.sp),
                                  ),
                          ),
                          if (!isOpen)
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(18.r),
                                ),
                                alignment: Alignment.center,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 8.w, vertical: 4.h),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.95),
                                    borderRadius: BorderRadius.circular(8.r),
                                  ),
                                  child: Text(
                                    'CLOSED',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: AppTypography.font(10),
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(width: 14.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Food Name & Quantity Controls at Top Right
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      fontSize: AppTypography.font(
                                          AppFontSizes.bodyLarge),
                                      fontWeight: FontWeight.w800,
                                      color: primaryTextColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildQuantityButton(LucideIcons.minus, () {
                                      if (quantity > 1) {
                                        _updateQuantity(docId, quantity - 1);
                                      }
                                    }, isDark, purpleColor, borderColor),
                                    SizedBox(width: 6.w),
                                    Text(
                                      '$quantity',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: AppTypography.font(
                                            AppFontSizes.bodyMedium),
                                        color: primaryTextColor,
                                      ),
                                    ),
                                    SizedBox(width: 6.w),
                                    _buildQuantityButton(LucideIcons.plus, () {
                                      _updateQuantity(docId, quantity + 1);
                                    }, isDark, purpleColor, borderColor,
                                        isPrimary: true),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              '₦${price.toInt().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
                              style: TextStyle(
                                fontSize:
                                    AppTypography.font(AppFontSizes.bodyLarge),
                                fontWeight: FontWeight.w800,
                                color: purpleColor,
                              ),
                            ),
                            SizedBox(height: 6.h),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    restaurant,
                                    style: TextStyle(
                                      fontSize: AppTypography.font(
                                          AppFontSizes.bodySmall),
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.mutedTextColorFor(isDark),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(width: 4.w),
                                VendorVerificationBadge(
                                  vendorId: (item['vendorId'] ??
                                          item['restaurantId'] ??
                                          '')
                                      .toString(),
                                  fallbackData: item,
                                  size: 14.sp,
                                ),
                              ],
                            ),
                            if (selectedChoices.isNotEmpty) ...[
                              SizedBox(height: 4.h),
                              Text(
                                selectedChoices
                                    .map((choice) => choice['label'] ?? '')
                                    .where(
                                        (label) => label.toString().isNotEmpty)
                                    .join(' • '),
                                style: TextStyle(
                                  color: AppTheme.mutedTextColorFor(isDark),
                                  fontSize:
                                      AppTypography.font(AppFontSizes.caption),
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            if (selectedAddOns.isNotEmpty) ...[
                              SizedBox(height: 2.h),
                              Text(
                                'Add-ons: ${selectedAddOns.map((addon) => (((addon['quantity'] as num?)?.toInt() ?? 1) > 1) ? '${addon['name'] ?? addon['title']} (x${addon['quantity']})' : '${addon['name'] ?? addon['title']}').where((name) => name.isNotEmpty).join(', ')}',
                                style: TextStyle(
                                  color: AppTheme.mutedTextColorFor(isDark),
                                  fontSize:
                                      AppTypography.font(AppFontSizes.caption),
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  color: borderColor,
                ),
                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    children: [
                      if (showCheckoutButton) ...[
                        // Checkout Button (Full Width)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isOpen
                                ? () {
                                    context.push('/checkout');
                                  }
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isOpen
                                  ? purpleColor
                                  : (isDark
                                      ? const Color(0xFF374151)
                                      : const Color(0xFFE5E7EB)),
                              foregroundColor: isOpen
                                  ? Colors.white
                                  : (isDark
                                      ? const Color(0xFF9CA3AF)
                                      : const Color(0xFF6B7280)),
                              disabledBackgroundColor: isDark
                                  ? const Color(0xFF374151)
                                  : const Color(0xFFE5E7EB),
                              disabledForegroundColor: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : const Color(0xFF6B7280),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18.r),
                              ),
                              padding: EdgeInsets.symmetric(vertical: 14.h),
                              elevation: 0,
                            ),
                            child: Text(
                              isOpen ? 'Checkout' : 'Checkout (Store Closed)',
                              style: TextStyle(
                                fontSize:
                                    AppTypography.font(AppFontSizes.bodyMedium),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 10.h),
                      ],
                      // Delete Button
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () async {
                            final confirmed =
                                await _showDeleteConfirmationBottomSheet(
                                    context, title);
                            if (confirmed == true) {
                              await _removeItem(docId);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('$title removed from cart'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor:
                                isDark ? Colors.white : purpleColor,
                            side: BorderSide(
                              color: borderColor,
                              width: 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18.r),
                            ),
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            elevation: 0,
                          ),
                          child: Text(
                            'Delete',
                            style: TextStyle(
                              color: isDark ? Colors.white : purpleColor,
                              fontSize:
                                  AppTypography.font(AppFontSizes.bodyMedium),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      if (isLastItem) ...[
                        SizedBox(height: 10.h),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _navigateToVendorScreen(context, item),
                            icon: Icon(
                              LucideIcons.plus,
                              size: 16.sp,
                              color: purpleColor,
                            ),
                            label: Text(
                              'Add more items',
                              style: TextStyle(
                                color: purpleColor,
                                fontSize:
                                    AppTypography.font(AppFontSizes.bodyMedium),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor:
                                  purpleColor.withValues(alpha: 0.06),
                              foregroundColor: purpleColor,
                              side: BorderSide(
                                color: purpleColor.withValues(alpha: 0.35),
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18.r),
                              ),
                              padding: EdgeInsets.symmetric(vertical: 14.h),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuantityButton(
    IconData icon,
    VoidCallback onTap,
    bool isDark,
    Color purpleColor,
    Color borderColor, {
    bool isPrimary = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28.w,
        height: 28.w,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isPrimary
              ? purpleColor
              : (isDark ? AppTheme.darkSurface : Colors.grey[100]),
          border: Border.all(
            color: isPrimary ? purpleColor : borderColor,
            width: 1,
          ),
        ),
        child: Icon(
          icon,
          size: 14.sp,
          color:
              isPrimary ? Colors.white : (isDark ? Colors.white : Colors.black),
        ),
      ),
    );
  }
}
