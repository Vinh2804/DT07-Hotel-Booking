package com.hotelcore.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Component;

/**
 * Dữ liệu mẫu (V2__demo_seed.sql) để mật khẩu là DEMO_PASSWORD_PLACEHOLDER.
 * Khi khởi động, đặt lại bằng BCrypt của mật khẩu demo (app.demo.password) cho các tài khoản đó.
 */
@Component
public class DemoPasswordSeeder implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(DemoPasswordSeeder.class);

    private final JdbcTemplate jdbc;
    private final BCryptPasswordEncoder encoder;
    private final String demoPassword;

    public DemoPasswordSeeder(JdbcTemplate jdbc, BCryptPasswordEncoder encoder,
                              @Value("${app.demo.password:Demo@123}") String demoPassword) {
        this.jdbc = jdbc;
        this.encoder = encoder;
        this.demoPassword = demoPassword;
    }

    @Override
    public void run(ApplicationArguments args) {
        String hash = encoder.encode(demoPassword);   // một hash dùng chung cho mọi tài khoản mẫu
        int updated = jdbc.update("UPDATE accounts SET password_hash = ? WHERE password_hash = 'DEMO_PASSWORD_PLACEHOLDER'", hash);
        if (updated > 0) {
            log.info("Đã đặt mật khẩu demo cho {} tài khoản mẫu", updated);
        }
    }
}
