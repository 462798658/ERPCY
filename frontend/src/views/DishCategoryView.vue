<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useAuthStore } from '../stores/auth'
import {
  createDishCategory,
  deleteDishCategory,
  listDishCategories,
  updateDishCategory
} from '../api/basic'
import type { DishCategoryItem, DishCategoryPayload } from '../api/basic'

const auth = useAuthStore()
const loading = ref(false)
const categories = ref<DishCategoryItem[]>([])
const keyword = ref('')
const status = ref<number | undefined>()

const dialogVisible = ref(false)
const saving = ref(false)
const editingId = ref<number | null>(null)
const form = reactive<DishCategoryPayload>({
  categoryNo: '',
  categoryName: '',
  parentId: 0,
  sortNo: 0,
  isShowApp: 1,
  status: 1,
  remark: ''
})

async function load() {
  loading.value = true
  try {
    categories.value = await listDishCategories({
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
    categoryNo: '',
    categoryName: '',
    parentId: 0,
    sortNo: 0,
    isShowApp: 1,
    status: 1,
    remark: ''
  })
  dialogVisible.value = true
}

function openEdit(row: DishCategoryItem) {
  editingId.value = row.id
  Object.assign(form, {
    categoryNo: row.categoryNo,
    categoryName: row.categoryName,
    parentId: row.parentId,
    sortNo: row.sortNo,
    isShowApp: row.isShowApp,
    status: row.status,
    remark: row.remark
  })
  dialogVisible.value = true
}

async function save() {
  if (!form.categoryNo.trim() || !form.categoryName.trim()) {
    ElMessage.warning('请填写分类编码与名称')
    return
  }
  saving.value = true
  try {
    if (editingId.value === null) {
      await createDishCategory(form)
    } else {
      await updateDishCategory(editingId.value, form)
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

async function remove(row: DishCategoryItem) {
  try {
    await ElMessageBox.confirm(`确认删除分类「${row.categoryName}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteDishCategory(row.id)
    ElMessage.success('删除成功')
    await load()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

onMounted(load)
</script>

<template>
  <el-card shadow="never">
    <template #header>
      <div class="card-header">
        <span>菜品分类</span>
        <el-button
          v-if="auth.hasPermission('basic:dishCategory:create')"
          type="primary"
          size="small"
          @click="openCreate"
        >
          新增分类
        </el-button>
      </div>
    </template>

    <div class="toolbar">
      <el-input v-model="keyword" placeholder="分类编码 / 名称" clearable style="width: 200px" />
      <el-select v-model="status" placeholder="状态" clearable style="width: 120px">
        <el-option label="启用" :value="1" />
        <el-option label="停用" :value="0" />
      </el-select>
      <el-button type="primary" plain @click="load">查询</el-button>
    </div>

    <el-table v-loading="loading" :data="categories" stripe>
      <el-table-column prop="categoryNo" label="分类编码" width="120" />
      <el-table-column prop="categoryName" label="分类名称" min-width="160" />
      <el-table-column label="层级" width="90">
        <template #default="{ row }">{{ row.level }} 级</template>
      </el-table-column>
      <el-table-column label="点餐端展示" width="110">
        <template #default="{ row }">{{ row.isShowApp === 1 ? '展示' : '隐藏' }}</template>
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
            v-if="auth.hasPermission('basic:dishCategory:update')"
            link
            type="primary"
            @click="openEdit(row)"
          >
            编辑
          </el-button>
          <el-button
            v-if="auth.hasPermission('basic:dishCategory:delete')"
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
    :title="editingId === null ? '新增分类' : '编辑分类'"
    width="520px"
  >
    <el-form label-width="90px">
      <el-form-item label="分类编码" required>
        <el-input v-model="form.categoryNo" maxlength="32" />
      </el-form-item>
      <el-form-item label="分类名称" required>
        <el-input v-model="form.categoryName" maxlength="64" />
      </el-form-item>
      <el-form-item label="上级分类">
        <el-select v-model="form.parentId" style="width: 100%">
          <el-option label="顶级分类" :value="0" />
          <el-option
            v-for="item in categories.filter((c) => c.id !== editingId)"
            :key="item.id"
            :label="item.categoryName"
            :value="item.id"
          />
        </el-select>
      </el-form-item>
      <el-form-item label="排序">
        <el-input-number v-model="form.sortNo" :min="0" :max="9999" />
      </el-form-item>
      <el-form-item label="点餐端展示">
        <el-switch v-model="form.isShowApp" :active-value="1" :inactive-value="0" />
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
