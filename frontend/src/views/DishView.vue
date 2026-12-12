<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useAuthStore } from '../stores/auth'
import {
  createDish,
  deleteDish,
  listDishCategories,
  listDishes,
  updateDish
} from '../api/basic'
import type { DishCategoryItem, DishItem, DishPayload } from '../api/basic'

const auth = useAuthStore()
const loading = ref(false)
const dishes = ref<DishItem[]>([])
const categories = ref<DishCategoryItem[]>([])
const keyword = ref('')
const categoryId = ref<number | undefined>()
const status = ref<number | undefined>()

const dialogVisible = ref(false)
const saving = ref(false)
const editingId = ref<number | null>(null)
const form = reactive<DishPayload>({
  dishNo: '',
  dishName: '',
  categoryId: 0,
  salePrice: 0,
  memberPrice: 0,
  costPrice: 0,
  dishType: 1,
  isWeigh: 0,
  isAllowDiscount: 1,
  sortNo: 0,
  status: 1,
  description: '',
  remark: ''
})

const dishTypes = [
  { label: '普通菜', value: 1 },
  { label: '套餐', value: 2 },
  { label: '称重菜', value: 3 },
  { label: '自助餐', value: 4 }
]

async function load() {
  loading.value = true
  try {
    dishes.value = await listDishes({
      keyword: keyword.value || undefined,
      categoryId: categoryId.value,
      status: status.value
    })
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

async function loadCategories() {
  try {
    categories.value = await listDishCategories()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

function categoryName(id: number) {
  return categories.value.find((item) => item.id === id)?.categoryName ?? '-'
}

function generateDishNo() {
  return `D${Date.now()}`
}

function openCreate() {
  editingId.value = null
  Object.assign(form, {
    dishNo: generateDishNo(),
    dishName: '',
    categoryId: categories.value[0]?.id ?? 0,
    salePrice: 0,
    memberPrice: 0,
    costPrice: 0,
    dishType: 1,
    isWeigh: 0,
    isAllowDiscount: 1,
    sortNo: 0,
    status: 1,
    description: '',
    remark: ''
  })
  dialogVisible.value = true
}

function openEdit(row: DishItem) {
  editingId.value = row.id
  Object.assign(form, {
    dishNo: row.dishNo,
    dishName: row.dishName,
    categoryId: row.categoryId,
    salePrice: row.salePrice,
    memberPrice: row.memberPrice,
    costPrice: row.costPrice,
    dishType: row.dishType,
    isWeigh: row.isWeigh,
    isAllowDiscount: row.isAllowDiscount,
    sortNo: row.sortNo,
    status: row.status,
    description: row.description,
    remark: row.remark
  })
  dialogVisible.value = true
}

async function save() {
  if (!form.dishNo.trim() || !form.dishName.trim()) {
    ElMessage.warning('请填写菜品编码与名称')
    return
  }
  saving.value = true
  try {
    if (editingId.value === null) {
      await createDish(form)
    } else {
      await updateDish(editingId.value, form)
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

async function remove(row: DishItem) {
  try {
    await ElMessageBox.confirm(`确认删除菜品「${row.dishName}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteDish(row.id)
    ElMessage.success('删除成功')
    await load()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

onMounted(async () => {
  await loadCategories()
  await load()
})
</script>

<template>
  <el-card shadow="never">
    <template #header>
      <div class="card-header">
        <span>菜品资料</span>
        <el-button
          v-if="auth.hasPermission('basic:dish:create')"
          type="primary"
          size="small"
          @click="openCreate"
        >
          新增菜品
        </el-button>
      </div>
    </template>

    <div class="toolbar">
      <el-input v-model="keyword" placeholder="菜品编码 / 名称" clearable style="width: 200px" />
      <el-select v-model="categoryId" placeholder="菜品分类" clearable style="width: 160px">
        <el-option
          v-for="item in categories"
          :key="item.id"
          :label="item.categoryName"
          :value="item.id"
        />
      </el-select>
      <el-select v-model="status" placeholder="状态" clearable style="width: 120px">
        <el-option label="启用" :value="1" />
        <el-option label="停用" :value="0" />
      </el-select>
      <el-button type="primary" plain @click="load">查询</el-button>
    </div>

    <el-table v-loading="loading" :data="dishes" stripe>
      <el-table-column prop="dishNo" label="菜品编码" width="150" />
      <el-table-column prop="dishName" label="菜品名称" min-width="160" />
      <el-table-column label="分类" min-width="120">
        <template #default="{ row }">{{ categoryName(row.categoryId) }}</template>
      </el-table-column>
      <el-table-column label="类型" width="100">
        <template #default="{ row }">
          {{ dishTypes.find((item) => item.value === row.dishType)?.label ?? '其他' }}
        </template>
      </el-table-column>
      <el-table-column prop="salePrice" label="售价" width="100" />
      <el-table-column prop="memberPrice" label="会员价" width="100" />
      <el-table-column label="称重" width="80">
        <template #default="{ row }">{{ row.isWeigh === 1 ? '是' : '否' }}</template>
      </el-table-column>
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
            v-if="auth.hasPermission('basic:dish:update')"
            link
            type="primary"
            @click="openEdit(row)"
          >
            编辑
          </el-button>
          <el-button
            v-if="auth.hasPermission('basic:dish:delete')"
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
    :title="editingId === null ? '新增菜品' : '编辑菜品'"
    width="560px"
  >
    <el-form label-width="90px">
      <el-form-item label="菜品编码" required>
        <el-input v-model="form.dishNo" maxlength="32" />
      </el-form-item>
      <el-form-item label="菜品名称" required>
        <el-input v-model="form.dishName" maxlength="128" />
      </el-form-item>
      <el-form-item label="菜品分类">
        <el-select v-model="form.categoryId" style="width: 100%">
          <el-option
            v-for="item in categories"
            :key="item.id"
            :label="item.categoryName"
            :value="item.id"
          />
        </el-select>
      </el-form-item>
      <el-form-item label="菜品类型">
        <el-select v-model="form.dishType" style="width: 100%">
          <el-option v-for="item in dishTypes" :key="item.value" :label="item.label" :value="item.value" />
        </el-select>
      </el-form-item>
      <el-form-item label="销售价">
        <el-input-number v-model="form.salePrice" :min="0" :precision="2" :step="1" />
      </el-form-item>
      <el-form-item label="会员价">
        <el-input-number v-model="form.memberPrice" :min="0" :precision="2" :step="1" />
      </el-form-item>
      <el-form-item label="成本价">
        <el-input-number v-model="form.costPrice" :min="0" :precision="2" :step="1" />
      </el-form-item>
      <el-form-item label="称重菜">
        <el-switch v-model="form.isWeigh" :active-value="1" :inactive-value="0" />
      </el-form-item>
      <el-form-item label="参与折扣">
        <el-switch v-model="form.isAllowDiscount" :active-value="1" :inactive-value="0" />
      </el-form-item>
      <el-form-item label="排序">
        <el-input-number v-model="form.sortNo" :min="0" :max="9999" />
      </el-form-item>
      <el-form-item label="状态">
        <el-switch v-model="form.status" :active-value="1" :inactive-value="0" />
      </el-form-item>
      <el-form-item label="描述">
        <el-input v-model="form.description" type="textarea" :rows="2" maxlength="512" />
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
