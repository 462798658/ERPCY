<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  batchCreateTables,
  createTable,
  createTableArea,
  deleteTable,
  deleteTableArea,
  listTableAreas,
  pageTables,
  updateTable,
  updateTableArea,
  updateTableStatus
} from '../api/table'
import { useAuthStore } from '../stores/auth'
import type { TableAreaVO, TableVO } from '../types'

const auth = useAuthStore()
const storeId = ref<string | null>(null)
const areas = ref<TableAreaVO[]>([])
const tables = ref<TableVO[]>([])
const total = ref(0)
const loading = ref(false)
const query = reactive<{ pageNum: number; pageSize: number; areaId?: string; keyword: string }>({
  pageNum: 1,
  pageSize: 20,
  areaId: undefined,
  keyword: ''
})

const areaDialogVisible = ref(false)
const areaDialogTitle = ref('新增区域')
const editingAreaId = ref<string | null>(null)
const areaForm = reactive({ name: '', sortNo: 0, status: 1 })

const tableDialogVisible = ref(false)
const tableDialogTitle = ref('新增桌台')
const editingTableId = ref<string | null>(null)
const tableForm = reactive({
  areaId: null as string | null,
  tableNo: '',
  name: '',
  seats: 4,
  status: 1
})

const batchDialogVisible = ref(false)
const batchForm = reactive({
  areaId: null as string | null,
  prefix: 'A',
  startNo: 1,
  count: 10,
  seats: 4
})
const saving = ref(false)

const currentStoreName = computed(
  () => auth.stores.find((store) => store.id === storeId.value)?.name ?? ''
)

async function init() {
  if (!auth.user) {
    try {
      await auth.loadCurrent()
    } catch {
      return
    }
  }
  storeId.value = auth.currentStoreId ?? auth.stores[0]?.id ?? null
  await refresh()
}

async function refresh() {
  await Promise.all([loadAreas(), loadTables()])
}

async function changeStore() {
  query.areaId = undefined
  query.pageNum = 1
  await refresh()
}

async function loadAreas() {
  if (!storeId.value) {
    areas.value = []
    return
  }
  try {
    areas.value = await listTableAreas(storeId.value)
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

async function loadTables() {
  if (!storeId.value) {
    tables.value = []
    total.value = 0
    return
  }
  loading.value = true
  try {
    const result = await pageTables({
      pageNum: query.pageNum,
      pageSize: query.pageSize,
      storeId: storeId.value,
      areaId: query.areaId,
      keyword: query.keyword
    })
    tables.value = result.records
    total.value = result.total
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

function search() {
  query.pageNum = 1
  loadTables()
}

function openCreateArea() {
  editingAreaId.value = null
  areaDialogTitle.value = '新增区域'
  areaForm.name = ''
  areaForm.sortNo = areas.value.length + 1
  areaForm.status = 1
  areaDialogVisible.value = true
}

function openEditArea(area: TableAreaVO) {
  editingAreaId.value = area.id
  areaDialogTitle.value = '编辑区域'
  areaForm.name = area.name
  areaForm.sortNo = area.sortNo
  areaForm.status = area.status
  areaDialogVisible.value = true
}

async function saveArea() {
  if (!storeId.value) {
    return
  }
  if (!areaForm.name.trim()) {
    ElMessage.warning('请填写区域名称')
    return
  }
  saving.value = true
  try {
    const payload = {
      storeId: storeId.value,
      name: areaForm.name.trim(),
      sortNo: areaForm.sortNo,
      status: areaForm.status
    }
    if (editingAreaId.value) {
      await updateTableArea(editingAreaId.value, payload)
    } else {
      await createTableArea(payload)
    }
    ElMessage.success('保存成功')
    areaDialogVisible.value = false
    await loadAreas()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    saving.value = false
  }
}

async function removeArea(area: TableAreaVO) {
  try {
    await ElMessageBox.confirm(`确认删除区域「${area.name}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteTableArea(area.id)
    ElMessage.success('已删除')
    if (query.areaId === area.id) {
      query.areaId = undefined
    }
    await refresh()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

function openCreateTable() {
  editingTableId.value = null
  tableDialogTitle.value = '新增桌台'
  tableForm.areaId = query.areaId ?? null
  tableForm.tableNo = ''
  tableForm.name = ''
  tableForm.seats = 4
  tableForm.status = 1
  tableDialogVisible.value = true
}

function openEditTable(row: TableVO) {
  editingTableId.value = row.id
  tableDialogTitle.value = '编辑桌台'
  tableForm.areaId = row.areaId
  tableForm.tableNo = row.tableNo
  tableForm.name = row.name ?? ''
  tableForm.seats = row.seats
  tableForm.status = row.status
  tableDialogVisible.value = true
}

async function saveTable() {
  if (!storeId.value) {
    return
  }
  if (!tableForm.tableNo.trim()) {
    ElMessage.warning('请填写桌台号')
    return
  }
  saving.value = true
  try {
    const payload = {
      storeId: storeId.value,
      areaId: tableForm.areaId,
      tableNo: tableForm.tableNo.trim(),
      name: tableForm.name,
      seats: tableForm.seats,
      status: tableForm.status
    }
    if (editingTableId.value) {
      await updateTable(editingTableId.value, payload)
    } else {
      await createTable(payload)
    }
    ElMessage.success('保存成功')
    tableDialogVisible.value = false
    await loadTables()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    saving.value = false
  }
}

function openBatch() {
  batchForm.areaId = query.areaId ?? null
  batchForm.prefix = 'A'
  batchForm.startNo = 1
  batchForm.count = 10
  batchForm.seats = 4
  batchDialogVisible.value = true
}

async function saveBatch() {
  if (!storeId.value) {
    return
  }
  if (!batchForm.prefix.trim()) {
    ElMessage.warning('请填写桌台号前缀')
    return
  }
  saving.value = true
  try {
    const count = await batchCreateTables({
      storeId: storeId.value,
      areaId: batchForm.areaId,
      prefix: batchForm.prefix.trim(),
      startNo: batchForm.startNo,
      count: batchForm.count,
      seats: batchForm.seats
    })
    ElMessage.success(`已生成 ${count} 个桌台`)
    batchDialogVisible.value = false
    await loadTables()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    saving.value = false
  }
}

async function toggleStatus(row: TableVO) {
  const next = row.status === 1 ? 0 : 1
  try {
    await updateTableStatus(row.id, next)
    ElMessage.success(next === 1 ? '已启用' : '已停用')
    await loadTables()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

async function removeTable(row: TableVO) {
  try {
    await ElMessageBox.confirm(`确认删除桌台「${row.tableNo}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteTable(row.id)
    ElMessage.success('已删除')
    await loadTables()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

onMounted(init)
</script>

<template>
  <el-card shadow="never">
    <template #header>
      <div class="card-header">
        <span>桌台管理<em v-if="currentStoreName"> · {{ currentStoreName }}</em></span>
        <div class="actions">
          <el-select
            v-model="storeId"
            placeholder="选择门店"
            style="width: 180px"
            @change="changeStore"
          >
            <el-option
              v-for="store in auth.stores"
              :key="store.id"
              :label="store.name"
              :value="store.id"
            />
          </el-select>
          <el-button @click="refresh">刷新</el-button>
        </div>
      </div>
    </template>

    <el-empty v-if="!storeId" description="当前账号未授权任何门店" />

    <el-row v-else :gutter="16">
      <el-col :span="7">
        <div class="panel">
          <div class="panel-header">
            <span>区域</span>
            <el-button v-permission="'table:create'" link type="primary" @click="openCreateArea">
              新增
            </el-button>
          </div>
          <ul class="area-list">
            <li
              :class="{ active: query.areaId === undefined }"
              @click="((query.areaId = undefined), search())"
            >
              全部桌台
            </li>
            <li
              v-for="area in areas"
              :key="area.id"
              :class="{ active: query.areaId === area.id }"
              @click="((query.areaId = area.id), search())"
            >
              <span>{{ area.name }}</span>
              <span class="area-actions">
                <el-button v-permission="'table:update'" link type="primary" @click.stop="openEditArea(area)">
                  改
                </el-button>
                <el-button v-permission="'table:delete'" link type="danger" @click.stop="removeArea(area)">
                  删
                </el-button>
              </span>
            </li>
            <li v-if="areas.length === 0" class="empty">暂无区域</li>
          </ul>
        </div>
      </el-col>
      <el-col :span="17">
        <div class="table-toolbar">
          <el-input
            v-model="query.keyword"
            placeholder="桌台号或名称"
            clearable
            style="width: 180px"
            @keyup.enter="search"
          />
          <el-button @click="search">查询</el-button>
          <el-button v-permission="'table:create'" type="primary" @click="openCreateTable">
            新增桌台
          </el-button>
          <el-button v-permission="'table:batch'" @click="openBatch">批量生成</el-button>
        </div>

        <el-table v-loading="loading" :data="tables" stripe>
          <el-table-column prop="tableNo" label="桌台号" width="110" />
          <el-table-column prop="name" label="名称" width="120" />
          <el-table-column prop="areaName" label="区域" width="120">
            <template #default="{ row }">{{ row.areaName || '未分区' }}</template>
          </el-table-column>
          <el-table-column prop="seats" label="座位数" width="90" />
          <el-table-column prop="qrCode" label="二维码" min-width="180" show-overflow-tooltip />
          <el-table-column label="状态" width="90">
            <template #default="{ row }">
              <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">
                {{ row.status === 1 ? '启用' : '停用' }}
              </el-tag>
            </template>
          </el-table-column>
          <el-table-column label="操作" width="180">
            <template #default="{ row }">
              <el-button v-permission="'table:update'" link type="primary" @click="openEditTable(row)">
                编辑
              </el-button>
              <el-button v-permission="'table:update'" link type="warning" @click="toggleStatus(row)">
                {{ row.status === 1 ? '停用' : '启用' }}
              </el-button>
              <el-button v-permission="'table:delete'" link type="danger" @click="removeTable(row)">
                删除
              </el-button>
            </template>
          </el-table-column>
        </el-table>

        <div class="pager">
          <el-pagination
            v-model:current-page="query.pageNum"
            v-model:page-size="query.pageSize"
            :total="total"
            :page-sizes="[20, 50, 100]"
            layout="total, sizes, prev, pager, next"
            @current-change="loadTables"
            @size-change="search"
          />
        </div>
      </el-col>
    </el-row>

    <el-dialog v-model="areaDialogVisible" :title="areaDialogTitle" width="420px">
      <el-form label-width="80px">
        <el-form-item label="区域名称" required>
          <el-input v-model="areaForm.name" placeholder="例如 A 区" />
        </el-form-item>
        <el-form-item label="排序">
          <el-input-number v-model="areaForm.sortNo" :min="0" />
        </el-form-item>
        <el-form-item label="状态">
          <el-radio-group v-model="areaForm.status">
            <el-radio :value="1">启用</el-radio>
            <el-radio :value="0">停用</el-radio>
          </el-radio-group>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="areaDialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="saveArea">保存</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="tableDialogVisible" :title="tableDialogTitle" width="460px">
      <el-form label-width="80px">
        <el-form-item label="桌台号" required>
          <el-input v-model="tableForm.tableNo" placeholder="例如 A01" />
        </el-form-item>
        <el-form-item label="名称">
          <el-input v-model="tableForm.name" placeholder="默认与桌台号一致" />
        </el-form-item>
        <el-form-item label="区域">
          <el-select v-model="tableForm.areaId" clearable placeholder="未分区" style="width: 100%">
            <el-option v-for="area in areas" :key="area.id" :label="area.name" :value="area.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="座位数">
          <el-input-number v-model="tableForm.seats" :min="1" :max="100" />
        </el-form-item>
        <el-form-item label="状态">
          <el-radio-group v-model="tableForm.status">
            <el-radio :value="1">启用</el-radio>
            <el-radio :value="0">停用</el-radio>
          </el-radio-group>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="tableDialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="saveTable">保存</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="batchDialogVisible" title="批量生成桌台" width="460px">
      <el-form label-width="90px">
        <el-form-item label="区域">
          <el-select v-model="batchForm.areaId" clearable placeholder="未分区" style="width: 100%">
            <el-option v-for="area in areas" :key="area.id" :label="area.name" :value="area.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="桌台号前缀" required>
          <el-input v-model="batchForm.prefix" placeholder="例如 A" />
        </el-form-item>
        <el-form-item label="起始序号">
          <el-input-number v-model="batchForm.startNo" :min="1" />
        </el-form-item>
        <el-form-item label="生成数量">
          <el-input-number v-model="batchForm.count" :min="1" :max="200" />
        </el-form-item>
        <el-form-item label="座位数">
          <el-input-number v-model="batchForm.seats" :min="1" :max="100" />
        </el-form-item>
        <el-alert
          type="info"
          :closable="false"
          :title="`将生成 ${batchForm.prefix}${batchForm.startNo} ~ ${batchForm.prefix}${batchForm.startNo + batchForm.count - 1}`"
        />
      </el-form>
      <template #footer>
        <el-button @click="batchDialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="saveBatch">生成</el-button>
      </template>
    </el-dialog>
  </el-card>
</template>

<style scoped>
.card-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
}

.card-header em {
  font-style: normal;
  color: #909399;
  font-size: 13px;
}

.actions {
  display: flex;
  align-items: center;
  gap: 8px;
}

.panel {
  border: 1px solid #ebeef5;
  border-radius: 6px;
  overflow: hidden;
}

.panel-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 10px 12px;
  background: #f5f7fa;
  font-weight: 500;
}

.area-list {
  list-style: none;
  margin: 0;
  padding: 0;
}

.area-list li {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 10px 12px;
  cursor: pointer;
  border-bottom: 1px solid #f2f3f5;
  color: #606266;
}

.area-list li.active {
  background: #ecf5ff;
  color: #409eff;
}

.area-list li.empty {
  cursor: default;
  color: #c0c4cc;
}

.area-actions {
  display: flex;
  gap: 2px;
}

.table-toolbar {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-bottom: 12px;
  flex-wrap: wrap;
}

.pager {
  display: flex;
  justify-content: flex-end;
  margin-top: 16px;
}
</style>
