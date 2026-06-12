import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/custom_appBar/custom_app_bar.dart';
import '../controllers/profile_controller.dart';

class ClientReviewsView extends StatelessWidget {
  const ClientReviewsView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProfileController>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const CustomAppBar(title: 'My Reviews'),
      body: Obx(() {
        final reviews = controller.myReviews;
        if (reviews.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.star_border, size: 60, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  "You haven't submitted any reviews yet.",
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          itemCount: reviews.length,
          itemBuilder: (context, index) {
            final r = reviews[index];
            final provider = r['provider'] as Map<String, dynamic>? ?? {};
            final providerName = provider['company_name'] as String? ?? 'Helper';
            final rating = (r['rating'] as num?)?.toDouble() ?? 0.0;
            final reviewText = r['review'] as String? ?? '';
            final createdAt = r['created_at'] as String?;
            DateTime? date;
            if (createdAt != null) {
              try {
                date = DateTime.parse(createdAt);
              } catch (_) {}
            }

            return _buildReviewCard(
              providerName: providerName,
              rating: rating,
              reviewText: reviewText,
              date: date,
            );
          },
        );
      }),
    );
  }

  Widget _buildReviewCard({
    required String providerName,
    required double rating,
    required String reviewText,
    DateTime? date,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F0F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.grey.shade200,
                  child: const Icon(Icons.person, color: Colors.grey),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    providerName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: List.generate(5, (i) {
                        return Icon(
                          i < rating.floor()
                              ? Icons.star
                              : (i < rating ? Icons.star_half : Icons.star_border),
                          color: const Color(0xFF6CA34D),
                          size: 18,
                        );
                      }),
                    ),
                    if (date != null)
                      Text(
                        DateFormat('MMM d, yyyy').format(date),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
                if (reviewText.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    '"$reviewText"',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade800,
                      height: 1.5,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
