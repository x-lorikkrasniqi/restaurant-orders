package com.lorik.restaurant;

import java.util.List;
import java.util.Map;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;

/**
 * Minimal test page for RestaurantDB. All logic is in SQL (views and
 * stored procedures from db/03_logic.sql); this class only calls them.
 */
@Controller
public class HomeController {

    private final JdbcTemplate jdbc;

    public HomeController(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @GetMapping("/")
    public String index(Model model) {
        List<Map<String, Object>> menu = jdbc.queryForList("EXEC dbo.usp_MenuItem_GetAll");
        List<Map<String, Object>> openOrders = jdbc.queryForList("SELECT * FROM dbo.vw_OpenOrders ORDER BY OrderId");
        model.addAttribute("menu", menu);
        model.addAttribute("openOrders", openOrders);
        return "index";
    }
}
