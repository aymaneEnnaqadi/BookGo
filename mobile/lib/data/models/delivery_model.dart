import '../../domain/models/delivery.dart';
import '../../domain/models/money.dart';
import '../../domain/models/result_page.dart';

DeliveryType _type(String code) =>
    DeliveryType.values.firstWhere((value) => value.code == code);

DeliveryStatus _status(String code) =>
    DeliveryStatus.values.firstWhere((value) => value.code == code);

/// Answer of `GET /deliveries/{id}`: the mission, or its summary for a driver
/// who can accept it.
sealed class MissionModel {
  const MissionModel();

  factory MissionModel.fromJson(Map<String, dynamic> json) =>
      json.containsKey('borrowingId')
      ? DeliveryModel.fromJson(json)
      : DeliverySummaryModel.fromJson(json);

  Mission toDomain();
}

/// `DeliverySummaryDto` of `docs/API-CONTRACTS.md`.
class DeliverySummaryModel extends MissionModel {
  const DeliverySummaryModel({
    required this.id,
    required this.type,
    required this.proposedPrice,
    required this.status,
    this.pickupCityOrArea,
    this.destinationCityOrArea,
  });

  factory DeliverySummaryModel.fromJson(Map<String, dynamic> json) =>
      DeliverySummaryModel(
        id: json['id'] as String,
        type: json['type'] as String,
        proposedPrice: json['proposedPrice'] as String,
        status: json['status'] as String,
        pickupCityOrArea: json['pickupCityOrArea'] as String?,
        destinationCityOrArea: json['destinationCityOrArea'] as String?,
      );

  final String id;
  final String type;
  final String proposedPrice;
  final String status;
  final String? pickupCityOrArea;
  final String? destinationCityOrArea;

  @override
  MissionSummary toDomain() => MissionSummary(
    id: id,
    type: _type(type),
    price: Money.parse(proposedPrice),
    status: _status(status),
    pickupCity: pickupCityOrArea,
    destinationCity: destinationCityOrArea,
  );
}

/// `DeliveryDto` of `docs/API-CONTRACTS.md`.
class DeliveryModel extends MissionModel {
  const DeliveryModel({
    required this.id,
    required this.borrowingId,
    required this.type,
    required this.bookTitle,
    required this.senderId,
    required this.senderName,
    required this.recipientId,
    required this.recipientName,
    required this.payerId,
    this.driverName,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.proposedPrice,
    required this.status,
    required this.createdAt,
    this.assignedAt,
    this.pickedUpAt,
    this.deliveredAt,
    this.completedAt,
    this.failureReason,
  });

  factory DeliveryModel.fromJson(Map<String, dynamic> json) => DeliveryModel(
    id: json['id'] as String,
    borrowingId: json['borrowingId'] as String,
    type: json['type'] as String,
    bookTitle: json['bookTitle'] as String,
    senderId: json['senderId'] as String,
    senderName: json['senderName'] as String,
    recipientId: json['recipientId'] as String,
    recipientName: json['recipientName'] as String,
    payerId: json['payerId'] as String,
    driverName: json['driverName'] as String?,
    pickupAddress: json['pickupAddress'] as String,
    destinationAddress: json['destinationAddress'] as String,
    proposedPrice: json['proposedPrice'] as String,
    status: json['status'] as String,
    createdAt: json['createdAt'] as String,
    assignedAt: json['assignedAt'] as String?,
    pickedUpAt: json['pickedUpAt'] as String?,
    deliveredAt: json['deliveredAt'] as String?,
    completedAt: json['completedAt'] as String?,
    failureReason: json['failureReason'] as String?,
  );

  final String id;
  final String borrowingId;
  final String type;
  final String bookTitle;
  final String senderId;
  final String senderName;
  final String recipientId;
  final String recipientName;
  final String payerId;
  final String? driverName;
  final String pickupAddress;
  final String destinationAddress;
  final String proposedPrice;
  final String status;

  // Dates are in UTC.
  final String createdAt;
  final String? assignedAt;
  final String? pickedUpAt;
  final String? deliveredAt;
  final String? completedAt;

  final String? failureReason;

  @override
  Delivery toDomain() => Delivery(
    id: id,
    type: _type(type),
    price: Money.parse(proposedPrice),
    status: _status(status),
    borrowingId: borrowingId,
    bookTitle: bookTitle,
    senderId: senderId,
    senderName: senderName,
    recipientId: recipientId,
    recipientName: recipientName,
    payerId: payerId,
    driverName: driverName,
    pickupAddress: pickupAddress,
    destinationAddress: destinationAddress,
    createdAt: _local(createdAt)!,
    assignedAt: _local(assignedAt),
    pickedUpAt: _local(pickedUpAt),
    deliveredAt: _local(deliveredAt),
    completedAt: _local(completedAt),
    failureReason: failureReason,
  );

  static DateTime? _local(String? date) =>
      date == null ? null : DateTime.parse(date).toLocal();
}

/// Page of `DeliverySummaryDto`.
class DeliveryPageModel {
  const DeliveryPageModel({required this.content, required this.totalElements});

  factory DeliveryPageModel.fromJson(Map<String, dynamic> json) =>
      DeliveryPageModel(
        content: [
          for (final mission in json['content'] as List)
            DeliverySummaryModel.fromJson(mission as Map<String, dynamic>),
        ],
        totalElements: json['totalElements'] as int,
      );

  final List<DeliverySummaryModel> content;
  final int totalElements;

  ResultPage<MissionSummary> toDomain() => ResultPage(
    items: [for (final mission in content) mission.toDomain()],
    total: totalElements,
  );
}
