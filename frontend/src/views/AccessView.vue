<script setup lang="ts">
import { ref } from 'vue'
import UserView from './UserView.vue'
import RoleView from './RoleView.vue'

const active = ref('users')
</script>

<template>
  <el-card shadow="never">
    <template #header>用户权限</template>
    <el-tabs v-model="active" type="border-card">
      <el-tab-pane label="员工管理" name="users">
        <UserView />
      </el-tab-pane>
      <el-tab-pane label="角色管理" name="roles">
        <RoleView />
      </el-tab-pane>
      <el-tab-pane label="操作日志" name="logs">
        <el-empty description="操作日志功能建设中" />
      </el-tab-pane>
    </el-tabs>
  </el-card>
</template>
