import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/order_model.dart';
import '../controllers/order_controller.dart';

/// "Request partial refund" – for complaints such as incomplete work or poor
/// service. Completely separate from cancelling a booking.
///
/// The client enters the requested amount, a reason and supporting photos.
/// The worker then has 48 hours to approve, propose another amount or dispute.
class RequestRefundView extends StatefulWidget {
  final OrderModel order;
  const RequestRefundView({super.key, required this.order});

  @override
  State<RequestRefundView> createState() => _RequestRefundViewState();
}

class _RequestRefundViewState extends State<RequestRefundView> {
  static const int _maxPhotos = 5;

  final TextEditingController _amount = TextEditingController();
  final TextEditingController _reason = TextEditingController();
  final List<File> _photos = [];
  final ImagePicker _picker = ImagePicker();
  bool _submitting = false;

  double get _max =>
      (widget.order.amountPaid ?? widget.order.amount ?? 0).toDouble();

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    if (_photos.length >= _maxPhotos) return;
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (picked != null && mounted) {
        setState(() => _photos.add(File(picked.path)));
      }
    } catch (_) {
      Get.snackbar('Error'.tr, 'Could not pick image. Please try again.'.tr);
    }
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amount.text.trim());
    final reason = _reason.text.trim();
    if (amount == null || amount <= 0) {
      Get.snackbar('Error'.tr, 'Enter a valid price.'.tr,
          backgroundColor: Colors.red.shade100);
      return;
    }
    if (_max > 0 && amount > _max) {
      Get.snackbar(
          'Error'.tr,
          'You cannot request more than what you paid (@amount).'
              .trParams({'amount': '\$${_max.toStringAsFixed(2)}'}),
          backgroundColor: Colors.red.shade100);
      return;
    }
    if (reason.isEmpty) {
      Get.snackbar('Error'.tr, 'Please provide a reason'.tr,
          backgroundColor: Colors.red.shade100);
      return;
    }
    if (_submitting) return;
    setState(() => _submitting = true);
    final ok = await Get.find<OrderController>().requestPartialRefund(
      widget.order.id,
      amount: amount,
      reason: reason,
      photos: _photos,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Get.back();
      Get.snackbar('Success'.tr,
          'Refund request sent. The worker has 48 hours to respond.'.tr,
          backgroundColor: Colors.green.shade100);
    }
  }

  InputDecoration _dec(String hint, {String? prefix}) => InputDecoration(
        hintText: hint,
        prefixText: prefix,
        filled: true,
        fillColor: const Color(0xFFF5F5F5),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide.none),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
        title: Text('Request partial refund'.tr,
            style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F7EB),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Text(
                'Use this if the work was incomplete or the service was poor. To cancel a booking use "Cancel Booking" instead. The worker has 48 hours to approve, propose another amount or dispute. If there is a dispute or no response, an admin reviews it.'
                    .tr,
                style: TextStyle(
                    fontSize: 13.sp,
                    height: 1.45,
                    color: AppColors.textSecondary),
              ),
            ),
            SizedBox(height: 20.h),
            Text(widget.order.title ?? '',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600)),
            SizedBox(height: 4.h),
            Text(
                '${'Amount paid'.tr}: \$${_max.toStringAsFixed(2)}',
                style: TextStyle(
                    fontSize: 13.sp, color: AppColors.textSecondary)),
            SizedBox(height: 20.h),
            Text('Refund amount requested'.tr,
                style:
                    TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
            SizedBox(height: 8.h),
            TextField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: _dec('0.00', prefix: r'$ '),
            ),
            SizedBox(height: 20.h),
            Text('Reason'.tr,
                style:
                    TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
            SizedBox(height: 8.h),
            TextField(
              controller: _reason,
              maxLines: 5,
              decoration:
                  _dec('Describe what was wrong (incomplete work, poor service...)'.tr),
            ),
            SizedBox(height: 20.h),
            Text('Photos / evidence'.tr,
                style:
                    TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 10.w,
              runSpacing: 10.h,
              children: [
                for (var i = 0; i < _photos.length; i++)
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8.r),
                        child: Image.file(_photos[i],
                            width: 80.w, height: 80.w, fit: BoxFit.cover),
                      ),
                      Positioned(
                        top: -8.h,
                        right: -8.w,
                        child: GestureDetector(
                          onTap: () => setState(() => _photos.removeAt(i)),
                          child: Container(
                            padding: EdgeInsets.all(4.r),
                            decoration: const BoxDecoration(
                                color: Colors.black87, shape: BoxShape.circle),
                            child: Icon(Icons.close,
                                color: Colors.white, size: 14.sp),
                          ),
                        ),
                      ),
                    ],
                  ),
                if (_photos.length < _maxPhotos)
                  GestureDetector(
                    onTap: _submitting ? null : _addPhoto,
                    child: Container(
                      width: 80.w,
                      height: 80.w,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Icon(Icons.add_photo_alternate_outlined,
                          color: AppColors.textSecondary, size: 26.sp),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 32.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: _submitting
                    ? SizedBox(
                        width: 20.w,
                        height: 20.w,
                        child: const CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text('Send refund request'.tr,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
