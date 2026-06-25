/// Session-level memory of orders the current user has already reviewed.
///
/// Shared across ChatView, OrderView and MyJobView so the "Give Feedback" /
/// "Rate & Review" button disappears everywhere the moment a review is
/// submitted — no matter which screen it was submitted from.
///
/// NOTE: this is in-memory and resets on app restart. If you want the button
/// to stay hidden permanently across restarts, expose a "reviewed"/"is_rated"
/// boolean on the order from the backend and also check that in the views.
///
/// Place this file at: lib/app/service/reviewed_orders.dart
class ReviewedOrders {
  ReviewedOrders._();

  static final Set<int> _ids = <int>{};

  /// True if the current user has already reviewed [orderId] this session.
  static bool has(int orderId) => _ids.contains(orderId);

  /// Marks [orderId] as reviewed.
  static void mark(int orderId) => _ids.add(orderId);
}