package com.fareshare;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.TestPropertySource;

@SpringBootTest
@ActiveProfiles("local")
@TestPropertySource(properties = "spring.datasource.url=jdbc:h2:mem:fareshare_context_test;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE")
class FareShareApplicationTests {
    @Test
    void contextLoads() {}
}
