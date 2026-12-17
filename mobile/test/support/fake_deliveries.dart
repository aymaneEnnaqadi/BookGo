import 'package:bookgo/data/models/delivery_model.dart';
import 'package:bookgo/data/services/delivery_api.dart';
import 'package:bookgo/domain/models/app_exception.dart';

import 'fake_books.dart';
import 'fake_borrowings.dart';
import 'fake_drivers.dart';
import 'fakes.dart';

const deliveryNotFound = AppException(
  code: AppException.notFoundCode,
  message: 'Cette livraison est introuvable.',
);

const alreadyAssigned = AppException(
  code: 'DELIVERY_ALREADY_ASSIGNED',
  message: 'Un autre livreur a déjà accepté cette mission.',
);

const driverUnavailable = AppException(
  code: 'DRIVER_UNAVAILABLE',
  message: 'Vous êtes indisponible. Passez disponible pour voir les missions.',
);

const alreadyOrganized = AppException(
  code: 'DELIVERY_ALREADY_EXISTS',
  message: 'Une autre livraison existe déjà pour cet emprunt.',
);

const priceBelowMinimum = AppException(
  code: 'PRICE_BELOW_MINIMUM',
  message: "Le prix doit être d'au moins 16,00 MAD.",
);

/// Delivery of a book of Youssef to [salma], who pays.
DeliveryModel deliveryModel({
  String id = 'delivery',
  String borrowingId = '30000000-0000-4000-8000-000000000001',
  String type = 'OUTBOUND',
  String bookTitle = 'La Boîte à merveilles',
  String senderId = youssefId,
  String senderName = 'Youssef Amrani',
  String? recipientId,
  String recipientName = 'Salma Bennani',
  String? payerId,
  String? driverName,
  String pickupAddress = '12, rue Ibn Batouta, Fès',
  String destinationAddress = '14, avenue Al Massira, Agdal, Rabat',
  String proposedPrice = '15.00',
  String status = 'PENDING',
  String createdAt = '2026-12-17T10:12:00',
  String? assignedAt,
  String? pickedUpAt,
  String? deliveredAt,
  String? completedAt,
}) => DeliveryModel(
  id: id,
  borrowingId: borrowingId,
  type: type,
  bookTitle: bookTitle,
  senderId: senderId,
  senderName: senderName,
  recipientId: recipientId ?? salma.id,
  recipientName: recipientName,
  payerId: payerId ?? recipientId ?? salma.id,
  driverName: driverName,
  pickupAddress: pickupAddress,
  destinationAddress: destinationAddress,
  proposedPrice: proposedPrice,
  status: status,
  // Without a time zone, so that the time is the same on any computer.
  createdAt: createdAt,
  assignedAt: assignedAt,
  pickedUpAt: pickedUpAt,
  deliveredAt: deliveredAt,
  completedAt: completedAt,
);

/// Times of the steps that [status] has passed.
DeliveryModel deliveryAt(
  String status, {
  String id = 'delivery',
  String senderId = youssefId,
  String senderName = 'Youssef Amrani',
  String? recipientId,
  String recipientName = 'Salma Bennani',
}) {
  const steps = [
    'PENDING',
    'ASSIGNED',
    'PICKED_UP',
    'IN_TRANSIT',
    'DELIVERED',
    'COMPLETED',
  ];
  final step = status == 'FAILED' ? 1 : steps.indexOf(status);
  return deliveryModel(
    id: id,
    senderId: senderId,
    senderName: senderName,
    recipientId: recipientId,
    recipientName: recipientName,
    status: status,
    driverName: step >= 1 ? 'Nadia Tazi' : null,
    assignedAt: step >= 1 ? '2026-12-17T10:40:00' : null,
    pickedUpAt: step >= 2 ? '2026-12-17T14:05:00' : null,
    deliveredAt: step >= 4 ? '2026-12-17T16:20:00' : null,
    completedAt: step >= 5 ? '2026-12-17T16:22:00' : null,
  );
}

const karimId = '10000000-0000-4000-8000-000000000008';

/// Delivery of a book of [salma] to Karim.
DeliveryModel sentDeliveryAt(String status, {String id = 'delivery'}) =>
    deliveryAt(
      status,
      id: id,
      senderId: salma.id,
      senderName: salma.fullName,
      recipientId: karimId,
      recipientName: 'Karim Alaoui',
    );

DeliverySummaryModel missionModel({
  String id = 'mission',
  String type = 'OUTBOUND',
  String proposedPrice = '15.00',
  String status = 'PENDING',
  String? pickup = 'Fès',
  String? destination = 'Rabat',
}) => DeliverySummaryModel(
  id: id,
  type: type,
  proposedPrice: proposedPrice,
  status: status,
  pickupCityOrArea: pickup,
  destinationCityOrArea: destination,
);

/// Answers like Delivery Service to [salma], as a member and as a driver.
class FakeDeliveryApi implements DeliveryApi {
  FakeDeliveryApi({
    this.borrowings,
    this.drivers,
    this.deliveries = const [],
    this.available = const [],
    this.ongoing = const [],
  });

  /// A new delivery is linked to its borrowing here.
  final FakeBorrowingApi? borrowings;

  /// Says whether the driver is available.
  final FakeDriverApi? drivers;

  String minimumPrice = '10.00';
  List<DeliveryModel> deliveries;

  /// Missions without a driver, the oldest first.
  List<DeliverySummaryModel> available;

  /// Missions that [salma] transports.
  List<DeliverySummaryModel> ongoing;

  /// Method names and values received, in order.
  final calls = <String>[];

  /// The keys of the requests, also those that failed.
  final keys = <String>[];

  Future<void> Function() beforePrice = () async {};
  Future<void> Function() beforeCreate = () async {};
  Future<void> Function() beforeSearch = () async {};
  Future<void> Function() beforeGet = () async {};
  Future<void> Function() beforeAnswer = () async {};
  Future<void> Function() beforeCode = () async {};

  @override
  Future<String> getMinimumPrice() async {
    calls.add('getMinimumPrice');
    await beforePrice();
    return minimumPrice;
  }

  @override
  Future<DeliveryModel> create({
    required String key,
    required String borrowingId,
    required String type,
    required String borrowerAddress,
    required String proposedPrice,
  }) async {
    calls.add('create $type $proposedPrice $borrowerAddress');
    keys.add(key);
    await beforeCreate();
    if (double.parse(proposedPrice) < double.parse(minimumPrice)) {
      throw priceBelowMinimum;
    }
    final delivery = deliveryModel(
      id: key,
      borrowingId: borrowingId,
      type: type,
      destinationAddress: borrowerAddress,
      proposedPrice: proposedPrice,
    );
    deliveries = [delivery, ...deliveries];
    borrowings?.link(borrowingId, key);
    return delivery;
  }

  @override
  Future<DeliveryPageModel> search({
    required String scope,
    required List<String> statuses,
    required int page,
    required int size,
  }) async {
    calls.add('search $scope');
    await beforeSearch();
    return _page(
      [
        for (final mission in ongoing)
          if (statuses.contains(mission.status)) mission,
      ],
      page,
      size,
    );
  }

  @override
  Future<DeliveryPageModel> getAvailable({
    required int page,
    required int size,
  }) async {
    calls.add('getAvailable $page');
    await beforeSearch();
    _requireAvailable();
    return _page(available, page, size);
  }

  static DeliveryPageModel _page(
    List<DeliverySummaryModel> missions,
    int page,
    int size,
  ) => DeliveryPageModel(
    content: missions.skip(page * size).take(size).toList(),
    totalElements: missions.length,
  );

  @override
  Future<MissionModel> getDelivery(String id) async {
    calls.add('get');
    await beforeGet();
    for (final delivery in deliveries) {
      if (delivery.id == id) return delivery;
    }
    for (final mission in available) {
      if (mission.id == id) return mission;
    }
    throw deliveryNotFound;
  }

  @override
  Future<DeliveryModel> accept(String id) async {
    calls.add('accept');
    await beforeAnswer();
    _requireAvailable();
    if (!available.any((mission) => mission.id == id)) throw alreadyAssigned;
    final delivery = deliveryModel(
      id: id,
      status: 'ASSIGNED',
      recipientId: karimId,
      recipientName: 'Karim Alaoui',
      driverName: salma.fullName,
      assignedAt: '2026-12-17T10:40:00',
    );
    deliveries = [delivery, ...deliveries];
    take(id);
    ongoing = [missionModel(id: id, status: 'ASSIGNED'), ...ongoing];
    return delivery;
  }

  @override
  Future<void> refuse(String id) async {
    calls.add('refuse');
    await beforeAnswer();
    _requireAvailable();
    if (!available.any((mission) => mission.id == id)) throw deliveryNotFound;
  }

  @override
  Future<String> getCode(String id, {required String operation}) async {
    calls.add('getCode $operation');
    await beforeCode();
    return operation == 'PICKUP' ? '482915' : '730264';
  }

  /// Another driver accepts the mission.
  void take(String id) => available = [
    for (final mission in available)
      if (mission.id != id) mission,
  ];

  void _requireAvailable() {
    if (drivers?.driver?.available == false) throw driverUnavailable;
  }
}
