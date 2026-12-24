package com.hotelcore.dto;

import java.math.BigDecimal;

public record RoomTypeDto(String typeName, int capacity, BigDecimal price, String description) {
}
