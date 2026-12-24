package com.hotelcore.web;

import com.hotelcore.security.Session;
import com.hotelcore.service.CatalogAdminService;
import java.util.List;
import java.util.Map;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Khách sạn, loại phòng, phòng, bảng giá, dịch vụ: Lễ tân chỉ xem (GET), chỉ Quản lý được POST/PUT (xem Permissions). */
@RestController
@RequestMapping({"/api/admin", "/api/v1/admin"})
public class CatalogAdminController {

    private final CatalogAdminService catalog;

    public CatalogAdminController(CatalogAdminService catalog) {
        this.catalog = catalog;
    }

    @GetMapping("/hotels")
    public List<Map<String, Object>> hotels() {
        return catalog.hotels();
    }

    @PostMapping("/hotels")
    public List<Map<String, Object>> createHotel(@RequestAttribute("session") Session s, @RequestBody Map<String, String> b) {
        return catalog.createHotel(s, b);
    }

    @PutMapping("/hotels/{id}")
    public List<Map<String, Object>> updateHotel(@RequestAttribute("session") Session s, @PathVariable Long id,
                                                 @RequestBody Map<String, String> b) {
        return catalog.updateHotel(s, id, b);
    }

    @GetMapping("/room-types")
    public List<Map<String, Object>> roomTypes(@RequestParam(required = false) Long hotelId) {
        return catalog.roomTypes(hotelId);
    }

    @PostMapping("/room-types")
    public List<Map<String, Object>> createRoomType(@RequestAttribute("session") Session s, @RequestBody Map<String, String> b) {
        return catalog.createRoomType(s, b);
    }

    @PutMapping("/room-types/{id}")
    public List<Map<String, Object>> updateRoomType(@RequestAttribute("session") Session s, @PathVariable Long id,
                                                    @RequestBody Map<String, String> b) {
        return catalog.updateRoomType(s, id, b);
    }

    @PostMapping("/rooms")
    public Map<String, Object> createRoom(@RequestAttribute("session") Session s, @RequestBody Map<String, String> b) {
        return catalog.createRoom(s, b);
    }

    @PutMapping("/rooms/{id}")
    public Map<String, Object> updateRoom(@RequestAttribute("session") Session s, @PathVariable Long id,
                                          @RequestBody Map<String, String> b) {
        return catalog.updateRoom(s, id, b);
    }

    @GetMapping("/rate-plans")
    public List<Map<String, Object>> ratePlans(@RequestParam(required = false) Long roomTypeId) {
        return catalog.ratePlans(roomTypeId);
    }

    @PostMapping("/rate-plans")
    public List<Map<String, Object>> createRatePlan(@RequestAttribute("session") Session s, @RequestBody Map<String, String> b) {
        return catalog.createRatePlan(s, b);
    }

    @PutMapping("/rate-plans/{id}")
    public List<Map<String, Object>> updateRatePlan(@RequestAttribute("session") Session s, @PathVariable Long id,
                                                    @RequestBody Map<String, String> b) {
        return catalog.updateRatePlan(s, id, b);
    }

    @GetMapping("/services")
    public List<Map<String, Object>> services(@RequestParam(required = false) Long hotelId) {
        return catalog.services(hotelId);
    }
}
