package com.sadhana.common.exception;

import org.springframework.http.HttpStatus;

public class AccountLockedException extends ApiException {

    public AccountLockedException(String code, String message) {
        super(HttpStatus.LOCKED, code, message);
    }
}
