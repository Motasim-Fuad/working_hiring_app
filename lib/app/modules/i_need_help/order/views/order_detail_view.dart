import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/contextual_warning_banner.dart';
import '../../../../data/models/order_model.dart';
import '../../payment/views/payment_view.dart';
import 'review_view.dart';

class OrderDetailView extends StatelessWidget {
  final OrderModel order;

  const OrderDetailView({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final status = order.status ?? '';
    String bannerMsg;
    Color bgCol;
    Color txtCol;
    Color icnCol;
    IconData icn;

    switch (status) {
      case 'PENDING':
        bannerMsg = "Your order is live. Wait sometimes for a request from workers.";
        bgCol = const Color(0xFFE5F0FF);
        txtCol = const Color(0xFF004085);
        icnCol = const Color(0xFF007AFF);
        icn = Icons.info_outline;
      case 'IN_PROGRESS':
      case 'ACCEPT':
      case 'CONFIRM':
        bannerMsg = "Don't share the completing OTP with your worker if the work is undone.";
        bgCol = const Color(0xFFFFE5E5);
        txtCol = const Color(0xFFB30000);
        icnCol = const Color(0xFFFF3B30);
        icn = Icons.warning_amber_rounded;
      case 'COMPLETED':
        bannerMsg = "Order completed successfully. Thank you for using our service!";
        bgCol = const Color(0xFFE8FCEC);
        txtCol = const Color(0xFF155724);
        icnCol = const Color(0xFF28A745);
        icn = Icons.check_circle_outline;
      default:
        bannerMsg = "Waiting for your confirmation. Please verify the completed work.";
        bgCol = const Color(0xFFFFF4E5);
        txtCol = const Color(0xFF663D00);
        icnCol = const Color(0xFFFF9500);
        icn = Icons.pending_actions;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Get.back(),
        ),
        title: Text(
          AppStrings.viewOrder.tr,
          style: const TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ),
      body: Column(
        children: [
          ContextualWarningBanner(
            message: bannerMsg,
            backgroundColor: bgCol,
            textColor: txtCol,
            iconColor: icnCol,
            icon: icn,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.title ?? '',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SvgPicture.asset(AppImages.homeAssistance, width: 18),
                      const SizedBox(width: 6),
                      Text(order.categoryName ?? '', style: const TextStyle(fontSize: 14, color: Colors.black87)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        "${AppStrings.postedBy.tr} ${order.customerName ?? 'Nicolas'}",
                        style: const TextStyle(fontSize: 14, color: Colors.black54),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.verified, color: Color(0xFF007AFF), size: 16),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SvgPicture.asset(
                        AppImages.location,
                        width: 14,
                        colorFilter: const ColorFilter.mode(Color(0xFFFF3B30), BlendMode.srcIn),
                      ),
                      const SizedBox(width: 6),
                      Text(order.address ?? '', style: const TextStyle(fontSize: 14, color: Colors.black)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (order.workingDate != null)
                    Row(
                      children: [
                        SvgPicture.asset(
                          AppImages.calendar,
                          width: 14,
                          colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn),
                        ),
                        const SizedBox(width: 6),
                        Text(order.workingDate!, style: const TextStyle(fontSize: 14, color: Colors.black)),
                        if (order.workingStartTime != null) ...[
                          const SizedBox(width: 16),
                          SvgPicture.asset(
                            AppImages.time,
                            width: 14,
                            colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn),
                          ),
                          const SizedBox(width: 6),
                          Text(order.workingStartTime!, style: const TextStyle(fontSize: 14, color: Colors.black)),
                        ],
                      ],
                    ),
                  const SizedBox(height: 8),
                  if (order.providerName != null)
                    Row(
                      children: [
                        const Icon(Icons.person, size: 24),
                        const SizedBox(width: 8),
                        Text(
                          order.providerName ?? "Alex Smith",
                          style: const TextStyle(fontSize: 14, color: Colors.black, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '\$${(order.amount ?? 0).toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black),
                      ),
                      _buildStatusChip(status),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (order.confirmationOtp != null)
                    Text(
                      "${AppStrings.orderOtp.tr}: ${order.confirmationOtp}",
                      style: const TextStyle(fontSize: 14, color: Color(0xFF999999)),
                    ),
                  const SizedBox(height: 24),
                  Text(
                    AppStrings.details.tr,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    order.description ?? '',
                    style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.5),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          if (status == 'COMPLETED' || status == 'IN_PROGRESS')
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (status == 'COMPLETED') {
                        Get.to(() => ReviewView(orderId: order.id));
                      } else {
                        Get.to(() => const PaymentView());
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6CA34D),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                    ),
                    child: Text(
                      status == 'COMPLETED' ? AppStrings.giveAFeedback.tr : AppStrings.pay.tr,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildIconRow(String icon, String text, {Color? iconColor}) {
    return Row(
      children: [
        SvgPicture.asset(
          icon,
          width: 18,
          colorFilter: iconColor != null ? ColorFilter.mode(iconColor, BlendMode.srcIn) : null,
        ),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 14, color: Colors.black87)),
      ],
    );
  }

  Widget _buildStatusChip(String status) {
    Color bg;
    Color text;
    String label;

    switch (status) {
      case 'PENDING':
        bg = const Color(0xFFE5F6FF);
        text = const Color(0xFF0091FF);
        label = AppStrings.created.tr;
      case 'IN_PROGRESS':
      case 'ACCEPT':
      case 'CONFIRM':
        bg = const Color(0xFFFFF4E5);
        text = const Color(0xFFFF9500);
        label = AppStrings.progress.tr;
      case 'COMPLETED':
        bg = const Color(0xFFE8FCEC);
        text = const Color(0xFF28A745);
        label = AppStrings.completed.tr;
      case 'CANCELLED':
        bg = const Color(0xFFFFE5E5);
        text = const Color(0xFFFF3B30);
        label = "Cancelled";
      default:
        bg = const Color(0xFFE8FCEC);
        text = const Color(0xFF28A745);
        label = "Confirmed";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(color: text, fontWeight: FontWeight.w600, fontSize: 14),
      ),
    );
  }
}
