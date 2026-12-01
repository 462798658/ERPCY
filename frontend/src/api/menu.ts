import { request } from './http'
import type { MenuVO } from '../types'

export function fetchMenuTree() {
  return request.get<MenuVO[]>('/menus/tree')
}
