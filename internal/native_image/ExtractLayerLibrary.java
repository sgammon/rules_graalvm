package build.bazel.rules_graalvm;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

public final class ExtractLayerLibrary {
    public static void main(String[] args) throws IOException {
        Path output = Path.of(args[1]);
        String name = output.getFileName().toString();
        try (ZipFile archive = new ZipFile(args[0])) {
            ZipEntry library = archive.getEntry(name);
            if (library == null || library.isDirectory()) {
                throw new IOException("Missing runtime library " + name + " in " + args[0]);
            }
            try (InputStream input = archive.getInputStream(library)) {
                Files.copy(input, output);
            }
        }
    }
}
