package com.hotelcore.web;

import com.hotelcore.dto.HotelDto;
import com.hotelcore.dto.RoomTypeDto;
import com.hotelcore.service.QueryService;
import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping({"/api/catalog", "/api/v1/catalog"})
public class CatalogController {

    private final QueryService queryService;

    public CatalogController(QueryService queryService) {
        this.queryService = queryService;
    }

    @GetMapping("/hotels")
    public List<HotelDto> hotels() {
        return queryService.hotels();
    }

    @GetMapping("/room-types")
    public List<RoomTypeDto> roomTypes() {
        return queryService.roomTypes();
    }
}
