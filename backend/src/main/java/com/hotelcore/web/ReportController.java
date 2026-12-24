package com.hotelcore.web;

import com.hotelcore.service.ReportService;
import java.time.LocalDate;
import java.util.Map;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Báo cáo dành cho Quản lý (Lễ tân bị chặn ở Permissions). */
@RestController
@RequestMapping({"/api/admin/reports", "/api/v1/admin/reports"})
public class ReportController {

    private final ReportService reports;

    public ReportController(ReportService reports) {
        this.reports = reports;
    }

    @GetMapping("/revenue")
    public Map<String, Object> revenue(@RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
                                       @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
                                       @RequestParam(required = false) Long hotelId,
                                       @RequestParam(defaultValue = "day") String groupBy) {
        return reports.revenue(from, to, hotelId, groupBy);
    }

    @GetMapping("/occupancy")
    public Map<String, Object> occupancy(@RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
                                         @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
                                         @RequestParam(required = false) Long hotelId) {
        return reports.occupancy(from, to, hotelId);
    }
}
