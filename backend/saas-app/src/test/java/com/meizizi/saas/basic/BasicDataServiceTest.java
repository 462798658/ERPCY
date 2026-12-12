package com.meizizi.saas.basic;

import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.module.basic.dto.AreaSaveRequest;
import com.meizizi.saas.module.basic.dto.CategorySaveRequest;
import com.meizizi.saas.module.basic.dto.DishSaveRequest;
import com.meizizi.saas.module.basic.dto.TableSaveRequest;
import com.meizizi.saas.module.basic.entity.DishCategory;
import com.meizizi.saas.module.basic.entity.DishInfo;
import com.meizizi.saas.module.basic.entity.TblArea;
import com.meizizi.saas.module.basic.entity.TblTable;
import com.meizizi.saas.module.basic.service.DishCategoryService;
import com.meizizi.saas.module.basic.service.DishService;
import com.meizizi.saas.module.basic.service.TableAreaService;
import com.meizizi.saas.module.basic.service.TableService;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;

import java.math.BigDecimal;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;

/**
 * 基础资料域纵切测试：桌台区域/桌台、菜品分类/菜品 的写入、查询、关联校验与租户/门店作用域。
 */
@SpringBootTest
@ActiveProfiles("test")
class BasicDataServiceTest {

    private static final Long TENANT_ID = 1L;
    private static final Long STORE_ID = 101L;

    @Autowired
    private TableAreaService tableAreaService;

    @Autowired
    private TableService tableService;

    @Autowired
    private DishCategoryService dishCategoryService;

    @Autowired
    private DishService dishService;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @BeforeEach
    void setUp() {
        for (String table : List.of("tbl_table", "tbl_area", "dish_info", "dish_category")) {
            jdbcTemplate.update("DELETE FROM " + table);
        }
        TenantContext.set(new TenantContext.Holder(
                TENANT_ID, 1L, "tester", List.of("HQ_ADMIN"), List.of(STORE_ID),
                STORE_ID, false, "jti-basic"));
    }

    @AfterEach
    void tearDown() {
        TenantContext.clear();
    }

    @Test
    void tableAreaAndTableCrud() {
        TblArea area = tableAreaService.create(new AreaSaveRequest(
                "A01", "A区大厅", "1F", 1, 40, 1, 1, 1, ""));
        assertNotNull(area.getId());
        assertEquals(STORE_ID, area.getStoreId());
        assertEquals(1, tableAreaService.list(null, null).size());

        assertThrows(BizException.class, () -> tableAreaService.create(new AreaSaveRequest(
                "A01", "重复区域", "1F", 1, 10, 1, 2, 1, "")));

        TblTable table = tableService.create(new TableSaveRequest(
                area.getId(), "A01", "A区01号桌", 1, 4,
                BigDecimal.ZERO, BigDecimal.ZERO, 1, 1, ""));
        assertNotNull(table.getId());
        assertEquals(0, table.getTableStatus());
        assertEquals(1, tableService.list(null, area.getId(), null).size());

        assertThrows(BizException.class, () -> tableAreaService.delete(area.getId()));
        tableService.delete(table.getId());
        tableAreaService.delete(area.getId());
        assertEquals(0, tableAreaService.list(null, null).size());
    }

    @Test
    void dishCategoryAndDishCrud() {
        DishCategory category = dishCategoryService.create(new CategorySaveRequest(
                "RC", "热菜", 0L, 1, 1, 1, ""));
        assertNotNull(category.getId());
        assertEquals(1, category.getLevel());

        DishCategory child = dishCategoryService.create(new CategorySaveRequest(
                "RC01", "川菜", category.getId(), 2, 1, 1, ""));
        assertEquals(2, child.getLevel());

        DishInfo dish = dishService.create(new DishSaveRequest(
                "D001", "宫保鸡丁", category.getId(), 0L,
                new BigDecimal("38.00"), new BigDecimal("35.00"), new BigDecimal("15.00"),
                "", "", 1, 0, 1, 1, 1, ""));
        assertNotNull(dish.getId());
        assertEquals(1, dishService.list(null, category.getId(), null).size());

        assertThrows(BizException.class, () -> dishCategoryService.delete(category.getId()));

        dishService.delete(dish.getId());
        dishCategoryService.delete(child.getId());
        dishCategoryService.delete(category.getId());
        assertEquals(0, dishCategoryService.list(null, null).size());
    }
}
