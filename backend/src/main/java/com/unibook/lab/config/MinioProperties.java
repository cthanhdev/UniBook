package com.unibook.lab.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * MinIO / S3 connection and bucket settings loaded from environment variables.
 */
@ConfigurationProperties(prefix = "unibook.minio")
public class MinioProperties {

    private String internalEndpoint = "http://localhost:9000";
    private String publicEndpoint = "http://localhost:9000";
    private String accessKey = "minioadmin";
    private String secretKey = "minioadmin123";
    private String bucketPublic = "unibook-public";
    private String bucketPrivate = "unibook-private";
    private String region = "us-east-1";
    private boolean autoCreateBuckets = true;

    public String getInternalEndpoint() {
        return internalEndpoint;
    }

    public void setInternalEndpoint(String internalEndpoint) {
        this.internalEndpoint = internalEndpoint;
    }

    public String getPublicEndpoint() {
        return publicEndpoint;
    }

    public void setPublicEndpoint(String publicEndpoint) {
        this.publicEndpoint = publicEndpoint;
    }

    public String getAccessKey() {
        return accessKey;
    }

    public void setAccessKey(String accessKey) {
        this.accessKey = accessKey;
    }

    public String getSecretKey() {
        return secretKey;
    }

    public void setSecretKey(String secretKey) {
        this.secretKey = secretKey;
    }

    public String getBucketPublic() {
        return bucketPublic;
    }

    public void setBucketPublic(String bucketPublic) {
        this.bucketPublic = bucketPublic;
    }

    public String getBucketPrivate() {
        return bucketPrivate;
    }

    public void setBucketPrivate(String bucketPrivate) {
        this.bucketPrivate = bucketPrivate;
    }

    public String getRegion() {
        return region;
    }

    public void setRegion(String region) {
        this.region = region;
    }

    public boolean isAutoCreateBuckets() {
        return autoCreateBuckets;
    }

    public void setAutoCreateBuckets(boolean autoCreateBuckets) {
        this.autoCreateBuckets = autoCreateBuckets;
    }
}
