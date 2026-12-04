package com.lorik.restaurant;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.DataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

/**
 * Minimal test page for RestaurantDB. All logic is in SQL (views, stored
 * procedures and report queries from db/03_logic.sql); this class only calls them.
 */
@Controller
public class HomeController {

    private final JdbcTemplate jdbc;
    private final Path logicSql;

    public HomeController(JdbcTemplate jdbc,
                          @Value("${app.logic-sql:db/03_logic.sql}") String logicSql) {
        this.jdbc = jdbc;
        this.logicSql = Path.of(logicSql);
    }

    @GetMapping("/")
    public String index(Model model) {
        model.addAttribute("menu", jdbc.queryForList("EXEC dbo.usp_MenuItem_GetAll"));
        model.addAttribute("openOrders", jdbc.queryForList("SELECT * FROM dbo.vw_OpenOrders ORDER BY OrderId"));
        return "index";
    }

    @PostMapping("/pay")
    public String pay(@RequestParam int orderId, @RequestParam String method, RedirectAttributes redirect) {
        try {
            Map<String, Object> result = jdbc.queryForMap("EXEC dbo.usp_PayOrder @OrderId = ?, @Method = ?", orderId, method);
            redirect.addFlashAttribute("success", "Order " + result.get("OrderId") + " paid: "
                    + result.get("Amount") + " EUR by " + result.get("Method") + ".");
        } catch (DataAccessException e) {
            // Show the message from SQL Server, e.g. "Order is already paid"
            redirect.addFlashAttribute("error", e.getMostSpecificCause().getMessage());
        }
        return "redirect:/";
    }

    /** Runs the 5 report queries exactly as they are written in db/03_logic.sql. */
    @GetMapping("/reports")
    public String reports(Model model) throws IOException {
        Map<String, List<Map<String, Object>>> reports = new LinkedHashMap<>();
        for (String[] report : readReports()) {
            reports.put(report[0], jdbc.queryForList(report[1]));
        }
        model.addAttribute("reports", reports);
        return "reports";
    }

    /** Returns {title, sql} for each batch between the REPORTS and EXEC CALLS headers. */
    private List<String[]> readReports() throws IOException {
        String script = Files.readString(logicSql, StandardCharsets.UTF_8);
        int start = script.indexOf("   REPORTS");
        int end = script.indexOf("   EXEC CALLS");
        if (start < 0 || end < start) {
            throw new IllegalStateException("REPORTS / EXEC CALLS section not found in " + logicSql);
        }
        String section = script.substring(script.indexOf("*/", start) + 2, script.lastIndexOf("/*", end));

        List<String[]> reports = new ArrayList<>();
        for (String batch : section.split("(?m)^\\s*GO\\s*$")) {
            if (batch.isBlank()) continue;
            String label = "", question = "";
            for (String line : batch.lines().toList()) {
                String t = line.strip();
                if (t.startsWith("-- REPORT")) label = t.substring(3);
                if (t.startsWith("-- Question:")) question = t.substring("-- Question:".length()).strip();
            }
            reports.add(new String[] {label + " – " + question, batch.strip()});
        }
        return reports;
    }
}
