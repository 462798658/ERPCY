import { createRouter, createWebHistory } from 'vue-router'
import { TOKEN_KEY } from '../api/http'
import { useAuthStore } from '../stores/auth'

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
          meta: { title: '经营概况' }
        },
        // 基础资料
        {
          path: 'master-data/tables',
          name: 'master-tables',
          component: () => import('../views/TableView.vue'),
          meta: { title: '桌台管理', permission: 'table:list' }
        },
        {
          path: 'master-data/dishes',
          name: 'master-dishes',
          component: () => import('../views/DishManageView.vue'),
          meta: { title: '菜品管理', permission: 'dish:list' }
        },
        {
          path: 'master-data/settings',
          name: 'master-settings',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '经营设置',
            permission: 'bizsetting:list',
            tabs: [
              '扫码点餐设置',
              '菜品提成规则',
              '预订提成规则',
              '必点菜设置',
              '付款方式',
              '常用备注',
              '自助餐收费规则',
              '叫号取餐设置',
              'KDS设置'
            ]
          }
        },
        // 会员管理
        {
          path: 'member/info',
          name: 'member-info',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '会员信息',
            permission: 'member:info:list',
            tabs: ['会员类型', '会员资料', '发卡记录', '会员设置', '会员分群']
          }
        },
        {
          path: 'member/assets',
          name: 'member-assets',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '会员资产',
            permission: 'member:asset:list',
            tabs: ['优惠券管理', '充值赠送规则', '充值提成规则', '消费积分规则']
          }
        },
        {
          path: 'member/reports',
          name: 'member-reports',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '会员报表',
            permission: 'member:report:list',
            tabs: ['交易汇总', '交易明细', '积分明细表', '消费明细表', '商城兑换报表']
          }
        },
        // 营销管理
        {
          path: 'marketing/dish-promotion',
          name: 'marketing-dish',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '菜品促销',
            permission: 'promotion:dish:list',
            tabs: ['促销活动创建', '促销活动管理']
          }
        },
        {
          path: 'marketing/member',
          name: 'marketing-member',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '会员营销',
            permission: 'promotion:member:list',
            tabs: ['营销活动创建', '营销活动管理', '积分商城']
          }
        },
        // 报表中心
        {
          path: 'reports/sales',
          name: 'report-sales',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '销售报表',
            permission: 'report:sales:list',
            tabs: ['菜品销售明细表', '菜品类别销售汇总表', '菜品销售排行', '套餐销售报表', '菜品敏感操作明细']
          }
        },
        {
          path: 'reports/cashier',
          name: 'report-cashier',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '收银报表',
            permission: 'report:cashier:list',
            tabs: [
              '收银明细报表',
              '收银机汇总表',
              '收银员汇总表',
              '付款方式汇总表',
              '门店营业报表（销售/会员）',
              '门店销售汇总',
              '网络支付交易明细',
              '订单敏感操作明细',
              '反结账报表',
              '团购对账报表'
            ]
          }
        },
        {
          path: 'reports/business',
          name: 'report-business',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '营业报表',
            permission: 'report:business:list',
            tabs: [
              '订单明细表',
              '交班记录',
              '预订报表',
              '做法统计报表',
              'O2O外卖报表',
              '物品寄存报表',
              '撤单报表',
              '客流报表',
              '餐段营业报表',
              '意见反馈报表'
            ]
          }
        },
        {
          path: 'reports/operation',
          name: 'report-operation',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '运营报表',
            permission: 'report:operation:list',
            tabs: ['菜品提成报表', '会员卡提成报表', '菜品成本分析', '利润统计分析', '促销活动统计', '预订提成报表']
          }
        },
        // 企业挂账
        {
          path: 'credit/accounts',
          name: 'credit-accounts',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '企业挂账资料',
            permission: 'credit:account:list',
            tabs: ['企业挂账资料']
          }
        },
        {
          path: 'credit/reports',
          name: 'credit-reports',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '企业挂账报表',
            permission: 'credit:report:list',
            tabs: ['企业挂账报表']
          }
        },
        // 系统管理
        {
          path: 'system/access',
          name: 'system-access',
          component: () => import('../views/AccessView.vue'),
          meta: { title: '用户权限', permission: 'system:access:list' }
        },
        {
          path: 'system/merchant',
          name: 'system-merchant',
          component: () => import('../views/MerchantView.vue'),
          meta: { title: '商户门店', permission: 'store:list' }
        },
        {
          path: 'system/settings',
          name: 'system-settings',
          component: () => import('../views/PlaceholderView.vue'),
          meta: {
            title: '系统设置',
            permission: 'system:setting:list',
            tabs: [
              '打印设置',
              '支付接口',
              '短信设置',
              '设备管理',
              '数据清理',
              '小程序授权',
              '公众号设置',
              '参数设置'
            ]
          }
        }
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
