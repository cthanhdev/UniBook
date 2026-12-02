package com.unibook;

import net.javacrumbs.shedlock.spring.annotation.EnableSchedulerLock;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * Entrypoint for the UniBook Modular Monolith API cluster.
 */
@SpringBootApplication
@EnableScheduling
@EnableSchedulerLock(defaultLockAtMostFor = "PT5M")
public class UniBookApplication {

    public static void main(String[] args) {
        SpringApplication.run(UniBookApplication.class, args);
    }
}
