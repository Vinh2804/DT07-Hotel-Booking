package com.hotelcore.dto;

import java.math.BigDecimal;
import java.util.List;

public record OverviewDto(long totalRooms, long freeRooms, long pendingBookings, BigDecimal revenue,
                          List<BranchStat> branches, List<BookingDto> recent) {
}
