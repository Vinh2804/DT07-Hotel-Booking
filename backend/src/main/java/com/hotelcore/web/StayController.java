package com.hotelcore.web;

import com.hotelcore.security.Session;
import com.hotelcore.service.StayService;
import java.util.Map;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Dịch vụ phát sinh và hóa đơn khi khách đang ở (Lễ tân và Quản lý). */
@RestController
@RequestMapping({"/api/admin/bookings", "/api/v1/admin/bookings"})
public class StayController {

    private final StayService stay;

    public StayController(StayService stay) {
        this.stay = stay;
    }

    @GetMapping("/{id}/bill")
    public Map<String, Object> bill(@PathVariable Long id) {
        return stay.bill(id);
    }

    @PostMapping("/{id}/services")
    public Map<String, Object> addService(@RequestAttribute("session") Session session, @PathVariable Long id,
                                          @RequestBody Map<String, Object> body) {
        Integer quantity = null;
        Object q = body.get("quantity");
        if (q instanceof Number n && n.doubleValue() == Math.rint(n.doubleValue())) {
            quantity = n.intValue();
        } else if (q instanceof String sq && sq.trim().matches("\\d{1,3}")) {
            quantity = Integer.valueOf(sq.trim());
        }
        return stay.addService(session, id, asLong(body.get("serviceId")), quantity,
                body.get("note") == null ? null : String.valueOf(body.get("note")), asLong(body.get("reservationRoomId")));
    }

    @DeleteMapping("/{id}/services/{usageId}")
    public Map<String, Object> removeService(@RequestAttribute("session") Session session, @PathVariable Long id,
                                             @PathVariable Long usageId) {
        return stay.removeService(session, id, usageId);
    }

    private static Long asLong(Object v) {
        if (v == null || String.valueOf(v).isBlank()) {
            return null;
        }
        if (v instanceof Number n) {
            return n.longValue();
        }
        try {
            return Long.valueOf(String.valueOf(v).trim());
        } catch (NumberFormatException e) {
            return null;
        }
    }
}
