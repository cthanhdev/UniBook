package com.unibook.lab;

import com.unibook.lab.config.MinioProperties;
import com.unibook.lab.security.JwtProperties;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
@EnableConfigurationProperties({MinioProperties.class, JwtProperties.class})
public class UniBookLabApplication {

    public static void main(String[] args) {
        SpringApplication.run(UniBookLabApplication.class, args);
    }
}
