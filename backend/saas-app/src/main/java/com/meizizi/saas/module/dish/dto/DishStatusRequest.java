package com.meizizi.saas.module.dish.dto;

public record DishStatusRequest(
        Integer status,
        Integer soldOut
) {
}
