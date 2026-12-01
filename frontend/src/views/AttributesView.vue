<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  createAttrGroup,
  createUnit,
  deleteAttrGroup,
  deleteUnit,
  listAttrGroups,
  listUnits,
  updateAttrGroup,
  updateUnit
} from '../api/dish'
import type { AttrGroupVO, AttrItemVO, UnitVO } from '../types'

const activeType = ref<'SPEC' | 'METHOD'>('SPEC')
const groups = ref<AttrGroupVO[]>([])
const units = ref<UnitVO[]>([])
const loading = ref(false)
const saving = ref(false)

const groupDialogVisible = ref(false)
const groupDialogTitle = ref('新增规格组')
const editingGroupId = ref<string | null>(null)
const groupForm = reactive({
  name: '',
  requiredFlag: 0,
  sortNo: 0,
  status: 1,
  items: [] as AttrItemVO[]
})

const unitDialogVisible = ref(false)
const unitDialogTitle = ref('新增单位')
const editingUnitId = ref<string | null>(null)
const unitForm = reactive({
  name: '',
  symbol: '',
  ratio: 1,
  baseUnitId: null as string | null,
  status: 1
})

function typeLabel() {
  return activeType.value === 'SPEC' ? '规格' : '做法'
}

async function loadGroups() {
  loading.value = true
  try {
    groups.value = await listAttrGroups(activeType.value)
  } catch {
    groups.value = []
  } finally {
    loading.value = false
  }
}

async function loadUnits() {
  try {
    units.value = await listUnits()
  } catch {
    units.value = []
  }
}

function switchType(type: 'SPEC' | 'METHOD') {
  activeType.value = type
  loadGroups()
}

function openCreateGroup() {
  editingGroupId.value = null
  groupDialogTitle.value = `新增${typeLabel()}组`
  groupForm.name = ''
  groupForm.requiredFlag = 0
  groupForm.sortNo = groups.value.length + 1
  groupForm.status = 1
  groupForm.items = []
  groupDialogVisible.value = true
}

function openEditGroup(row: AttrGroupVO) {
  editingGroupId.value = row.id
  groupDialogTitle.value = `编辑${typeLabel()}组`
  groupForm.name = row.name
  groupForm.requiredFlag = row.requiredFlag
  groupForm.sortNo = row.sortNo
  groupForm.status = row.status
  groupForm.items = row.items.map((item) => ({ ...item }))
  groupDialogVisible.value = true
}

function addItem() {
  groupForm.items.push({
    name: '',
    priceDelta: 0,
    defaultFlag: 0,
    sortNo: groupForm.items.length + 1,
    status: 1
  })
}

function removeItem(index: number) {
  groupForm.items.splice(index, 1)
}

async function saveGroup() {
  if (!groupForm.name.trim()) {
    ElMessage.warning('请填写分组名称')
    return
  }
  if (groupForm.items.some((item) => !item.name.trim())) {
    ElMessage.warning('请填写全部选项名称')
    return
  }
  saving.value = true
  try {
    const payload = {
      type: activeType.value,
      name: groupForm.name.trim(),
      requiredFlag: groupForm.requiredFlag,
      sortNo: groupForm.sortNo,
      status: groupForm.status,
      items: groupForm.items.map((item) => ({
        name: item.name.trim(),
        priceDelta: Number(item.priceDelta) || 0,
        defaultFlag: item.defaultFlag,
        sortNo: item.sortNo,
        status: item.status
      }))
    }
    if (editingGroupId.value) {
      await updateAttrGroup(editingGroupId.value, payload)
    } else {
      await createAttrGroup(payload)
    }
    ElMessage.success('保存成功')
    groupDialogVisible.value = false
    await loadGroups()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    saving.value = false
  }
}

async function removeGroup(row: AttrGroupVO) {
  try {
    await ElMessageBox.confirm(`确认删除分组「${row.name}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteAttrGroup(row.id)
    ElMessage.success('已删除')
    await loadGroups()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

function openCreateUnit() {
  editingUnitId.value = null
  unitDialogTitle.value = '新增单位'
  unitForm.name = ''
  unitForm.symbol = ''
  unitForm.ratio = 1
  unitForm.baseUnitId = null
  unitForm.status = 1
  unitDialogVisible.value = true
}

function openEditUnit(row: UnitVO) {
  editingUnitId.value = row.id
  unitDialogTitle.value = '编辑单位'
  unitForm.name = row.name
  unitForm.symbol = row.symbol ?? ''
  unitForm.ratio = Number(row.ratio)
  unitForm.baseUnitId = row.baseUnitId
  unitForm.status = row.status
  unitDialogVisible.value = true
}

async function saveUnit() {
  if (!unitForm.name.trim()) {
    ElMessage.warning('请填写单位名称')
    return
  }
  saving.value = true
  try {
    const payload = {
      name: unitForm.name.trim(),
      symbol: unitForm.symbol,
      ratio: Number(unitForm.ratio) || 1,
      baseUnitId: unitForm.baseUnitId,
      status: unitForm.status
    }
    if (editingUnitId.value) {
      await updateUnit(editingUnitId.value, payload)
    } else {
      await createUnit(payload)
    }
    ElMessage.success('保存成功')
    unitDialogVisible.value = false
    await loadUnits()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    saving.value = false
  }
}

async function removeUnit(row: UnitVO) {
  try {
    await ElMessageBox.confirm(`确认删除单位「${row.name}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteUnit(row.id)
    ElMessage.success('已删除')
    await loadUnits()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

onMounted(() => {
  loadGroups()
  loadUnits()
})
</script>

<template>
  <el-card shadow="never">
    <template #header>
      <div class="card-header">
        <span>规格、做法与单位</span>
        <div class="actions">
          <el-radio-group :model-value="activeType" @change="switchType">
            <el-radio-button value="SPEC">规格</el-radio-button>
            <el-radio-button value="METHOD">做法</el-radio-button>
          </el-radio-group>
          <el-button v-permission="'dish:attr:manage'" type="primary" @click="openCreateGroup">
            新增{{ typeLabel() }}组
          </el-button>
        </div>
      </div>
    </template>

    <el-table v-loading="loading" :data="groups" stripe>
      <el-table-column prop="name" label="分组名称" min-width="160" />
      <el-table-column label="必选" width="90">
        <template #default="{ row }">
          <el-tag :type="row.requiredFlag === 1 ? 'warning' : 'info'" size="small">
            {{ row.requiredFlag === 1 ? '必选' : '可选' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="选项" min-width="260">
        <template #default="{ row }">
          <el-tag
            v-for="item in row.items"
            :key="item.id ?? item.name"
            size="small"
            class="item-tag"
            :type="item.status === 1 ? 'success' : 'info'"
          >
            {{ item.name }}<span v-if="Number(item.priceDelta) > 0">+{{ item.priceDelta }}</span>
          </el-tag>
          <span v-if="row.items.length === 0" class="muted">暂无选项</span>
        </template>
      </el-table-column>
      <el-table-column prop="sortNo" label="排序" width="80" />
      <el-table-column label="状态" width="90">
        <template #default="{ row }">
          <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">
            {{ row.status === 1 ? '启用' : '停用' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="140">
        <template #default="{ row }">
          <el-button v-permission="'dish:attr:manage'" link type="primary" @click="openEditGroup(row)">
            编辑
          </el-button>
          <el-button v-permission="'dish:attr:manage'" link type="danger" @click="removeGroup(row)">
            删除
          </el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-divider content-position="left">单位管理</el-divider>

    <div class="unit-header">
      <el-button v-permission="'dish:unit:manage'" type="primary" @click="openCreateUnit">
        新增单位
      </el-button>
    </div>

    <el-table :data="units" stripe>
      <el-table-column prop="name" label="单位名称" min-width="140" />
      <el-table-column prop="symbol" label="符号" width="100" />
      <el-table-column prop="ratio" label="换算比例" width="120" />
      <el-table-column label="状态" width="90">
        <template #default="{ row }">
          <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">
            {{ row.status === 1 ? '启用' : '停用' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="140">
        <template #default="{ row }">
          <el-button v-permission="'dish:unit:manage'" link type="primary" @click="openEditUnit(row)">
            编辑
          </el-button>
          <el-button v-permission="'dish:unit:manage'" link type="danger" @click="removeUnit(row)">
            删除
          </el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-dialog v-model="groupDialogVisible" :title="groupDialogTitle" width="720px">
      <el-form label-width="90px">
        <el-row :gutter="12">
          <el-col :span="12">
            <el-form-item label="分组名称" required>
              <el-input v-model="groupForm.name" placeholder="例如 口味" />
            </el-form-item>
          </el-col>
          <el-col :span="6">
            <el-form-item label="必选">
              <el-switch v-model="groupForm.requiredFlag" :active-value="1" :inactive-value="0" />
            </el-form-item>
          </el-col>
          <el-col :span="6">
            <el-form-item label="排序">
              <el-input-number v-model="groupForm.sortNo" :min="0" style="width: 100%" />
            </el-form-item>
          </el-col>
        </el-row>
        <el-form-item label="选项">
          <div class="items">
            <div v-for="(item, index) in groupForm.items" :key="index" class="item-row">
              <el-input v-model="item.name" placeholder="选项名称" style="width: 150px" />
              <el-input-number
                v-model="item.priceDelta"
                :min="0"
                :precision="2"
                controls-position="right"
                style="width: 120px"
              />
              <el-checkbox v-model="item.defaultFlag" :true-value="1" :false-value="0">
                默认
              </el-checkbox>
              <el-button link type="danger" @click="removeItem(index)">移除</el-button>
            </div>
            <el-button link type="primary" @click="addItem">+ 添加选项</el-button>
          </div>
        </el-form-item>
        <el-form-item label="状态">
          <el-radio-group v-model="groupForm.status">
            <el-radio :value="1">启用</el-radio>
            <el-radio :value="0">停用</el-radio>
          </el-radio-group>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="groupDialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="saveGroup">保存</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="unitDialogVisible" :title="unitDialogTitle" width="460px">
      <el-form label-width="90px">
        <el-form-item label="单位名称" required>
          <el-input v-model="unitForm.name" placeholder="例如 份" />
        </el-form-item>
        <el-form-item label="符号">
          <el-input v-model="unitForm.symbol" placeholder="例如 份" />
        </el-form-item>
        <el-form-item label="换算比例">
          <el-input-number v-model="unitForm.ratio" :min="0.001" :precision="3" style="width: 100%" />
        </el-form-item>
        <el-form-item label="基准单位">
          <el-select v-model="unitForm.baseUnitId" clearable placeholder="无" style="width: 100%">
            <el-option
              v-for="unit in units.filter((item) => item.id !== editingUnitId)"
              :key="unit.id"
              :label="unit.name"
              :value="unit.id"
            />
          </el-select>
        </el-form-item>
        <el-form-item label="状态">
          <el-radio-group v-model="unitForm.status">
            <el-radio :value="1">启用</el-radio>
            <el-radio :value="0">停用</el-radio>
          </el-radio-group>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="unitDialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="saveUnit">保存</el-button>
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
  gap: 10px;
}

.item-tag {
  margin: 2px 6px 2px 0;
}

.muted {
  color: #c0c4cc;
  font-size: 13px;
}

.unit-header {
  display: flex;
  justify-content: flex-end;
  margin-bottom: 12px;
}

.items {
  width: 100%;
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.item-row {
  display: flex;
  align-items: center;
  gap: 10px;
}
</style>
