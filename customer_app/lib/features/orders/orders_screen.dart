import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/vendor_status_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_widgets/core/theme/app_theme.dart';
import 'package:shared_widgets/widgets/bottom_nav_bar.dart';
import 'package:shared_widgets/widgets/verification_badge.dart';
import '../../core/widgets/guest_auth_prompt_sheet.dart';
import '../../core/services/order_completion_service.dart';
import '../wallet/paystack_service.dart';
import '../../core/utils/custom_snackbar.dart';
import '../home/restaurant_food_details_screen.dart';

class OrdersScreen extends StatefulWidget {
  final bool showSuccess;
  final bool payForMeSuccess;
  final String? orderId;
  final String? paymentToken;
  final int initialIndex;

  const OrdersScreen({
    super.key,
    this.showSuccess = false,
    this.payForMeSuccess = false,
    this.orderId,
    this.paymentToken,
    this.initialIndex = 0,
  });

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    int initialTab = widget.initialIndex;
    if ((widget.showSuccess || widget.payForMeSuccess) && initialTab == 0) {
      initialTab = 1;
    }
    _tabController =
        TabController(length: 3, vsync: this, initialIndex: initialTab);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.payForMeSuccess) {
        _showPayForMeCreatedPopup(
          orderId: widget.orderId,
          token: widget.paymentToken,
        );
      } else if (widget.showSuccess) {
        _showPaymentSuccessPopup();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showPayForMeCreatedPopup({String? orderId, String? token}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? Colors.white : Colors.black87;
    final mutedTextColor = AppTheme.mutedTextColorFor(isDark);
    final surfaceColor = isDark ? AppTheme.darkSurface : Colors.white;
    final purpleColor = AppTheme.primaryPurpleFor(isDark);
    final borderColor =
        isDark ? AppTheme.darkBorder : AppTheme.lightInputBorder;

    final payUrl = token != null && token.isNotEmpty
        ? 'https://www.martfooddelivery.com/pay/$token'
        : '';

    bool isCopied = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final isTablet = MediaQuery.of(context).size.width >= 600;

          return Padding(
            padding: isTablet
                ? EdgeInsets.symmetric(horizontal: 40.w, vertical: 24.h)
                : EdgeInsets.fromLTRB(28.w, 16.h, 28.w, 32.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[700] : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
                SizedBox(height: 28.h),
                Icon(
                  Icons.verified_rounded,
                  size: isTablet ? 96.sp : 88.sp,
                  color: purpleColor,
                ),
                SizedBox(height: 24.h),
                Text(
                  'Order placed successfully!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTypography.font(isTablet ? 28 : 26),
                    fontWeight: FontWeight.w800,
                    color: primaryTextColor,
                    letterSpacing: -0.5,
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  'Your order has been placed successfully. Share your payment link with a sponsor to complete payment.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                    color: mutedTextColor,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
                if (payUrl.isNotEmpty) ...[
                  SizedBox(height: 16.h),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.darkSurface
                          : AppTheme.lightInputFill,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: borderColor, width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(LucideIcons.link, size: 18.sp, color: purpleColor),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            payUrl,
                            style: TextStyle(
                              fontSize:
                                  AppTypography.font(AppFontSizes.bodySmall),
                              fontWeight: FontWeight.w600,
                              color: primaryTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            transitionBuilder: (child, anim) =>
                                ScaleTransition(scale: anim, child: child),
                            child: isCopied
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    key: const ValueKey('check_icon'),
                                    size: 20.sp,
                                    color: Colors.green,
                                  )
                                : Icon(
                                    LucideIcons.copy,
                                    key: const ValueKey('copy_icon'),
                                    size: 18.sp,
                                    color: purpleColor,
                                  ),
                          ),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: payUrl));
                            setSheetState(() {
                              isCopied = true;
                            });
                            CustomSnackBar.show(
                              context,
                              message: 'Payment link copied to clipboard!',
                              type: SnackBarType.success,
                              duration: const Duration(seconds: 2),
                            );
                            Future.delayed(const Duration(seconds: 3), () {
                              if (sheetContext.mounted) {
                                setSheetState(() {
                                  isCopied = false;
                                });
                              }
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                SizedBox(height: 28.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _tabController.animateTo(1);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purpleColor,
                      foregroundColor: Colors.white,
                      minimumSize: Size(double.infinity, 56.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999.r),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Track Order',
                      style: TextStyle(
                        fontSize: AppTypography.font(AppFontSizes.bodyLarge),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showPaymentSuccessPopup() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? Colors.white : const Color(0xFF15161A);
    final mutedTextColor = AppTheme.mutedTextColorFor(isDark);
    final surfaceColor = isDark ? AppTheme.darkSurface : Colors.white;
    final purpleColor = AppTheme.primaryPurpleFor(isDark);

    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(28.w, 16.h, 28.w, 32.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[700] : Colors.grey[300],
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 28.h),
            Icon(
              Icons.verified_rounded,
              size: 88.sp,
              color: purpleColor,
            ),
            SizedBox(height: 24.h),
            Text(
              'Payment Successful!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTypography.font(26),
                fontWeight: FontWeight.w800,
                color: primaryTextColor,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              'Your payment has been confirmed successfully.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTypography.font(AppFontSizes.bodyLarge),
                color: mutedTextColor,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
            SizedBox(height: 32.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _tabController.animateTo(1);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: purpleColor,
                  foregroundColor: Colors.white,
                  minimumSize: Size(double.infinity, 56.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999.r),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Track Order',
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.bodyLarge),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? AppTheme.darkSurface : Colors.white;
    final surfaceColor =
        isDark ? AppTheme.darkSurface : AppTheme.lightInputFill;
    final primaryTextColor = isDark ? Colors.white : Colors.black87;
    final purpleColor = AppTheme.primaryPurpleFor(isDark);
    final borderColor =
        isDark ? AppTheme.darkBorder : AppTheme.lightInputBorder;
    final user = _auth.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          scrolledUnderElevation: 0,
          backgroundColor: backgroundColor,
          elevation: 0,
          automaticallyImplyLeading: false,
          centerTitle: true,
          title: Text(
            'Orders',
            style: TextStyle(
              color: purpleColor,
              fontSize: AppTypography.font(AppFontSizes.displaySmall),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        body: const GuestPlaceholderView(
          icon: LucideIcons.shoppingBag,
          title: 'Track & View Orders',
          subtitle:
              'Sign in or register an account to view and track your orders in real time.',
          primaryButtonText: 'Sign In / Register',
        ),
        bottomNavigationBar: MartFoodBottomNavBar(
          currentIndex: 2,
          onTap: (index) {
            if (index == 0) context.go('/home');
            if (index == 1) context.go('/search');
            if (index == 3) context.go('/profile/customer-service');
            if (index == 4) context.go('/profile');
          },
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: backgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: true,
        title: Text(
          'Orders',
          style: TextStyle(
            color: purpleColor,
            fontSize: AppTypography.font(AppFontSizes.displaySmall),
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: isDark ? Colors.white : purpleColor,
          unselectedLabelColor: AppTheme.mutedTextColorFor(isDark),
          indicator: UnderlineTabIndicator(
            borderSide: BorderSide(
              width: 2.5,
              color: isDark ? Colors.white : purpleColor,
            ),
            insets: EdgeInsets.symmetric(horizontal: 16.w),
          ),
          labelStyle: TextStyle(
            fontSize: AppTypography.font(AppFontSizes.bodyLarge),
            fontWeight: FontWeight.w800,
          ),
          tabs: const [
            Tab(text: 'Cart'),
            Tab(text: 'Active'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCartTab(
            user.uid,
            isDark,
            backgroundColor,
            surfaceColor,
            primaryTextColor,
            purpleColor,
            borderColor,
          ),
          _buildOrdersList(
            user.uid,
            [
              'awaiting_payment',
              'payment_processing',
              'draft',
              'pending',
              'pending_verification',
              'preparing',
              'accepted',
              'order_accepted',
              'ready',
              'order_ready',
              'ready_for_pickup',
              'broadcasting',
              'unassigned',
              'rider_assigned',
              'at_restaurant',
              'in_transit',
              'arrived',
            ],
            OrderType.active,
          ),
          _buildOrdersList(
            user.uid,
            ['delivered', 'completed', 'cancelled', 'rejected'],
            OrderType.completed,
          ),
        ],
      ),
      bottomNavigationBar: MartFoodBottomNavBar(
        currentIndex: 2,
        onTap: (index) {
          if (index == 0) context.go('/home');
          if (index == 1) context.go('/search');
          if (index == 3) context.go('/profile/customer-service');
          if (index == 4) context.go('/profile');
        },
      ),
    );
  }

  Future<void> _updateCartQuantity(String docId, int newQuantity) async {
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

  Future<void> _removeCartItem(String docId) async {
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

  Widget _buildCartTab(
    String userId,
    bool isDark,
    Color backgroundColor,
    Color surfaceColor,
    Color primaryTextColor,
    Color purpleColor,
    Color borderColor,
  ) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('customers')
          .doc(userId)
          .collection('cart')
          .orderBy('addedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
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
                      fontSize: AppTypography.font(AppFontSizes.headlineSmall),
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
                    child: _buildCartItemWidget(
                      context,
                      item,
                      isDark,
                      surfaceColor,
                      borderColor,
                      purpleColor,
                      primaryTextColor,
                      showCheckoutButton: !hasMultipleItems,
                      isLastItem: isLastItem,
                    ),
                  );
                },
              ),
            ),
            if (hasMultipleItems)
              StreamBuilder<bool>(
                stream:
                    VendorStatusHelper.streamAllVendorsOpenStatus(cartItems),
                initialData: true,
                builder: (context, openSnap) {
                  final isAllOpen = openSnap.data ?? true;
                  return Container(
                    padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      border:
                          Border(top: BorderSide(color: borderColor, width: 1)),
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
                                _formatCurrency(subtotal),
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
      },
    );
  }

  Widget _buildCartItemWidget(
    BuildContext context,
    Map<String, dynamic> item,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color purpleColor,
    Color primaryTextColor, {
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
            await _removeCartItem(docId);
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
                                    _buildCartQuantityButton(LucideIcons.minus,
                                        () {
                                      if (quantity > 1) {
                                        _updateCartQuantity(
                                            docId, quantity - 1);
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
                                    _buildCartQuantityButton(LucideIcons.plus,
                                        () {
                                      _updateCartQuantity(docId, quantity + 1);
                                    }, isDark, purpleColor, borderColor,
                                        isPrimary: true),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(height: 4.h),
                            // Price
                            Text(
                              _formatCurrency(price),
                              style: TextStyle(
                                fontSize:
                                    AppTypography.font(AppFontSizes.bodyLarge),
                                fontWeight: FontWeight.w800,
                                color: purpleColor,
                              ),
                            ),
                            SizedBox(height: 6.h),
                            // Restaurant Name & Verification Badge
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
                              await _removeCartItem(docId);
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

  Widget _buildCartQuantityButton(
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

  Widget _buildOrdersList(
      String userId, List<String> statuses, OrderType type) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('orders')
          .where('customerId', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint("Firestore Error: ${snapshot.error}");
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.primaryColor),
          );
        }

        final allDocs =
            List<QueryDocumentSnapshot>.from(snapshot.data?.docs ?? []);
        const historyStatuses = {
          'delivered',
          'completed',
          'cancelled',
          'rejected'
        };

        final docs = allDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>? ?? {};
          final status = (data['status'] ?? '').toString().toLowerCase().trim();
          if (type == OrderType.active) {
            return statuses.contains(status) ||
                (status.isNotEmpty && !historyStatuses.contains(status));
          }
          return statuses.contains(status) || historyStatuses.contains(status);
        }).toList();

        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>? ?? {};
          final bData = b.data() as Map<String, dynamic>? ?? {};
          final aTime = aData['createdAt'];
          final bTime = bData['createdAt'];
          if (aTime is Timestamp && bTime is Timestamp) {
            return bTime.compareTo(aTime);
          }
          if (aTime is String && bTime is String) {
            return bTime.compareTo(aTime);
          }
          return 0;
        });

        if (docs.isEmpty) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return _buildEmptyState(isDark, type);
        }

        return ListView(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
          children: List.generate(docs.length, (index) {
            final orderData = docs[index].data() as Map<String, dynamic>;
            final orderId = docs[index].id;
            final items = orderData['items'] as List<dynamic>? ?? [];
            final itemCount = items.fold<int>(
              0,
              (acc, item) => acc + ((item['quantity'] ?? 1) as int),
            );
            final title =
                (orderData['restaurantName'] ?? 'MartFood Order').toString();
            final totalValue = orderData['total'];
            final price = totalValue is num
                ? totalValue.toDouble()
                : double.tryParse(totalValue?.toString() ?? '') ?? 0.0;
            final status = (orderData['status'] ?? 'pending').toString();

            String imageUrl = '';
            if (items.isNotEmpty) {
              imageUrl = (items.first['imageUrl'] ?? '').toString();
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: index == docs.length - 1 ? 0 : 16.h,
              ),
              child: _buildOrderCard(
                orderId: orderId,
                title: title,
                itemsCount: itemCount,
                distanceKm: 2.0,
                price: price,
                status: _formatStatus(status),
                imageUrl: imageUrl,
                type: type,
                orderData: orderData,
                items: items,
              ),
            );
          }),
        );
      },
    );
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'awaiting_payment':
        return 'Awaiting Payment';
      case 'payment_processing':
        return 'Processing';
      case 'draft':
        return 'Draft';
      case 'pending':
        return 'Pending';
      case 'pending_verification':
        return 'Verifying';
      case 'preparing':
        return 'Preparing';
      case 'accepted':
      case 'order_accepted':
        return 'Accepted';
      case 'ready':
      case 'order_ready':
      case 'ready_for_pickup':
        return 'Ready for Pickup';
      case 'broadcasting':
        return 'Finding Rider';
      case 'unassigned':
        return 'Awaiting Rider';
      case 'rider_assigned':
        return 'Rider Assigned';
      case 'at_restaurant':
        return 'At Restaurant';
      case 'in_transit':
        return 'In Transit';
      case 'arrived':
        return 'Rider Arrived';
      case 'delivered':
      case 'completed':
        return 'Delivered';
      case 'cancelled':
      case 'rejected':
        return 'Cancelled';
      default:
        return status.replaceAll('_', ' ').toUpperCase();
    }
  }

  Widget _buildOrderCard({
    required String orderId,
    required String title,
    required int itemsCount,
    required double distanceKm,
    required double price,
    required String status,
    required String imageUrl,
    required OrderType type,
    required Map<String, dynamic> orderData,
    required List<dynamic> items,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? Colors.white : Colors.black87;
    final mutedTextColor = AppTheme.mutedTextColorFor(isDark);
    final purpleColor = AppTheme.primaryPurpleFor(isDark);
    final borderColor =
        isDark ? AppTheme.darkBorder : AppTheme.lightInputBorder;
    final rawStatus =
        (orderData['status'] ?? '').toString().toLowerCase().trim();
    final isCancelledOrder =
        rawStatus == 'cancelled' || rawStatus == 'rejected';
    final statusColor = isCancelledOrder
        ? Colors.red
        : (type == OrderType.completed ? Colors.green : purpleColor);
    final cancellationReason = (orderData['customerCancellationReason'] ??
            orderData['cancellationReason'] ??
            orderData['cancelReason'] ??
            orderData['cancelledReason'] ??
            orderData['rejectedReason'] ??
            '')
        .toString()
        .trim();

    final foodName = items.isNotEmpty
        ? (items.first['title'] ?? items.first['name'] ?? title).toString()
        : title;
    final restaurantName =
        (orderData['restaurantName'] ?? orderData['vendorName'] ?? title)
            .toString();
    final isReviewed = (orderData['isReviewed'] == true) ||
        (orderData['hasBeenReviewed'] == true) ||
        (orderData['reviewed'] == true) ||
        (orderData['hasReview'] == true);
    final isRiderRated = (orderData['isRiderRated'] == true) ||
        (orderData['riderRated'] == true) ||
        (orderData['hasRiderBeenRated'] == true);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (rawStatus != 'awaiting_payment') {
          context.push(
            '/track_driver',
            extra: {'orderId': orderId},
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkSurface : AppTheme.lightInputFill,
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
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18.r),
                    child: imageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            width: 92.w,
                            height: 92.w,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => _buildImageFallback(),
                          )
                        : _buildImageFallback(),
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Food Name & Status Tag
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                foodName,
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
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 5.h,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(999.r),
                              ),
                              child: Text(
                                status,
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize:
                                      AppTypography.font(AppFontSizes.caption),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4.h),
                        // Price
                        Text(
                          _formatCurrency(price),
                          style: TextStyle(
                            fontSize:
                                AppTypography.font(AppFontSizes.bodyLarge),
                            fontWeight: FontWeight.w800,
                            color: purpleColor,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        // Restaurant Name & Verification Badge
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                restaurantName,
                                style: TextStyle(
                                  fontSize: AppTypography.font(
                                      AppFontSizes.bodySmall),
                                  fontWeight: FontWeight.w600,
                                  color: mutedTextColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: 4.w),
                            VendorVerificationBadge(
                              vendorId: (orderData['vendorId'] ??
                                      orderData['restaurantId'] ??
                                      '')
                                  .toString(),
                              fallbackData: orderData,
                              size: 14.sp,
                            ),
                          ],
                        ),
                        if (orderData['orderCategory'] == 'bulk_meal') ...[
                          SizedBox(height: 6.h),
                          Builder(
                            builder: (context) {
                              final bulkSchedule = orderData['bulkSchedule']
                                  as Map<String, dynamic>?;
                              final dateStr = (bulkSchedule?[
                                          'deliveryDateLabel'] ??
                                      bulkSchedule?['deliveryDate'] ??
                                      '')
                                  .toString();
                              final windowStr =
                                  (bulkSchedule?['deliveryWindowLabel'] ?? '')
                                      .toString();
                              return Wrap(
                                spacing: 6.w,
                                runSpacing: 4.h,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 8.w, vertical: 3.h),
                                    decoration: BoxDecoration(
                                      color: purpleColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(20.r),
                                      border: Border.all(
                                        color: purpleColor.withValues(alpha: 0.3),
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      'Bulk Meal',
                                      style: TextStyle(
                                        fontSize: AppTypography.font(
                                            AppFontSizes.caption),
                                        fontWeight: FontWeight.w700,
                                        color: purpleColor,
                                      ),
                                    ),
                                  ),
                                  if (dateStr.isNotEmpty || windowStr.isNotEmpty)
                                    Text(
                                      [
                                        if (dateStr.isNotEmpty) dateStr,
                                        if (windowStr.isNotEmpty) windowStr,
                                      ].join(' · '),
                                      style: TextStyle(
                                        fontSize: AppTypography.font(
                                            AppFontSizes.caption),
                                        fontWeight: FontWeight.w600,
                                        color: mutedTextColor,
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                        if (isCancelledOrder &&
                            cancellationReason.isNotEmpty) ...[
                          SizedBox(height: 6.h),
                          Text(
                            'Reason: $cancellationReason',
                            style: TextStyle(
                              fontSize:
                                  AppTypography.font(AppFontSizes.caption),
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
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
            if (type == OrderType.active) ...[
              Divider(
                height: 1,
                color: borderColor,
              ),
              Padding(
                padding: EdgeInsets.all(16.w),
                child: orderData['status'] == 'awaiting_payment'
                    ? Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _cancelAwaitingOrder(
                                orderId,
                                orderData['paymentToken']?.toString(),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.red),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18.r),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 14.h),
                              ),
                              child: Text(
                                'Cancel Request',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: AppTypography.font(
                                      AppFontSizes.bodySmall),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                final pMethod = orderData['paymentMethod'];
                                final pType = (pMethod is Map)
                                    ? pMethod['type']?.toString()
                                    : null;
                                if (pType == 'bank' ||
                                    orderData['paymentReference'] != null) {
                                  _showBankTransferVerificationBottomSheet(
                                    orderId: orderId,
                                    orderData: orderData,
                                  );
                                } else {
                                  _showPayNowModal(
                                    orderId,
                                    orderData,
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: purpleColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18.r),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 14.h),
                                elevation: 0,
                              ),
                              child: Builder(
                                builder: (context) {
                                  final pMethod = orderData['paymentMethod'];
                                  final pType = (pMethod is Map)
                                      ? pMethod['type']?.toString()
                                      : null;
                                  final isBank = pType == 'bank' ||
                                      orderData['paymentReference'] != null;
                                  return Text(
                                    isBank ? 'Verify Transfer' : 'Pay Now',
                                    style: TextStyle(
                                      fontSize: AppTypography.font(
                                          AppFontSizes.bodySmall),
                                      fontWeight: FontWeight.w800,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      )
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => context.push(
                            '/track_driver',
                            extra: {'orderId': orderId},
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: purpleColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18.r),
                            ),
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            elevation: 0,
                          ),
                          child: Text(
                            'Track Order',
                            style: TextStyle(
                              fontSize:
                                  AppTypography.font(AppFontSizes.bodyMedium),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
              ),
            ],
            if (type == OrderType.completed &&
                !isCancelledOrder &&
                (!isReviewed || !isRiderRated)) ...[
              Divider(
                height: 1,
                color: borderColor,
              ),
              Padding(
                padding: EdgeInsets.all(16.w),
                child: Row(
                  children: [
                    if (!isReviewed)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.push(
                            '/orders/leave-review',
                            extra: {
                              'name': title,
                              'imageUrl': imageUrl,
                              'vendorId': orderData['vendorId'] ??
                                  orderData['restaurantId'] ??
                                  '',
                              'orderId': orderId,
                              'itemsSummary': items
                                  .map((i) =>
                                      "${i['quantity'] ?? 1}x ${i['title'] ?? i['name'] ?? 'Item'}")
                                  .join(', '),
                              'price': (orderData['total'] as num?)?.toDouble(),
                            },
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor:
                                isDark ? Colors.white : purpleColor,
                            side: BorderSide(
                                color: isDark ? Colors.white : purpleColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18.r),
                            ),
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            elevation: 0,
                          ),
                          child: Text(
                            'Leave Review',
                            style: TextStyle(
                              color: isDark ? Colors.white : purpleColor,
                              fontSize:
                                  AppTypography.font(AppFontSizes.bodySmall),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    if (!isReviewed && !isRiderRated) SizedBox(width: 12.w),
                    if (!isRiderRated)
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => context.push(
                            '/rate_rider',
                            extra: {
                              'orderId': orderId,
                              'riderId': orderData['riderId'] ?? '',
                              'riderName': orderData['riderName'] ?? 'Rider',
                              'riderPhotoUrl': orderData['riderPhotoUrl'] ?? '',
                            },
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: purpleColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18.r),
                            ),
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            elevation: 0,
                          ),
                          child: Text(
                            'Rate Rider',
                            style: TextStyle(
                              fontSize:
                                  AppTypography.font(AppFontSizes.bodySmall),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildImageFallback() {
    return Container(
      width: 92.w,
      height: 92.w,
      color: Colors.grey[200],
      child: Icon(
        Icons.fastfood,
        color: Colors.grey,
        size: 24.sp,
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, OrderType type) {
    final primaryTextColor = isDark ? Colors.white : Colors.black87;
    final mutedTextColor = AppTheme.mutedTextColorFor(isDark);
    final purpleColor = AppTheme.primaryPurpleFor(isDark);

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 36.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72.w,
              height: 72.w,
              decoration: BoxDecoration(
                color: purpleColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(22.r),
              ),
              child: Icon(
                Icons.receipt_long_rounded,
                size: 30.sp,
                color: purpleColor,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              type == OrderType.active
                  ? 'No active orders right now'
                  : type == OrderType.completed
                      ? 'No completed orders yet'
                      : 'No cancelled orders yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTypography.font(AppFontSizes.headlineSmall),
                fontWeight: FontWeight.w800,
                color: primaryTextColor,
              ),
            ),
            SizedBox(height: 10.h),
            Text(
              type == OrderType.active
                  ? 'When you place a new order, it will appear here for tracking.'
                  : type == OrderType.completed
                      ? 'Delivered orders will show up here after they are completed.'
                      : 'Cancelled orders will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                color: mutedTextColor,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (type == OrderType.active) ...[
              SizedBox(height: 24.h),
              ElevatedButton(
                onPressed: () => context.go('/home'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: purpleColor,
                  foregroundColor: Colors.white,
                  padding:
                      EdgeInsets.symmetric(horizontal: 28.w, vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Explore Restaurants',
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _cancelAwaitingOrder(
      String orderId, String? paymentToken) async {
    final confirm = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppTheme.darkSurface
          : Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'Cancel Payment Request?',
              style: TextStyle(
                fontSize: AppTypography.font(20),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              'Are you sure you want to cancel this order and invalidate its payment link?',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: AppTypography.font(14), color: Colors.grey[600]),
            ),
            SizedBox(height: 24.h),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18.r),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                    ),
                    child: const Text('Keep Active'),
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
                    child: const Text('Yes, Cancel'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirm == true) {
      try {
        await _firestore.collection('orders').doc(orderId).update({
          'status': 'cancelled',
          'cancelledBy': 'customer',
          'customerCancellationReason': 'Cancelled by Customer',
          'cancellationReason': 'Cancelled by Customer',
          'vendorCancellationReason':
              'Cancelled by Customer (Payment request cancelled before payment)',
          'cancelledAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (paymentToken != null && paymentToken.isNotEmpty) {
          await _firestore
              .collection('payment_sessions')
              .doc(paymentToken)
              .update({
            'status': 'cancelled',
            'cancelledAt': FieldValue.serverTimestamp(),
            'cancelledBy': 'customer',
          });
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payment request cancelled.')),
          );
        }
      } catch (e) {
        debugPrint('Error cancelling order: $e');
      }
    }
  }

  Future<void> _showBankTransferVerificationBottomSheet({
    required String orderId,
    required Map<String, dynamic> orderData,
  }) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? Colors.white : const Color(0xFF15161A);
    final mutedTextColor = AppTheme.mutedTextColorFor(isDark);
    final surfaceColor = isDark ? AppTheme.darkSurface : Colors.white;
    final purpleColor = AppTheme.primaryPurpleFor(isDark);
    final cardBgColor =
        isDark ? const Color(0xFF1E1E2E) : const Color(0xFFF3F4F6);

    final bankDetails =
        (orderData['bankDetails'] as Map<String, dynamic>?) ?? {};
    final String bankName = (bankDetails['bankName'] ??
            bankDetails['bank_name'] ??
            'Paystack Virtual Bank')
        .toString();
    final String accountName = (bankDetails['accountName'] ??
            bankDetails['account_name'] ??
            'MartFood Delivery')
        .toString();
    final String accountNumber =
        (bankDetails['accountNumber'] ?? bankDetails['account_number'] ?? 'N/A')
            .toString();
    final String reference = (orderData['paymentReference'] ?? '').toString();
    final double amount = ((orderData['total'] ?? 0.0) as num).toDouble();

    bool isVerifying = false;
    String? verificationError;

    await showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      elevation: 0,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 24.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                Text(
                  'Verify Bank Transfer',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.headlineSmall),
                    fontWeight: FontWeight.w800,
                    color: primaryTextColor,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Confirm your transfer for order #${orderId.length >= 6 ? orderId.substring(0, 6).toUpperCase() : orderId}.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.bodySmall),
                    color: mutedTextColor,
                  ),
                ),
                SizedBox(height: 20.h),

                // Bank Account Details Card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: cardBgColor,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color: isDark
                          ? AppTheme.darkBorder
                          : AppTheme.lightInputBorder,
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bank Name',
                        style: TextStyle(
                          fontSize: AppTypography.font(AppFontSizes.caption),
                          fontWeight: FontWeight.w500,
                          color: mutedTextColor,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        bankName,
                        style: TextStyle(
                          fontSize: AppTypography.font(AppFontSizes.bodyLarge),
                          fontWeight: FontWeight.w800,
                          color: primaryTextColor,
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Text(
                        'Account Name',
                        style: TextStyle(
                          fontSize: AppTypography.font(AppFontSizes.caption),
                          fontWeight: FontWeight.w500,
                          color: mutedTextColor,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        accountName,
                        style: TextStyle(
                          fontSize: AppTypography.font(AppFontSizes.bodyLarge),
                          fontWeight: FontWeight.w800,
                          color: primaryTextColor,
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Text(
                        'Account Number',
                        style: TextStyle(
                          fontSize: AppTypography.font(AppFontSizes.caption),
                          fontWeight: FontWeight.w500,
                          color: mutedTextColor,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            accountNumber,
                            style: TextStyle(
                              fontSize:
                                  AppTypography.font(AppFontSizes.bodyLarge),
                              fontWeight: FontWeight.w800,
                              color: primaryTextColor,
                            ),
                          ),
                          if (accountNumber != 'N/A')
                            IconButton(
                              icon: Icon(LucideIcons.copy,
                                  size: 18.sp, color: purpleColor),
                              onPressed: () {
                                Clipboard.setData(
                                    ClipboardData(text: accountNumber));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Account number copied to clipboard'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                      SizedBox(height: 14.h),
                      Text(
                        'Amount',
                        style: TextStyle(
                          fontSize: AppTypography.font(AppFontSizes.caption),
                          fontWeight: FontWeight.w500,
                          color: mutedTextColor,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        '₦${amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: AppTypography.font(AppFontSizes.bodyLarge),
                          fontWeight: FontWeight.w800,
                          color: primaryTextColor,
                        ),
                      ),
                      if (reference.isNotEmpty) ...[
                        SizedBox(height: 14.h),
                        Text(
                          'Reference',
                          style: TextStyle(
                            fontSize: AppTypography.font(AppFontSizes.caption),
                            fontWeight: FontWeight.w500,
                            color: mutedTextColor,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        SelectableText(
                          reference,
                          style: TextStyle(
                            fontSize:
                                AppTypography.font(AppFontSizes.bodySmall),
                            fontWeight: FontWeight.w600,
                            color: primaryTextColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 14.h),

                if (verificationError != null) ...[
                  Container(
                    width: double.infinity,
                    padding:
                        EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF3B1515)
                          : const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFFEF4444).withValues(alpha: 0.4)
                            : const Color(0xFFFCA5A5),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          LucideIcons.alertTriangle,
                          size: 18.sp,
                          color: const Color(0xFFEF4444),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(
                            verificationError!,
                            style: TextStyle(
                              fontSize:
                                  AppTypography.font(AppFontSizes.caption),
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? const Color(0xFFFCA5A5)
                                  : const Color(0xFFB91C1C),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 14.h),
                ],

                Text(
                  'Payments are usually confirmed within a few minutes.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.bodySmall),
                    fontWeight: FontWeight.w500,
                    color: mutedTextColor,
                  ),
                ),
                SizedBox(height: 20.h),

                // Primary Button: Verify Transfer
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isVerifying
                        ? null
                        : () async {
                            setSheetState(() {
                              isVerifying = true;
                              verificationError = null;
                            });

                            bool isSuccess = false;
                            try {
                              if (reference.isNotEmpty) {
                                final verifyRes =
                                    await PaystackService.verifyTransaction(
                                        reference);
                                if (verifyRes != null &&
                                    (verifyRes['status'] == 'success' ||
                                        verifyRes['status'] == true)) {
                                  isSuccess = true;
                                }
                              }
                            } catch (_) {}

                            if (!sheetContext.mounted) return;

                            if (isSuccess) {
                              final messenger = ScaffoldMessenger.of(context);
                              Navigator.pop(sheetContext);
                              await OrderCompletionService.completeOrderPayment(
                                orderId: orderId,
                              );
                              if (mounted) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Payment verified! Order confirmed.'),
                                  ),
                                );
                              }
                            } else {
                              setSheetState(() {
                                isVerifying = false;
                                verificationError =
                                    "We haven't received your transfer yet. Please make sure you completed the payment in your banking app. If you just sent it, please wait a minute and tap to retry.";
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purpleColor,
                      foregroundColor: Colors.white,
                      minimumSize: Size(double.infinity, 56.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999.r),
                      ),
                      elevation: 0,
                    ),
                    child: isVerifying
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20.w,
                                height: 20.w,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Text(
                                'Verifying Transfer...',
                                style: TextStyle(
                                  fontSize: AppTypography.font(
                                      AppFontSizes.bodyMedium),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            verificationError != null
                                ? 'Retry Verification'
                                : "I've Made the Transfer",
                            style: TextStyle(
                              fontSize:
                                  AppTypography.font(AppFontSizes.bodyMedium),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                SizedBox(height: 12.h),

                TextButton.icon(
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: Icon(
                    LucideIcons.xCircle,
                    size: 20.sp,
                    color: mutedTextColor,
                  ),
                  label: Text(
                    'Close',
                    style: TextStyle(
                      fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                      fontWeight: FontWeight.w600,
                      color: mutedTextColor,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showPayNowModal(String orderId, Map<String, dynamic> orderData) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.darkSurface : Colors.white;
    final primaryTextColor = isDark ? Colors.white : Colors.black87;
    final mutedTextColor = AppTheme.mutedTextColorFor(isDark);
    final purpleColor = AppTheme.primaryPurpleFor(isDark);
    final borderColor =
        isDark ? AppTheme.darkBorder : AppTheme.lightInputBorder;

    bool hideOrderDetails = orderData['hideOrderDetails'] == true;

    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[700] : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              Text(
                'Complete Payment',
                style: TextStyle(
                  fontSize: AppTypography.font(20),
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'Choose how you would like to complete payment for this order.',
                style: TextStyle(
                  fontSize: AppTypography.font(14),
                  color: mutedTextColor,
                ),
              ),
              SizedBox(height: 24.h),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: purpleColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.share, color: purpleColor, size: 20.sp),
                ),
                title: Text(
                  'Copy Payment Link',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                    fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                  ),
                ),
                subtitle: Text(
                  'Generate a fresh payment link for a friend or relative',
                  style: TextStyle(
                    color: mutedTextColor,
                    fontSize: AppTypography.font(AppFontSizes.bodySmall),
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _regenerateAndCopyPaymentLink(
                    orderId,
                    orderData,
                    hideOrderDetails: hideOrderDetails,
                  );
                },
              ),

              // Hide Order Details Toggle below Copy Payment Link
              Container(
                margin: EdgeInsets.only(top: 4.h, bottom: 8.h),
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color:
                      isDark ? AppTheme.darkSurface : AppTheme.lightInputFill,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: borderColor, width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                        color: purpleColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        hideOrderDetails ? LucideIcons.eyeOff : LucideIcons.eye,
                        color: purpleColor,
                        size: 18.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hide order details',
                            style: TextStyle(
                              color: primaryTextColor,
                              fontSize:
                                  AppTypography.font(AppFontSizes.bodySmall),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            'Conceal food items and choices from the payment link',
                            style: TextStyle(
                              color: mutedTextColor,
                              fontSize:
                                  AppTypography.font(AppFontSizes.caption),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: hideOrderDetails,
                      activeTrackColor: purpleColor,
                      onChanged: (val) {
                        setModalState(() {
                          hideOrderDetails = val;
                        });
                      },
                    ),
                  ],
                ),
              ),

              Divider(color: borderColor),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.payment, color: Colors.green, size: 20.sp),
                ),
                title: Text(
                  'Pay Myself Now',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                    fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                  ),
                ),
                subtitle: Text(
                  'Proceed with your own wallet or card',
                  style: TextStyle(
                    color: mutedTextColor,
                    fontSize: AppTypography.font(AppFontSizes.bodySmall),
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(
                    '/orders/pay-awaiting',
                    extra: {
                      'orderId': orderId,
                      'orderData': {
                        ...orderData,
                        'hideOrderDetails': hideOrderDetails,
                      },
                    },
                  );
                },
              ),
              SizedBox(height: 16.h),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _regenerateAndCopyPaymentLink(
    String orderId,
    Map<String, dynamic> orderData, {
    bool? hideOrderDetails,
  }) async {
    try {
      final oldToken = orderData['paymentToken']?.toString();
      if (oldToken != null && oldToken.isNotEmpty) {
        try {
          await _firestore
              .collection('payment_sessions')
              .doc(oldToken)
              .update({'status': 'cancelled'});
        } catch (_) {}
      }

      final bool effectiveHide =
          hideOrderDetails ?? (orderData['hideOrderDetails'] == true);
      final newToken = 'ps_${const Uuid().v4().replaceAll('-', '')}';
      final expiresAt = DateTime.now().add(const Duration(hours: 24));

      final totalVal = orderData['total'];
      final amount = totalVal is num
          ? totalVal.toDouble()
          : double.tryParse(totalVal?.toString() ?? '') ?? 0.0;

      await _firestore.collection('payment_sessions').doc(newToken).set({
        'id': newToken,
        'token': newToken,
        'orderId': orderId,
        'customerId': orderData['customerId'] ?? _auth.currentUser?.uid ?? '',
        'customerName': orderData['customerName'] ?? 'Customer',
        'payerName': orderData['payerName'] ?? '',
        'payerEmail': orderData['payerEmail'] ?? '',
        'relationship': orderData['relationship'] ?? 'Anyone',
        'amount': amount,
        'status': 'active',
        'hideOrderDetails': effectiveHide,
        'expiresAt': Timestamp.fromDate(expiresAt),
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('orders').doc(orderId).update({
        'paymentToken': newToken,
        'hideOrderDetails': effectiveHide,
        'expiresAt': Timestamp.fromDate(expiresAt),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update in-memory orderData for current session
      orderData['paymentToken'] = newToken;
      orderData['hideOrderDetails'] = effectiveHide;

      final newUrl = 'https://www.martfooddelivery.com/pay/$newToken';
      await Clipboard.setData(ClipboardData(text: newUrl));

      if (mounted) {
        CustomSnackBar.show(
          context,
          message: 'New payment link generated and copied to clipboard!',
          type: SnackBarType.success,
        );
      }
    } catch (e) {
      debugPrint('Error regenerating payment link: $e');
    }
  }

  String _formatCurrency(double amount) {
    final whole = amount.toInt().toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    return '₦$whole';
  }
}

enum OrderType { active, completed, cancelled }
