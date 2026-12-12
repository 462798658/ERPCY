import { request } from './http'

export type CrudRow = Record<string, unknown>

export function listResource(key: string, params?: { keyword?: string; status?: number }) {
  return request.get<CrudRow[]>(`/basic/resources/${key}`, params)
}

export function createResource(key: string, body: CrudRow) {
  return request.post<CrudRow>(`/basic/resources/${key}`, body)
}

export function updateResource(key: string, id: number, body: CrudRow) {
  return request.put<CrudRow>(`/basic/resources/${key}/${id}`, body)
}

export function deleteResource(key: string, id: number) {
  return request.delete<void>(`/basic/resources/${key}/${id}`)
}

export function fetchForm(key: string) {
  return request.get<CrudRow>(`/basic/forms/${key}`)
}

export function saveForm(key: string, body: CrudRow) {
  return request.put<CrudRow>(`/basic/forms/${key}`, body)
}
