package com.hotelcore.dto;

import java.math.BigDecimal;

/** Kết quả đổi ngày: phiếu sau khi đổi, tổng tiền cũ và mới, chênh lệch (dương là phải trả thêm). */
public record ChangeDatesResponse(BookingDto booking, BigDecimal oldTotal, BigDecimal newTotal, BigDecimal priceDifference) {
}
