import base.Base;
import java.nio.file.Files;
import java.nio.file.Path;
import org.jacoco.agent.rt.RT;

public final class Coverage {
    public static void main(String[] args) throws Exception {
        System.setProperty("jacoco-agent.output", "none");
        if (!"production".equals(Base.greeting())) {
            throw new AssertionError();
        }
        byte[] data = RT.getAgent().getExecutionData(false);
        Files.write(Path.of(System.getenv("TEST_UNDECLARED_OUTPUTS_DIR"), "native.exec"), data);
    }
}
