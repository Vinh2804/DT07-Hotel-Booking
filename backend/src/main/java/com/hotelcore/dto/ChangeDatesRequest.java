package com.hotelcore.dto;

import jakarta.validation.constraints.NotNull;
import java.time.LocalDate;

/** Đổi ngày đặt phòng; reservationRoomId để trống nghĩa là đổi tất cả các phòng đang hiệu lực của phiếu. */
public record ChangeDatesRequest(@NotNull LocalDate newCheckin, @NotNull LocalDate newCheckout, Long reservationRoomId) {
}
