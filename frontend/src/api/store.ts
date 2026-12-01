import { request } from './http'
import type { StoreVO } from '../types'

export function fetchStores() {
  return request.get<StoreVO[]>('/stores')
}
