
import 'dart:convert';

ContactModel contactModelFromJson(String str) =>
    ContactModel.fromJson(json.decode(str));

String contactModelToJson(ContactModel data) =>
    json.encode(data.toJson());

class ContactModel {
  bool? success;
  dynamic count;
  List<ContactData>? data;

  ContactModel({
    this.success,
    this.count,
    this.data,
  });

  factory ContactModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];

    List<ContactData> contactList = [];

    if (rawData is List) {
      contactList = rawData
          .whereType<Map>()
          .map(
            (item) => ContactData.fromJson(
          Map<String, dynamic>.from(item),
        ),
      )
          .toList();
    } else if (rawData is Map) {
      contactList = [
        ContactData.fromJson(
          Map<String, dynamic>.from(rawData),
        ),
      ];
    }

    return ContactModel(
      success: json['success'],
      count: json['count'],
      data: contactList,
    );
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'count': count,
    'data': data?.map((x) => x.toJson()).toList() ?? [],
  };
}

class ContactData {
  String? id;
  String? name;
  String? number;
  String? email;
  String? address;
  DateTime? createdAt;
  DateTime? updatedAt;
  int? v;

  ContactData({
    this.id,
    this.name,
    this.number,
    this.email,
    this.address,
    this.createdAt,
    this.updatedAt,
    this.v,
  });

  factory ContactData.fromJson(Map<String, dynamic> json) =>
      ContactData(
        id: json['_id']?.toString(),
        name: json['name']?.toString(),
        number: json['number']?.toString(),
        email: json['email']?.toString(),
        address: json['address']?.toString(),
        createdAt: json['createdAt'] == null
            ? null
            : DateTime.tryParse(json['createdAt'].toString()),
        updatedAt: json['updatedAt'] == null
            ? null
            : DateTime.tryParse(json['updatedAt'].toString()),
        v: json['__v'] is num
            ? (json['__v'] as num).toInt()
            : int.tryParse(json['__v']?.toString() ?? ''),
      );

  Map<String, dynamic> toJson() => {
    '_id': id,
    'name': name,
    'number': number,
    'email': email,
    'address': address,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
    '__v': v,
  };
}