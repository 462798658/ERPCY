<script setup lang="ts">
import { computed } from 'vue'
import { useAuthStore } from '../stores/auth'

const auth = useAuthStore()

const storeCount = computed(() => auth.stores.length)
const roleText = computed(() =>
  auth.user?.roles && auth.user.roles.length > 0 ? auth.user.roles.join('、') : '未分配角色'
)
</script>

<template>
  <div class="dashboard">
    <el-card shadow="never" class="welcome">
      <h2>你好，{{ auth.user?.displayName || auth.user?.username }}</h2>
      <p>当前租户：{{ auth.user?.tenantName }}，可在右上角查看账号信息或退出登录。</p>
    </el-card>

    <el-row :gutter="16" class="stats">
      <el-col :span="8">
        <el-card shadow="never">
          <div class="stat-label">可见门店</div>
          <div class="stat-value">{{ storeCount }}</div>
        </el-card>
      </el-col>
      <el-col :span="8">
        <el-card shadow="never">
          <div class="stat-label">角色</div>
          <div class="stat-value small">{{ roleText }}</div>
        </el-card>
      </el-col>
      <el-col :span="8">
        <el-card shadow="never">
          <div class="stat-label">数据范围</div>
          <div class="stat-value small">{{ auth.user?.admin ? '全部门店' : '授权门店' }}</div>
        </el-card>
      </el-col>
    </el-row>

    <el-card shadow="never" class="account">
      <template #header>账号信息</template>
      <el-descriptions :column="2" border>
        <el-descriptions-item label="租户名称">{{ auth.user?.tenantName }}</el-descriptions-item>
        <el-descriptions-item label="账号">{{ auth.user?.username }}</el-descriptions-item>
        <el-descriptions-item label="显示名称">{{ auth.user?.displayName }}</el-descriptions-item>
        <el-descriptions-item label="角色">{{ roleText }}</el-descriptions-item>
      </el-descriptions>
    </el-card>
  </div>
</template>

<style scoped>
.dashboard {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.welcome h2 {
  margin: 0 0 8px;
  font-size: 20px;
}

.welcome p {
  margin: 0;
  color: #606266;
}

.stat-label {
  color: #909399;
  font-size: 13px;
  margin-bottom: 8px;
}

.stat-value {
  font-size: 28px;
  font-weight: 600;
  color: #303133;
}

.stat-value.small {
  font-size: 18px;
}
</style>
