package ru.devops.demo;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.web.bind.annotation.*;

import java.time.Instant;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class HelloController {
  private static final Logger log = LoggerFactory.getLogger(HelloController.class);

  @GetMapping("/ping")
  public Map<String, Object> ping(@RequestParam(defaultValue = "world") String name) {
    log.info("Ping received for name='{}' at {}", name, Instant.now());
    if ("warn".equalsIgnoreCase(name)) {
      log.warn("This is a WARN example for name='{}'", name);
    }
    if ("error".equalsIgnoreCase(name)) {
      log.error("This is an ERROR example for name='{}'", name);
    }
    return Map.of(
        "ok", true,
        "name", name,
        "ts", Instant.now().toString()
    );
  }
}
