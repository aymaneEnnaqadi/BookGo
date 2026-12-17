package com.bookgo.dto;

/** A delivery, complete or not according to who reads it. */
public sealed interface DeliveryView permits DeliveryDto, DeliverySummaryDto {

}
