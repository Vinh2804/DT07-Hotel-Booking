package com.hotelcore.dto;

public record CustomerDto(Long customerId, String code, String fullName, String identity, String branch, String rooms) {
}
