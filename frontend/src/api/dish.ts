import { request } from './http'
import type {
  AttrGroupVO,
  DishCategoryVO,
  DishVO,
  PageResult,
  UnitVO
} from '../types'

export interface DishQuery {
  pageNum?: number
  pageSize?: number
  categoryId?: string
  keyword?: string
  status?: number
  soldOut?: number
}

export interface DishCategoryPayload {
  parentId: string
  name: string
  sortNo: number
  status: number
}

export interface DishPayload {
  categoryId: string
  unitId: string | null
  dishCode: string
  name: string
  price: number
  cost: number
  imageUrl: string
  description: string
  financeCategory: string
  soldOut: number
  status: number
  sortNo: number
  specGroupIds: string[]
  methodGroupIds: string[]
}

export interface AttrGroupPayload {
  type: string
  name: string
  requiredFlag: number
  sortNo: number
  status: number
  items: Array<{
    name: string
    priceDelta: number
    defaultFlag: number
    sortNo: number
    status: number
  }>
}

export interface UnitPayload {
  name: string
  symbol: string
  ratio: number
  baseUnitId: string | null
  status: number
}

export function listDishCategories() {
  return request.get<DishCategoryVO[]>('/dish/categories')
}

export function createDishCategory(payload: DishCategoryPayload) {
  return request.post<DishCategoryVO>('/dish/categories', payload)
}

export function updateDishCategory(id: string, payload: DishCategoryPayload) {
  return request.put<DishCategoryVO>(`/dish/categories/${id}`, payload)
}

export function deleteDishCategory(id: string) {
  return request.delete<void>(`/dish/categories/${id}`)
}

export function pageDishes(query: DishQuery) {
  return request.get<PageResult<DishVO>>('/dishes', query as Record<string, unknown>)
}

export function createDish(payload: DishPayload) {
  return request.post<DishVO>('/dishes', payload)
}

export function updateDish(id: string, payload: DishPayload) {
  return request.put<DishVO>(`/dishes/${id}`, payload)
}

export function updateDishStatus(id: string, payload: { status?: number; soldOut?: number }) {
  return request.patch<void>(`/dishes/${id}/status`, payload)
}

export function deleteDish(id: string) {
  return request.delete<void>(`/dishes/${id}`)
}

export function listAttrGroups(type: 'SPEC' | 'METHOD') {
  return request.get<AttrGroupVO[]>('/dish-attr/groups', { type })
}

export function createAttrGroup(payload: AttrGroupPayload) {
  return request.post<AttrGroupVO>('/dish-attr/groups', payload)
}

export function updateAttrGroup(id: string, payload: AttrGroupPayload) {
  return request.put<AttrGroupVO>(`/dish-attr/groups/${id}`, payload)
}

export function deleteAttrGroup(id: string) {
  return request.delete<void>(`/dish-attr/groups/${id}`)
}

export function listUnits() {
  return request.get<UnitVO[]>('/units')
}

export function createUnit(payload: UnitPayload) {
  return request.post<UnitVO>('/units', payload)
}

export function updateUnit(id: string, payload: UnitPayload) {
  return request.put<UnitVO>(`/units/${id}`, payload)
}

export function deleteUnit(id: string) {
  return request.delete<void>(`/units/${id}`)
}
