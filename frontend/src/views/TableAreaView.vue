<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useAuthStore } from '../stores/auth'
import {
  createTableArea,
  deleteTableArea,
  listTableAreas,
  updateTableArea
} from '../api/basic'
import type { TableArea, TableAreaPayload } from '../api/basic'

const auth = useAuthStore()
const loading = ref(false)
const areas = ref<TableArea[]>([])
const keyword = ref('')
const status = ref<number | undefined>()

const dialogVisible = ref(false)
const saving = ref(false)
const editingId = ref<number | null>(null)
const form = reactive<TableAreaPayload>({
  areaNo: '',
  areaName: '',
  floorNo: '1F',
  areaType: 1,
  seatCount: 0,
  isShowMap: 1,
  sortNo: 0,
  status: 1,
  remark: ''
})

const areaTypes = [
  { label: '大厅', value: 1 },
  { label: '包间区', value: 2 },
  { label: '吧台区', value: 3 },
  { label: '露台', value: 4 },
  { label: '外摆', value: 5 }
]

async function load() {
  loading.value = true
  try {
    areas.value = await listTableAreas({
      keyword: keyword.value || undefined,
      status: status.value
    })
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

function openCreate() {
  editingId.value = null
  Object.assign(form, {
    areaNo: '',
    areaName: '',
    floorNo: '1F',
    areaType: 1,
    seatCount: 0,
    isShowMap: 1,
    sortNo: 0,
    status: 1,
    remark: ''
  })
  dialogVisible.value = true
}

function openEdit(row: TableArea) {
  editingId.value = row.id
  Object.assign(form, {
    areaNo: row.areaNo,
    areaName: row.areaName,
    floorNo: row.floorNo,
    areaType: row.areaType,
    seatCount: row.seatCount,
    isShowMap: row.isShowMap,
    sortNo: row.sortNo,
    status: row.status,
    remark: row.remark
  })
  dialogVisible.value = true
}

async function save() {
  if (!form.areaNo.trim() || !form.areaName.trim()) {
    ElMessage.warning('请填写区域编码与名称')
    return
  }
  saving.value = true
  try {
    if (editingId.value === null) {
      await createTableArea(form)
    } else {
      await updateTableArea(editingId.value, form)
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

async function remove(row: TableArea) {
  try {
    await ElMessageBox.confirm(`确认删除区域「${row.areaName}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteTableArea(row.id)
    ElMessage.success('删除成功')
    await load()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

function areaTypeName(value: number) {
  return areaTypes.find((item) => item.value === value)?.label ?? '其他'
}

onMounted(async () => {
  auth.ensureStore()
  await load()
})
</script>

<template>
  <el-card shadow="never">
    <template #header>
      <div class="card-header">
        <span>桌台区域</span>
        <el-button
          v-if="auth.hasPermission('basic:tableArea:create')"
          type="primary"
          size="small"
          @click="openCreate"
        >
          新增区域
        </el-button>
      </div>
    </template>

    <div class="toolbar">
      <el-input v-model="keyword" placeholder="区域编码 / 名称" clearable style="width: 200px" />
      <el-select v-model="status" placeholder="状态" clearable style="width: 120px">
        <el-option label="启用" :value="1" />
        <el-option label="停用" :value="0" />
      </el-select>
      <el-button type="primary" plain @click="load">查询</el-button>
    </div>

    <el-table v-loading="loading" :data="areas" stripe>
      <el-table-column prop="areaNo" label="区域编码" width="120" />
      <el-table-column prop="areaName" label="区域名称" min-width="140" />
      <el-table-column prop="floorNo" label="楼层" width="90" />
      <el-table-column label="类型" width="100">
        <template #default="{ row }">{{ areaTypeName(row.areaType) }}</template>
      </el-table-column>
      <el-table-column prop="seatCount" label="座位数" width="90" />
      <el-table-column label="桌图显示" width="100">
        <template #default="{ row }">{{ row.isShowMap === 1 ? '显示' : '隐藏' }}</template>
      </el-table-column>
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
            v-if="auth.hasPermission('basic:tableArea:update')"
            link
            type="primary"
            @click="openEdit(row)"
          >
            编辑
          </el-button>
          <el-button
            v-if="auth.hasPermission('basic:tableArea:delete')"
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
    :title="editingId === null ? '新增区域' : '编辑区域'"
    width="520px"
  >
    <el-form label-width="90px">
      <el-form-item label="区域编码" required>
        <el-input v-model="form.areaNo" maxlength="32" />
      </el-form-item>
      <el-form-item label="区域名称" required>
        <el-input v-model="form.areaName" maxlength="64" />
      </el-form-item>
      <el-form-item label="楼层">
        <el-input v-model="form.floorNo" maxlength="16" />
      </el-form-item>
      <el-form-item label="区域类型">
        <el-select v-model="form.areaType" style="width: 100%">
          <el-option v-for="item in areaTypes" :key="item.value" :label="item.label" :value="item.value" />
        </el-select>
      </el-form-item>
      <el-form-item label="座位数">
        <el-input-number v-model="form.seatCount" :min="0" :max="9999" />
      </el-form-item>
      <el-form-item label="桌图显示">
        <el-switch v-model="form.isShowMap" :active-value="1" :inactive-value="0" />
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
