package com.hotelcore.dto;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import java.time.LocalDate;

public record CreateBookingRequest(
        @NotNull Long roomId,
        @NotNull LocalDate checkin,
        @NotNull LocalDate checkout,
        @NotNull @Min(1) Integer guests,
        String specialRequest,
        Long customerId) {
}
