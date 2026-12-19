package build.bazel.rules_graalvm;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/**
 * Runs {@code native-image} with the C toolchain's sysroot made absolute.
 *
 * <p>A hermetic C toolchain (for example toolchains_llvm with a fetched sysroot) carries its libc and headers
 * in a sysroot, which its own compile and link actions pass as a flag relative to the execution root.
 * {@code native-image} invokes the C compiler itself, from its own temporary directory, so the sysroot must be
 * passed as an absolute path; this launcher resolves it against the action's working directory, without a
 * shell.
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
        ProcessBuilder builder = new ProcessBuilder(command);
        String cosmo = System.getenv("RULES_GRAALVM_COSMO_BIN");
        if (cosmo != null) {
            String path = Path.of(cosmo).toAbsolutePath() + ":" + System.getenv("PATH");
            builder.environment().put("PATH", path);
            command.removeIf(arg -> arg.startsWith("-EPATH="));
            command.add("-EPATH=" + path);
        }
        String parent = builder.environment().remove("RULES_GRAALVM_SCRATCH_PARENT");
        if (parent == null) {
            System.exit(builder.inheritIO().start().waitFor());
            return;
        }
        // An action-private sibling of the output works on workers with a read-only HOME.
        Path scratch = Files.createTempDirectory(Path.of(parent).toAbsolutePath(), ".graalvm-");
        int status;
        try {
            builder.environment().put("HOME", scratch.toString());
            builder.environment().put("TMPDIR", scratch.toString());
            builder.environment().put("XDG_CACHE_HOME", scratch.toString());
            command.add("-J-Djava.io.tmpdir=" + scratch);
            command.add("-J-Duser.home=" + scratch);
            command.add("-J-Dpolyglot.engine.userResourceCache=" + scratch.resolve("polyglot"));
            status = builder.inheritIO().start().waitFor();
        } finally {
            removeScratch(scratch);
        }
        System.exit(status);
    }

    private static void removeScratch(Path scratch) throws IOException {
        try (var paths = Files.walk(scratch)) {
            for (Path path : paths.sorted(Comparator.reverseOrder()).toArray(Path[]::new)) {
                Files.deleteIfExists(path);
            }
        }
    }
}
