import { createRouter, createWebHistory } from 'vue-router'
import { TOKEN_KEY } from '../api/http'
import { formResources, listResources } from '../config/basicResources'
import { useAuthStore } from '../stores/auth'

const basicCrudRoutes = [
  ...listResources.map((def) => ({
    path: def.path.replace(/^\//, ''),
    name: `basic-${def.key}`,
    component: () => import('../views/SimpleCrudView.vue'),
    meta: { title: def.title, permission: def.permission, resource: def.key }
  })),
  ...formResources.map((def) => ({
    path: def.path.replace(/^\//, ''),
    name: `basic-${def.key}`,
    component: () => import('../views/SettingFormView.vue'),
    meta: { title: def.title, permission: def.permission, resource: def.key }
  }))
]

const router = createRouter({
  history: createWebHistory(),
  routes: [
    {
      path: '/login',
      name: 'login',
      component: () => import('../views/LoginView.vue'),
      meta: { public: true }
    },
    {
      path: '/',
      component: () => import('../layouts/MainLayout.vue'),
      children: [
        { path: '', redirect: '/dashboard' },
        {
          path: 'dashboard',
          name: 'dashboard',
          component: () => import('../views/DashboardView.vue'),
          meta: { title: '工作台' }
        },
        {
          path: 'basic/table/area',
          name: 'table-area',
          component: () => import('../views/TableAreaView.vue'),
          meta: { title: '桌台区域', permission: 'basic:tableArea:list' }
        },
        {
          path: 'basic/table/list',
          name: 'table-list',
          component: () => import('../views/TableView.vue'),
          meta: { title: '桌台管理', permission: 'basic:table:list' }
        },
        {
          path: 'basic/dish/category',
          name: 'dish-category',
          component: () => import('../views/DishCategoryView.vue'),
          meta: { title: '菜品分类', permission: 'basic:dishCategory:list' }
        },
        {
          path: 'basic/dish/list',
          name: 'dish-list',
          component: () => import('../views/DishView.vue'),
          meta: { title: '菜品资料', permission: 'basic:dish:list' }
        },
        {
          path: 'stores',
          name: 'stores',
          component: () => import('../views/StoreView.vue'),
          meta: { title: '门店管理', permission: 'store:list' }
        },
        {
          path: 'system/users',
          name: 'users',
          component: () => import('../views/UserView.vue'),
          meta: { title: '员工管理', permission: 'system:user:list' }
        },
        {
          path: 'system/roles',
          name: 'roles',
          component: () => import('../views/RoleView.vue'),
          meta: { title: '角色权限', permission: 'system:role:list' }
        },
        ...basicCrudRoutes
      ]
    }
  ]
})

router.beforeEach(async (to) => {
  const token = localStorage.getItem(TOKEN_KEY)
  if (!to.meta.public && !token) {
    return { name: 'login', query: { redirect: to.fullPath } }
  }
  if (to.name === 'login' && token) {
    return { name: 'dashboard' }
  }
  if (token) {
    const auth = useAuthStore()
    if (!auth.user) {
      try {
        await auth.loadCurrent()
      } catch {
        return { name: 'login' }
      }
    }
    const permission = to.meta.permission as string | undefined
    if (permission && !auth.hasPermission(permission)) {
      return { name: 'dashboard' }
    }
  }
  return true
})

export default router
