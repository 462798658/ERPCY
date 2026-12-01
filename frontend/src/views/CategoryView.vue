<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  createDishCategory,
  deleteDishCategory,
  listDishCategories,
  updateDishCategory
} from '../api/dish'
import type { DishCategoryVO } from '../types'

const loading = ref(false)
const categories = ref<DishCategoryVO[]>([])
const dialogVisible = ref(false)
const dialogTitle = ref('新增分类')
const editingId = ref<string | null>(null)
const saving = ref(false)
const form = reactive({ parentId: '0', name: '', sortNo: 0, status: 1 })

const parentOptions = computed(() => {
  const options: Array<{ value: string; label: string }> = [{ value: '0', label: '顶级分类' }]
  const walk = (nodes: DishCategoryVO[], depth: number) => {
    nodes.forEach((node) => {
      options.push({ value: node.id, label: `${'　'.repeat(depth)}${node.name}` })
      walk(node.children ?? [], depth + 1)
    })
  }
  walk(categories.value, 0)
  return options
})

async function load() {
  loading.value = true
  try {
    categories.value = await listDishCategories()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

function openCreate(parentId = '0') {
  editingId.value = null
  dialogTitle.value = parentId === '0' ? '新增分类' : '新增子分类'
  form.parentId = parentId
  form.name = ''
  form.sortNo = 0
  form.status = 1
  dialogVisible.value = true
}

function openEdit(row: DishCategoryVO) {
  editingId.value = row.id
  dialogTitle.value = '编辑分类'
  form.parentId = row.parentId
  form.name = row.name
  form.sortNo = row.sortNo
  form.status = row.status
  dialogVisible.value = true
}

async function save() {
  if (!form.name.trim()) {
    ElMessage.warning('请填写分类名称')
    return
  }
  saving.value = true
  try {
    const payload = {
      parentId: form.parentId,
      name: form.name.trim(),
      sortNo: form.sortNo,
      status: form.status
    }
    if (editingId.value) {
      await updateDishCategory(editingId.value, payload)
    } else {
      await createDishCategory(payload)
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

async function remove(row: DishCategoryVO) {
  try {
    await ElMessageBox.confirm(`确认删除分类「${row.name}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteDishCategory(row.id)
    ElMessage.success('已删除')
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
        <div class="actions">
          <el-button @click="load">刷新</el-button>
          <el-button v-permission="'dish:category:create'" type="primary" @click="openCreate('0')">
            新增分类
          </el-button>
        </div>
      </div>
    </template>

    <el-table
      v-loading="loading"
      :data="categories"
      row-key="id"
      :tree-props="{ children: 'children' }"
      default-expand-all
    >
      <el-table-column prop="name" label="分类名称" min-width="200" />
      <el-table-column prop="sortNo" label="排序" width="100" />
      <el-table-column label="状态" width="100">
        <template #default="{ row }">
          <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">
            {{ row.status === 1 ? '启用' : '停用' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="220">
        <template #default="{ row }">
          <el-button v-permission="'dish:category:create'" link type="primary" @click="openCreate(row.id)">
            新增子分类
          </el-button>
          <el-button v-permission="'dish:category:update'" link type="primary" @click="openEdit(row)">
            编辑
          </el-button>
          <el-button v-permission="'dish:category:delete'" link type="danger" @click="remove(row)">
            删除
          </el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-dialog v-model="dialogVisible" :title="dialogTitle" width="460px">
      <el-form label-width="80px">
        <el-form-item label="上级分类">
          <el-select v-model="form.parentId" :disabled="Boolean(editingId)" style="width: 100%">
            <el-option
              v-for="option in parentOptions"
              :key="option.value"
              :label="option.label"
              :value="option.value"
            />
          </el-select>
        </el-form-item>
        <el-form-item label="分类名称" required>
          <el-input v-model="form.name" placeholder="例如 热菜" />
        </el-form-item>
        <el-form-item label="排序">
          <el-input-number v-model="form.sortNo" :min="0" />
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
}

.actions {
  display: flex;
  gap: 8px;
}
</style>
