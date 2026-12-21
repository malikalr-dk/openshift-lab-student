package lab;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.web.bind.annotation.*;

@SpringBootApplication
@RestController
public class SaldoApp {
  public static void main(String[] args) {
    SpringApplication.run(SaldoApp.class, args);
  }

  @GetMapping("/health")
  public String health() {
    String color = System.getenv().getOrDefault("COLOR", "blue");
    String key = System.getenv("TESTKEY");
    return "UP-" + color + "-" + (key != null && !key.isBlank());
  }

  @GetMapping("/saldo")
  public String saldo() {
    System.out.println("GET /saldo");
    return "150000";
  }
}
