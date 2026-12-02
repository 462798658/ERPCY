<script setup lang="ts">
import { ref } from 'vue'
import StoreView from './StoreView.vue'

const active = ref('stores')
</script>

<template>
  <el-card shadow="never">
    <template #header>商户门店</template>
    <el-tabs v-model="active" type="border-card">
      <el-tab-pane label="门店管理" name="stores">
        <StoreView />
      </el-tab-pane>
      <el-tab-pane label="商户注册信息" name="tenant">
        <el-empty description="商户注册信息功能建设中" />
      </el-tab-pane>
      <el-tab-pane label="门店区域" name="regions">
        <el-empty description="门店区域功能建设中" />
      </el-tab-pane>
      <el-tab-pane label="门店菜品管理" name="store-dishes">
        <el-empty description="门店菜品管理功能建设中" />
      </el-tab-pane>
    </el-tabs>
  </el-card>
</template>
