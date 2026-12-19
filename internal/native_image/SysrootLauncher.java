package build.bazel.rules_graalvm;

import java.io.File;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.stream.Stream;

/**
 * Runs {@code native-image} with the C toolchain's sysroot made absolute.
 *
 * <p>A hermetic C toolchain (for example toolchains_llvm with a fetched sysroot) carries its libc and headers
 * in a sysroot, which its own compile and link actions pass as a flag relative to the execution root.
 * {@code native-image} invokes the C compiler itself, from its own temporary directory, so the sysroot must be
 * passed as an absolute path; this launcher resolves it against the action's working directory, without a
 * shell.
 *
 * <p>For the same reason it also makes absolute, at execution, so that client paths stay out of action keys:
 *
 * <ul>
 *   <li>the relative entries of {@code PATH}, which {@code native-image} passes on with {@code -EPATH}: it runs
 *       tools such as {@code objcopy} (which splits debug information) by name from another directory;
 *   <li>the include directories of {@code cc_deps} in {@code RULES_GRAALVM_INCLUDES} (separated by the path
 *       separator), passed to the C compiler of its C queries;
 *   <li>the scratch directory in {@code RULES_GRAALVM_TMPDIR}, created before the build and removed after it,
 *       which replaces the builder's {@code java.io.tmpdir} and Native Image's temporary directory;
 *   <li>the parent in {@code RULES_GRAALVM_SCRATCH_PARENT} ({@code isolated_build}), under which it creates a
 *       private home, temporary and cache directory for the build and removes it after.
 * </ul>
 *
 * <pre>sysroot_launcher &lt;native-image&gt; &lt;sysroot&gt; &lt;native-image arguments...&gt;</pre>
 */
public final class SysrootLauncher {

    private SysrootLauncher() {}

    public static void main(String[] args) throws Exception {
        if (args.length < 2) {
            throw new IllegalArgumentException("usage: sysroot_launcher <native-image> <sysroot> <arguments...>");
        }
        List<String> command = new ArrayList<>();
        command.add(Path.of(args[0]).toAbsolutePath().toString());
        command.addAll(List.of(args).subList(2, args.length));
        if (!args[1].isEmpty()) {
            command.add("-H:CCompilerOption=--sysroot=" + Path.of(args[1]).toAbsolutePath());
        }
        String llvm = System.getenv("RULES_GRAALVM_LLVM_BIN");
        if (llvm != null) {
            command.add("-J-Dllvm.bin.dir=" + Path.of(llvm).toAbsolutePath());
        }
        List<String> experimental = new ArrayList<>();
        String includes = System.getenv("RULES_GRAALVM_INCLUDES");
        if (includes != null && !includes.isEmpty()) {
            for (String directory : includes.split(File.pathSeparator)) {
                experimental.add("-H:CCompilerOption=-I" + Path.of(directory).toAbsolutePath());
            }
        }
        Path scratch = null;
        String tmpdir = System.getenv("RULES_GRAALVM_TMPDIR");
        if (tmpdir != null && !tmpdir.isEmpty()) {
            scratch = Path.of(tmpdir).toAbsolutePath();
            Files.createDirectories(scratch);
            command.add("-J-Djava.io.tmpdir=" + scratch);
            experimental.add("-H:TempDirectory=" + scratch);
        }
        if (!experimental.isEmpty()) {
            command.add("-H:+UnlockExperimentalVMOptions");
            command.addAll(experimental);
            command.add("-H:-UnlockExperimentalVMOptions");
        }
        ProcessBuilder builder = new ProcessBuilder(command);
        String path = absolutePath(System.getenv("PATH"));
        String cosmo = System.getenv("RULES_GRAALVM_COSMO_BIN");
        if (cosmo != null) {
            path = Path.of(cosmo).toAbsolutePath() + File.pathSeparator + path;
        }
        if (!path.isEmpty()) {
            builder.environment().put("PATH", path);
            command.removeIf(arg -> arg.startsWith("-EPATH="));
            command.add("-EPATH=" + path);
        }
        Path isolated = null;
        String parent = builder.environment().remove("RULES_GRAALVM_SCRATCH_PARENT");
        if (parent != null) {
            // An action-private sibling of the output works on workers with a read-only HOME.
            isolated = Files.createTempDirectory(Path.of(parent).toAbsolutePath(), ".graalvm-");
            builder.environment().put("HOME", isolated.toString());
            builder.environment().put("TMPDIR", isolated.toString());
            builder.environment().put("XDG_CACHE_HOME", isolated.toString());
            if (scratch == null) {
                command.add("-J-Djava.io.tmpdir=" + isolated);
            }
            command.add("-J-Duser.home=" + isolated);
            command.add("-J-Dpolyglot.engine.userResourceCache=" + isolated.resolve("polyglot"));
        }
        int status;
        try {
            status = builder.inheritIO().start().waitFor();
        } finally {
            if (scratch != null) {
                delete(scratch);
            }
            if (isolated != null) {
                delete(isolated);
            }
        }
        System.exit(status);
    }

    private static String absolutePath(String path) {
        if (path == null || path.isEmpty()) {
            return "";
        }
        List<String> entries = new ArrayList<>();
        for (String entry : path.split(File.pathSeparator)) {
            entries.add(entry.isEmpty() ? entry : Path.of(entry).toAbsolutePath().toString());
        }
        return String.join(File.pathSeparator, entries);
    }

    private static void delete(Path root) throws IOException {
        if (!Files.exists(root)) {
            return;
        }
        try (Stream<Path> paths = Files.walk(root)) {
            for (Path path : paths.sorted(Comparator.reverseOrder()).toArray(Path[]::new)) {
                Files.deleteIfExists(path);
            }
        }
    }
}
