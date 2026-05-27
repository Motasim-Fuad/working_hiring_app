import '../../service/api_service.dart';
import '../../service/api_url.dart';
import '../models/order_model.dart';
import '../models/activity_model.dart';

class OrderRepository {
  final ApiClient _client;

  OrderRepository(this._client);

  String _fullUrl(String path) => '${ApiUrl.baseUrl}$path';

  // ----- Customer Orders -----

  Future<List<OrderModel>> getCustomerOrders({
    String? status,
    String? query,
    int? categoryId,
    double? budget,
    String? workingDate,
    String? profileType,
  }) async {
    _client.profileType = profileType ?? 'customer';
    final params = <String, String>{};
    if (status != null) params['status'] = status;
    if (query != null) params['q'] = query;
    if (categoryId != null) params['category_id'] = categoryId.toString();
    if (budget != null) params['budget'] = budget.toString();
    if (workingDate != null) params['working_date'] = workingDate;

    final url = '${_fullUrl(ApiUrl.customerOrders)}?${Uri(queryParameters: params).query}';
    final response = await _client.get(url: url);
    final data = parseApiResponse(response);
    final list = data is List ? data : (data as Map)['results'] as List;
    return (list as List<dynamic>)
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<OrderModel> getCustomerOrderDetail(int id) async {
    _client.profileType = 'customer';
    final response = await _client.get(url: _fullUrl(ApiUrl.customerOrderDetail(id)));
    final data = parseApiResponse(response);
    return OrderModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> acceptOrder(int id) async {
    _client.profileType = 'customer';
    await _client.get(url: _fullUrl(ApiUrl.customerOrderAccept(id)));
  }

  Future<void> payAndConfirm(int id) async {
    _client.profileType = 'customer';
    await _client.get(url: _fullUrl(ApiUrl.customerOrderPayAndConfirm(id)));
  }

  Future<void> sendCounterOffer(int id, double budget, String message) async {
    _client.profileType = 'customer';
    await _client.post(
      url: _fullUrl(ApiUrl.customerOrderCounter(id)),
      body: {'budget': budget, 'message': message},
    );
  }

  Future<void> cancelOrder(int id, String message) async {
    _client.profileType = 'customer';
    await _client.post(
      url: _fullUrl(ApiUrl.customerOrderCancel(id)),
      body: {'message': message},
    );
  }

  Future<void> giveFeedback(int id, int rating, String review) async {
    _client.profileType = 'customer';
    await _client.post(
      url: _fullUrl(ApiUrl.customerOrderGiveFeedback(id)),
      body: {'rating': rating, 'review': review},
    );
  }

  // ----- Provider Orders -----

  Future<List<OrderModel>> getProviderOrders({
    String? status,
    String? query,
    String? profileType,
  }) async {
    _client.profileType = profileType ?? 'provider';
    final params = <String, String>{};
    if (status != null) params['status'] = status;
    if (query != null) params['q'] = query;

    final url = '${_fullUrl(ApiUrl.providerOrders)}?${Uri(queryParameters: params).query}';
    final response = await _client.get(url: url);
    final data = parseApiResponse(response);
    final list = data is List ? data : (data as Map)['results'] as List;
    return (list as List<dynamic>)
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<OrderModel> getProviderOrderDetail(int id) async {
    _client.profileType = 'provider';
    final response = await _client.get(url: _fullUrl(ApiUrl.providerOrderDetail(id)));
    final data = parseApiResponse(response);
    return OrderModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> acceptProviderOrder(int id) async {
    _client.profileType = 'provider';
    await _client.get(url: _fullUrl(ApiUrl.providerOrderAccept(id)));
  }

  Future<void> sendProviderCounterOffer(int id, double budget, String message) async {
    _client.profileType = 'provider';
    await _client.post(
      url: _fullUrl(ApiUrl.providerOrderCounter(id)),
      body: {'budget': budget, 'message': message},
    );
  }

  Future<void> startWork(int id, String address, double lat, double lng) async {
    _client.profileType = 'provider';
    await _client.post(
      url: _fullUrl(ApiUrl.providerOrderStartWork(id)),
      body: {'start': true, 'address': address, 'lat': lat, 'lng': lng},
    );
  }

  Future<void> completeWork(int id, String otp) async {
    _client.profileType = 'provider';
    await _client.post(
      url: _fullUrl(ApiUrl.providerOrderComplete(id)),
      body: {'otp': otp},
    );
  }

  Future<void> cancelProviderOrder(int id, String message) async {
    _client.profileType = 'provider';
    await _client.post(
      url: _fullUrl(ApiUrl.providerOrderCancel(id)),
      body: {'message': message},
    );
  }

  Future<void> giveProviderFeedback(int id, int rating, String review) async {
    _client.profileType = 'provider';
    await _client.post(
      url: _fullUrl(ApiUrl.providerOrderGiveFeedback(id)),
      body: {'rating': rating, 'review': review},
    );
  }

  // ----- Order Creation -----

  Future<OrderModel> createOrder(Map<String, dynamic> data) async {
    _client.profileType = 'customer';
    final response = await _client.post(
      url: _fullUrl(ApiUrl.orderCreate),
      body: data,
    );
    final respData = parseApiResponse(response);
    return OrderModel.fromJson(respData as Map<String, dynamic>);
  }

  // ----- Activity / Dashboard Stats -----

  Future<ActivityModel> getActivity({String? profileType}) async {
    _client.profileType = profileType ?? 'customer';
    final response = await _client.get(url: _fullUrl(ApiUrl.activity));
    final data = parseApiResponse(response);
    return ActivityModel.fromJson(data as Map<String, dynamic>);
  }

  Future<List<OrderModel>> getNextJobOrders({String? profileType}) async {
    _client.profileType = profileType ?? 'provider';
    final response = await _client.get(url: _fullUrl(ApiUrl.providerNextJobOrders));
    final data = parseApiResponse(response);
    final list = data as List<dynamic>;
    return list.map((e) => OrderModel.fromJson(e as Map<String, dynamic>)).toList();
  }
}
