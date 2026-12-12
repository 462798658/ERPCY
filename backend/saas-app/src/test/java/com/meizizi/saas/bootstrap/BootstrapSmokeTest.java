package com.meizizi.saas.bootstrap;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.test.context.ActiveProfiles;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 全链路冒烟：H2 独立库 + 演示数据初始化 → 登录 → 携带租户令牌访问基础资料接口。
 */
@SpringBootTest(
        webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
        properties = {
                "spring.datasource.url=jdbc:h2:mem:saas_smoke;MODE=MySQL;DB_CLOSE_DELAY=-1;DATABASE_TO_LOWER=TRUE",
                "saas.bootstrap.enabled=true"
        })
@ActiveProfiles("test")
class BootstrapSmokeTest {

    @Autowired
    private TestRestTemplate restTemplate;

    @Autowired
    private ObjectMapper objectMapper;

    @Test
    void loginAndReadSeededBasicData() throws Exception {
        HttpHeaders loginHeaders = new HttpHeaders();
        loginHeaders.setContentType(MediaType.APPLICATION_JSON);
        String loginBody = """
                {"tenantCode":"demo","username":"admin","password":"admin123"}
                """;
        ResponseEntity<String> login = restTemplate.postForEntity(
                "/api/v1/auth/login", new HttpEntity<>(loginBody, loginHeaders), String.class);
        assertEquals(200, login.getStatusCode().value());

        JsonNode loginJson = objectMapper.readTree(login.getBody());
        String token = loginJson.path("data").path("token").asText();
        assertTrue(!token.isBlank());
        assertEquals(2, loginJson.path("data").path("stores").size());

        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(token);
        headers.set("X-Store-Id", "100301");

        ResponseEntity<String> areas = restTemplate.exchange(
                "/api/v1/basic/table-areas", HttpMethod.GET, new HttpEntity<>(headers), String.class);
        assertEquals(200, areas.getStatusCode().value());
        JsonNode areaJson = objectMapper.readTree(areas.getBody());
        assertEquals(2, areaJson.path("data").size());

        ResponseEntity<String> dishes = restTemplate.exchange(
                "/api/v1/basic/dishes", HttpMethod.GET, new HttpEntity<>(headers), String.class);
        JsonNode dishJson = objectMapper.readTree(dishes.getBody());
        assertEquals(4, dishJson.path("data").size());

        ResponseEntity<String> tables = restTemplate.exchange(
                "/api/v1/basic/tables", HttpMethod.GET, new HttpEntity<>(headers), String.class);
        JsonNode tableJson = objectMapper.readTree(tables.getBody());
        assertEquals(3, tableJson.path("data").size());
    }
}
