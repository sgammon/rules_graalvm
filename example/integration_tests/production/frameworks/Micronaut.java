import io.micronaut.context.ApplicationContext;
import java.util.Map;

public final class Micronaut {
    public static void main(String[] args) {
        try (var context = ApplicationContext.run(Map.of("name", "Micronaut"))) {
            System.out.println("Hello " + context.getRequiredProperty("name", String.class));
        }
    }
}
