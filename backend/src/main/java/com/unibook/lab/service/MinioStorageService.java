package com.unibook.lab.service;

import com.unibook.lab.config.MinioProperties;
import io.minio.BucketExistsArgs;
import io.minio.MakeBucketArgs;
import io.minio.MinioClient;
import io.minio.SetBucketPolicyArgs;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Service;

/**
 * Bootstraps public and private MinIO buckets and checks storage readiness.
 */
@Service
public class MinioStorageService {

    private static final Logger log = LoggerFactory.getLogger(MinioStorageService.class);

    private final MinioClient internalMinioClient;
    private final MinioProperties props;

    public MinioStorageService(
            @Qualifier("internalMinioClient") MinioClient internalMinioClient,
            MinioProperties props
    ) {
        this.internalMinioClient = internalMinioClient;
        this.props = props;
    }

    @EventListener(ApplicationReadyEvent.class)
    public void onApplicationReady() {
        if (!props.isAutoCreateBuckets()) {
            return;
        }
        ensureBucketsExist();
    }

    public void ensureBucketsExist() {
        try {
            ensureBucket(props.getBucketPublic(), true);
            ensureBucket(props.getBucketPrivate(), false);
            log.info(
                    "MinIO buckets ready: public={}, private={}",
                    props.getBucketPublic(),
                    props.getBucketPrivate());
        } catch (Exception ex) {
            log.warn("MinIO is not reachable yet during startup: {}", ex.getMessage());
        }
    }

    public boolean isStorageReady() {
        try {
            boolean publicExists = internalMinioClient.bucketExists(
                    BucketExistsArgs.builder().bucket(props.getBucketPublic()).build());
            boolean privateExists = internalMinioClient.bucketExists(
                    BucketExistsArgs.builder().bucket(props.getBucketPrivate()).build());
            return publicExists && privateExists;
        } catch (Exception ex) {
            return false;
        }
    }

    private void ensureBucket(String bucketName, boolean publicRead) throws Exception {
        boolean exists = internalMinioClient.bucketExists(
                BucketExistsArgs.builder().bucket(bucketName).build());
        if (!exists) {
            internalMinioClient.makeBucket(MakeBucketArgs.builder().bucket(bucketName).build());
        }
        if (publicRead) {
            String policyJson = """
                    {
                      "Version": "2012-10-17",
                      "Statement": [
                        {
                          "Effect": "Allow",
                          "Principal": {"AWS": ["*"]},
                          "Action": ["s3:GetObject"],
                          "Resource": ["arn:aws:s3:::%s/*"]
                        }
                      ]
                    }
                    """.formatted(bucketName);
            internalMinioClient.setBucketPolicy(
                    SetBucketPolicyArgs.builder().bucket(bucketName).config(policyJson).build());
        }
    }
}
