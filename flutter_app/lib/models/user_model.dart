/// Represents an authenticated Smart Riyal user.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.salary,
    this.lifestyleType,
    this.goalSavings,
    this.subscriptionTier,
  });

  final String id;
  final String name;
  final String email;
  final String? phone;
  final double? salary;

  /// One of: 'budget', 'middle', 'premium', 'luxury'
  final String? lifestyleType;
  final double? goalSavings;

  /// One of: 'free', 'pro', 'enterprise'
  final String? subscriptionTier;

  // -------------------------------------------------------------------------
  // Serialisation
  // -------------------------------------------------------------------------

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: json['phone']?.toString(),
      salary: _toDouble(json['salary']),
      lifestyleType: json['lifestyle_type']?.toString(),
      goalSavings: _toDouble(json['goal_savings']),
      subscriptionTier: json['subscription_tier']?.toString() ?? 'free',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      if (phone != null) 'phone': phone,
      if (salary != null) 'salary': salary,
      if (lifestyleType != null) 'lifestyle_type': lifestyleType,
      if (goalSavings != null) 'goal_savings': goalSavings,
      if (subscriptionTier != null) 'subscription_tier': subscriptionTier,
    };
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    double? salary,
    String? lifestyleType,
    double? goalSavings,
    String? subscriptionTier,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      salary: salary ?? this.salary,
      lifestyleType: lifestyleType ?? this.lifestyleType,
      goalSavings: goalSavings ?? this.goalSavings,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
    );
  }

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString());
  }

  /// First name only (for greetings).
  String get firstName => name.split(' ').first;

  bool get isPro =>
      subscriptionTier == 'pro' || subscriptionTier == 'enterprise';

  @override
  String toString() => 'UserModel(id: $id, name: $name, email: $email)';
}
