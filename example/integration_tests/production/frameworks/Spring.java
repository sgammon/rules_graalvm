import org.springframework.boot.DefaultApplicationArguments;

public final class Spring {
    public static void main(String[] args) {
        var options = new DefaultApplicationArguments("--message=Spring");
        System.out.println("Hello " + options.getOptionValues("message").get(0));
    }
}
