package com.hotelcore.web;

import com.hotelcore.dto.RoomDto;
import com.hotelcore.dto.RoomStatusRequest;
import com.hotelcore.security.Session;
import com.hotelcore.service.BookingService;
import com.hotelcore.service.QueryService;
import jakarta.validation.Valid;
import java.time.LocalDate;
import java.util.List;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping({"/api", "/api/v1"})
public class RoomController {

    private final QueryService queryService;
    private final BookingService bookingService;

    public RoomController(QueryService queryService, BookingService bookingService) {
        this.queryService = queryService;
        this.bookingService = bookingService;
    }

    /** Tìm phòng trống trong khoảng [checkin, checkout). */
    @GetMapping("/rooms/available")
    public List<RoomDto> available(
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate checkin,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate checkout,
            @RequestParam(defaultValue = "1") int guests,
            @RequestParam(required = false) Long hotelId,
            @RequestParam(required = false) String type) {
        return queryService.availableRooms(checkin, checkout, guests, hotelId, type);
    }

    /** Đường dẫn theo đặc tả: GET /api/v1/hotels/{hotelId}/availability?checkIn=&checkOut=&guests=. */
    @GetMapping("/hotels/{hotelId}/availability")
    public List<RoomDto> availability(
            @PathVariable Long hotelId,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate checkIn,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate checkOut,
            @RequestParam(defaultValue = "1") int guests,
            @RequestParam(required = false) String type) {
        return queryService.availableRooms(checkIn, checkOut, guests, hotelId, type);
    }

    @GetMapping("/admin/rooms")
    public List<RoomDto> rooms() {
        return queryService.rooms();
    }

    @PostMapping("/admin/rooms/{id}/status")
    public List<RoomDto> setStatus(@RequestAttribute("session") Session session, @PathVariable Long id,
                                   @Valid @RequestBody RoomStatusRequest request) {
        bookingService.setRoomStatus(session, id, request.status());
        return queryService.rooms();
    }
}
