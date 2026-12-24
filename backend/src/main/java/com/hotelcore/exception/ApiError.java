package com.hotelcore.exception;

import java.time.LocalDateTime;

public record ApiError(String code, String message, LocalDateTime timestamp) {
}
