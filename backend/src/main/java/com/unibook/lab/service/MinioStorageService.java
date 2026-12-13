package com.unibook.lab.service;

import com.unibook.lab.config.MinioProperties;
import io.minio.BucketExistsArgs;
import io.minio.GetPresignedObjectUrlArgs;
import io.minio.MakeBucketArgs;
import io.minio.MinioClient;
import io.minio.RemoveObjectArgs;
import io.minio.SetBucketPolicyArgs;
import io.minio.http.Method;
import java.util.concurrent.TimeUnit;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Service;

/**
 * Bootstraps public and private MinIO buckets, checks storage readiness,
 * generates SigV4 Presigned URLs, and cleans up removed objects.
 */
@Service
public class MinioStorageService {

    private static final Logger log = LoggerFactory.getLogger(MinioStorageService.class);

    private final MinioClient internalMinioClient;
    private final MinioClient publicMinioClient;
    private final MinioProperties props;

    public MinioStorageService(
            @Qualifier("internalMinioClient") MinioClient internalMinioClient,
            @Qualifier("publicMinioClient") MinioClient publicMinioClient,
            MinioProperties props
    ) {
        this.internalMinioClient = internalMinioClient;
        this.publicMinioClient = publicMinioClient;
        this.props = props;
    }

    @EventListener(ApplicationReadyEvent.class)
    public void onApplicationReady() {
        String pubEndpoint = props.getPublicEndpoint();
        if (pubEndpoint != null && (pubEndpoint.contains("localhost") || pubEndpoint.contains("127.0.0.1"))) {
            log.warn(
                    "MINIO_PUBLIC_ENDPOINT is '{}' — Android Emulator clients cannot reach localhost:9000; set MINIO_PUBLIC_ENDPOINT=http://10.0.2.2:9000 for emulator uploads",
                    pubEndpoint
            );
        }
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

    public String getPublicBucket() {
        return props.getBucketPublic();
    }

    public String getPrivateBucket() {
        return props.getBucketPrivate();
    }

    public String presignPut(String bucket, String objectKey, int expirySeconds) {
        try {
            return publicMinioClient.getPresignedObjectUrl(
                    GetPresignedObjectUrlArgs.builder()
                            .method(Method.PUT)
                            .bucket(bucket)
                            .object(objectKey)
                            .expiry(expirySeconds, TimeUnit.SECONDS)
                            .build()
            );
        } catch (Exception ex) {
            throw new IllegalStateException("Cannot generate MinIO presigned PUT URL", ex);
        }
    }

    public String presignGet(String bucket, String objectKey, int expirySeconds) {
        try {
            return publicMinioClient.getPresignedObjectUrl(
                    GetPresignedObjectUrlArgs.builder()
                            .method(Method.GET)
                            .bucket(bucket)
                            .object(objectKey)
                            .expiry(expirySeconds, TimeUnit.SECONDS)
                            .build()
            );
        } catch (Exception ex) {
            throw new IllegalStateException("Cannot generate MinIO presigned GET URL", ex);
        }
    }

    public String publicObjectUrl(String bucket, String objectKey) {
        String base = props.getPublicEndpoint();
        if (base.endsWith("/")) {
            base = base.substring(0, base.length() - 1);
        }
        return base + "/" + bucket + "/" + objectKey;
    }

    public void deleteObject(String bucket, String objectKey) {
        if (objectKey == null || objectKey.isBlank()) {
            return;
        }
        try {
            internalMinioClient.removeObject(
                    RemoveObjectArgs.builder()
                            .bucket(bucket)
                            .object(objectKey)
                            .build()
            );
        } catch (Exception ex) {
            log.warn("Failed to remove MinIO object {}/{}: {}", bucket, objectKey, ex.getMessage());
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
