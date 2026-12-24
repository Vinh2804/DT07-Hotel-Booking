package com.hotelcore.service;

import com.hotelcore.exception.ApiException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/** Tính giá mỗi đêm: có bảng giá (rate_plans) hiệu lực thì dùng, không thì dùng giá cơ bản của loại phòng. */
@Service
public class PricingService {

    private record Plan(BigDecimal price, LocalDate from, LocalDate to) {
    }

    private final JdbcTemplate jdbc;

    public PricingService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    /** Giá trung bình mỗi đêm (bảng reservation_rooms chỉ lưu một nightly_price cho mỗi dòng phòng, BR25). */
    public BigDecimal averageNightly(Long roomTypeId, BigDecimal basePrice, LocalDate checkin, LocalDate checkout) {
        int nights = (int) ChronoUnit.DAYS.between(checkin, checkout);
        if (nights < 1) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_DATES", "Khoảng lưu trú phải từ 1 đêm trở lên");
        }
        List<Plan> plans = new ArrayList<>(jdbc.query(Sql.RATE_PLANS, (rs, i) -> new Plan(rs.getBigDecimal("price"),
                rs.getObject("valid_from", LocalDate.class), rs.getObject("valid_to", LocalDate.class)),
                roomTypeId, checkout.minusDays(1), checkin));
        BigDecimal total = BigDecimal.ZERO;
        for (LocalDate night = checkin; night.isBefore(checkout); night = night.plusDays(1)) {
            BigDecimal price = basePrice;
            for (Plan p : plans) {
                if (!night.isBefore(p.from()) && !night.isAfter(p.to())) {
                    price = p.price();
                    break;
                }
            }
            total = total.add(price);
        }
        return total.divide(BigDecimal.valueOf(nights), 0, RoundingMode.HALF_UP);
    }
}
