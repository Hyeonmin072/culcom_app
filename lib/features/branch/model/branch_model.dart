import 'package:cloud_firestore/cloud_firestore.dart';

/// 지점 모델
class BranchModel {
  final String id;
  final String name;
  final String address;
  final DateTime createdAt;

  const BranchModel({
    required this.id,
    required this.name,
    required this.address,
    required this.createdAt,
  });

  factory BranchModel.fromJson(Map<String, dynamic> json) {
    return BranchModel(
      id: json['id'] as String,
      name: json['name'] as String,
      address: json['address'] as String,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

