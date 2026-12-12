<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useAuthStore } from '../stores/auth'
import {
  createTable,
  deleteTable,
  listTableAreas,
  listTables,
  updateTable
} from '../api/basic'
import type { TableArea, TableItem, TablePayload } from '../api/basic'

const auth = useAuthStore()
const loading = ref(false)
const tables = ref<TableItem[]>([])
const areas = ref<TableArea[]>([])
const keyword = ref('')
const areaId = ref<number | undefined>()
const status = ref<number | undefined>()

const dialogVisible = ref(false)
const saving = ref(false)
const editingId = ref<number | null>(null)
const form = reactive<TablePayload>({
  areaId: 0,
  tableNo: '',
  tableName: '',
  tableType: 1,
  seatCount: 4,
  minConsumeAmount: 0,
  serviceFeeRate: 0,
  sortNo: 0,
  status: 1,
  remark: ''
})

const tableTypes = [
  { label: '小桌', value: 1 },
  { label: '中桌', value: 2 },
  { label: '大桌', value: 3 },
  { label: '包间', value: 4 },
  { label: '吧台', value: 5 }
]

const tableStatuses = ['空闲', '占用', '待结账', '已预订', '清洁中', '停用']

async function load() {
  loading.value = true
  try {
    tables.value = await listTables({
      keyword: keyword.value || undefined,
      areaId: areaId.value,
      status: status.value
    })
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

async function loadAreas() {
  try {
    areas.value = await listTableAreas()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

function areaName(id: number) {
  return areas.value.find((item) => item.id === id)?.areaName ?? '-'
}

function openCreate() {
  editingId.value = null
  Object.assign(form, {
    areaId: areas.value[0]?.id ?? 0,
    tableNo: '',
    tableName: '',
    tableType: 1,
    seatCount: 4,
    minConsumeAmount: 0,
    serviceFeeRate: 0,
    sortNo: 0,
    status: 1,
    remark: ''
  })
  dialogVisible.value = true
}

function openEdit(row: TableItem) {
  editingId.value = row.id
  Object.assign(form, {
    areaId: row.areaId,
    tableNo: row.tableNo,
    tableName: row.tableName,
    tableType: row.tableType,
    seatCount: row.seatCount,
    minConsumeAmount: row.minConsumeAmount,
    serviceFeeRate: row.serviceFeeRate,
    sortNo: row.sortNo,
    status: row.status,
    remark: row.remark
  })
  dialogVisible.value = true
}

async function save() {
  if (!form.areaId || !form.tableNo.trim() || !form.tableName.trim()) {
    ElMessage.warning('请选择区域并填写桌台编号、名称')
    return
  }
  saving.value = true
  try {
    if (editingId.value === null) {
      await createTable(form)
    } else {
      await updateTable(editingId.value, form)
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

async function remove(row: TableItem) {
  try {
    await ElMessageBox.confirm(`确认删除桌台「${row.tableName}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteTable(row.id)
    ElMessage.success('删除成功')
    await load()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

onMounted(async () => {
  auth.ensureStore()
  await loadAreas()
  await load()
})
</script>

<template>
  <el-card shadow="never">
    <template #header>
      <div class="card-header">
        <span>桌台管理</span>
        <el-button
          v-if="auth.hasPermission('basic:table:create')"
          type="primary"
          size="small"
          @click="openCreate"
        >
          新增桌台
        </el-button>
      </div>
    </template>

    <div class="toolbar">
      <el-input v-model="keyword" placeholder="桌台编号 / 名称" clearable style="width: 200px" />
      <el-select v-model="areaId" placeholder="所属区域" clearable style="width: 160px">
        <el-option v-for="area in areas" :key="area.id" :label="area.areaName" :value="area.id" />
      </el-select>
      <el-select v-model="status" placeholder="状态" clearable style="width: 120px">
        <el-option label="启用" :value="1" />
        <el-option label="停用" :value="0" />
      </el-select>
      <el-button type="primary" plain @click="load">查询</el-button>
    </div>

    <el-table v-loading="loading" :data="tables" stripe>
      <el-table-column prop="tableNo" label="桌台编号" width="110" />
      <el-table-column prop="tableName" label="桌台名称" min-width="150" />
      <el-table-column label="所属区域" min-width="130">
        <template #default="{ row }">{{ areaName(row.areaId) }}</template>
      </el-table-column>
      <el-table-column label="类型" width="90">
        <template #default="{ row }">
          {{ tableTypes.find((item) => item.value === row.tableType)?.label ?? '其他' }}
        </template>
      </el-table-column>
      <el-table-column prop="seatCount" label="座位数" width="90" />
      <el-table-column label="桌台状态" width="100">
        <template #default="{ row }">
          <el-tag :type="row.tableStatus === 0 ? 'success' : 'warning'" size="small">
            {{ tableStatuses[row.tableStatus] ?? '未知' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="minConsumeAmount" label="最低消费" width="110" />
      <el-table-column prop="sortNo" label="排序" width="80" />
      <el-table-column label="状态" width="90">
        <template #default="{ row }">
          <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">
            {{ row.status === 1 ? '启用' : '停用' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="140" fixed="right">
        <template #default="{ row }">
          <el-button
            v-if="auth.hasPermission('basic:table:update')"
            link
            type="primary"
            @click="openEdit(row)"
          >
            编辑
          </el-button>
          <el-button
            v-if="auth.hasPermission('basic:table:delete')"
            link
            type="danger"
            @click="remove(row)"
          >
            删除
          </el-button>
        </template>
      </el-table-column>
    </el-table>
  </el-card>

  <el-dialog
    v-model="dialogVisible"
    :title="editingId === null ? '新增桌台' : '编辑桌台'"
    width="540px"
  >
    <el-form label-width="90px">
      <el-form-item label="所属区域" required>
        <el-select v-model="form.areaId" style="width: 100%">
          <el-option v-for="area in areas" :key="area.id" :label="area.areaName" :value="area.id" />
        </el-select>
      </el-form-item>
      <el-form-item label="桌台编号" required>
        <el-input v-model="form.tableNo" maxlength="32" />
      </el-form-item>
      <el-form-item label="桌台名称" required>
        <el-input v-model="form.tableName" maxlength="64" />
      </el-form-item>
      <el-form-item label="桌台类型">
        <el-select v-model="form.tableType" style="width: 100%">
          <el-option v-for="item in tableTypes" :key="item.value" :label="item.label" :value="item.value" />
        </el-select>
      </el-form-item>
      <el-form-item label="座位数">
        <el-input-number v-model="form.seatCount" :min="0" :max="999" />
      </el-form-item>
      <el-form-item label="最低消费">
        <el-input-number v-model="form.minConsumeAmount" :min="0" :precision="2" :step="10" />
      </el-form-item>
      <el-form-item label="服务费率">
        <el-input-number v-model="form.serviceFeeRate" :min="0" :max="1" :precision="4" :step="0.01" />
      </el-form-item>
      <el-form-item label="排序">
        <el-input-number v-model="form.sortNo" :min="0" :max="9999" />
      </el-form-item>
      <el-form-item label="状态">
        <el-switch v-model="form.status" :active-value="1" :inactive-value="0" />
      </el-form-item>
      <el-form-item label="备注">
        <el-input v-model="form.remark" type="textarea" :rows="2" maxlength="255" />
      </el-form-item>
    </el-form>
    <template #footer>
      <el-button @click="dialogVisible = false">取消</el-button>
      <el-button type="primary" :loading="saving" @click="save">保存</el-button>
    </template>
  </el-dialog>
</template>

<style scoped>
.card-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.toolbar {
  display: flex;
  gap: 12px;
  margin-bottom: 16px;
}
</style>
