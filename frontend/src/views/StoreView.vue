<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { createStore, deleteStore, pageStores, updateStore } from '../api/store'
import type { StoreDetailVO } from '../types'

const loading = ref(false)
const stores = ref<StoreDetailVO[]>([])
const total = ref(0)
const query = reactive<{ pageNum: number; pageSize: number; keyword: string; status?: number }>({
  pageNum: 1,
  pageSize: 10,
  keyword: '',
  status: undefined
})

const dialogVisible = ref(false)
const dialogTitle = ref('新增门店')
const editingId = ref<string | null>(null)
const saving = ref(false)
const form = reactive({
  code: '',
  name: '',
  address: '',
  phone: '',
  openTime: '',
  closeTime: '',
  businessDays: [] as number[],
  status: 1
})

const weekOptions = [
  { label: '周一', value: 1 },
  { label: '周二', value: 2 },
  { label: '周三', value: 3 },
  { label: '周四', value: 4 },
  { label: '周五', value: 5 },
  { label: '周六', value: 6 },
  { label: '周日', value: 7 }
]

async function loadStores() {
  loading.value = true
  try {
    const result = await pageStores(query)
    stores.value = result.records
    total.value = result.total
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

function resetForm() {
  form.code = ''
  form.name = ''
  form.address = ''
  form.phone = ''
  form.openTime = ''
  form.closeTime = ''
  form.businessDays = []
  form.status = 1
}

function openCreate() {
  editingId.value = null
  dialogTitle.value = '新增门店'
  resetForm()
  dialogVisible.value = true
}

function parseDays(value: string | null): number[] {
  if (!value) {
    return []
  }
  return value
    .split(',')
    .map((item) => Number(item))
    .filter((item) => Number.isFinite(item))
}

function openEdit(row: StoreDetailVO) {
  editingId.value = row.id
  dialogTitle.value = '编辑门店'
  form.code = row.code
  form.name = row.name
  form.address = row.address ?? ''
  form.phone = row.phone ?? ''
  form.openTime = row.openTime ?? ''
  form.closeTime = row.closeTime ?? ''
  form.businessDays = parseDays(row.businessDays)
  form.status = row.status
  dialogVisible.value = true
}

function daysLabel(value: string | null) {
  const days = parseDays(value)
  if (days.length === 0) {
    return '未设置'
  }
  if (days.length === 7) {
    return '每天'
  }
  return days.map((day) => `周${'一二三四五六日'[day - 1]}`).join('、')
}

function timeRange(row: StoreDetailVO) {
  if (!row.openTime && !row.closeTime) {
    return '未设置'
  }
  return `${row.openTime ?? '--:--'} ~ ${row.closeTime ?? '--:--'}`
}

async function save() {
  if (!editingId.value && !form.code.trim()) {
    ElMessage.warning('请填写门店编码')
    return
  }
  if (!form.name.trim()) {
    ElMessage.warning('请填写门店名称')
    return
  }
  saving.value = true
  try {
    const payload = {
      code: form.code.trim(),
      name: form.name.trim(),
      address: form.address,
      phone: form.phone,
      openTime: form.openTime,
      closeTime: form.closeTime,
      businessDays: form.businessDays.join(','),
      status: form.status
    }
    if (editingId.value) {
      await updateStore(editingId.value, payload)
    } else {
      await createStore(payload)
    }
    ElMessage.success('保存成功')
    dialogVisible.value = false
    await loadStores()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    saving.value = false
  }
}

async function removeStore(row: StoreDetailVO) {
  try {
    await ElMessageBox.confirm(`确认删除门店「${row.name}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteStore(row.id)
    ElMessage.success('已删除')
    await loadStores()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

function search() {
  query.pageNum = 1
  loadStores()
}

onMounted(loadStores)
</script>

<template>
  <el-card shadow="never">
    <template #header>
      <div class="card-header">
        <span>门店管理</span>
        <div class="actions">
          <el-input
            v-model="query.keyword"
            placeholder="编码或名称"
            clearable
            style="width: 180px"
            @keyup.enter="search"
          />
          <el-select v-model="query.status" placeholder="状态" clearable style="width: 110px">
            <el-option label="营业" :value="1" />
            <el-option label="停用" :value="0" />
          </el-select>
          <el-button @click="search">查询</el-button>
          <el-button v-permission="'store:create'" type="primary" @click="openCreate">
            新增门店
          </el-button>
        </div>
      </div>
    </template>

    <el-table v-loading="loading" :data="stores" stripe>
      <el-table-column prop="code" label="门店编码" width="130" />
      <el-table-column prop="name" label="门店名称" min-width="160" />
      <el-table-column prop="address" label="地址" min-width="200" />
      <el-table-column prop="phone" label="联系电话" width="140" />
      <el-table-column label="营业时间" width="170">
        <template #default="{ row }">{{ timeRange(row) }}</template>
      </el-table-column>
      <el-table-column label="营业日" width="150">
        <template #default="{ row }">{{ daysLabel(row.businessDays) }}</template>
      </el-table-column>
      <el-table-column label="状态" width="90">
        <template #default="{ row }">
          <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">
            {{ row.status === 1 ? '营业' : '停用' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="140">
        <template #default="{ row }">
          <el-button v-permission="'store:update'" link type="primary" @click="openEdit(row)">
            编辑
          </el-button>
          <el-button v-permission="'store:delete'" link type="danger" @click="removeStore(row)">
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
        :page-sizes="[10, 20, 50]"
        layout="total, sizes, prev, pager, next"
        @current-change="loadStores"
        @size-change="search"
      />
    </div>

    <el-dialog v-model="dialogVisible" :title="dialogTitle" width="560px">
      <el-form label-width="90px">
        <el-form-item label="门店编码" required>
          <el-input v-model="form.code" :disabled="Boolean(editingId)" placeholder="例如 S003" />
        </el-form-item>
        <el-form-item label="门店名称" required>
          <el-input v-model="form.name" placeholder="请输入门店名称" />
        </el-form-item>
        <el-form-item label="地址">
          <el-input v-model="form.address" placeholder="请输入地址" />
        </el-form-item>
        <el-form-item label="联系电话">
          <el-input v-model="form.phone" placeholder="请输入联系电话" />
        </el-form-item>
        <el-form-item label="营业时间">
          <div class="time-range">
            <el-time-select
              v-model="form.openTime"
              start="00:00"
              step="00:30"
              end="23:30"
              placeholder="开始"
              style="width: 130px"
            />
            <span class="sep">至</span>
            <el-time-select
              v-model="form.closeTime"
              start="00:00"
              step="00:30"
              end="23:30"
              placeholder="结束"
              style="width: 130px"
            />
          </div>
        </el-form-item>
        <el-form-item label="营业日">
          <el-checkbox-group v-model="form.businessDays">
            <el-checkbox v-for="day in weekOptions" :key="day.value" :value="day.value">
              {{ day.label }}
            </el-checkbox>
          </el-checkbox-group>
        </el-form-item>
        <el-form-item label="状态">
          <el-radio-group v-model="form.status">
            <el-radio :value="1">营业</el-radio>
            <el-radio :value="0">停用</el-radio>
          </el-radio-group>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="save">保存</el-button>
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

.actions {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-wrap: wrap;
}

.pager {
  display: flex;
  justify-content: flex-end;
  margin-top: 16px;
}

.time-range {
  display: flex;
  align-items: center;
  gap: 8px;
}

.sep {
  color: #909399;
}
</style>
