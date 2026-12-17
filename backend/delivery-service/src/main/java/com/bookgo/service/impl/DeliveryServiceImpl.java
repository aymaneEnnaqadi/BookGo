package com.bookgo.service.impl;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.util.EnumSet;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

import com.bookgo.client.BookClient;
import com.bookgo.client.UserClient;
import com.bookgo.dto.DeliveryDto;
import com.bookgo.dto.DeliveryRequest;
import com.bookgo.dto.DeliverySummaryDto;
import com.bookgo.dto.DeliveryView;
import com.bookgo.dto.DriverEligibilityDto;
import com.bookgo.dto.InternalUserDto;
import com.bookgo.dto.PageDto;
import com.bookgo.dto.ReserveDeliveryRequest;
import com.bookgo.dto.ReservedDeliveryDto;
import com.bookgo.entity.Delivery;
import com.bookgo.entity.Delivery.Participant;
import com.bookgo.entity.DeliveryScope;
import com.bookgo.entity.DeliveryStatus;
import com.bookgo.entity.DeliveryType;
import com.bookgo.entity.Payment;
import com.bookgo.entity.PricingConfig;
import com.bookgo.entity.SyncEvent;
import com.bookgo.exception.BusinessException;
import com.bookgo.mapper.DeliveryMapper;
import com.bookgo.repository.DeliveryRepository;
import com.bookgo.repository.PaymentRepository;
import com.bookgo.repository.PricingConfigRepository;
import com.bookgo.service.ICodeService;
import com.bookgo.service.IDeliveryService;
import com.bookgo.service.ISyncService;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionOperations;

/** The transactions are opened by hand, after the calls to the other services, so that none waits for the network. */
@Service
public class DeliveryServiceImpl implements IDeliveryService {

	private final DeliveryRepository deliveries;

	private final PaymentRepository payments;

	private final PricingConfigRepository pricing;

	private final ICodeService codes;

	private final ISyncService sync;

	private final DeliveryMapper mapper;

	private final UserClient users;

	private final BookClient books;

	private final TransactionOperations transaction;

	public DeliveryServiceImpl(DeliveryRepository deliveries, PaymentRepository payments,
			PricingConfigRepository pricing, ICodeService codes, ISyncService sync, DeliveryMapper mapper,
			UserClient users, BookClient books, TransactionOperations transaction) {
		this.deliveries = deliveries;
		this.payments = payments;
		this.pricing = pricing;
		this.codes = codes;
		this.sync = sync;
		this.mapper = mapper;
		this.users = users;
		this.books = books;
		this.transaction = transaction;
	}

	@Override
	public DeliveryDto create(UUID userId, UUID deliveryId, DeliveryRequest request) {
		this.users.getActiveUser(userId);
		Delivery existing = this.deliveries.findById(deliveryId).orElse(null);
		if (existing != null) {
			return repeat(userId, existing, request);
		}
		BigDecimal minimum = this.pricing.findById(PricingConfig.ID).orElseThrow().getMinimumPrice();
		if (request.proposedPrice().compareTo(minimum) < 0) {
			throw new BusinessException(HttpStatus.BAD_REQUEST, "PRICE_BELOW_MINIMUM",
					"Le prix doit être d'au moins %s MAD.".formatted(minimum.toPlainString().replace('.', ',')));
		}
		// From here the borrowing is linked to this id. If the rest fails, the same request continues the work.
		ReservedDeliveryDto borrowing = this.books.reserveDelivery(request.borrowingId(),
				new ReserveDeliveryRequest(deliveryId, request.type(), userId));
		Delivery delivery = new Delivery(deliveryId, request.borrowingId(), request.type(), borrowing.bookTitle(),
				new Participant(borrowing.ownerId(), borrowing.ownerName(), borrowing.ownerAddress()),
				new Participant(borrowing.borrowerId(), borrowing.borrowerName(), request.borrowerAddress()), minimum,
				request.proposedPrice().setScale(2, RoundingMode.UNNECESSARY));
		DeliveryDto created;
		try {
			created = this.transaction.execute((status) -> {
				this.deliveries.saveAndFlush(delivery);
				this.payments.save(new Payment(deliveryId, delivery.getProposedPrice()));
				this.sync.record(delivery, SyncEvent.DELIVERY_CREATED);
				return toDto(delivery);
			});
		}
		catch (DataIntegrityViolationException ex) { // The same request, twice at the same time.
			return repeat(userId, this.deliveries.findById(deliveryId).orElseThrow(DeliveryServiceImpl::alreadyExists),
					request);
		}
		this.sync.sendNow(deliveryId);
		return created;
	}

	/** The key belongs to one request: another content or another member is refused. */
	private DeliveryDto repeat(UUID userId, Delivery delivery, DeliveryRequest request) {
		boolean isSame = delivery.getPayerId().equals(userId)
				&& delivery.getBorrowingId().equals(request.borrowingId()) && delivery.getType() == request.type()
				&& delivery.getBorrowerAddress().equals(request.borrowerAddress())
				&& delivery.getProposedPrice().compareTo(request.proposedPrice()) == 0;
		if (!isSame) {
			throw alreadyExists();
		}
		return toDto(delivery);
	}

	@Override
	public PageDto<DeliverySummaryDto> search(UUID userId, DeliveryScope scope, Set<DeliveryStatus> statuses, int page,
			int size) {
		Set<DeliveryStatus> wanted = (statuses == null) ? EnumSet.allOf(DeliveryStatus.class) : statuses;
		PageRequest pageable = PageRequest.of(page, size);
		Page<Delivery> found = switch (scope) {
			case MEMBER -> this.deliveries.searchByParticipant(userId, wanted, pageable);
			case DRIVER -> {
				UUID driverId = this.users.findDriver(userId).orElseThrow(DeliveryServiceImpl::notApproved).driverId();
				yield this.deliveries.searchByDriver(driverId, wanted, pageable);
			}
		};
		return PageDto.of(found.map(this.mapper::toSummary));
	}

	@Override
	public PageDto<DeliveryDto> searchAll(UUID adminId, Set<DeliveryStatus> statuses, DeliveryType type, int page,
			int size) {
		this.users.getActiveUser(adminId);
		Set<DeliveryStatus> wanted = (statuses == null) ? EnumSet.allOf(DeliveryStatus.class) : statuses;
		Set<DeliveryType> types = (type == null) ? EnumSet.allOf(DeliveryType.class) : EnumSet.of(type);
		Page<Delivery> found = this.deliveries.searchAll(wanted, types, PageRequest.of(page, size));
		// One query for the payments of the whole page. The codes are never read here.
		Map<UUID, Payment> payments = this.payments
			.findByDeliveryIdIn(found.stream().map(Delivery::getId).toList())
			.stream()
			.collect(Collectors.toMap(Payment::getDeliveryId, (payment) -> payment));
		return PageDto.of(found
			.map((delivery) -> this.mapper.toDto(delivery, payments.get(delivery.getId()).getStatus())));
	}

	@Override
	public DeliveryView getDelivery(UUID userId, boolean isAdmin, boolean isDriver, UUID deliveryId) {
		Delivery delivery = find(deliveryId);
		if (isAdmin || delivery.hasParticipant(userId)) {
			return toDto(delivery);
		}
		if (!isDriver) {
			throw notFound();
		}
		DriverEligibilityDto driver = this.users.findDriver(userId).orElseThrow(DeliveryServiceImpl::notFound);
		if (driver.driverId().equals(delivery.getDriverId())) {
			return toDto(delivery);
		}
		boolean canAccept = delivery.getStatus() == DeliveryStatus.PENDING && driver.approved() && driver.available()
				&& driver.accountActive();
		if (!canAccept) {
			throw notFound();
		}
		return this.mapper.toSummary(delivery);
	}

	@Override
	public PageDto<DeliverySummaryDto> findAvailable(UUID userId, int page, int size) {
		requireAvailableDriver(userId);
		return PageDto
			.of(this.deliveries.findAvailable(userId, PageRequest.of(page, size)).map(this.mapper::toSummary));
	}

	@Override
	public DeliveryDto accept(UUID userId, UUID deliveryId) {
		InternalUserDto user = this.users.getActiveUser(userId);
		UUID driverId = requireAvailableDriver(userId).driverId();
		return this.transaction.execute((status) -> {
			if (find(deliveryId).hasParticipant(userId)) { // They would read one of the codes they must ask for.
				throw new AccessDeniedException("A participant cannot transport the book");
			}
			boolean isAssigned = this.deliveries.assign(deliveryId, driverId, user.displayName(), Instant.now()) == 1;
			Delivery delivery = find(deliveryId);
			if (isAssigned) {
				this.codes.createCodes(delivery);
			}
			else {
				requireAlreadyTheirs(driverId, delivery);
			}
			return toDto(delivery);
		});
	}

	/** The same driver can repeat the request, for example when the answer was lost. */
	private static void requireAlreadyTheirs(UUID driverId, Delivery delivery) {
		if (delivery.getStatus() == DeliveryStatus.CANCELLED) {
			throw conflict("INVALID_DELIVERY_STATE", "Cette mission a été annulée.");
		}
		if (!driverId.equals(delivery.getDriverId())) {
			throw conflict("DELIVERY_ALREADY_ASSIGNED", "Un autre livreur a déjà accepté cette mission.");
		}
		if (delivery.getStatus() != DeliveryStatus.ASSIGNED) {
			throw conflict("INVALID_DELIVERY_STATE", "Vous avez déjà commencé cette mission.");
		}
	}

	@Override
	public void refuse(UUID userId, UUID deliveryId) {
		requireAvailableDriver(userId);
		find(deliveryId);
	}

	@Override
	public DeliveryDto cancel(UUID userId, UUID deliveryId) {
		this.users.getActiveUser(userId);
		DeliveryDto cancelled = this.transaction.execute((status) -> {
			// A driver who accepts at the same time waits for this lock, or has already changed the status.
			Delivery delivery = this.deliveries.findForUpdate(deliveryId)
				.filter((found) -> found.hasParticipant(userId))
				.orElseThrow(DeliveryServiceImpl::notFound);
			if (!delivery.getPayerId().equals(userId)) {
				throw new AccessDeniedException("Only the borrower cancels a delivery");
			}
			if (delivery.getStatus() != DeliveryStatus.CANCELLED) {
				if (delivery.getStatus() != DeliveryStatus.PENDING) {
					throw conflict("INVALID_DELIVERY_STATE",
							"Un livreur a déjà accepté cette mission. Elle ne peut plus être annulée.");
				}
				delivery.cancel();
				this.sync.record(delivery, SyncEvent.DELIVERY_CANCELLED);
			}
			return toDto(delivery);
		});
		this.sync.sendNow(deliveryId);
		return cancelled;
	}

	private DriverEligibilityDto requireAvailableDriver(UUID userId) {
		DriverEligibilityDto driver = this.users.findDriver(userId)
			.filter(DriverEligibilityDto::approved)
			.orElseThrow(DeliveryServiceImpl::notApproved);
		if (!driver.accountActive()) {
			throw new BusinessException(HttpStatus.FORBIDDEN, "ACCOUNT_INACTIVE", "Ce compte est suspendu.");
		}
		if (!driver.available()) {
			throw conflict("DRIVER_UNAVAILABLE", "Vous êtes indisponible. Passez disponible pour voir les missions.");
		}
		return driver;
	}

	private DeliveryDto toDto(Delivery delivery) {
		return this.mapper.toDto(delivery, this.payments.findByDeliveryId(delivery.getId()).getStatus());
	}

	private Delivery find(UUID deliveryId) {
		return this.deliveries.findById(deliveryId).orElseThrow(DeliveryServiceImpl::notFound);
	}

	private static BusinessException notFound() {
		return new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "Cette livraison est introuvable.");
	}

	private static BusinessException notApproved() {
		return new BusinessException(HttpStatus.FORBIDDEN, "DRIVER_NOT_APPROVED",
				"Votre candidature de livreur n'est pas approuvée.");
	}

	private static BusinessException alreadyExists() {
		return conflict("DELIVERY_ALREADY_EXISTS", "Une autre livraison existe déjà pour cet emprunt.");
	}

	private static BusinessException conflict(String code, String message) {
		return new BusinessException(HttpStatus.CONFLICT, code, message);
	}

}
