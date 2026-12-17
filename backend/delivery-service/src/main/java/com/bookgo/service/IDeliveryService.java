package com.bookgo.service;

import java.util.Set;
import java.util.UUID;

import com.bookgo.dto.DeliveryDto;
import com.bookgo.dto.DeliveryRequest;
import com.bookgo.dto.DeliverySummaryDto;
import com.bookgo.dto.DeliveryView;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.DeliveryScope;
import com.bookgo.entity.DeliveryStatus;
import com.bookgo.entity.DeliveryType;

public interface IDeliveryService {

	/** The delivery takes the id chosen by the client, so the same request sent twice gives one delivery. */
	DeliveryDto create(UUID userId, UUID deliveryId, DeliveryRequest request);

	/** The deliveries of the user, the newest first. A null status means all of them. */
	PageDto<DeliverySummaryDto> search(UUID userId, DeliveryScope scope, Set<DeliveryStatus> statuses, int page,
			int size);

	/** Complete for its participants, its driver and an administrator, and a summary for a driver who can accept it. */
	/** Every delivery, the newest first, for an administrator. Null filters match everything. */
	PageDto<DeliveryDto> searchAll(UUID adminId, Set<DeliveryStatus> statuses, DeliveryType type, int page, int size);

	DeliveryView getDelivery(UUID userId, boolean isAdmin, boolean isDriver, UUID deliveryId);

	PageDto<DeliverySummaryDto> findAvailable(UUID userId, int page, int size);

	/** Only one driver can succeed. */
	DeliveryDto accept(UUID userId, UUID deliveryId);

	/** Changes nothing: the delivery stays available to the other drivers. */
	void refuse(UUID userId, UUID deliveryId);

	/** For the borrower, before a driver accepts. Their borrowing can then have another delivery, or be cancelled. */
	DeliveryDto cancel(UUID userId, UUID deliveryId);

}
