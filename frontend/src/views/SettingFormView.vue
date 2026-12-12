<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { ElMessage } from 'element-plus'
import { useAuthStore } from '../stores/auth'
import { formResources, type FieldDef, type FormResourceDef } from '../config/basicResources'
import { fetchForm, saveForm, type CrudRow } from '../api/crud'

const route = useRoute()
const auth = useAuthStore()

const def = computed<FormResourceDef>(
  () => formResources.find((item) => item.key === route.meta.resource) as FormResourceDef
)
const canEdit = computed(() =>
  auth.hasPermission(`${def.value.permission.replace(/:list$/, '')}:update`)
)

const loading = ref(false)
const saving = ref(false)
const form = reactive<Record<string, unknown>>({})

function defaultValue(field: FieldDef): unknown {
  if (field.type === 'switch') {
    return field.prop === 'status' ? 1 : 0
  }
  if (field.type === 'number' || field.type === 'money') {
    return 0
  }
  return ''
}

async function load() {
  loading.value = true
  try {
    const data = await fetchForm(def.value.key)
    Object.keys(form).forEach((key) => delete form[key])
    def.value.fields.forEach((field) => {
      const value = data[field.prop]
      if (value === null || value === undefined || value === '') {
        form[field.prop] = defaultValue(field)
      } else if (field.type === 'date') {
        form[field.prop] = String(value).slice(0, 10)
      } else {
        form[field.prop] = value
      }
    })
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

async function save() {
  const payload: CrudRow = {}
  def.value.fields.forEach((field) => {
    const value = form[field.prop]
    if (value === '' && field.type === 'date') {
      return
    }
    payload[field.prop] = value
  })
  saving.value = true
  try {
    await saveForm(def.value.key, payload)
    ElMessage.success('设置已保存')
    await load()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    saving.value = false
  }
}

onMounted(load)
watch(() => route.fullPath, load)
</script>

<template>
  <div class="page">
    <div class="page-header">
      <div>
        <h2>{{ def.title }}</h2>
        <p class="description">{{ def.description }}</p>
      </div>
      <el-button v-if="canEdit" type="primary" :loading="saving" @click="save">保存设置</el-button>
    </div>

    <el-card v-loading="loading" shadow="never">
      <el-form label-width="150px">
        <el-row :gutter="24">
          <el-col v-for="field in def.fields" :key="field.prop" :span="12">
            <el-form-item :label="field.label">
              <el-switch
                v-if="field.type === 'switch'"
                v-model="form[field.prop]"
                :active-value="1"
                :inactive-value="0"
                :disabled="!canEdit"
              />
              <el-select
                v-else-if="field.type === 'select'"
                v-model="form[field.prop]"
                style="width: 100%"
                :disabled="!canEdit"
              >
                <el-option
                  v-for="option in field.options"
                  :key="option.value"
                  :label="option.label"
                  :value="option.value"
                />
              </el-select>
              <el-date-picker
                v-else-if="field.type === 'date'"
                v-model="form[field.prop]"
                type="date"
                value-format="YYYY-MM-DD"
                style="width: 100%"
                :disabled="!canEdit"
              />
              <el-input-number
                v-else-if="field.type === 'number' || field.type === 'money'"
                v-model="form[field.prop]"
                :precision="field.type === 'money' ? 2 : 0"
                :step="field.type === 'money' ? 0.01 : 1"
                :min="0"
                style="width: 100%"
                :disabled="!canEdit"
              />
              <el-input
                v-else
                v-model="form[field.prop]"
                :placeholder="field.placeholder"
                maxlength="255"
                :disabled="!canEdit"
              />
            </el-form-item>
          </el-col>
        </el-row>
      </el-form>
      <el-alert
        v-if="!canEdit"
        type="info"
        :closable="false"
        title="当前角色仅有查看权限，如需修改请联系总部管理员"
      />
    </el-card>
  </div>
</template>

<style scoped>
.page-header {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  margin-bottom: 16px;
}

.page-header h2 {
  margin: 0;
  font-size: 18px;
}

.description {
  margin: 6px 0 0;
  color: #909399;
  font-size: 13px;
}
</style>
