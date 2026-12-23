package com.hotelcore.web;

import com.hotelcore.dto.CustomerDto;
import com.hotelcore.dto.OverviewDto;
import com.hotelcore.service.QueryService;
import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping({"/api/admin", "/api/v1/admin"})
public class AdminController {

    private final QueryService queryService;

    public AdminController(QueryService queryService) {
        this.queryService = queryService;
    }

    @GetMapping("/overview")
    public OverviewDto overview() {
        return queryService.overview();
    }

    /** Khách hàng (che số CCCD); q tìm theo tên, email, CCCD hoặc mã KH; mặc định 100 dòng đầu. */
    @GetMapping("/customers")
    public List<CustomerDto> customers(@RequestParam(required = false) String q,
                                       @RequestParam(defaultValue = "100") int limit) {
        return queryService.customers(q, limit);
    }
}
