<script setup lang="ts">
import { ref } from 'vue'
import DishView from './DishView.vue'
import CategoryView from './CategoryView.vue'
import AttributesView from './AttributesView.vue'

const active = ref('dishes')
</script>

<template>
  <el-card shadow="never">
    <template #header>菜品管理</template>
    <el-tabs v-model="active" type="border-card">
      <el-tab-pane label="菜品资料" name="dishes">
        <DishView />
      </el-tab-pane>
      <el-tab-pane label="菜品分类" name="categories">
        <CategoryView />
      </el-tab-pane>
      <el-tab-pane label="规格/做法/单位" name="attributes">
        <AttributesView />
      </el-tab-pane>
    </el-tabs>
  </el-card>
</template>
