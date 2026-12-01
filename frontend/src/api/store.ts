import { request } from './http'
import type { PageResult, StoreDetailVO, StoreVO } from '../types'

export interface StoreQuery {
  pageNum?: number
  pageSize?: number
  keyword?: string
  status?: number
}

export interface StorePayload {
  code?: string
  name: string
  address?: string
  phone?: string
  openTime?: string
  closeTime?: string
  businessDays?: string
  status: number
}

export function fetchStores() {
  return request.get<StoreVO[]>('/stores')
}

export function pageStores(query: StoreQuery) {
  return request.get<PageResult<StoreDetailVO>>('/stores/page', query as Record<string, unknown>)
}

export function createStore(payload: StorePayload) {
  return request.post<StoreDetailVO>('/stores', payload)
}

export function updateStore(id: string, payload: StorePayload) {
  return request.put<StoreDetailVO>(`/stores/${id}`, payload)
}

export function deleteStore(id: string) {
  return request.delete<void>(`/stores/${id}`)
}
