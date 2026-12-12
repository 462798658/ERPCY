import { computed, ref } from 'vue'
import { defineStore } from 'pinia'
import { fetchCurrentUser, login as loginApi, logout as logoutApi } from '../api/auth'
import { STORE_KEY, TOKEN_KEY } from '../api/http'
import type { LoginPayload, MenuVO, StoreVO, UserInfo } from '../types'

export const useAuthStore = defineStore('auth', () => {
  const token = ref<string>(localStorage.getItem(TOKEN_KEY) ?? '')
  const user = ref<UserInfo | null>(null)
  const stores = ref<StoreVO[]>([])
  const menus = ref<MenuVO[]>([])
  const permissions = ref<string[]>([])
  const currentStoreId = ref<number | null>(readStoredStore())

  const isLoggedIn = computed(() => Boolean(token.value))

  function readStoredStore(): number | null {
    const raw = localStorage.getItem(STORE_KEY)
    if (!raw) {
      return null
    }
    const value = Number(raw)
    return Number.isFinite(value) ? value : null
  }

  function applyCurrentStore(serverValue: number | null) {
    const stored = readStoredStore()
    if (stored !== null && stores.value.some((store) => store.id === stored)) {
      currentStoreId.value = stored
    } else {
      currentStoreId.value = serverValue
    }
    if (currentStoreId.value !== null) {
      localStorage.setItem(STORE_KEY, String(currentStoreId.value))
    } else {
      localStorage.removeItem(STORE_KEY)
    }
  }

  async function login(payload: LoginPayload) {
    const result = await loginApi(payload)
    token.value = result.token
    user.value = result.user
    stores.value = result.stores
    menus.value = result.menus ?? []
    permissions.value = result.permissions ?? []
    localStorage.setItem(TOKEN_KEY, result.token)
    applyCurrentStore(result.currentStoreId)
  }

  async function loadCurrent() {
    if (!token.value) {
      return
    }
    const result = await fetchCurrentUser()
    user.value = result.user
    stores.value = result.stores
    menus.value = result.menus ?? []
    permissions.value = result.permissions ?? []
    applyCurrentStore(result.currentStoreId)
  }

  function setCurrentStore(storeId: number | null) {
    currentStoreId.value = storeId
    if (storeId === null) {
      localStorage.removeItem(STORE_KEY)
    } else {
      localStorage.setItem(STORE_KEY, String(storeId))
    }
  }

  /** 门店级页面使用：未选择门店时自动落到第一个授权门店 */
  function ensureStore(): number | null {
    if (currentStoreId.value !== null) {
      return currentStoreId.value
    }
    const first = stores.value[0]
    if (first) {
      setCurrentStore(first.id)
      return first.id
    }
    return null
  }

  function hasPermission(code: string): boolean {
    if (user.value?.admin) {
      return true
    }
    return permissions.value.includes(code)
  }

  async function logout() {
    try {
      await logoutApi()
    } catch {
      // 忽略登出接口异常，本地状态仍需清理
    }
    token.value = ''
    user.value = null
    stores.value = []
    menus.value = []
    permissions.value = []
    currentStoreId.value = null
    localStorage.removeItem(TOKEN_KEY)
    localStorage.removeItem(STORE_KEY)
  }

  return {
    token,
    user,
    stores,
    menus,
    permissions,
    currentStoreId,
    isLoggedIn,
    login,
    loadCurrent,
    setCurrentStore,
    ensureStore,
    hasPermission,
    logout
  }
})
