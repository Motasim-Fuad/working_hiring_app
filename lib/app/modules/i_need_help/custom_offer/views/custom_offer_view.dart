import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../../../data/repositories/user_repository.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../data/repositories/order_repository.dart';
import '../../../../service/api_service.dart';
import '../../create_task/widgets/location_picker_dialog.dart';
import '../controllers/custom_offer_controller.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../auth/sign_up/views/map_picker_view.dart';

class CreateCustomOfferView extends StatelessWidget {
  const CreateCustomOfferView({super.key});

  @override
  Widget build(BuildContext context) {
    // Inject the controller with required dependencies
    if (!Get.isRegistered<CategoryRepository>()) {
      Get.put(CategoryRepository(Get.find<ApiClient>()));
    }
    final controller = Get.put(
      CustomOfferController(
        Get.find<OrderRepository>(),
        Get.find<ChatRepository>(),
        Get.find<CategoryRepository>(),
        Get.find<UserRepository>(),
      ),
    );
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: const SizedBox(),
        title: Text(
          "Request Form",
          style: TextStyle(
            color: Colors.black,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.black),
            onPressed: () => Get.back(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Worker Profile Section
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
              margin: EdgeInsets.only(bottom: 24.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                   // Avatar
                   CircleAvatar(
                     radius: 28.r,
                     backgroundColor: Colors.grey.shade200,
                     backgroundImage: controller.workerAvatar.isNotEmpty
                        ? NetworkImage(controller.workerAvatar)
                        : null,
                     child: controller.workerAvatar.isEmpty
                        ? const Icon(Icons.person, color: Colors.grey)
                        : null,
                   ),
                   SizedBox(width: 16.w),
                   // Name
                   Expanded(
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                          Text(
                            "Requesting help from",
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            controller.workerName,
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                       ],
                     ),
                   ),
                ],
              ),
            ),

            _buildLabel("Task title"),
            SizedBox(height: 8.h),
            _buildTextField(
              controller: controller.taskTitleController,
              hint: "e.g. Assemble an IKEA Desk",
            ),

            SizedBox(height: 16.h),

            _buildLabel("Description"),
            SizedBox(height: 8.h),
            _buildTextField(
              controller: controller.detailsController,
              hint: "Describe the work",
              minLines: 4,
              maxLines: 4,
            ),

            SizedBox(height: 16.h),

            _buildLabel("Category"),
            SizedBox(height: 8.h),
            _buildCategoryField(controller),

            SizedBox(height: 16.h),

            _buildLabel("Add Photos (Optional)"),
            SizedBox(height: 12.h),
            SizedBox(
              height: 80.h,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildPhotoPlaceholder(Icons.camera_alt_outlined),
                  SizedBox(width: 12.w),
                  _buildPhotoPlaceholder(Icons.image_outlined),
                  SizedBox(width: 12.w),
                  _buildAddPhotoButton(),
                ],
              ),
            ),

            SizedBox(height: 16.h),

            _buildLabel("Date"),
            SizedBox(height: 8.h),
            _buildDateField(context, controller),
            SizedBox(height: 16.h),
            _buildLabel("Time"),
            SizedBox(height: 8.h),
            _buildTimeField(context, controller),

            SizedBox(height: 16.h),

            _buildLabel("Location"),
            SizedBox(height: 8.h),
            _buildTextField(
              controller: controller.addressController,
              hint: "Tap to pick location on map",
              readOnly: true,
              onTap: () async {
                final result = await Get.to(() => const MapPickerView());
                if (result != null && result is LatLng) {
                  controller.setSelectedLocation(
                    result.latitude,
                    result.longitude,
                    addressText:
                    "Lat: ${result.latitude.toStringAsFixed(4)}, Lng: ${result.longitude.toStringAsFixed(4)}",
                  );
                }
              },
              suffixIcon: const Icon(Icons.location_on, color: Colors.grey),
            ),

            SizedBox(height: 24.h),

            _buildLabel("Optional Budget"),
            SizedBox(height: 8.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: const Color(0xFFE5E5E5)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        "Your Budget",
                        style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      Container(
                        width: 85.w,
                        height: 40.h,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(color: const Color(0xFFE5E5E5)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(r"$", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF6CA34D))),
                            SizedBox(width: 4.w),
                            SizedBox(
                              width: 45.w,
                              child: TextField(
                                controller: controller.budgetController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  Obx(() => SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: const Color(0xFF6CA34D),
                      inactiveTrackColor: Colors.grey.shade300,
                      thumbColor: Colors.white,
                      overlayColor: const Color(0xFF6CA34D).withOpacity(0.2),
                      trackHeight: 4,
                    ),
                    child: Slider(
                      value: controller.budget.value,
                      min: 0,
                      max: 500,
                      onChanged: (val) => controller.updateBudget(val),
                    ),
                  )),
                ],
              ),
            ),

            SizedBox(height: 24.h),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20.h),
          child: SizedBox(
            width: double.infinity,
            height: 52.h,
            child: ElevatedButton(
              onPressed: controller.onSendOffer,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6CA34D),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
                elevation: 0,
              ),
              child: Text(
                "Send Request",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryField(CustomOfferController controller) {
    return Obx(() {
      final selected = controller.selectedCategoryModel.value;
      final cats = controller.categories;

      return InkWell(
        borderRadius: BorderRadius.circular(12.r),
        onTap: cats.isEmpty
            ? null
            : () {
                Get.bottomSheet(
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(height: 12.h),
                        Container(
                          width: 40.w,
                          height: 4.h,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2.r),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                          child: Text(
                            "Select Category",
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: cats.length,
                            itemBuilder: (_, i) {
                              final cat = cats[i];
                              final isSelected = cat.id == selected?.id;
                              return ListTile(
                                title: Text(cat.title ?? 'Category ${cat.id}'),
                                trailing: isSelected
                                    ? const Icon(Icons.check, color: Color(0xFF6CA34D))
                                    : null,
                                onTap: () {
                                  controller.selectedCategoryModel.value = cat;
                                  Get.back();
                                },
                              );
                            },
                          ),
                        ),
                        SizedBox(height: 16.h),
                      ],
                    ),
                  ),
                );
              },
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFE5E5E5)),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selected?.title ?? (cats.isEmpty ? 'Loading...' : 'Select category'),
                  style: TextStyle(
                    fontSize: 16.sp,
                    color: selected == null ? const Color(0xFF9E9E9E) : AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down, color: Color(0xFF9E9E9E)),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.w500,
        color: const Color(0xFF535763),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    int minLines = 1,
    int maxLines = 1,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      minLines: minLines,
      maxLines: maxLines,
      readOnly: readOnly,
      onTap: onTap,
      decoration: InputDecoration(
        hintText: hint,
        suffixIcon: suffixIcon,
        hintStyle: TextStyle(
          color: const Color(0xFF9E9E9E),
          fontSize: 16.sp,
          fontWeight: FontWeight.w400,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: Color(0xFFE5E5E5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: Color(0xFF6CA34D)),
        ),
      ),
    );
  }

  Widget _buildDropdownLikeField({
    required String hint,
    required Widget trailingIcon,
    Widget? leadingIcon,
    VoidCallback? onTap,
    String? value,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE5E5E5)),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          children: [
            if (leadingIcon != null) ...[
              leadingIcon,
              SizedBox(width: 8.w),
            ],
            Expanded(
              child: Text(
                value ?? hint,
                style: TextStyle(
                  fontSize: 16.sp,
                  color: value == null ? const Color(0xFF9E9E9E) : AppColors.textPrimary,
                ),
              ),
            ),
            trailingIcon,
          ],
        ),
      ),
    );
  }

  Widget _buildDateField(BuildContext context, CustomOfferController controller) {
    return Obx(() {
      String? displayValue;
      if (controller.selectedDate.value != null) {
        displayValue = DateFormat('d MMM, yyyy').format(controller.selectedDate.value!);
      }

      return _buildDropdownLikeField(
        hint: "Select date",
        value: displayValue,
        leadingIcon: SvgPicture.asset(
          AppImages.calendar,
          width: 20.sp,
          colorFilter: const ColorFilter.mode(
            Color(0xFF676767),
            BlendMode.srcIn,
          ),
        ),
        trailingIcon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF9E9E9E)),
        onTap: () async {
          final date = await showDatePicker(
            context: context,
            initialDate: DateTime.now(),
            firstDate: DateTime.now(),
            lastDate: DateTime(2030),
          );
          if (date != null) controller.selectedDate.value = date;
        },
      );
    });
  }


  Widget _buildPhotoPlaceholder(IconData icon) {
    return Container(
      width: 80.w,
      height: 80.h,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
      ),
      child: Icon(icon, color: Colors.grey.shade400, size: 28.sp),
    );
  }

  Widget _buildAddPhotoButton() {
    return Container(
      width: 80.w,
      height: 80.h,
      decoration: BoxDecoration(
        color: const Color(0xFF6CA34D).withOpacity(0.05),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFF6CA34D).withOpacity(0.3), style: BorderStyle.solid),
      ),
      child: Icon(Icons.add, color: const Color(0xFF6CA34D), size: 28.sp),
    );
  }

  Widget _buildTimeField(BuildContext context, CustomOfferController controller) {
    return Obx(() {
      String? displayValue;
      if (controller.selectedTime.value != null) {
        displayValue = controller.selectedTime.value!.format(context);
      }

      return _buildDropdownLikeField(
        hint: "Select time",
        value: displayValue,
        leadingIcon: Icon(Icons.access_time, size: 20.sp, color: const Color(0xFF676767)),
        trailingIcon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF9E9E9E)),
        onTap: () async {
          final time = await showTimePicker(
            context: context,
            initialTime: TimeOfDay.now(),
          );
          if (time != null) controller.selectedTime.value = time;
        },
      );
    });
  }
}
