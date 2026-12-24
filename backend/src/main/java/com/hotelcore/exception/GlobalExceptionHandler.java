package com.hotelcore.exception;

import java.time.LocalDateTime;
import java.util.stream.Collectors;
import org.springframework.dao.DataAccessException;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;

@RestControllerAdvice
public class GlobalExceptionHandler {

    @ExceptionHandler(ApiException.class)
    public ResponseEntity<ApiError> handleApi(ApiException ex) {
        return build(ex.getStatus(), ex.getCode(), ex.getMessage());
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ApiError> handleValidation(MethodArgumentNotValidException ex) {
        String message = ex.getBindingResult().getFieldErrors().stream()
                .map(f -> f.getField() + ": " + f.getDefaultMessage())
                .collect(Collectors.joining("; "));
        return build(HttpStatus.BAD_REQUEST, "VALIDATION_ERROR", message);
    }

    @ExceptionHandler({HttpMessageNotReadableException.class,
            MethodArgumentTypeMismatchException.class,
            MissingServletRequestParameterException.class})
    public ResponseEntity<ApiError> handleBadRequest(Exception ex) {
        return build(HttpStatus.BAD_REQUEST, "BAD_REQUEST", "Dữ liệu gửi lên không hợp lệ hoặc thiếu tham số");
    }

    /** CSDL từ chối vì vi phạm ràng buộc (Exclusion Constraint chống đặt trùng, UNIQUE, CHECK, trigger...). */
    @ExceptionHandler(DataIntegrityViolationException.class)
    public ResponseEntity<ApiError> handleIntegrity(DataIntegrityViolationException ex) {
        String detail = String.valueOf(ex.getMostSpecificCause().getMessage());
        if (detail.contains("excl_rate_plans_overlap")) {
            return build(HttpStatus.CONFLICT, "RATE_PLAN_OVERLAP", "Khoảng ngày của bảng giá trùng với bảng giá khác của cùng loại phòng");
        }
        if (detail.contains("uq_services_name")) {
            return build(HttpStatus.CONFLICT, "DUPLICATE_SERVICE", "Tên dịch vụ đã có trong khách sạn này");
        }
        if (detail.contains("hotels_hotel_code_key")) {
            return build(HttpStatus.CONFLICT, "DUPLICATE_HOTEL_CODE", "Mã khách sạn đã tồn tại");
        }
        if (detail.contains("uq_room_types_name")) {
            return build(HttpStatus.CONFLICT, "DUPLICATE_ROOM_TYPE", "Tên loại phòng đã có trong khách sạn này");
        }
        if (detail.contains("uq_rooms_number")) {
            return build(HttpStatus.CONFLICT, "DUPLICATE_ROOM_NUMBER", "Số phòng đã có trong khách sạn này");
        }
        if (detail.contains("exclusion constraint")) {
            return build(HttpStatus.CONFLICT, "ROOM_ALREADY_BOOKED", "Phòng đã được đặt trong khoảng ngày này");
        }
        return build(HttpStatus.CONFLICT, "DATA_CONFLICT", "Dữ liệu vi phạm ràng buộc của cơ sở dữ liệu");
    }

    /** Lỗi từ trigger hoặc SQL khác của PostgreSQL (ví dụ RAISE EXCEPTION). */
    @ExceptionHandler(DataAccessException.class)
    public ResponseEntity<ApiError> handleDataAccess(DataAccessException ex) {
        return build(HttpStatus.BAD_REQUEST, "DB_ERROR", String.valueOf(ex.getMostSpecificCause().getMessage()));
    }

    private ResponseEntity<ApiError> build(HttpStatus status, String code, String message) {
        return ResponseEntity.status(status).body(new ApiError(code, message, LocalDateTime.now()));
    }
}
