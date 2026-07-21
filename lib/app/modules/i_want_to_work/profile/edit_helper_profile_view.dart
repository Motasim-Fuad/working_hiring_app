import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:working_hiring/app/data/models/category_model.dart';
import 'helper_profile_controller.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../auth/sign_up/views/map_picker_view.dart';
import '../../../core/widgets/responsive_layout.dart';

class EditHelperProfileView extends StatefulWidget {
  const EditHelperProfileView({Key? key}) : super(key: key);

  @override
  State<EditHelperProfileView> createState() => _EditHelperProfileViewState();
}

class _EditHelperProfileViewState extends State<EditHelperProfileView> {
  final HelperProfileController controller = Get.find<HelperProfileController>();

  @override
  void initState() {
    super.initState();
    // Populate form fields with existing profile data
    controller.populateEditFields();

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      backgroundColor: Colors.grey[50],
      body: Obx(() {
        return Stack(
          children: [
            SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ResponsiveCenter(
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Update Information',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Modify your profile details below.',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 32),

                  // ---------- LOGO PICKER ----------
                  Center(
                    child: GestureDetector(
                      onTap: controller.pickLogo,
                      child: Obx(() {
                        final file = controller.logoFile.value;
                        final logoUrl = controller.profileData.value?.logo;

                        ImageProvider? imageProvider;

                        if (file != null) {
                          imageProvider = FileImage(file);
                        } else if (logoUrl != null && logoUrl.isNotEmpty) {
                          imageProvider = NetworkImage(logoUrl);
                        }

                        return Stack(
                          children: [
                            CircleAvatar(
                              radius: 48,
                              backgroundColor: Colors.grey.shade200,
                              backgroundImage: imageProvider,
                              child: imageProvider == null
                                  ? Icon(
                                Icons.person,
                                size: 48,
                                color: Colors.grey.shade500,
                              )
                                  : null,
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF4CAF50),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Center(
                    child: Text(
                      'Tap to add a logo / photo',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // ---------------------------------

                  _buildTextField(
                    controller: controller.companyNameController,
                    label: 'Company / Individual Name',
                    hint: 'Enter your name or company',
                  ),
                  const SizedBox(height: 20),

                  _buildTextField(
                    controller: controller.detailsController,
                    label: 'Profile Details / Description',
                    hint: 'Write a brief description about your services',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: controller.hourlyRateController,
                          label: 'Hourly Rate',
                          hint: 'e.g. 25.00',
                          keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildTextField(
                          controller: controller.minBookingHoursController,
                          label: 'Min. Hours',
                          hint: 'e.g. 2',
                          keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  const _CategoryDropdown(),


                  // ---------- Office Location ----------
                  const Text(
                    'Office Location',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pick your location on the map',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),

                  // ---------- Pick on Map button ----------
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final result =
                        await Get.to(() => const MapPickerView());
                        if (result != null && result is LatLng) {
                          await controller.setLocationFromMap(
                            result.latitude,
                            result.longitude,
                          );
                        }
                      },
                      icon: const Icon(Icons.map, size: 18),
                      label: const Text("Pick on Map"),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4CAF50),
                        side: const BorderSide(color: Color(0xFF4CAF50)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ---------- Address (read-only, auto-filled from map) ----------
                  _buildReadOnlyTextField(
                    controller: controller.addressLineController,
                    label: 'Address Line',
                    hint: 'Pick on map to fill address',
                  ),
                  const SizedBox(height: 16),

                  _buildReadOnlyTextField(
                    controller: controller.cityController,
                    label: 'City',
                    hint: 'Pick on map to fill city',
                  ),
                  const SizedBox(height: 24),

                  // ---------- Availability ----------
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Availability Status',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        Switch(
                          value: controller.isAvailable.value,
                          onChanged: (val) =>
                          controller.isAvailable.value = val,
                          activeColor: const Color(0xFF4CAF50),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: controller.isLoading.value
                          ? null
                          : () => controller.updateProfile(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4CAF50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Save Changes',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                    ),
                  ),
                ],
                ),
              ),
            ),
            if (controller.isLoading.value)
              Container(
                color: Colors.white.withOpacity(0.5),
                child: const Center(
                  child: CircularProgressIndicator(color: Color(0xFF4CAF50)),
                ),
              ),
          ],
        );
      }),
    );
  }

  // Regular editable text field
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF4CAF50), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  // Read-only text field (auto-filled from map)
  Widget _buildReadOnlyTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          enabled: false,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
//  Category Dropdown (Edit view এর জন্য)
// ============================================================
class _CategoryDropdown extends StatefulWidget {
  const _CategoryDropdown({Key? key}) : super(key: key);

  @override
  State<_CategoryDropdown> createState() => _CategoryDropdownState();
}

class _CategoryDropdownState extends State<_CategoryDropdown> {
  bool _isExpanded = false;
  HelperProfileController get c => Get.find<HelperProfileController>();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Service Categories',
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _isExpanded
                    ? const Color(0xFF4CAF50)
                    : Colors.grey.shade300,
                width: _isExpanded ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Obx(() {
                    final selected = c.selectedCategoryIds;
                    if (selected.isEmpty) {
                      return Text(
                        'Select categories',
                        style:
                        TextStyle(color: Colors.grey.shade400, fontSize: 14),
                      );
                    }
                    return Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: selected.map((id) {
                        final cat = c.availableCategories.firstWhere(
                              (cat) => cat.id == id,
                          orElse: () => CategoryModel(id: id, title: 'Unknown'),
                        );
                        return Chip(
                          label: Text(cat.title ?? ''),
                          backgroundColor:
                          const Color(0xFF4CAF50).withOpacity(0.1),
                          labelStyle: const TextStyle(
                              fontSize: 12, color: Color(0xFF4CAF50)),
                          padding: EdgeInsets.zero,
                          materialTapTargetSize:
                          MaterialTapTargetSize.shrinkWrap,
                          deleteIcon: const Icon(Icons.close,
                              size: 14, color: Color(0xFF4CAF50)),
                          onDeleted: () => c.toggleCategory(id),
                        );
                      }).toList(),
                    );
                  }),
                ),
                Icon(
                  _isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: Colors.grey.shade600,
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          child: _isExpanded
              ? Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Obx(() {
                final categories = c.availableCategories;
                final selectedIds = c.selectedCategoryIds;
                if (categories.isEmpty && c.isLoading.value) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (categories.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: Text('No categories available')),
                  );
                }
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: ListView(
                    shrinkWrap: true,
                    children: categories.map((cat) {
                      final isSelected = selectedIds.contains(cat.id);
                      return CheckboxListTile(
                        title: Text(cat.title ?? ''),
                        value: isSelected,
                        onChanged: (_) => c.toggleCategory(cat.id),
                        controlAffinity: ListTileControlAffinity.leading,
                        dense: true,
                        contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16),
                      );
                    }).toList(),
                  ),
                );
              }),
            ),
          )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
