package com.meizizi.saas.common.error;

public enum ErrorCode {

    SUCCESS("0", "success"),
    PARAM_INVALID("40001", "参数校验失败"),
    CAPTCHA_INVALID("40002", "验证码错误或已过期"),
    UNAUTHORIZED("40101", "未登录或登录已过期"),
    FORBIDDEN("40301", "无权限访问"),
    NOT_FOUND("40401", "资源不存在"),
    CONFLICT("40901", "请求冲突或重复提交"),
    ACCOUNT_LOCKED("42901", "账号已锁定，请稍后再试"),
    TENANT_DISABLED("50301", "租户已停用或到期"),
    TENANT_CONTEXT_MISSING("50302", "租户上下文缺失"),
    INTERNAL_ERROR("50001", "系统内部错误");

    private final String code;
    private final String message;

    ErrorCode(String code, String message) {
        this.code = code;
        this.message = message;
    }

    public String getCode() {
        return code;
    }

    public String getMessage() {
        return message;
    }
}
