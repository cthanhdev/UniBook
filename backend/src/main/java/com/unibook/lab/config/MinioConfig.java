package com.unibook.lab.config;

import io.minio.MinioClient;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Primary;

/**
 * Provides separate MinIO clients for internal bucket operations and public SigV4 presigning.
 */
@Configuration
public class MinioConfig {

    @Bean
    @Primary
    @Qualifier("internalMinioClient")
    public MinioClient internalMinioClient(MinioProperties props) {
        return MinioClient.builder()
                .endpoint(props.getInternalEndpoint())
                .region(props.getRegion())
                .credentials(props.getAccessKey(), props.getSecretKey())
                .build();
    }

    @Bean
    @Qualifier("publicMinioClient")
    public MinioClient publicMinioClient(MinioProperties props) {
        return MinioClient.builder()
                .endpoint(props.getPublicEndpoint())
                .region(props.getRegion())
                .credentials(props.getAccessKey(), props.getSecretKey())
                .build();
    }
}
