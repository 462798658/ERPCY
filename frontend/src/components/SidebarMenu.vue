<script setup lang="ts">
import type { MenuVO } from '../types'

defineProps<{ menu: MenuVO }>()
</script>

<template>
  <el-sub-menu v-if="menu.children && menu.children.length" :index="menu.path || String(menu.id)">
    <template #title>
      <span>{{ menu.name }}</span>
    </template>
    <SidebarMenu v-for="child in menu.children" :key="child.id" :menu="child" />
  </el-sub-menu>
  <el-menu-item v-else :index="menu.path || String(menu.id)">
    {{ menu.name }}
  </el-menu-item>
</template>
