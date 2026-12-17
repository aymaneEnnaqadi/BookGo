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

const invalidDeliveryState = AppException(
  code: 'INVALID_DELIVERY_STATE',
  message: "Cette action n'est pas possible à cette étape.",
);

const blockedCode = AppException(
  code: 'CODE_ATTEMPTS_EXCEEDED',
  message: 'Code bloqué après cinq essais incorrects.',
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
  String? failureReason,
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
  failureReason: failureReason,
);

/// Return to Youssef of the book that [salma] borrowed. She pays.
DeliveryModel returnModel({
  String id = 'return',
  String borrowingId = '30000000-0000-4000-8000-000000000001',
  String pickupAddress = '14, avenue Al Massira, Agdal, Rabat',
  String proposedPrice = '15.00',
  String status = 'PENDING',
  String? driverName,
  String? assignedAt,
  String? pickedUpAt,
  String? deliveredAt,
  String? completedAt,
}) => deliveryModel(
  id: id,
  borrowingId: borrowingId,
  type: 'RETURN',
  senderId: salma.id,
  senderName: salma.fullName,
  recipientId: youssefId,
  recipientName: 'Youssef Amrani',
  payerId: salma.id,
  driverName: driverName,
  pickupAddress: pickupAddress,
  destinationAddress: '12, rue Ibn Batouta, Fès',
  proposedPrice: proposedPrice,
  status: status,
  assignedAt: assignedAt,
  pickedUpAt: pickedUpAt,
  deliveredAt: deliveredAt,
  completedAt: completedAt,
);

extension DeliveryModelCopy on DeliveryModel {
  DeliveryModel copy({required String status}) => DeliveryModel(
    id: id,
    borrowingId: borrowingId,
    type: type,
    bookTitle: bookTitle,
    senderId: senderId,
    senderName: senderName,
    recipientId: recipientId,
    recipientName: recipientName,
    payerId: payerId,
    driverName: driverName,
    pickupAddress: pickupAddress,
    destinationAddress: destinationAddress,
    proposedPrice: proposedPrice,
    status: status,
    createdAt: createdAt,
    assignedAt: assignedAt,
    pickedUpAt: pickedUpAt,
    deliveredAt: deliveredAt,
    completedAt: completedAt,
    failureReason: failureReason,
  );
}

/// Times of the steps that [status] has passed. A failed one was assigned, and
/// also collected when [isCollected].
DeliveryModel deliveryAt(
  String status, {
  String id = 'delivery',
  String senderId = youssefId,
  String senderName = 'Youssef Amrani',
  String? recipientId,
  String recipientName = 'Salma Bennani',
  bool isCollected = false,
  String failureReason = "Personne à l'adresse de collecte.",
}) {
  const steps = [
    'PENDING',
    'ASSIGNED',
    'PICKED_UP',
    'IN_TRANSIT',
    'DELIVERED',
    'COMPLETED',
  ];
  final isFailed = status == 'FAILED';
  final step = isFailed ? (isCollected ? 2 : 1) : steps.indexOf(status);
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
    failureReason: isFailed ? failureReason : null,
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

/// Delivery of a book of Youssef to Karim, transported by [salma].
DeliveryModel transportedAt(
  String status, {
  String id = 'mission',
  bool isCollected = false,
  String failureReason = "Personne à l'adresse de remise, après deux passages.",
}) => deliveryAt(
  status,
  id: id,
  recipientId: karimId,
  recipientName: 'Karim Alaoui',
  isCollected: isCollected,
  failureReason: failureReason,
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
    this.transported = const [],
  });

  /// A new delivery is linked to its borrowing here.
  final FakeBorrowingApi? borrowings;

  /// Says whether the driver is available.
  final FakeDriverApi? drivers;

  String minimumPrice = '10.00';
  List<DeliveryModel> deliveries;

  /// Missions without a driver, the oldest first.
  List<DeliverySummaryModel> available;

  /// Missions of [salma] as a driver, also those that ended.
  List<DeliverySummaryModel> transported;

  /// Wrong codes received, by operation.
  final wrongCodes = <String, int>{};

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
    final isReturn = type == 'RETURN';
    final delivery = isReturn
        ? returnModel(
            id: key,
            borrowingId: borrowingId,
            pickupAddress: borrowerAddress,
            proposedPrice: proposedPrice,
          )
        : deliveryModel(
            id: key,
            borrowingId: borrowingId,
            type: type,
            destinationAddress: borrowerAddress,
            proposedPrice: proposedPrice,
          );
    deliveries = [delivery, ...deliveries];
    borrowings?.link(borrowingId, key, isReturn: isReturn);
    return delivery;
  }

  Future<void> Function() beforeCancel = () async {};

  @override
  Future<DeliveryModel> cancel(String id) async {
    calls.add('cancel');
    await beforeCancel();
    final old = deliveries.firstWhere(
      (delivery) => delivery.id == id,
      orElse: () => throw deliveryNotFound,
    );
    if (old.status == 'CANCELLED') return old;
    if (old.status != 'PENDING') throw invalidDeliveryState;
    final delivery = old.copy(status: 'CANCELLED');
    deliveries = [
      for (final other in deliveries) other.id == id ? delivery : other,
    ];
    borrowings?.unlink(old.borrowingId, isReturn: old.type == 'RETURN');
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
        for (final mission in transported)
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
    transported = [missionModel(id: id, status: 'ASSIGNED'), ...transported];
    return delivery;
  }

  @override
  Future<DeliveryModel> verifyPickup(String id, String code) =>
      _verify(id, 'PICKUP', code, from: 'ASSIGNED', to: 'PICKED_UP');

  @override
  Future<DeliveryModel> start(String id) =>
      _step('start', id, from: ['PICKED_UP'], to: 'IN_TRANSIT');

  @override
  Future<DeliveryModel> verifyDelivery(String id, String code) =>
      _verify(id, 'DELIVERY', code, from: 'IN_TRANSIT', to: 'DELIVERED');

  @override
  Future<DeliveryModel> pay(String id) =>
      _step('pay', id, from: ['DELIVERED'], to: 'COMPLETED');

  @override
  Future<DeliveryModel> fail(String id, String reason) => _step(
    'fail $reason',
    id,
    from: ['ASSIGNED', 'PICKED_UP', 'IN_TRANSIT'],
    to: 'FAILED',
    failureReason: reason,
  );

  Future<DeliveryModel> _verify(
    String id,
    String operation,
    String code, {
    required String from,
    required String to,
  }) => _step(
    'verify $operation $code',
    id,
    from: [from],
    to: to,
    check: () {
      final wrong = wrongCodes[operation] ?? 0;
      if (wrong >= 5) throw blockedCode;
      if (code == _codes[operation]) return;
      wrongCodes[operation] = wrong + 1;
      if (wrong == 4) throw blockedCode;
      throw AppException(
        code: 'INVALID_CODE',
        message: wrong == 3
            ? 'Code incorrect. Il vous reste 1 essai.'
            : 'Code incorrect. Il vous reste ${4 - wrong} essais.',
      );
    },
  );

  /// Like the server, a step that is already done gives the same mission.
  Future<DeliveryModel> _step(
    String call,
    String id, {
    required List<String> from,
    required String to,
    void Function()? check,
    String failureReason = '',
  }) async {
    calls.add(call);
    await beforeAnswer();
    final old = deliveries.firstWhere(
      (delivery) => delivery.id == id,
      orElse: () => throw deliveryNotFound,
    );
    if (check == null && old.status == to) return old;
    if (!from.contains(old.status)) throw invalidDeliveryState;
    check?.call();
    return advance(id, to, failureReason: failureReason);
  }

  /// Puts the mission of [salma] at [status].
  DeliveryModel advance(String id, String status, {String failureReason = ''}) {
    final isCollected = deliveries.any(
      (delivery) => delivery.id == id && delivery.pickedUpAt != null,
    );
    final delivery = transportedAt(
      status,
      id: id,
      isCollected: isCollected,
      failureReason: failureReason,
    );
    deliveries = [
      delivery,
      for (final other in deliveries)
        if (other.id != id) other,
    ];
    transported = [
      for (final mission in transported)
        mission.id == id ? missionModel(id: id, status: status) : mission,
    ];
    return delivery;
  }

  static const _codes = {'PICKUP': '482915', 'DELIVERY': '730264'};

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
    return _codes[operation]!;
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
