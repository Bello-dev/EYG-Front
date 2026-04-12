/// Shop / Economy Models
///
/// Matches the Django backend `/shop/` endpoints.
library;

/// Wallet — user's Germs balance
class WalletModel {

  const WalletModel({
    required this.id,
    this.balance = 0,
    this.totalEarned = 0,
    this.totalSpent = 0,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['id'] as String? ?? '',
      balance: json['balance'] as int? ?? 0,
      totalEarned: json['totalEarned'] as int? ?? 0,
      totalSpent: json['totalSpent'] as int? ?? 0,
    );
  }
  final String id;
  final int balance;
  final int totalEarned;
  final int totalSpent;

  Map<String, dynamic> toJson() => {
        'id': id,
        'balance': balance,
        'totalEarned': totalEarned,
        'totalSpent': totalSpent,
      };

  @override
  String toString() => 'Wallet(balance: $balance Germs)';
}

/// Shop Item available for purchase
class ShopItemModel {

  const ShopItemModel({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    this.imageUrl,
    this.category,
    this.isAvailable = true,
  });

  factory ShopItemModel.fromJson(Map<String, dynamic> json) {
    return ShopItemModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      price: json['price'] as int? ?? 0,
      imageUrl: json['imageUrl'] as String?,
      category: json['category'] as String?,
      isAvailable: json['isAvailable'] as bool? ?? true,
    );
  }
  final String id;
  final String name;
  final String? description;
  final int price;
  final String? imageUrl;
  final String? category;
  final bool isAvailable;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'price': price,
        'imageUrl': imageUrl,
        'category': category,
        'isAvailable': isAvailable,
      };

  @override
  String toString() => 'ShopItem($name, $price Germs)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is ShopItemModel && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// Event that users can register for
class EventModel {

  const EventModel({
    required this.id,
    required this.title,
    this.description,
    this.location,
    required this.startDate,
    this.endDate,
    this.imageUrl,
    this.maxParticipants,
    this.currentParticipants,
    this.isRegistered = false,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      location: json['location'] as String?,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: json['endDate'] != null
          ? DateTime.parse(json['endDate'] as String)
          : null,
      imageUrl: json['imageUrl'] as String?,
      maxParticipants: json['maxParticipants'] as int?,
      currentParticipants: json['currentParticipants'] as int?,
      isRegistered: json['isRegistered'] as bool? ?? false,
    );
  }
  final String id;
  final String title;
  final String? description;
  final String? location;
  final DateTime startDate;
  final DateTime? endDate;
  final String? imageUrl;
  final int? maxParticipants;
  final int? currentParticipants;
  final bool isRegistered;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'location': location,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'imageUrl': imageUrl,
        'maxParticipants': maxParticipants,
        'currentParticipants': currentParticipants,
        'isRegistered': isRegistered,
      };

  bool get isFull =>
      maxParticipants != null &&
      currentParticipants != null &&
      currentParticipants! >= maxParticipants!;

  bool get isUpcoming => startDate.isAfter(DateTime.now());

  @override
  String toString() => 'Event($title)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is EventModel && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// Purchase result
class PurchaseResult {

  const PurchaseResult({
    required this.success,
    this.message,
    this.newBalance,
  });

  factory PurchaseResult.fromJson(Map<String, dynamic> json) {
    return PurchaseResult(
      success: json['success'] as bool? ?? true,
      message: json['message'] as String? ?? json['detail'] as String?,
      newBalance: json['newBalance'] as int? ?? json['balance'] as int?,
    );
  }
  final bool success;
  final String? message;
  final int? newBalance;
}
