import { request } from './http'
import type { CaptchaResponse, CurrentUserResponse, LoginPayload, LoginResponse } from '../types'

export function fetchCaptcha() {
  return request.get<CaptchaResponse>('/auth/captcha')
}

export function login(payload: LoginPayload) {
  return request.post<LoginResponse>('/auth/login', payload)
}

export function fetchCurrentUser() {
  return request.get<CurrentUserResponse>('/auth/me')
}

export function logout() {
  return request.post<void>('/auth/logout')
}
