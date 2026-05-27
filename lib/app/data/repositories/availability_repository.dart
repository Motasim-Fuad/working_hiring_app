import '../../service/api_service.dart';
import '../../service/api_url.dart';
import '../models/availability_model.dart';

class AvailabilityRepository {
  final ApiClient _client;

  AvailabilityRepository(this._client);

  String _fullUrl(String path) => '${ApiUrl.baseUrl}$path';

  Future<List<WeeklyDayAvailability>> getWeeklyAvailability({String? profileType}) async {
    _client.profileType = profileType ?? 'provider';
    final response = await _client.get(url: _fullUrl(ApiUrl.helperWeeklyAvailability));
    final data = parseApiResponse(response);
    final list = data as List<dynamic>;
    return list.map((e) => WeeklyDayAvailability.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> setWeeklyAvailability(Map<String, dynamic> body, {String? profileType}) async {
    _client.profileType = profileType ?? 'provider';
    await _client.post(url: _fullUrl(ApiUrl.helperSetWeeklyAvailability), body: body);
  }

  Future<WeeklyDayAvailability> updateDayAvailability(String day, Map<String, dynamic> body, {String? profileType}) async {
    _client.profileType = profileType ?? 'provider';
    final response = await _client.post(url: _fullUrl(ApiUrl.helperUpdateAvailability(day)), body: body);
    final data = parseApiResponse(response);
    return WeeklyDayAvailability.fromJson(data as Map<String, dynamic>);
  }

  Future<List<DateSlot>> getDateSlotList(String date, {String? profileType}) async {
    _client.profileType = profileType ?? 'provider';
    final response = await _client.get(url: _fullUrl(ApiUrl.helperDateSlotList(date)));
    final data = parseApiResponse(response);
    final map = data as Map<String, dynamic>;
    final list = map['slots'] as List<dynamic>;
    return list.map((e) => DateSlot.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> setSlotException(String date, Map<String, dynamic> body, {String? profileType}) async {
    _client.profileType = profileType ?? 'provider';
    await _client.post(url: _fullUrl(ApiUrl.helperSlotException(date)), body: body);
  }

  Future<void> setSpecialDate(String date, Map<String, dynamic> body, {String? profileType}) async {
    _client.profileType = profileType ?? 'provider';
    await _client.post(url: _fullUrl(ApiUrl.helperSpecialDate(date)), body: body);
  }

  Future<List<WeeklyDayAvailability>> getWeeklyDayList({String? profileType}) async {
    _client.profileType = profileType ?? 'provider';
    final response = await _client.get(url: _fullUrl(ApiUrl.helperWeeklyDayList));
    final data = parseApiResponse(response);
    final list = data as List<dynamic>;
    return list.map((e) => WeeklyDayAvailability.fromJson(e as Map<String, dynamic>)).toList();
  }
}
