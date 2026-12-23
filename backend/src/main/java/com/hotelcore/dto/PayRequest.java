package com.hotelcore.dto;

import java.math.BigDecimal;

public record PayRequest(BigDecimal amount, String method) {
}
