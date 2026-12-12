<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useAuthStore } from '../stores/auth'
import {
  listResources,
  type FieldDef,
  type ListResourceDef
} from '../config/basicResources'
import {
  createResource,
  deleteResource,
  listResource,
  updateResource,
  type CrudRow
} from '../api/crud'

const route = useRoute()
const auth = useAuthStore()

const def = computed<ListResourceDef>(
  () => listResources.find((item) => item.key === route.meta.resource) as ListResourceDef
)
const permissionPrefix = computed(() => def.value.permission.replace(/:list$/, ''))
const canCreate = computed(() => auth.hasPermission(`${permissionPrefix.value}:create`))
const canUpdate = computed(() => auth.hasPermission(`${permissionPrefix.value}:update`))
const canDelete = computed(() => auth.hasPermission(`${permissionPrefix.value}:delete`))
const hasStatus = computed(() => def.value.fields.some((field) => field.prop === 'status'))

const loading = ref(false)
const rows = ref<CrudRow[]>([])
const keyword = ref('')
const status = ref<number | undefined>()

const dialogVisible = ref(false)
const saving = ref(false)
const editingId = ref<number | null>(null)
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

function resetForm(row?: CrudRow) {
  Object.keys(form).forEach((key) => delete form[key])
  def.value.fields.forEach((field) => {
    const value = row ? row[field.prop] : undefined
    form[field.prop] = value === null || value === undefined ? defaultValue(field) : value
    if (field.type === 'date' && typeof form[field.prop] === 'string') {
      form[field.prop] = String(form[field.prop]).slice(0, 10)
    }
  })
}

async function load() {
  loading.value = true
  try {
    rows.value = await listResource(def.value.key, {
      keyword: keyword.value || undefined,
      status: hasStatus.value ? status.value : undefined
    })
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

function openCreate() {
  editingId.value = null
  resetForm()
  dialogVisible.value = true
}

function openEdit(row: CrudRow) {
  editingId.value = Number(row.id)
  resetForm(row)
  dialogVisible.value = true
}

async function save() {
  const missing = def.value.fields.find(
    (field) =>
      field.required &&
      (form[field.prop] === undefined ||
        form[field.prop] === null ||
        String(form[field.prop]).trim() === '')
  )
  if (missing) {
    ElMessage.warning(`请填写${missing.label}`)
    return
  }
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
    if (editingId.value === null) {
      await createResource(def.value.key, payload)
    } else {
      await updateResource(def.value.key, editingId.value, payload)
    }
    ElMessage.success('保存成功')
    dialogVisible.value = false
    await load()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    saving.value = false
  }
}

async function remove(row: CrudRow) {
  try {
    await ElMessageBox.confirm('确认删除该记录？删除后不可恢复。', '提示', {
      type: 'warning',
      confirmButtonText: '删除',
      cancelButtonText: '取消'
    })
  } catch {
    return
  }
  try {
    await deleteResource(def.value.key, Number(row.id))
    ElMessage.success('已删除')
    await load()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

function display(row: CrudRow, field: FieldDef): string {
  const value = row[field.prop]
  if (value === null || value === undefined || value === '') {
    return '-'
  }
  if (field.type === 'select' || field.type === 'switch') {
    const options = field.options ??
      [
        { label: '否', value: 0 },
        { label: '是', value: 1 }
      ]
    return options.find((option) => Number(option.value) === Number(value))?.label ?? String(value)
  }
  if (field.type === 'money') {
    return Number(value).toFixed(2)
  }
  return String(value)
}

function search() {
  load()
}

onMounted(load)
watch(() => route.fullPath, load)
</script>

<template>
  <div class="page">
    <div class="page-header">
      <h2>{{ def.title }}</h2>
      <el-button v-if="canCreate" type="primary" @click="openCreate">新增</el-button>
    </div>

    <div class="toolbar">
      <el-input
        v-model="keyword"
        placeholder="输入关键字搜索"
        clearable
        style="width: 240px"
        @keyup.enter="search"
        @clear="search"
      />
      <el-select
        v-if="hasStatus"
        v-model="status"
        placeholder="全部状态"
        clearable
        style="width: 140px"
        @change="search"
      >
        <el-option label="启用" :value="1" />
        <el-option label="停用" :value="0" />
      </el-select>
      <el-button @click="search">查询</el-button>
    </div>

    <el-table v-loading="loading" :data="rows" border stripe>
      <el-table-column
        v-for="field in def.fields"
        :key="field.prop"
        :label="field.label"
        :width="field.width"
        :min-width="field.width ? undefined : 110"
        show-overflow-tooltip
      >
        <template #default="{ row }">{{ display(row, field) }}</template>
      </el-table-column>
      <el-table-column v-if="canUpdate || canDelete" label="操作" width="140" fixed="right">
        <template #default="{ row }">
          <el-button v-if="canUpdate" link type="primary" @click="openEdit(row)">编辑</el-button>
          <el-button v-if="canDelete" link type="danger" @click="remove(row)">删除</el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-dialog
      v-model="dialogVisible"
      :title="editingId === null ? `新增${def.title}` : `编辑${def.title}`"
      width="720px"
      destroy-on-close
    >
      <el-form label-width="120px">
        <el-row :gutter="16">
          <el-col v-for="field in def.fields" :key="field.prop" :span="12">
            <el-form-item :label="field.label" :required="field.required">
              <el-switch
                v-if="field.type === 'switch'"
                v-model="form[field.prop]"
                :active-value="1"
                :inactive-value="0"
              />
              <el-select
                v-else-if="field.type === 'select'"
                v-model="form[field.prop]"
                style="width: 100%"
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
              />
              <el-input-number
                v-else-if="field.type === 'number' || field.type === 'money'"
                v-model="form[field.prop]"
                :precision="field.type === 'money' ? 2 : 0"
                :step="field.type === 'money' ? 0.01 : 1"
                :min="0"
                style="width: 100%"
              />
              <el-input
                v-else
                v-model="form[field.prop]"
                :placeholder="field.placeholder"
                maxlength="255"
              />
            </el-form-item>
          </el-col>
        </el-row>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="save">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<style scoped>
.page-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 12px;
}

.page-header h2 {
  margin: 0;
  font-size: 18px;
}

.toolbar {
  display: flex;
  gap: 8px;
  margin-bottom: 12px;
}
</style>
