import { request } from './http'
import type { RoleVO } from '../types'

export interface RolePayload {
  code: string
  name: string
  dataScope: string
  status: number
  menuIds: string[]
}

export function listRoles() {
  return request.get<RoleVO[]>('/roles')
}

export function createRole(payload: RolePayload) {
  return request.post<RoleVO>('/roles', payload)
}

export function updateRole(id: string, payload: RolePayload) {
  return request.put<RoleVO>(`/roles/${id}`, payload)
}

export function deleteRole(id: string) {
  return request.delete<void>(`/roles/${id}`)
}

export function assignRoleMenus(id: string, menuIds: string[]) {
  return request.put<void>(`/roles/${id}/menus`, { menuIds })
}
