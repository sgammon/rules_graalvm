package base;

import org.junit.Assert;
import org.junit.Test;

public class BaseTest {
    @Test
    public void greeting() {
        Assert.assertEquals("production", Base.greeting());
    }
}
