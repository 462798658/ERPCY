<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useRoute } from 'vue-router'

const route = useRoute()
const tabs = computed(() => (route.meta.tabs as string[] | undefined) ?? [])
const active = ref('')

watch(
  tabs,
  (list) => {
    if (!list.includes(active.value)) {
      active.value = list[0] ?? ''
    }
  },
  { immediate: true }
)
</script>

<template>
  <el-card shadow="never">
    <template #header>{{ route.meta.title }}</template>
    <el-tabs v-model="active" type="border-card">
      <el-tab-pane v-for="tab in tabs" :key="tab" :label="tab" :name="tab">
        <el-empty :description="`${tab}功能建设中`" />
      </el-tab-pane>
    </el-tabs>
  </el-card>
</template>
