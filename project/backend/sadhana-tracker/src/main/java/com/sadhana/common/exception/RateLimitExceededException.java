package com.sadhana.common.exception;

import lombok.Getter;
import org.springframework.http.HttpStatus;

@Getter
public class RateLimitExceededException extends ApiException {

    private final long retryAfterSeconds;

    public RateLimitExceededException(String message) {
        this(message, 45L);
    }

    public RateLimitExceededException(String message, long retryAfterSeconds) {
        this("RATE_LIMIT_EXCEEDED", message, retryAfterSeconds);
    }

    public RateLimitExceededException(String code, String message, long retryAfterSeconds) {
        super(HttpStatus.TOO_MANY_REQUESTS, code, message);
        this.retryAfterSeconds = Math.max(1L, retryAfterSeconds);
    }
}
