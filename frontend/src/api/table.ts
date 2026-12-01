import { request } from './http'
import type { PageResult, TableAreaVO, TableVO } from '../types'

export interface TableQuery {
  pageNum?: number
  pageSize?: number
  storeId?: string
  areaId?: string
  keyword?: string
  status?: number
}

export interface TableAreaPayload {
  storeId: string
  name: string
  sortNo: number
  status: number
}

export interface TablePayload {
  storeId: string
  areaId: string | null
  tableNo: string
  name?: string
  seats: number
  status: number
}

export interface TableBatchPayload {
  storeId: string
  areaId: string | null
  prefix: string
  startNo: number
  count: number
  seats: number
}

export function listTableAreas(storeId?: string) {
  return request.get<TableAreaVO[]>('/table-areas', storeId ? { storeId } : undefined)
}

export function createTableArea(payload: TableAreaPayload) {
  return request.post<TableAreaVO>('/table-areas', payload)
}

export function updateTableArea(id: string, payload: TableAreaPayload) {
  return request.put<TableAreaVO>(`/table-areas/${id}`, payload)
}

export function deleteTableArea(id: string) {
  return request.delete<void>(`/table-areas/${id}`)
}

export function pageTables(query: TableQuery) {
  return request.get<PageResult<TableVO>>('/tables', query as Record<string, unknown>)
}

export function createTable(payload: TablePayload) {
  return request.post<TableVO>('/tables', payload)
}

export function updateTable(id: string, payload: TablePayload) {
  return request.put<TableVO>(`/tables/${id}`, payload)
}

export function batchCreateTables(payload: TableBatchPayload) {
  return request.post<number>('/tables/batch', payload)
}

export function updateTableStatus(id: string, status: number) {
  return request.patch<void>(`/tables/${id}/status`, { status })
}

export function deleteTable(id: string) {
  return request.delete<void>(`/tables/${id}`)
}
