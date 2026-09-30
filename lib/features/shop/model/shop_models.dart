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

  factory WalletModel.fromJson(Map<String, dynamic> json) => WalletModel(
    id: json['id'] as String? ?? '',
    balance: _readInt(json['balance']),
    totalEarned: _readInt(json['totalEarned'] ?? json['total_earned']),
    totalSpent: _readInt(json['totalSpent'] ?? json['total_spent']),
  );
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

  factory ShopItemModel.fromJson(Map<String, dynamic> json) => ShopItemModel(
    id: json['id'].toString(),
    name: (json['name'] ?? json['title'] ?? '').toString(),
    description: json['description'] as String?,
    price: _readInt(json['price'] ?? json['cost_germs'] ?? json['costGerms']),
    imageUrl: json['imageUrl'] as String? ?? json['image_url'] as String?,
    category: json['category'] as String?,
    isAvailable:
        json['isAvailable'] as bool? ?? json['is_active'] as bool? ?? true,
  );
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

  factory EventModel.fromJson(Map<String, dynamic> json) => EventModel(
    id: json['id'].toString(),
    title: (json['title'] ?? '').toString(),
    description: json['description'] as String?,
    location: json['location'] as String?,
    startDate: _readDate(json['startDate'] ?? json['event_date']),
    endDate: (json['endDate'] ?? json['end_date']) != null
        ? _readDate(json['endDate'] ?? json['end_date'])
        : null,
    imageUrl: json['imageUrl'] as String? ?? json['image_url'] as String?,
    maxParticipants: _readNullableInt(
      json['maxParticipants'] ?? json['max_participants'],
    ),
    currentParticipants: _readNullableInt(
      json['currentParticipants'] ??
          json['current_participants'] ??
          json['registration_count'],
    ),
    isRegistered:
        json['isRegistered'] as bool? ??
        json['is_registered'] as bool? ??
        false,
  );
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
  const PurchaseResult({required this.success, this.message, this.newBalance});

  factory PurchaseResult.fromJson(Map<String, dynamic> json) => PurchaseResult(
    success: json['success'] as bool? ?? true,
    message: json['message'] as String? ?? json['detail'] as String?,
    newBalance: _readNullableInt(
      json['newBalance'] ?? json['new_balance'] ?? json['balance'],
    ),
  );
  final bool success;
  final String? message;
  final int? newBalance;
}

int _readInt(dynamic value) => _readNullableInt(value) ?? 0;

int? _readNullableInt(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value.toString());
}

DateTime _readDate(dynamic value) {
  final parsed = DateTime.tryParse(value?.toString() ?? '');
  return parsed ?? DateTime.now();
}
