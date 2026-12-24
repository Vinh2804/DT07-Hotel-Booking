package com.hotelcore.dto;

public record LoginResponse(String token, String role, String fullName, Long customerId, Long employeeId, Long accountId) {
}
