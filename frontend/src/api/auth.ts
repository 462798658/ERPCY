import { request } from './http'
import type { CurrentUserResponse, LoginPayload, LoginResponse } from '../types'

export function login(payload: LoginPayload) {
  return request.post<LoginResponse>('/auth/login', payload)
}

export function fetchCurrentUser() {
  return request.get<CurrentUserResponse>('/auth/me')
}

export function logout() {
  return request.post<void>('/auth/logout')
}
