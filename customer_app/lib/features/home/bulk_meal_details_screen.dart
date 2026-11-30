import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_widgets/core/theme/app_theme.dart';
import 'package:shared_widgets/widgets/custom_button.dart';
import 'package:shared_widgets/widgets/verification_badge.dart';
import '../../core/services/price_helper.dart';
import '../../core/utils/bulk_schedule_helper.dart';
import '../../core/widgets/guest_auth_prompt_sheet.dart';

class BulkMealDetailsScreen extends StatefulWidget {
  final String postId;
  final String? vendorId;

  const BulkMealDetailsScreen({
    super.key,
    required this.postId,
    this.vendorId,
  });

  @override
  State<BulkMealDetailsScreen> createState() => _BulkMealDetailsScreenState();
}

class _BulkMealDetailsScreenState extends State<BulkMealDetailsScreen> {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final PageController _imageController = PageController();

  bool _loading = true;
  bool _submitting = false;
  String? _error;

  Map<String, dynamic>? _postData;
  Map<String, dynamic>? _vendorData;
  String _resolvedVendorId = '';

  List<Map<String, dynamic>> _options = [];
  int _selectedOptionIndex = -1;
  int _quantity = 1;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _imageController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final postSnap =
          await _firestore.collection('bulkMealPosts').doc(widget.postId).get();
      if (!postSnap.exists || postSnap.data() == null) {
        if (mounted) {
          setState(() {
            _loading = false;
            _error = 'Bulk meal not found.';
          });
        }
        return;
      }

      final postData = postSnap.data()!;
      final vId = (widget.vendorId?.isNotEmpty == true
              ? widget.vendorId!
              : (postData['vendorId'] ?? '').toString())
          .trim();

      Map<String, dynamic>? vendorData;
      if (vId.isNotEmpty) {
        final vendorSnap = await _firestore.collection('vendors').doc(vId).get();
        if (vendorSnap.exists) {
          vendorData = vendorSnap.data();
        }
      }

      final rawOpts = postData['quantityOptions'] as List<dynamic>? ?? const [];
      final parsedOpts = <Map<String, dynamic>>[];
      for (final raw in rawOpts) {
        if (raw is Map) {
          parsedOpts.add(Map<String, dynamic>.from(raw));
        }
      }

      final firstAvailable =
          parsedOpts.indexWhere((o) => o['isAvailable'] != false);

      if (mounted) {
        setState(() {
          _postData = postData;
          _vendorData = vendorData;
          _resolvedVendorId = vId;
          _options = parsedOpts;
          _selectedOptionIndex = firstAvailable;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Unable to load bulk meal details. Please try again.';
        });
      }
    }
  }

  String _formatNaira(double value) {
    final int whole = value.round();
    final str = whole.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    return '₦$str';
  }

  Future<bool> _confirmReplaceVendorCart(
      BuildContext context, String existingVendorName) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppTheme.darkSurface : Colors.white;
    final border = isDark ? AppTheme.darkBorder : AppTheme.lightInputBorder;
    final textClr = isDark ? Colors.white : AppTheme.brandBlack;
    final mutedClr = AppTheme.mutedTextColorFor(isDark);
    final purple = AppTheme.primaryPurpleFor(isDark);

    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (ctx) {
        return Container(
          padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 28.h),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
            border: Border.all(color: border, width: 1),
            boxShadow: null,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey[700] : Colors.grey[300],
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Replace Bulk Cart Items?',
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.headlineSmall),
                    fontWeight: FontWeight.w800,
                    color: textClr,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Your bulk cart currently has items from ${existingVendorName.isNotEmpty ? existingVendorName : 'another kitchen'}. Clear it to start a bulk order with this kitchen?',
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.bodySmall),
                    color: mutedClr,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 24.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          elevation: 0,
                          padding: EdgeInsets.symmetric(vertical: 14.h),
                          side: BorderSide(color: border, width: 1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: Text(
                          'Keep Existing',
                          style: TextStyle(
                            fontSize:
                                AppTypography.font(AppFontSizes.bodySmall),
                            fontWeight: FontWeight.w600,
                            color: textClr,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: purple,
                          padding: EdgeInsets.symmetric(vertical: 14.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: Text(
                          'Replace Cart',
                          style: TextStyle(
                            fontSize:
                                AppTypography.font(AppFontSizes.bodySmall),
                            fontWeight: FontWeight.w700,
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
    return result == true;
  }

  Future<bool> _addToBulkCart({bool silent = false}) async {
    final user = _auth.currentUser;
    if (user == null) {
      GuestAuthPromptSheet.show(
        context,
        title: 'Sign In to Add Bulk Meals',
        message:
            'Please sign in or create an account to add bulk meals to your cart.',
      );
      return false;
    }

    if (_selectedOptionIndex < 0 || _selectedOptionIndex >= _options.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an available quantity option.'),
        ),
      );
      return false;
    }

    final opt = _options[_selectedOptionIndex];
    if (opt['isAvailable'] == false) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This option is currently out of stock.'),
        ),
      );
      return false;
    }

    setState(() => _submitting = true);
    try {
      final bulkCartRef = _firestore
          .collection('customers')
          .doc(user.uid)
          .collection('bulkCart');

      final existingSnap = await bulkCartRef.get();
      if (existingSnap.docs.isNotEmpty) {
        final otherVendorDoc = existingSnap.docs.where((d) {
          final v = (d.data()['vendorId'] ?? '').toString();
          return v.isNotEmpty && v != _resolvedVendorId;
        }).toList();

        if (otherVendorDoc.isNotEmpty) {
          final existingName =
              (otherVendorDoc.first.data()['restaurant'] ?? '').toString();
          if (!mounted) return false;
          final shouldReplace =
              await _confirmReplaceVendorCart(context, existingName);
          if (!shouldReplace) {
            if (mounted) setState(() => _submitting = false);
            return false;
          }
          final batch = _firestore.batch();
          for (final doc in existingSnap.docs) {
            batch.delete(doc.reference);
          }
          await batch.commit();
        }
      }

      final optionId = (opt['id'] ?? 'opt_$_selectedOptionIndex').toString();
      final docId = '${widget.postId}_$optionId';
      final docRef = bulkCartRef.doc(docId);

      final rawPrice = (opt['price'] as num?)?.toDouble() ?? 0.0;
      final rawPromo = (opt['promoPrice'] as num?)?.toDouble();
      final markedBase = PriceHelper.applyBulkMarkup(rawPrice);
      final markedPromo = (rawPromo != null && rawPromo > 0)
          ? PriceHelper.applyBulkMarkup(rawPromo)
          : null;
      final bool hasPromo = markedPromo != null && markedPromo < markedBase;
      final double effectivePrice = hasPromo ? markedPromo : markedBase;

      final profile = _vendorData?['businessProfile'] as Map<String, dynamic>?;
      final vendorName = (profile?['businessName'] ??
              _vendorData?['businessName'] ??
              _postData?['vendorName'] ??
              'Kitchen')
          .toString();

      final bulkSettings =
          _vendorData?['bulkMealSettings'] as Map<String, dynamic>?;
      final int prepDays =
          (_postData?['prepDaysOverride'] as num?)?.toInt() ??
              (bulkSettings?['defaultPrepDays'] as num?)?.toInt() ??
              1;

      final existingItemSnap = await docRef.get();
      final int prevQty = existingItemSnap.exists
          ? ((existingItemSnap.data()?['quantity'] as num?)?.toInt() ?? 0)
          : 0;

      final images = _resolveImages();
      await docRef.set({
        'postId': widget.postId,
        'optionId': optionId,
        'optionLabel': (opt['label'] ?? '').toString(),
        'unit': (opt['unit'] ?? '').toString(),
        'quantityValue': (opt['quantityValue'] as num?)?.toDouble() ?? 1.0,
        'quantity': prevQty + _quantity,
        'title': (_postData?['name'] ?? 'Bulk Meal').toString(),
        'imageUrl': images.isNotEmpty ? images.first : '',
        'vendorId': _resolvedVendorId,
        'restaurant': vendorName,
        'vendorName': vendorName,
        'price': effectivePrice,
        'basePrice': markedBase,
        'promoPrice': hasPromo ? markedPromo : null,
        'prepDaysOverride': prepDays,
        'orderCategory': 'bulk_meal',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        setState(() => _submitting = false);
        if (!silent) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Added ${_quantity}x ${opt['label'] ?? 'Bulk item'} to Bulk Cart',
              ),
              action: SnackBarAction(
                label: 'View Cart',
                onPressed: () => context.push('/cart'),
              ),
            ),
          );
        }
      }
      return true;
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to add item to Bulk Cart. Please try again.'),
          ),
        );
      }
      return false;
    }
  }

  Future<void> _handleCheckout() async {
    final user = _auth.currentUser;
    if (user == null) {
      GuestAuthPromptSheet.show(
        context,
        title: 'Sign In to Checkout',
        message: 'Please sign in or create an account to complete your order.',
      );
      return;
    }

    final existingSnap = await _firestore
        .collection('customers')
        .doc(user.uid)
        .collection('bulkCart')
        .get();

    if (existingSnap.docs.isEmpty) {
      final added = await _addToBulkCart(silent: true);
      if (!added || !mounted) return;
    }

    if (mounted) {
      context.push('/checkout', extra: {'isBulkMode': true});
    }
  }

  List<String> _resolveImages() {
    final urls = <String>[];
    final rawList = _postData?['imageUrls'];
    if (rawList is List) {
      for (final u in rawList) {
        final s = u.toString().trim();
        if (s.isNotEmpty && !urls.contains(s)) urls.add(s);
      }
    }
    final primary =
        (_postData?['photoUrl'] ?? _postData?['imageUrl'] ?? '').toString().trim();
    if (primary.isNotEmpty && !urls.contains(primary)) {
      urls.insert(0, primary);
    }
    return urls;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.darkSurface : AppTheme.lightInputFill;
    final cardColor = isDark ? AppTheme.darkSurface : Colors.white;
    final borderColor =
        isDark ? AppTheme.darkBorder : AppTheme.lightInputBorder;
    final primaryText = isDark ? Colors.white : AppTheme.brandBlack;
    final mutedText = AppTheme.mutedTextColorFor(isDark);
    final purple = AppTheme.primaryPurpleFor(isDark);

    if (_loading) {
      return Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: bgColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(LucideIcons.arrowLeft, color: primaryText),
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(child: CircularProgressIndicator(color: purple)),
      );
    }

    if (_error != null || _postData == null) {
      return Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: bgColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(LucideIcons.arrowLeft, color: primaryText),
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.circleAlert, size: 36.sp, color: mutedText),
                SizedBox(height: 12.h),
                Text(
                  _error ?? 'Bulk meal unavailable.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTypography.font(AppFontSizes.bodyMedium),
                    color: primaryText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 16.h),
                CustomButton(text: 'Retry', onPressed: _loadData),
              ],
            ),
          ),
        ),
      );
    }

    final post = _postData!;
    final images = _resolveImages();
    final title = (post['name'] ?? 'Bulk Meal').toString();
    final description = (post['description'] ?? '').toString().trim();

    final profile = _vendorData?['businessProfile'] as Map<String, dynamic>?;
    final vendorName = (profile?['businessName'] ??
            _vendorData?['businessName'] ??
            post['vendorName'] ??
            'Kitchen')
        .toString();

    final bulkSettings =
        _vendorData?['bulkMealSettings'] as Map<String, dynamic>?;
    final int prepDays = (post['prepDaysOverride'] as num?)?.toInt() ??
        (bulkSettings?['defaultPrepDays'] as num?)?.toInt() ??
        1;
    final schedule = BulkScheduleHelper.computeSchedule(
      bulkMealSettings: bulkSettings,
      maxItemPrepDays: prepDays,
    );

    final selectedOpt =
        (_selectedOptionIndex >= 0 && _selectedOptionIndex < _options.length)
            ? _options[_selectedOptionIndex]
            : null;
    final double selectedRawPrice =
        (selectedOpt?['price'] as num?)?.toDouble() ?? 0.0;
    final double? selectedRawPromo =
        (selectedOpt?['promoPrice'] as num?)?.toDouble();
    final double markedBase = PriceHelper.applyBulkMarkup(selectedRawPrice);
    final double? markedPromo =
        (selectedRawPromo != null && selectedRawPromo > 0)
            ? PriceHelper.applyBulkMarkup(selectedRawPromo)
            : null;
    final double unitEffective =
        (markedPromo != null && markedPromo < markedBase)
            ? markedPromo
            : markedBase;
    final double totalSelectedPrice = unitEffective * _quantity;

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
          'Bulk Meal Details',
          style: TextStyle(
            fontSize: AppTypography.font(AppFontSizes.titleLarge),
            fontWeight: FontWeight.w700,
            color: primaryText,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                child: Responsive.maxContainer(
                  context: context,
                  maxWidth: 750,
                  alignment: Alignment.topCenter,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image Gallery
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(color: borderColor, width: 1),
                          boxShadow: null,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: AspectRatio(
                          aspectRatio: 16 / 10,
                          child: images.isEmpty
                              ? Container(
                                  color: purple.withValues(alpha: 0.12),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    LucideIcons.utensils,
                                    size: 40.sp,
                                    color: purple,
                                  ),
                                )
                              : Stack(
                                  children: [
                                    PageView.builder(
                                      controller: _imageController,
                                      itemCount: images.length,
                                      onPageChanged: (i) => setState(
                                          () => _currentImageIndex = i),
                                      itemBuilder: (_, i) => CachedNetworkImage(
                                        imageUrl: images[i],
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        placeholder: (_, __) => Container(
                                          color: isDark
                                              ? AppTheme.darkBorder
                                              : AppTheme.lightInputFill,
                                        ),
                                        errorWidget: (_, __, ___) => Container(
                                          color: purple.withValues(alpha: 0.12),
                                          child: Icon(LucideIcons.image,
                                              color: purple),
                                        ),
                                      ),
                                    ),
                                    if (images.length > 1)
                                      Positioned(
                                        bottom: 10.h,
                                        right: 12.w,
                                        child: Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 10.w, vertical: 4.h),
                                          decoration: BoxDecoration(
                                            color: Colors.black
                                                .withValues(alpha: 0.65),
                                            borderRadius:
                                                BorderRadius.circular(20.r),
                                          ),
                                          child: Text(
                                            '${_currentImageIndex + 1}/${images.length}',
                                            style: TextStyle(
                                              fontSize: AppTypography.font(
                                                  AppFontSizes.caption),
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                        ),
                      ),
                      SizedBox(height: 16.h),

                      // Vendor & Title
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              vendorName,
                              style: TextStyle(
                                fontSize:
                                    AppTypography.font(AppFontSizes.bodySmall),
                                fontWeight: FontWeight.w600,
                                color: purple,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_vendorData != null) ...[
                            SizedBox(width: 6.w),
                            VerificationBadge(
                              vendorData: _vendorData!,
                              size: 14,
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize:
                              AppTypography.font(AppFontSizes.headlineMedium),
                          fontWeight: FontWeight.w800,
                          color: primaryText,
                        ),
                      ),
                      if (description.isNotEmpty) ...[
                        SizedBox(height: 8.h),
                        Text(
                          description,
                          style: TextStyle(
                            fontSize:
                                AppTypography.font(AppFontSizes.bodySmall),
                            color: mutedText,
                            height: 1.5,
                          ),
                        ),
                      ],
                      SizedBox(height: 16.h),

                      // Prep & Cutoff Schedule Info Card
                      Container(
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(color: borderColor, width: 1),
                          boxShadow: null,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(LucideIcons.calendarClock,
                                    size: 16.sp, color: purple),
                                SizedBox(width: 8.w),
                                Text(
                                  BulkScheduleHelper.formatLeadTimeLabel(
                                      prepDays),
                                  style: TextStyle(
                                    fontSize: AppTypography.font(
                                        AppFontSizes.bodySmall),
                                    fontWeight: FontWeight.w700,
                                    color: primaryText,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  'Cutoff ${BulkScheduleHelper.formatCutoffTime(schedule.dailyCutoffTime)}',
                                  style: TextStyle(
                                    fontSize: AppTypography.font(
                                        AppFontSizes.caption),
                                    fontWeight: FontWeight.w600,
                                    color: schedule.isAfterCutoff
                                        ? AppTheme.promoRed
                                        : mutedText,
                                  ),
                                ),
                              ],
                            ),
                            if (schedule.dates.isNotEmpty) ...[
                              SizedBox(height: 6.h),
                              Text(
                                'Earliest delivery: ${schedule.dates.first.displayLabel}${schedule.isAfterCutoff ? ' (today\'s cutoff passed)' : ''}',
                                style: TextStyle(
                                  fontSize:
                                      AppTypography.font(AppFontSizes.caption),
                                  color: mutedText,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(height: 20.h),

                      // Quantity & Unit Options
                      Text(
                        'Select Quantity & Unit',
                        style: TextStyle(
                          fontSize:
                              AppTypography.font(AppFontSizes.titleMedium),
                          fontWeight: FontWeight.w700,
                          color: primaryText,
                        ),
                      ),
                      SizedBox(height: 10.h),
                      if (_options.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(16.w),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(color: borderColor, width: 1),
                          ),
                          child: Text(
                            'No pack options configured for this meal yet.',
                            style: TextStyle(
                              fontSize:
                                  AppTypography.font(AppFontSizes.bodySmall),
                              color: mutedText,
                            ),
                          ),
                        )
                      else
                        ...List.generate(_options.length, (index) {
                          final opt = _options[index];
                          final bool isAvailable = opt['isAvailable'] != false;
                          final bool isSelected = _selectedOptionIndex == index;
                          final String label =
                              (opt['label'] ?? 'Option ${index + 1}')
                                  .toString();
                          final String unit = (opt['unit'] ?? '').toString();
                          final double rawPrice =
                              (opt['price'] as num?)?.toDouble() ?? 0.0;
                          final double? rawPromo =
                              (opt['promoPrice'] as num?)?.toDouble();

                          final double price =
                              PriceHelper.applyBulkMarkup(rawPrice);
                          final double? promo =
                              (rawPromo != null && rawPromo > 0)
                                  ? PriceHelper.applyBulkMarkup(rawPromo)
                                  : null;
                          final bool hasPromo = promo != null && promo < price;

                          return Padding(
                            padding: EdgeInsets.only(bottom: 10.h),
                            child: InkWell(
                              onTap: isAvailable
                                  ? () => setState(
                                      () => _selectedOptionIndex = index)
                                  : null,
                              borderRadius: BorderRadius.circular(14.r),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 14.w, vertical: 12.h),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? purple.withValues(alpha: 0.08)
                                      : cardColor,
                                  borderRadius: BorderRadius.circular(14.r),
                                  border: Border.all(
                                    color: isSelected ? purple : borderColor,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                  boxShadow: null,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isSelected
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_off,
                                      color: !isAvailable
                                          ? mutedText.withValues(alpha: 0.4)
                                          : (isSelected ? purple : mutedText),
                                      size: 20.sp,
                                    ),
                                    SizedBox(width: 12.w),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            label,
                                            style: TextStyle(
                                              fontSize: AppTypography.font(
                                                  AppFontSizes.bodyMedium),
                                              fontWeight: FontWeight.w700,
                                              color: isAvailable
                                                  ? primaryText
                                                  : mutedText,
                                            ),
                                          ),
                                          if (unit.isNotEmpty)
                                            Text(
                                              unit,
                                              style: TextStyle(
                                                fontSize: AppTypography.font(
                                                    AppFontSizes.caption),
                                                color: mutedText,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (!isAvailable)
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 8.w, vertical: 4.h),
                                        decoration: BoxDecoration(
                                          color: AppTheme.promoRed
                                              .withValues(alpha: 0.1),
                                          borderRadius:
                                              BorderRadius.circular(8.r),
                                        ),
                                        child: Text(
                                          'Out of Stock',
                                          style: TextStyle(
                                            fontSize: AppTypography.font(
                                                AppFontSizes.caption),
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.promoRed,
                                          ),
                                        ),
                                      )
                                    else
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          if (hasPromo)
                                            Text(
                                              _formatNaira(price),
                                              style: TextStyle(
                                                fontSize: AppTypography.font(
                                                    AppFontSizes.caption),
                                                color: mutedText,
                                                decoration:
                                                    TextDecoration.lineThrough,
                                              ),
                                            ),
                                          Text(
                                            _formatNaira(
                                                hasPromo ? promo : price),
                                            style: TextStyle(
                                              fontSize: AppTypography.font(
                                                  AppFontSizes.titleSmall),
                                              fontWeight: FontWeight.w800,
                                              color: isSelected
                                                  ? purple
                                                  : primaryText,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      SizedBox(height: 16.h),

                      // Quantity Stepper
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 14.w, vertical: 10.h),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(color: borderColor, width: 1),
                          boxShadow: null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Quantity',
                              style: TextStyle(
                                fontSize:
                                    AppTypography.font(AppFontSizes.bodyMedium),
                                fontWeight: FontWeight.w700,
                                color: primaryText,
                              ),
                            ),
                            Row(
                              children: [
                                InkWell(
                                  onTap: _quantity > 1
                                      ? () => setState(() => _quantity--)
                                      : null,
                                  borderRadius: BorderRadius.circular(10.r),
                                  child: Container(
                                    width: 34.w,
                                    height: 34.w,
                                    decoration: BoxDecoration(
                                      color: bgColor,
                                      borderRadius: BorderRadius.circular(10.r),
                                      border: Border.all(
                                          color: borderColor, width: 1),
                                    ),
                                    child: Icon(
                                      LucideIcons.minus,
                                      size: 16.sp,
                                      color: _quantity > 1
                                          ? primaryText
                                          : mutedText.withValues(alpha: 0.4),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding:
                                      EdgeInsets.symmetric(horizontal: 16.w),
                                  child: Text(
                                    '${_quantity}x',
                                    style: TextStyle(
                                      fontSize: AppTypography.font(
                                          AppFontSizes.titleMedium),
                                      fontWeight: FontWeight.w800,
                                      color: primaryText,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => setState(() => _quantity++),
                                  borderRadius: BorderRadius.circular(10.r),
                                  child: Container(
                                    width: 34.w,
                                    height: 34.w,
                                    decoration: BoxDecoration(
                                      color: purple,
                                      borderRadius: BorderRadius.circular(10.r),
                                    ),
                                    child: Icon(
                                      LucideIcons.plus,
                                      size: 16.sp,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom Action Bar
            Container(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
              decoration: BoxDecoration(
                color: cardColor,
                border: Border(top: BorderSide(color: borderColor, width: 1)),
                boxShadow: null,
              ),
              child: Responsive.maxContainer(
                context: context,
                maxWidth: 750,
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: (_submitting || _selectedOptionIndex < 0)
                            ? null
                            : () => _addToBulkCart(),
                        style: OutlinedButton.styleFrom(
                          elevation: 0,
                          padding: EdgeInsets.symmetric(vertical: 15.h),
                          side: BorderSide(color: purple, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: Text(
                          'Add to Bulk Cart',
                          style: TextStyle(
                            fontSize:
                                AppTypography.font(AppFontSizes.bodySmall),
                            fontWeight: FontWeight.w700,
                            color: purple,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: (_submitting || _selectedOptionIndex < 0)
                            ? null
                            : _handleCheckout,
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: purple,
                          padding: EdgeInsets.symmetric(vertical: 15.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: _submitting
                            ? SizedBox(
                                width: 18.w,
                                height: 18.w,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Checkout${totalSelectedPrice > 0 ? ' · ${_formatNaira(totalSelectedPrice)}' : ''}',
                                style: TextStyle(
                                  fontSize: AppTypography.font(
                                      AppFontSizes.bodySmall),
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
