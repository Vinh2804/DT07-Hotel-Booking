package com.hotelcore.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

public record BookingDto(Long reservationId, String code, Long customerId, String customerName, Long hotelId, String hotelName,
                         String rooms, LocalDate checkin, LocalDate checkout, BigDecimal total, BigDecimal payable,
                         BigDecimal paid, String status, String paymentStatus) {
}
