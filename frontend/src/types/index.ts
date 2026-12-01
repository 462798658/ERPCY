export interface UserInfo {
  id: number
  username: string
  displayName: string
  tenantId: number
  tenantName: string
  roles: string[]
  admin: boolean
}

export interface StoreVO {
  id: number
  code: string
  name: string
  address: string | null
  phone: string | null
  status: number
}

export interface LoginResponse {
  token: string
  expiresIn: number
  user: UserInfo
  stores: StoreVO[]
}

export interface CurrentUserResponse {
  user: UserInfo
  stores: StoreVO[]
}

export interface LoginPayload {
  tenantCode: string
  username: string
  password: string
}
