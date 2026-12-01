<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { fetchStores } from '../api/store'
import type { StoreVO } from '../types'

const loading = ref(false)
const stores = ref<StoreVO[]>([])

async function load() {
  loading.value = true
  try {
    stores.value = await fetchStores()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

onMounted(load)
</script>

<template>
  <el-card shadow="never">
    <template #header>
      <div class="card-header">
        <span>门店管理</span>
        <el-button type="primary" plain size="small" @click="load">刷新</el-button>
      </div>
    </template>

    <el-table v-loading="loading" :data="stores" stripe>
      <el-table-column prop="code" label="门店编码" width="140" />
      <el-table-column prop="name" label="门店名称" min-width="180" />
      <el-table-column prop="address" label="地址" min-width="220" />
      <el-table-column prop="phone" label="联系电话" width="160" />
      <el-table-column label="状态" width="100">
        <template #default="{ row }">
          <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">
            {{ row.status === 1 ? '营业中' : '已停用' }}
          </el-tag>
        </template>
      </el-table-column>
    </el-table>
  </el-card>
</template>

<style scoped>
.card-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
}
</style>
