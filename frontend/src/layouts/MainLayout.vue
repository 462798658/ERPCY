<script setup lang="ts">
import { computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessageBox } from 'element-plus'
import { useAuthStore } from '../stores/auth'

const auth = useAuthStore()
const route = useRoute()
const router = useRouter()

const activeMenu = computed(() => route.path)

onMounted(() => {
  if (!auth.user) {
    auth.loadCurrent().catch(() => undefined)
  }
})

async function handleLogout() {
  try {
    await ElMessageBox.confirm('确认退出当前账号？', '提示', { type: 'warning' })
  } catch {
    return
  }
  await auth.logout()
  router.replace({ name: 'login' })
}
</script>

<template>
  <el-container class="layout">
    <el-aside width="220px" class="aside">
      <div class="brand">小鹿餐饮 SaaS</div>
      <el-menu :default-active="activeMenu" router class="menu">
        <el-menu-item index="/dashboard">工作台</el-menu-item>
        <el-menu-item index="/stores">门店管理</el-menu-item>
      </el-menu>
    </el-aside>
    <el-container>
      <el-header class="header">
        <div class="tenant">{{ auth.user?.tenantName ?? '' }}</div>
        <div class="user">
          <span class="username">{{ auth.user?.displayName || auth.user?.username }}</span>
          <el-tag v-if="auth.user?.admin" size="small" type="success">管理员</el-tag>
          <el-button link type="primary" @click="handleLogout">退出登录</el-button>
        </div>
      </el-header>
      <el-main>
        <router-view />
      </el-main>
    </el-container>
  </el-container>
</template>

<style scoped>
.layout {
  height: 100vh;
}

.aside {
  background-color: #1f2d3d;
  color: #fff;
  display: flex;
  flex-direction: column;
}

.brand {
  height: 60px;
  line-height: 60px;
  text-align: center;
  font-size: 18px;
  font-weight: 600;
  letter-spacing: 1px;
  color: #fff;
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.menu {
  border-right: none;
  background-color: transparent;
}

.menu :deep(.el-menu-item) {
  color: rgba(255, 255, 255, 0.75);
}

.menu :deep(.el-menu-item.is-active) {
  color: #fff;
  background-color: #409eff;
}

.header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  background-color: #fff;
  border-bottom: 1px solid #ebeef5;
}

.tenant {
  font-size: 15px;
  font-weight: 500;
}

.user {
  display: flex;
  align-items: center;
  gap: 12px;
}

.username {
  color: #606266;
}
</style>
