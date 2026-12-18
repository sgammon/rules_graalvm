package build.bazel.rules_graalvm;

import java.nio.file.Files;
import java.nio.file.Path;

/** Embed build statistics in an offline viewer without interpreting build data as markup. */
public final class BuildReport {
    private BuildReport() {}

    public static void main(String[] args) throws Exception {
        String template = Files.readString(Path.of(args[0]));
        String json = Files.readString(Path.of(args[1]));
        String escaped = json.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;");
        Files.writeString(Path.of(args[2]), template.replace("{{statistics}}", escaped));
    }
}
