import 'package:equatable/equatable.dart';

class UserModel extends Equatable {
  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;
  final DateTime createdAt;
  final UserGoals goals;

  const UserModel({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
    required this.createdAt,
    required this.goals,
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'photoUrl': photoUrl,
        'createdAt': createdAt.toIso8601String(),
        'goals': goals.toJson(),
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        uid: json['uid'] as String,
        displayName: json['displayName'] as String,
        email: json['email'] as String,
        photoUrl: json['photoUrl'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        goals: UserGoals.fromJson(json['goals'] as Map<String, dynamic>),
      );

  UserModel copyWith({
    String? displayName,
    String? email,
    String? photoUrl,
    UserGoals? goals,
  }) =>
      UserModel(
        uid: uid,
        displayName: displayName ?? this.displayName,
        email: email ?? this.email,
        photoUrl: photoUrl ?? this.photoUrl,
        createdAt: createdAt,
        goals: goals ?? this.goals,
      );

  @override
  List<Object?> get props =>
      [uid, displayName, email, photoUrl, createdAt, goals];
}

class UserGoals extends Equatable {
  final double dailyCalories;
  final double dailyProtein; // grams
  final double dailyCarbs; // grams
  final double dailyFat; // grams
  final DateTime updatedAt;

  const UserGoals({
    this.dailyCalories = 2000,
    this.dailyProtein = 50,
    this.dailyCarbs = 250,
    this.dailyFat = 65,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'dailyCalories': dailyCalories,
        'dailyProtein': dailyProtein,
        'dailyCarbs': dailyCarbs,
        'dailyFat': dailyFat,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory UserGoals.fromJson(Map<String, dynamic> json) => UserGoals(
        dailyCalories: (json['dailyCalories'] as num?)?.toDouble() ?? 2000,
        dailyProtein: (json['dailyProtein'] as num?)?.toDouble() ?? 50,
        dailyCarbs: (json['dailyCarbs'] as num?)?.toDouble() ?? 250,
        dailyFat: (json['dailyFat'] as num?)?.toDouble() ?? 65,
        updatedAt: json['updatedAt'] != null
            ? DateTime.parse(json['updatedAt'] as String)
            : DateTime.now(),
      );

  UserGoals copyWith({
    double? dailyCalories,
    double? dailyProtein,
    double? dailyCarbs,
    double? dailyFat,
  }) =>
      UserGoals(
        dailyCalories: dailyCalories ?? this.dailyCalories,
        dailyProtein: dailyProtein ?? this.dailyProtein,
        dailyCarbs: dailyCarbs ?? this.dailyCarbs,
        dailyFat: dailyFat ?? this.dailyFat,
        updatedAt: DateTime.now(),
      );

  @override
  List<Object?> get props =>
      [dailyCalories, dailyProtein, dailyCarbs, dailyFat, updatedAt];
}
