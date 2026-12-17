package com.bookgo.service;

import java.util.UUID;

import com.bookgo.dto.IncidentDto;
import com.bookgo.dto.IncidentRequest;
import com.bookgo.dto.PageDto;

public interface IIncidentService {

	/**
	 * For the two members, and for the driver of the given delivery, once a driver has accepted. The same open report
	 * sent twice gives one incident.
	 */
	IncidentDto report(UUID userId, boolean isDriver, IncidentRequest request);

	/** The reports of the user, the newest first. A null borrowingId means all of them. */
	PageDto<IncidentDto> search(UUID userId, UUID borrowingId, int page, int size);

}
