import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/widgets/custom_appBar/custom_app_bar.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../data/models/order_model.dart';
import '../controllers/my_job_controller.dart';
import '../widgets/my_job_card.dart';
import 'job_otp_verification_view.dart';

class MyJobView extends GetView<MyJobController> {
  const MyJobView({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: CustomAppBar(
          toolbarHeight: 0,
          showLeading: false,
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            indicatorWeight: 3,
            dividerHeight: 0,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: AppStrings.allJob.tr),
              Tab(text: AppStrings.accepted.tr),
              Tab(text: AppStrings.completed.tr),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildJobList(controller.pendingJobs),
            _buildJobList(controller.acceptedJobs),
            _buildJobList(controller.completedJobs),
          ],
        ),
      ),
    );
  }

  Widget _buildJobList(RxList<OrderModel> jobs) {
    return Obx(() {
      if (jobs.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.volunteer_activism_outlined,
                  size: 64.sp, color: const Color(0xFF6CA34D).withValues(alpha: 0.5)),
              SizedBox(height: 16.h),
              Text(AppStrings.beFirstToHelp.tr, style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w600, color: Colors.black87)),
              SizedBox(height: 8.h),
              Text(AppStrings.noRequestsRightNow.tr, textAlign: TextAlign.center, style: TextStyle(fontSize: 14.sp, color: Colors.grey)),
            ],
          ),
        );
      }
      return ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        itemCount: jobs.length,
        itemBuilder: (context, index) {
          final job = jobs[index];
          return MyJobCard(
            job: job,
            status: job.status ?? '',
            onTap: () {},
            onStartWork: job.status == 'ACCEPT' || job.status == 'CONFIRM'
                ? () => controller.startWork(job.id)
                : null,
            onCompleteWork: job.status == 'IN_PROGRESS'
                ? () => Get.to(() => JobOtpVerificationView(job: job))
                : null,
            onCancel: (index == 0 || job.status == 'ACCEPT' || job.status == 'CONFIRM')
                ? () => _showCancelJobDialog(context, job)
                : null,

            onProposeTime: (job.status == 'ACCEPT' || job.status == 'CONFIRM')
                ? () => _showProposeNewTimeSheet(context, job)
                : null,
          );
        },
      );
    });
  }

  void _showProposeNewTimeSheet(BuildContext context ,OrderModel job) {
    TimeOfDay? selectedTime;
    DateTime? selectedDate;
    final TextEditingController descriptionController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Container(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20.w, right: 20.w, top: 24.h),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20.r))),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Propose New Time", style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold, color: Colors.black)),
                  SizedBox(height: 8.h),
                  Text("Suggest a new time for this order and provide a brief reason.", style: TextStyle(fontSize: 14.sp, color: Colors.grey)),
                  SizedBox(height: 24.h),
                  Text("Select Date", style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
                  SizedBox(height: 8.h),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate ?? DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        builder: (context, child) {
                          return Theme(data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(primary: Color(0xFF6CA34D), onPrimary: Colors.white, onSurface: Colors.black),
                          ), child: child!);
                        },
                      );
                      if (picked != null) setState(() => selectedDate = picked);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12.r)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            selectedDate != null ? "${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}" : "Tap to select date",
                            style: TextStyle(fontSize: 16.sp, color: selectedDate != null ? Colors.black : Colors.grey),
                          ),
                          Icon(Icons.calendar_today, size: 18.sp, color: const Color(0xFF6CA34D)),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Text("Select Time", style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
                  SizedBox(height: 8.h),
                  InkWell(
                    onTap: () async {
                      final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                      if (time != null) setState(() => selectedTime = time);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12.r)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            selectedTime != null ? selectedTime!.format(context) : "Tap to select time",
                            style: TextStyle(fontSize: 16.sp, color: selectedTime != null ? Colors.black : Colors.grey),
                          ),
                          const Icon(Icons.access_time, color: Color(0xFF6CA34D)),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Text("Description / Reason", style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
                  SizedBox(height: 8.h),
                  TextField(
                    controller: descriptionController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: "Enter your reason here...",
                      hintStyle: const TextStyle(color: Colors.grey),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: const BorderSide(color: Color(0xFF6CA34D), width: 1.5)),
                    ),
                  ),
                  SizedBox(height: 32.h),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            side: BorderSide(color: Colors.grey.shade300),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                          ),
                          child: Text("Cancel", style: TextStyle(color: Colors.black87, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            if (selectedDate == null) { Get.snackbar("Error", "Please select a date", backgroundColor: Colors.redAccent, colorText: Colors.white); return; }
                            if (selectedTime == null) { Get.snackbar("Error", "Please select a time", backgroundColor: Colors.redAccent, colorText: Colors.white); return; }
                            if (descriptionController.text.trim().isEmpty) { Get.snackbar("Error", "Please provide a description", backgroundColor: Colors.redAccent, colorText: Colors.white); return; }
                            final dateStr = "${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}";
                            final t = selectedTime!;
                            final h12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
                            final timeStr = "${h12.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} ${t.period == DayPeriod.am ? 'AM' : 'PM'}";
                            Navigator.pop(context);
                            controller.proposeNewTime(job.id, dateStr, timeStr, descriptionController.text.trim());
                          },
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            backgroundColor: const Color(0xFF6CA34D),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                            elevation: 0,
                          ),
                          child: Text("Submit", style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 24.h),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showCancelJobDialog(BuildContext context, OrderModel job) {
    final TextEditingController reasonController = TextEditingController();
    final RxBool isAgreed = false.obs;

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.0.w, vertical: 24.0.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cancel Job', style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold, color: Colors.redAccent)),
                SizedBox(height: 10.h),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 20.sp),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text('This cancellation will result in 1 strike.', style: TextStyle(fontSize: 14.sp, color: Colors.redAccent, height: 1.5)),
                    ),
                  ],
                ),
                SizedBox(height: 13.h),
                Text('Are you sure you want to cancel this job? Frequent cancellations may affect your profile rating.', style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary, height: 1.5)),
                SizedBox(height: 20.h),
                TextField(
                  controller: reasonController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: 'Please write your reason here...',
                    hintStyle: TextStyle(color: Colors.grey, fontSize: 14.sp),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
                  ),
                ),
                SizedBox(height: 16.h),
                Obx(() => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 24.h, width: 24.w,
                      child: Checkbox(
                        value: isAgreed.value,
                        activeColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4.r)),
                        onChanged: (bool? value) { isAgreed.value = value ?? false; },
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text('I acknowledge that canceling this job will result in 1 strike.', style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary, height: 1.4)),
                    ),
                  ],
                )),
                SizedBox(height: 24.h),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Get.back(),
                        child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          if (reasonController.text.trim().isEmpty) {
                            Get.snackbar('Error', 'Please provide a reason', backgroundColor: Colors.redAccent, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
                            return;
                          }
                          if (!isAgreed.value) {
                            Get.snackbar('Error', 'Please check the acknowledgment box to proceed', backgroundColor: Colors.redAccent, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
                            return;
                          }
                          controller.cancelJob(job.id, reasonController.text);
                          Get.back();
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)), elevation: 0, padding: EdgeInsets.symmetric(vertical: 12.h)),
                        child: const Text('OK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
