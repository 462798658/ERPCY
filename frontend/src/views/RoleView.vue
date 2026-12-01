<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox, ElTree } from 'element-plus'
import { createRole, deleteRole, listRoles, updateRole } from '../api/role'
import { fetchMenuTree } from '../api/menu'
import type { MenuVO, RoleVO } from '../types'

const loading = ref(false)
const roles = ref<RoleVO[]>([])
const menus = ref<MenuVO[]>([])
const treeRef = ref<InstanceType<typeof ElTree>>()
const treeProps = { label: 'name', children: 'children' }

const dialogVisible = ref(false)
const dialogTitle = ref('新增角色')
const editingId = ref<number | null>(null)
const editingBuiltIn = ref(false)
const saving = ref(false)
const treeKey = ref(0)
const checkedMenuIds = ref<number[]>([])
const form = reactive({
  code: '',
  name: '',
  dataScope: 'STORE',
  status: 1
})

const scopeOptions = [
  { label: '全部门店', value: 'ALL' },
  { label: '授权门店', value: 'STORE' },
  { label: '仅本人', value: 'SELF' }
]

async function loadRoles() {
  loading.value = true
  try {
    roles.value = await listRoles()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

async function loadMenus() {
  try {
    menus.value = await fetchMenuTree()
  } catch {
    // 权限不足时忽略
  }
}

function openCreate() {
  editingId.value = null
  editingBuiltIn.value = false
  dialogTitle.value = '新增角色'
  form.code = ''
  form.name = ''
  form.dataScope = 'STORE'
  form.status = 1
  checkedMenuIds.value = []
  treeKey.value += 1
  dialogVisible.value = true
}

function openEdit(row: RoleVO) {
  editingId.value = row.id
  editingBuiltIn.value = row.builtIn === 1
  dialogTitle.value = '编辑角色'
  form.code = row.code
  form.name = row.name
  form.dataScope = row.dataScope
  form.status = row.status
  checkedMenuIds.value = [...row.menuIds]
  treeKey.value += 1
  dialogVisible.value = true
}

async function save() {
  if (!form.code || !form.name) {
    ElMessage.warning('请填写角色编码和名称')
    return
  }
  const menuIds = treeRef.value ? (treeRef.value.getCheckedKeys(false) as number[]) : []
  saving.value = true
  try {
    const payload = { ...form, menuIds }
    if (editingId.value) {
      await updateRole(editingId.value, payload)
    } else {
      await createRole(payload)
    }
    ElMessage.success('保存成功')
    dialogVisible.value = false
    await loadRoles()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    saving.value = false
  }
}

async function removeRole(row: RoleVO) {
  try {
    await ElMessageBox.confirm(`确认删除角色「${row.name}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteRole(row.id)
    ElMessage.success('已删除')
    await loadRoles()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

function scopeLabel(value: string) {
  return scopeOptions.find((item) => item.value === value)?.label ?? value
}

onMounted(() => {
  loadRoles()
  loadMenus()
})
</script>

<template>
  <el-card shadow="never">
    <template #header>
      <div class="card-header">
        <span>角色权限</span>
        <el-button v-permission="'system:role:create'" type="primary" @click="openCreate">
          新增角色
        </el-button>
      </div>
    </template>

    <el-table v-loading="loading" :data="roles" stripe>
      <el-table-column prop="code" label="角色编码" width="160" />
      <el-table-column prop="name" label="角色名称" width="160" />
      <el-table-column label="数据范围" width="120">
        <template #default="{ row }">{{ scopeLabel(row.dataScope) }}</template>
      </el-table-column>
      <el-table-column label="类型" width="100">
        <template #default="{ row }">
          <el-tag :type="row.builtIn === 1 ? 'warning' : 'info'" size="small">
            {{ row.builtIn === 1 ? '内置' : '自定义' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="状态" width="100">
        <template #default="{ row }">
          <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">
            {{ row.status === 1 ? '启用' : '停用' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="160">
        <template #default="{ row }">
          <el-button v-permission="'system:role:update'" link type="primary" @click="openEdit(row)">
            编辑
          </el-button>
          <el-button
            v-permission="'system:role:delete'"
            link
            type="danger"
            :disabled="row.builtIn === 1"
            @click="removeRole(row)"
          >
            删除
          </el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-dialog v-model="dialogVisible" :title="dialogTitle" width="560px">
      <el-form label-width="90px">
        <el-form-item label="角色编码" required>
          <el-input v-model="form.code" :disabled="Boolean(editingId)" placeholder="例如 CASHIER" />
        </el-form-item>
        <el-form-item label="角色名称" required>
          <el-input v-model="form.name" placeholder="请输入角色名称" />
        </el-form-item>
        <el-form-item label="数据范围">
          <el-select v-model="form.dataScope" style="width: 100%">
            <el-option
              v-for="item in scopeOptions"
              :key="item.value"
              :label="item.label"
              :value="item.value"
            />
          </el-select>
        </el-form-item>
        <el-form-item label="状态">
          <el-radio-group v-model="form.status">
            <el-radio :value="1">启用</el-radio>
            <el-radio :value="0">停用</el-radio>
          </el-radio-group>
        </el-form-item>
        <el-form-item label="菜单权限">
          <div class="menu-tree">
            <el-alert
              v-if="editingBuiltIn && form.code === 'HQ_ADMIN'"
              type="info"
              :closable="false"
              title="总部管理员默认拥有全部权限"
              show-icon
            />
            <el-tree
              v-else
              :key="treeKey"
              ref="treeRef"
              :data="menus"
              :props="treeProps"
              show-checkbox
              node-key="id"
              :default-checked-keys="checkedMenuIds"
            />
          </div>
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
}

.menu-tree {
  width: 100%;
  max-height: 280px;
  overflow: auto;
  border: 1px solid #ebeef5;
  border-radius: 6px;
  padding: 8px;
}
</style>
