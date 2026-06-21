// import 'package:get/get.dart';
// import 'package:get_storage/get_storage.dart';
// import 'package:working_hiring/app/routes/app_pages.dart';
//
// enum UserRole { client, worker }
//
// class RoleController extends GetxController {
//   final box = GetStorage();
//   final Rx<UserRole> currentRole = UserRole.client.obs;
//
//   @override
//   void onInit() {
//     super.onInit();
//     // পূর্বে সংরক্ষিত রোল লোড করুন
//     final saved = box.read('userRole') as String?;
//     if (saved != null) {
//       currentRole.value = saved == 'worker' ? UserRole.worker : UserRole.client;
//     }
//   }
//
//   void switchRole(UserRole newRole) {
//     if (currentRole.value == newRole) return;
//     currentRole.value = newRole;
//     box.write('userRole', newRole == UserRole.worker ? 'worker' : 'client');
//
//     // পুরো অ্যাপ রিস্টার্ট করে নতুন রোল অনুযায়ী মেইন স্ক্রিন দেখান
//     Get.offAllNamed(Routes.MAIN);
//   }
// }