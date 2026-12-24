package com.hotelcore.dto;

import java.math.BigDecimal;

public record RoomDto(Long roomId, String code, Long hotelId, String hotelName, String roomNumber, Integer floor,
                      String typeName, int capacity, BigDecimal price, String status) {
}
