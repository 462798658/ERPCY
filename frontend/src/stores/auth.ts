import { computed, ref } from 'vue'
import { defineStore } from 'pinia'
import { fetchCurrentUser, login as loginApi, logout as logoutApi } from '../api/auth'
import { TOKEN_KEY } from '../api/http'
import type { LoginPayload, StoreVO, UserInfo } from '../types'

export const useAuthStore = defineStore('auth', () => {
  const token = ref<string>(localStorage.getItem(TOKEN_KEY) ?? '')
  const user = ref<UserInfo | null>(null)
  const stores = ref<StoreVO[]>([])

  const isLoggedIn = computed(() => Boolean(token.value))

  async function login(payload: LoginPayload) {
    const result = await loginApi(payload)
    token.value = result.token
    user.value = result.user
    stores.value = result.stores
    localStorage.setItem(TOKEN_KEY, result.token)
  }

  async function loadCurrent() {
    if (!token.value) {
      return
    }
    const result = await fetchCurrentUser()
    user.value = result.user
    stores.value = result.stores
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
    localStorage.removeItem(TOKEN_KEY)
  }

  return { token, user, stores, isLoggedIn, login, loadCurrent, logout }
})
