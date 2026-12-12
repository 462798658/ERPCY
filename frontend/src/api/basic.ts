import { request } from './http'

export interface TableArea {
  id: number
  areaNo: string
  areaName: string
  floorNo: string
  areaType: number
  seatCount: number
  isShowMap: number
  sortNo: number
  status: number
  remark: string
}

export interface TableAreaPayload {
  areaNo: string
  areaName: string
  floorNo?: string
  areaType?: number
  seatCount?: number
  isShowMap?: number
  sortNo?: number
  status?: number
  remark?: string
}

export interface TableItem {
  id: number
  areaId: number
  tableNo: string
  tableName: string
  tableType: number
  seatCount: number
  minConsumeAmount: number
  serviceFeeRate: number
  tableStatus: number
  sortNo: number
  status: number
  remark: string
}

export interface TablePayload {
  areaId: number
  tableNo: string
  tableName: string
  tableType?: number
  seatCount?: number
  minConsumeAmount?: number
  serviceFeeRate?: number
  sortNo?: number
  status?: number
  remark?: string
}

export interface DishCategoryItem {
  id: number
  categoryNo: string
  categoryName: string
  parentId: number
  level: number
  sortNo: number
  isShowApp: number
  status: number
  remark: string
}

export interface DishCategoryPayload {
  categoryNo: string
  categoryName: string
  parentId?: number
  sortNo?: number
  isShowApp?: number
  status?: number
  remark?: string
}

export interface DishItem {
  id: number
  dishNo: string
  dishName: string
  categoryId: number
  salePrice: number
  memberPrice: number
  costPrice: number
  dishType: number
  isWeigh: number
  isAllowDiscount: number
  sortNo: number
  status: number
  description: string
  remark: string
}

export interface DishPayload {
  dishNo: string
  dishName: string
  categoryId?: number
  salePrice?: number
  memberPrice?: number
  costPrice?: number
  dishType?: number
  isWeigh?: number
  isAllowDiscount?: number
  sortNo?: number
  status?: number
  description?: string
  remark?: string
}

export function listTableAreas(params?: Record<string, unknown>) {
  return request.get<TableArea[]>('/basic/table-areas', params)
}

export function createTableArea(payload: TableAreaPayload) {
  return request.post<TableArea>('/basic/table-areas', payload)
}

export function updateTableArea(id: number, payload: TableAreaPayload) {
  return request.put<TableArea>(`/basic/table-areas/${id}`, payload)
}

export function deleteTableArea(id: number) {
  return request.delete<void>(`/basic/table-areas/${id}`)
}

export function listTables(params?: Record<string, unknown>) {
  return request.get<TableItem[]>('/basic/tables', params)
}

export function createTable(payload: TablePayload) {
  return request.post<TableItem>('/basic/tables', payload)
}

export function updateTable(id: number, payload: TablePayload) {
  return request.put<TableItem>(`/basic/tables/${id}`, payload)
}

export function deleteTable(id: number) {
  return request.delete<void>(`/basic/tables/${id}`)
}

export function listDishCategories(params?: Record<string, unknown>) {
  return request.get<DishCategoryItem[]>('/basic/dish-categories', params)
}

export function createDishCategory(payload: DishCategoryPayload) {
  return request.post<DishCategoryItem>('/basic/dish-categories', payload)
}

export function updateDishCategory(id: number, payload: DishCategoryPayload) {
  return request.put<DishCategoryItem>(`/basic/dish-categories/${id}`, payload)
}

export function deleteDishCategory(id: number) {
  return request.delete<void>(`/basic/dish-categories/${id}`)
}

export function listDishes(params?: Record<string, unknown>) {
  return request.get<DishItem[]>('/basic/dishes', params)
}

export function createDish(payload: DishPayload) {
  return request.post<DishItem>('/basic/dishes', payload)
}

export function updateDish(id: number, payload: DishPayload) {
  return request.put<DishItem>(`/basic/dishes/${id}`, payload)
}

export function deleteDish(id: number) {
  return request.delete<void>(`/basic/dishes/${id}`)
}
