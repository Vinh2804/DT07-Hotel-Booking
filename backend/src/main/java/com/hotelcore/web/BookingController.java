package com.hotelcore.web;

import com.hotelcore.dto.BookingDto;
import com.hotelcore.dto.CancelRequest;
import com.hotelcore.dto.ChangeDatesRequest;
import com.hotelcore.dto.ChangeDatesResponse;
import com.hotelcore.dto.CreateBookingRequest;
import com.hotelcore.dto.PayRequest;
import com.hotelcore.exception.ApiException;
import com.hotelcore.security.Session;
import com.hotelcore.service.BookingService;
import com.hotelcore.service.IdempotencyService;
import com.hotelcore.service.QueryService;
import jakarta.validation.Valid;
import java.time.LocalDate;
import java.util.List;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping({"/api", "/api/v1"})
public class BookingController {

    private final BookingService bookingService;
    private final QueryService queryService;
    private final IdempotencyService idempotency;

    public BookingController(BookingService bookingService, QueryService queryService, IdempotencyService idempotency) {
        this.bookingService = bookingService;
        this.queryService = queryService;
        this.idempotency = idempotency;
    }

    // ---- khách hàng (và nhân viên đặt hộ) ----
    @PostMapping("/bookings")
    public ResponseEntity<BookingDto> create(@RequestAttribute("session") Session session,
                                             @RequestHeader(value = "Idempotency-Key", required = false) String idemKey,
                                             @Valid @RequestBody CreateBookingRequest request) {
        BookingDto dto = idempotency.execute(session.accountId(), "BOOKING_CREATE", idemKey, request, BookingDto.class,
                () -> bookingService.create(session, request));
        return ResponseEntity.status(HttpStatus.CREATED).body(dto);
    }

    /** Xem một phiếu: khách chỉ xem phiếu của mình (BR13). */
    @GetMapping("/bookings/{id}")
    public BookingDto one(@RequestAttribute("session") Session session, @PathVariable Long id) {
        BookingDto dto = queryService.booking(id);
        if (session.isCustomer() && !dto.customerId().equals(session.customerId())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "FORBIDDEN", "Bạn không có quyền với phiếu đặt này");
        }
        return dto;
    }

    /** Danh sách phiếu: khách chỉ thấy phiếu của mình; nhân viên lọc thêm theo guestId; cùng lọc status, from, to. */
    @GetMapping("/bookings")
    public List<BookingDto> list(@RequestAttribute("session") Session session,
                                 @RequestParam(required = false) Long guestId,
                                 @RequestParam(required = false) String status,
                                 @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
                                 @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
                                 @RequestParam(defaultValue = "100") int limit) {
        Long customerId = session.isCustomer() ? session.customerId() : guestId;
        return queryService.bookings(customerId, null, status, from, to, limit);
    }

    /** Đổi ngày đặt phòng (BR09). */
    @PatchMapping("/bookings/{id}/dates")
    public ChangeDatesResponse changeDates(@RequestAttribute("session") Session session, @PathVariable Long id,
                                           @Valid @RequestBody ChangeDatesRequest request) {
        return bookingService.changeDates(session, id, request);
    }

    /** Thanh toán (khách hoặc nhân viên); 201 và hỗ trợ Idempotency-Key (BR06). */
    @PostMapping("/bookings/{id}/payments")
    public ResponseEntity<BookingDto> payments(@RequestAttribute("session") Session session, @PathVariable Long id,
                                               @RequestHeader(value = "Idempotency-Key", required = false) String idemKey,
                                               @RequestBody(required = false) PayRequest request) {
        BookingDto dto = pay(session, id, idemKey, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(dto);
    }

    @GetMapping("/bookings/mine")
    public List<BookingDto> mine(@RequestAttribute("session") Session session) {
        return queryService.bookings(session.customerId(), null, 200);
    }

    @PostMapping("/bookings/{id}/cancel")
    public BookingDto cancel(@RequestAttribute("session") Session session, @PathVariable Long id,
                             @RequestBody(required = false) CancelRequest request) {
        return bookingService.cancel(session, id, request == null ? null : request.reason());
    }

    // ---- quản trị: danh sách và đổi trạng thái ----
    /** Phiếu đặt mới nhất (tối đa limit, mặc định 100); q tìm theo mã phiếu hoặc tên khách. */
    @GetMapping("/admin/bookings")
    public List<BookingDto> all(@RequestParam(required = false) String q,
                                @RequestParam(required = false) String status,
                                @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
                                @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
                                @RequestParam(defaultValue = "100") int limit) {
        return queryService.bookings(null, q, status, from, to, limit);
    }

    @PostMapping("/admin/bookings/{id}/confirm")
    public BookingDto confirm(@RequestAttribute("session") Session session, @PathVariable Long id) {
        return bookingService.confirm(session, id);
    }

    @PostMapping("/admin/bookings/{id}/check-in")
    public BookingDto checkIn(@RequestAttribute("session") Session session, @PathVariable Long id) {
        return bookingService.checkIn(session, id);
    }

    @PostMapping("/admin/bookings/{id}/check-out")
    public BookingDto checkOut(@RequestAttribute("session") Session session, @PathVariable Long id) {
        return bookingService.checkOut(session, id);
    }

    @PostMapping("/admin/bookings/{id}/pay")
    public BookingDto payAdmin(@RequestAttribute("session") Session session, @PathVariable Long id,
                               @RequestHeader(value = "Idempotency-Key", required = false) String idemKey,
                               @RequestBody(required = false) PayRequest request) {
        return pay(session, id, idemKey, request);
    }

    private BookingDto pay(Session session, Long id, String idemKey, PayRequest request) {
        PayRequest body = request == null ? new PayRequest(null, null) : request;
        // nội dung băm gồm cả mã phiếu để cùng khóa nhưng khác phiếu bị từ chối (422)
        return idempotency.execute(session.accountId(), "PAYMENT_CREATE", idemKey,
                new PayKey(id, String.valueOf(body.amount()), String.valueOf(body.method())), BookingDto.class,
                () -> bookingService.pay(session, id, body.amount(), body.method()));
    }

    private record PayKey(Long reservationId, String amount, String method) {
    }
}
