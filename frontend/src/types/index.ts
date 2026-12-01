export interface UserInfo {
  id: string
  username: string
  displayName: string
  tenantId: string
  tenantName: string
  roles: string[]
  admin: boolean
}

export interface StoreVO {
  id: string
  code: string
  name: string
  address: string | null
  phone: string | null
  status: number
}

export interface MenuVO {
  id: string
  parentId: string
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
  currentStoreId: string | null
}

export interface CurrentUserResponse {
  user: UserInfo
  stores: StoreVO[]
  menus: MenuVO[]
  permissions: string[]
  currentStoreId: string | null
}

export interface LoginPayload {
  tenantCode: string
  username: string
  password: string
  captchaId?: string
  captchaCode?: string
}

export interface UserVO {
  id: string
  username: string
  displayName: string | null
  phone: string | null
  status: number
  admin: boolean
  roleIds: string[]
  storeIds: string[]
  createdAt: string
}

export interface RoleVO {
  id: string
  code: string
  name: string
  dataScope: string
  builtIn: number
  status: number
  menuIds: string[]
}

export interface PageResult<T> {
  pageNum: number
  pageSize: number
  total: number
  records: T[]
}

export interface StoreDetailVO {
  id: string
  code: string
  name: string
  address: string | null
  phone: string | null
  openTime: string | null
  closeTime: string | null
  businessDays: string | null
  status: number
  createdAt: string
}

export interface TableAreaVO {
  id: string
  storeId: string
  name: string
  sortNo: number
  status: number
}

export interface TableVO {
  id: string
  storeId: string
  areaId: string | null
  areaName: string | null
  tableNo: string
  name: string | null
  seats: number
  qrCode: string | null
  status: number
}

export interface DishCategoryVO {
  id: string
  parentId: string
  name: string
  sortNo: number
  status: number
  children: DishCategoryVO[]
}

export interface UnitVO {
  id: string
  name: string
  symbol: string | null
  ratio: number
  baseUnitId: string | null
  status: number
}

export interface AttrItemVO {
  id?: string
  groupId?: string
  name: string
  priceDelta: number
  defaultFlag: number
  sortNo: number
  status: number
}

export interface AttrGroupVO {
  id: string
  type: string
  name: string
  requiredFlag: number
  sortNo: number
  status: number
  items: AttrItemVO[]
}

export interface DishVO {
  id: string
  categoryId: string
  categoryName: string | null
  unitId: string | null
  unitName: string | null
  dishCode: string | null
  name: string
  price: number
  cost: number
  imageUrl: string | null
  description: string | null
  financeCategory: string | null
  soldOut: number
  status: number
  sortNo: number
  specGroupIds: string[]
  methodGroupIds: string[]
  createdAt: string
}
