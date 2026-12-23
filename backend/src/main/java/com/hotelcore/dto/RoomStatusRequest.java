package com.hotelcore.dto;

import jakarta.validation.constraints.NotBlank;

public record RoomStatusRequest(@NotBlank String status) {
}
