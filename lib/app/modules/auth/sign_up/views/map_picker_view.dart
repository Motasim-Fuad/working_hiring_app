import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class MapPickerView extends StatefulWidget {
  const MapPickerView({super.key});

  @override
  State<MapPickerView> createState() => _MapPickerViewState();
}

class _MapPickerViewState extends State<MapPickerView> {
  // 🔑 .env থেকে key নেওয়া হচ্ছে (Places API enable থাকতে হবে)
  final String _googleApiKey = dotenv.env['GOOGLE_MAP_API_KEY'] ?? '';

  GoogleMapController? _mapController;
  final TextEditingController _searchController = TextEditingController();

  LatLng _selectedLocation = const LatLng(23.758353, 90.374057); // Default: Dhaka
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _isLoading = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _isLoading = false);
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        setState(() => _isLoading = false);
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _selectedLocation = LatLng(position.latitude, position.longitude);
        _isLoading = false;
      });

      _mapController?.animateCamera(
        CameraUpdate.newLatLng(_selectedLocation),
      );
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // ✅ Search থেকে select করা location-এ map move করা
  void _moveToLocation(double lat, double lng) {
    final newLatLng = LatLng(lat, lng);
    setState(() => _selectedLocation = newLatLng);
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(newLatLng, 16),
    );
    FocusScope.of(context).unfocus(); // keyboard hide
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Select Location".tr),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () => Get.back(result: _selectedLocation),
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _selectedLocation,
              zoom: 15,
            ),
            onMapCreated: (controller) => _mapController = controller,
            onTap: (latLng) {
              setState(() => _selectedLocation = latLng);
              FocusScope.of(context).unfocus();
            },
            markers: {
              Marker(
                markerId: const MarkerId("selected_location"),
                position: _selectedLocation,
              ),
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            padding: EdgeInsets.only(bottom: 120.h, top: 70.h),
          ),

          // ✅ Search bar — উপরে
          Positioned(
            top: 12.h,
            left: 16.w,
            right: 16.w,
            child: SafeArea(
              bottom: false,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: GooglePlaceAutoCompleteTextField(
                  textEditingController: _searchController,
                  googleAPIKey: _googleApiKey,
                  // worldwide search — কোনো country filter নাই
                  debounceTime: 600,
                  isLatLngRequired: true,
                  isCrossBtnShown: true, // ✅ একটাই clear button
                  inputDecoration: InputDecoration(
                    hintText: "Search location".tr,
                    prefixIcon: const Icon(Icons.search),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 14.h,
                    ),
                  ),
                  getPlaceDetailWithLatLng: (prediction) {
                    final lat = double.tryParse(prediction.lat ?? "");
                    final lng = double.tryParse(prediction.lng ?? "");
                    if (lat != null && lng != null) {
                      _moveToLocation(lat, lng);
                    }
                  },
                  itemClick: (prediction) {
                    _searchController.text = prediction.description ?? "";
                    _searchController.selection = TextSelection.fromPosition(
                      TextPosition(offset: _searchController.text.length),
                    );
                  },
                ),
              ),
            ),
          ),

          if (_isLoading)
            const Center(child: CircularProgressIndicator()),

          // ✅ Confirm button
          Positioned(
            left: 20.w,
            right: 20.w,
            bottom: 14.h,
            child: SafeArea(
              top: false,
              child: ElevatedButton(
                onPressed: () => Get.back(result: _selectedLocation),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6CA34D),
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: Text(
                  "Confirm Location".tr,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}