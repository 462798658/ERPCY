import { request } from './http'
import type { RoleVO } from '../types'

export interface RolePayload {
  code: string
  name: string
  dataScope: string
  status: number
  menuIds: number[]
}

export function listRoles() {
  return request.get<RoleVO[]>('/roles')
}

export function createRole(payload: RolePayload) {
  return request.post<RoleVO>('/roles', payload)
}

export function updateRole(id: number, payload: RolePayload) {
  return request.put<RoleVO>(`/roles/${id}`, payload)
}

export function deleteRole(id: number) {
  return request.delete<void>(`/roles/${id}`)
}

export function assignRoleMenus(id: number, menuIds: number[]) {
  return request.put<void>(`/roles/${id}/menus`, { menuIds })
}
