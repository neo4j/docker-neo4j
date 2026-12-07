package com.neo4j.docker.utils;

import java.time.Duration;
import java.util.function.Consumer;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.containers.output.OutputFrame;

/**
 * Collects a container's output while it starts, for tests that assert on the logs of a container that is
 * expected to fail or exit during startup.
 *
 * <p>With Testcontainers 2.x, {@code container.getLogs()} returns an empty string after a failed start
 * (https://github.com/testcontainers/testcontainers-java/issues/11215), while log consumers still receive the
 * output. Attach this before {@code start()} and read it instead of {@code getLogs()}.
 */
public class LogCapture implements Consumer<OutputFrame> {
    private static final Duration SETTLE_TIME = Duration.ofMillis(300);
    private static final Duration MAX_WAIT = Duration.ofSeconds(5);

    private final StringBuilder stdout = new StringBuilder();
    private final StringBuilder stderr = new StringBuilder();
    private long lastFrameAt = System.nanoTime();

    /** Attaches a new capture to the container. Call before the container is started. */
    public static LogCapture attachTo(GenericContainer<?> container) {
        LogCapture capture = new LogCapture();
        container.withLogConsumer(capture);
        return capture;
    }

    @Override
    public synchronized void accept(OutputFrame frame) {
        lastFrameAt = System.nanoTime();
        switch (frame.getType()) {
            case STDOUT -> stdout.append(frame.getUtf8String());
            case STDERR -> stderr.append(frame.getUtf8String());
            default -> {}
        }
    }

    /** Everything written to stdout and stderr, like {@code container.getLogs()} used to return. */
    public String logs() {
        awaitQuiet();
        synchronized (this) {
            return stdout.toString() + stderr;
        }
    }

    /** Like {@code container.getLogs(OutputType.STDOUT)}. */
    public String stdout() {
        awaitQuiet();
        synchronized (this) {
            return stdout.toString();
        }
    }

    /** Like {@code container.getLogs(OutputType.STDERR)}. */
    public String stderr() {
        awaitQuiet();
        synchronized (this) {
            return stderr.toString();
        }
    }

    /** The consumer runs on its own thread, so give the last frames a moment to arrive after the container exits. */
    private void awaitQuiet() {
        long deadline = System.nanoTime() + MAX_WAIT.toNanos();
        while (System.nanoTime() < deadline) {
            long quietFor;
            synchronized (this) {
                quietFor = System.nanoTime() - lastFrameAt;
            }
            if (quietFor >= SETTLE_TIME.toNanos()) {
                return;
            }
            try {
                Thread.sleep(50);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                return;
            }
        }
    }
}
