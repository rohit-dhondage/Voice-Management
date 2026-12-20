package com.sadhana.common.exception;

import lombok.Getter;
import org.springframework.http.HttpStatus;

/**
 * Base domain exception mapped to RFC 9457 Problem Details by {@link GlobalExceptionHandler}.
 */
@Getter
public abstract class ApiException extends RuntimeException {

    private final HttpStatus status;
    private final String code;

    protected ApiException(HttpStatus status, String code, String message) {
        super(message);
        this.status = status;
        this.code = code;
    }
}
