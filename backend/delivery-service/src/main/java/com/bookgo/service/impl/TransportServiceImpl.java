package com.bookgo.service.impl;

import java.time.Instant;
import java.util.EnumSet;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.function.Consumer;
import java.util.function.Function;

import com.bookgo.client.UserClient;
import com.bookgo.dto.DeliveryDto;
import com.bookgo.dto.DriverEligibilityDto;
import com.bookgo.entity.CodeOperation;
import com.bookgo.entity.Delivery;
import com.bookgo.entity.DeliveryStatus;
import com.bookgo.entity.DeliveryType;
import com.bookgo.entity.SyncEvent;
import com.bookgo.exception.BusinessException;
import com.bookgo.mapper.DeliveryMapper;
import com.bookgo.repository.DeliveryRepository;
import com.bookgo.repository.PaymentRepository;
import com.bookgo.service.ICodeService;
import com.bookgo.service.ISyncService;
import com.bookgo.service.ITransportService;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionOperations;

/** Each step locks the delivery. A step repeated after a lost answer gives the same delivery and changes nothing. */
@Service
public class TransportServiceImpl implements ITransportService {

	private static final Set<DeliveryStatus> CAN_FAIL = EnumSet.of(DeliveryStatus.ASSIGNED, DeliveryStatus.PICKED_UP,
			DeliveryStatus.IN_TRANSIT);

	private final DeliveryRepository deliveries;

	private final PaymentRepository payments;

	private final ICodeService codes;

	private final ISyncService sync;

	private final DeliveryMapper mapper;

	private final UserClient users;

	private final TransactionOperations transaction;

	public TransportServiceImpl(DeliveryRepository deliveries, PaymentRepository payments, ICodeService codes,
			ISyncService sync, DeliveryMapper mapper, UserClient users, TransactionOperations transaction) {
		this.deliveries = deliveries;
		this.payments = payments;
		this.codes = codes;
		this.sync = sync;
		this.mapper = mapper;
		this.users = users;
		this.transaction = transaction;
	}

	@Override
	public DeliveryDto verifyPickup(UUID userId, UUID deliveryId, String code) {
		return verify(userId, deliveryId, CodeOperation.PICKUP, code, (delivery) -> delivery.pickUp(Instant.now()));
	}

	@Override
	public DeliveryDto verifyDelivery(UUID userId, UUID deliveryId, String code) {
		DeliveryDto delivered = verify(userId, deliveryId, CodeOperation.DELIVERY, code, (delivery) -> {
			delivery.deliver(Instant.now());
			this.sync.record(delivery, (delivery.getType() == DeliveryType.OUTBOUND) ? SyncEvent.OUTBOUND_RECEIVED
					: SyncEvent.RETURN_RECEIVED);
		});
		this.sync.sendNow(deliveryId);
		return delivered;
	}

	/** The refusal is thrown after the transaction, which keeps the failed attempt. */
	private DeliveryDto verify(UUID userId, UUID deliveryId, CodeOperation operation, String code,
			Consumer<Delivery> step) {
		Verification result = change(userId, deliveryId, (delivery) -> {
			Optional<BusinessException> refusal = this.codes.verify(delivery, operation, code);
			if (refusal.isPresent()) {
				return new Verification(null, refusal.get());
			}
			step.accept(delivery);
			return new Verification(toDto(delivery), null);
		});
		if (result.refusal() != null) {
			throw result.refusal();
		}
		return result.delivery();
	}

	private record Verification(DeliveryDto delivery, BusinessException refusal) {
	}

	@Override
	public DeliveryDto start(UUID userId, UUID deliveryId) {
		return change(userId, deliveryId, (delivery) -> {
			if (delivery.getStatus() != DeliveryStatus.IN_TRANSIT) {
				require(delivery.getStatus() == DeliveryStatus.PICKED_UP);
				delivery.start();
			}
			return toDto(delivery);
		});
	}

	@Override
	public DeliveryDto pay(UUID userId, UUID deliveryId) {
		return change(userId, deliveryId, (delivery) -> {
			if (delivery.getStatus() != DeliveryStatus.COMPLETED) {
				require(delivery.getStatus() == DeliveryStatus.DELIVERED);
				Instant now = Instant.now();
				this.payments.findByDeliveryId(deliveryId).pay(now);
				delivery.complete(now);
			}
			return toDto(delivery);
		});
	}

	@Override
	public DeliveryDto fail(UUID userId, UUID deliveryId, String reason) {
		return change(userId, deliveryId, (delivery) -> {
			if (delivery.getStatus() != DeliveryStatus.FAILED) {
				require(CAN_FAIL.contains(delivery.getStatus()));
				delivery.fail(reason);
			}
			return toDto(delivery);
		});
	}

	private <T> T change(UUID userId, UUID deliveryId, Function<Delivery, T> step) {
		UUID driverId = this.users.findDriver(userId).map(DriverEligibilityDto::driverId).orElse(null);
		return this.transaction.execute((status) -> {
			Delivery delivery = this.deliveries.findForUpdate(deliveryId).orElseThrow(TransportServiceImpl::notFound);
			if (driverId == null || !driverId.equals(delivery.getDriverId())) {
				if (delivery.hasParticipant(userId)) {
					throw new AccessDeniedException("Only the assigned driver transports the book");
				}
				throw notFound();
			}
			return step.apply(delivery);
		});
	}

	private DeliveryDto toDto(Delivery delivery) {
		return this.mapper.toDto(delivery, this.payments.findByDeliveryId(delivery.getId()).getStatus());
	}

	private static void require(boolean isPossible) {
		if (!isPossible) {
			throw new BusinessException(HttpStatus.CONFLICT, "INVALID_DELIVERY_STATE",
					"Cette étape n'est pas possible maintenant pour cette mission.");
		}
	}

	private static BusinessException notFound() {
		return new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "Cette livraison est introuvable.");
	}

}
