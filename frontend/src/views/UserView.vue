<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  createUser,
  deleteUser,
  pageUsers,
  resetUserPassword,
  updateUser,
  updateUserStatus
} from '../api/user'
import { listRoles } from '../api/role'
import { fetchStores } from '../api/store'
import type { RoleVO, StoreVO, UserVO } from '../types'

const loading = ref(false)
const users = ref<UserVO[]>([])
const total = ref(0)
const roles = ref<RoleVO[]>([])
const stores = ref<StoreVO[]>([])
const query = reactive<{ pageNum: number; pageSize: number; keyword: string; status?: number }>({
  pageNum: 1,
  pageSize: 10,
  keyword: '',
  status: undefined
})

const dialogVisible = ref(false)
const dialogTitle = ref('新增员工')
const editingId = ref<string | null>(null)
const saving = ref(false)
const form = reactive({
  username: '',
  password: '',
  displayName: '',
  phone: '',
  status: 1,
  roleIds: [] as string[],
  storeIds: [] as string[]
})

async function loadUsers() {
  loading.value = true
  try {
    const result = await pageUsers(query)
    users.value = result.records
    total.value = result.total
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

async function loadOptions() {
  try {
    const [roleList, storeList] = await Promise.all([listRoles(), fetchStores()])
    roles.value = roleList
    stores.value = storeList
  } catch {
    // 权限不足时忽略，页面仍可浏览
  }
}

function resetForm() {
  form.username = ''
  form.password = ''
  form.displayName = ''
  form.phone = ''
  form.status = 1
  form.roleIds = []
  form.storeIds = []
}

function openCreate() {
  editingId.value = null
  dialogTitle.value = '新增员工'
  resetForm()
  dialogVisible.value = true
}

function openEdit(row: UserVO) {
  editingId.value = row.id
  dialogTitle.value = '编辑员工'
  form.username = row.username
  form.password = ''
  form.displayName = row.displayName ?? ''
  form.phone = row.phone ?? ''
  form.status = row.status
  form.roleIds = [...row.roleIds]
  form.storeIds = [...row.storeIds]
  dialogVisible.value = true
}

async function save() {
  if (!editingId.value) {
    if (!form.username || !form.password) {
      ElMessage.warning('请填写登录账号和初始密码')
      return
    }
  }
  saving.value = true
  try {
    if (editingId.value) {
      await updateUser(editingId.value, {
        displayName: form.displayName,
        phone: form.phone,
        status: form.status,
        roleIds: form.roleIds,
        storeIds: form.storeIds
      })
    } else {
      await createUser({
        username: form.username,
        password: form.password,
        displayName: form.displayName,
        phone: form.phone,
        status: form.status,
        roleIds: form.roleIds,
        storeIds: form.storeIds
      })
    }
    ElMessage.success('保存成功')
    dialogVisible.value = false
    await loadUsers()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    saving.value = false
  }
}

async function toggleStatus(row: UserVO) {
  const next = row.status === 1 ? 0 : 1
  try {
    await updateUserStatus(row.id, next)
    ElMessage.success(next === 1 ? '已启用' : '已停用')
    await loadUsers()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

async function removeUser(row: UserVO) {
  try {
    await ElMessageBox.confirm(`确认删除员工「${row.username}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteUser(row.id)
    ElMessage.success('已删除')
    await loadUsers()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

async function resetPwd(row: UserVO) {
  try {
    await ElMessageBox.confirm(
      `确认将「${row.username}」的密码重置为默认密码 123456？`,
      '提示',
      { type: 'warning' }
    )
  } catch {
    return
  }
  try {
    await resetUserPassword(row.id)
    ElMessage.success('密码已重置为 123456')
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

function roleNames(row: UserVO) {
  return roles.value
    .filter((role) => row.roleIds.includes(role.id))
    .map((role) => role.name)
    .join('、')
}

function search() {
  query.pageNum = 1
  loadUsers()
}

onMounted(() => {
  loadUsers()
  loadOptions()
})
</script>

<template>
  <el-card shadow="never">
    <template #header>
      <div class="card-header">
        <span>员工管理</span>
        <div class="actions">
          <el-input
            v-model="query.keyword"
            placeholder="账号或姓名"
            clearable
            style="width: 180px"
            @keyup.enter="search"
          />
          <el-select v-model="query.status" placeholder="状态" clearable style="width: 110px">
            <el-option label="启用" :value="1" />
            <el-option label="停用" :value="0" />
          </el-select>
          <el-button @click="search">查询</el-button>
          <el-button v-permission="'system:user:create'" type="primary" @click="openCreate">
            新增员工
          </el-button>
        </div>
      </div>
    </template>

    <el-table v-loading="loading" :data="users" stripe>
      <el-table-column prop="username" label="登录账号" width="140" />
      <el-table-column prop="displayName" label="姓名" width="140" />
      <el-table-column prop="phone" label="手机号" width="150" />
      <el-table-column label="角色" min-width="160">
        <template #default="{ row }">{{ roleNames(row) || '未分配' }}</template>
      </el-table-column>
      <el-table-column label="状态" width="100">
        <template #default="{ row }">
          <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">
            {{ row.status === 1 ? '启用' : '停用' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="230">
        <template #default="{ row }">
          <el-button v-permission="'system:user:update'" link type="primary" @click="openEdit(row)">
            编辑
          </el-button>
          <el-button
            v-permission="'system:user:update'"
            link
            type="warning"
            :disabled="row.admin"
            @click="toggleStatus(row)"
          >
            {{ row.status === 1 ? '停用' : '启用' }}
          </el-button>
          <el-button
            v-permission="'system:user:reset'"
            link
            type="primary"
            :disabled="row.admin"
            @click="resetPwd(row)"
          >
            重置密码
          </el-button>
          <el-button
            v-permission="'system:user:delete'"
            link
            type="danger"
            :disabled="row.admin"
            @click="removeUser(row)"
          >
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
        @current-change="loadUsers"
        @size-change="search"
      />
    </div>

    <el-dialog v-model="dialogVisible" :title="dialogTitle" width="520px">
      <el-form label-width="90px">
        <el-form-item label="登录账号" required>
          <el-input v-model="form.username" :disabled="Boolean(editingId)" placeholder="请输入账号" />
        </el-form-item>
        <el-form-item v-if="!editingId" label="初始密码" required>
          <el-input v-model="form.password" type="password" show-password placeholder="至少 6 位" />
        </el-form-item>
        <el-form-item label="姓名">
          <el-input v-model="form.displayName" placeholder="请输入姓名" />
        </el-form-item>
        <el-form-item label="手机号">
          <el-input v-model="form.phone" placeholder="请输入手机号" />
        </el-form-item>
        <el-form-item label="角色">
          <el-select v-model="form.roleIds" multiple placeholder="选择角色" style="width: 100%">
            <el-option v-for="role in roles" :key="role.id" :label="role.name" :value="role.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="授权门店">
          <el-select v-model="form.storeIds" multiple placeholder="选择门店" style="width: 100%">
            <el-option
              v-for="store in stores"
              :key="store.id"
              :label="store.name"
              :value="store.id"
            />
          </el-select>
        </el-form-item>
        <el-form-item label="状态">
          <el-radio-group v-model="form.status">
            <el-radio :value="1">启用</el-radio>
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
</style>
