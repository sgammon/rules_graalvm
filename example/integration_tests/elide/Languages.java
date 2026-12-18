import org.graalvm.polyglot.Context;

public class Languages {
    public static void main(String[] args) {
        try (Context context = Context.newBuilder("js", "python").build()) {
            for (String language : new String[]{"js", "python"}) {
                if (context.eval(language, "6 * 7").asInt() != 42) {
                    throw new AssertionError(language);
                }
                System.out.println(language + " OK");
            }
        }
    }
}
