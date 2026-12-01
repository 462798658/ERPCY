import { request } from './http'
import type { PageResult, UserVO } from '../types'

export interface UserQuery {
  pageNum?: number
  pageSize?: number
  keyword?: string
  status?: number
}

export interface UserPayload {
  username?: string
  password?: string
  displayName?: string
  phone?: string
  status?: number
  roleIds?: number[]
  storeIds?: number[]
}

export function pageUsers(query: UserQuery) {
  return request.get<PageResult<UserVO>>('/users', query as Record<string, unknown>)
}

export function createUser(payload: UserPayload) {
  return request.post<UserVO>('/users', payload)
}

export function updateUser(id: number, payload: UserPayload) {
  return request.put<UserVO>(`/users/${id}`, payload)
}

export function deleteUser(id: number) {
  return request.delete<void>(`/users/${id}`)
}

export function updateUserStatus(id: number, status: number) {
  return request.patch<void>(`/users/${id}/status`, { status })
}

export function resetUserPassword(id: number, password?: string) {
  return request.post<void>(`/users/${id}/reset-password`, { password })
}
