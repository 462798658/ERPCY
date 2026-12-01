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

export interface MenuVO {
  id: number
  parentId: number
  name: string
  type: string
  path: string | null
  permission: string | null
  icon: string | null
  sort: number
  children: MenuVO[]
}

export interface CaptchaResponse {
  captchaId: string
  image: string
}

export interface LoginResponse {
  token: string
  expiresIn: number
  user: UserInfo
  stores: StoreVO[]
  menus: MenuVO[]
  permissions: string[]
  currentStoreId: number | null
}

export interface CurrentUserResponse {
  user: UserInfo
  stores: StoreVO[]
  menus: MenuVO[]
  permissions: string[]
  currentStoreId: number | null
}

export interface LoginPayload {
  tenantCode: string
  username: string
  password: string
  captchaId?: string
  captchaCode?: string
}

export interface UserVO {
  id: number
  username: string
  displayName: string | null
  phone: string | null
  status: number
  admin: boolean
  roleIds: number[]
  storeIds: number[]
  createdAt: string
}

export interface RoleVO {
  id: number
  code: string
  name: string
  dataScope: string
  builtIn: number
  status: number
  menuIds: number[]
}

export interface PageResult<T> {
  pageNum: number
  pageSize: number
  total: number
  records: T[]
}
