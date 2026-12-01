<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  createDish,
  deleteDish,
  listAttrGroups,
  listDishCategories,
  listUnits,
  pageDishes,
  updateDish,
  updateDishStatus
} from '../api/dish'
import type { AttrGroupVO, DishCategoryVO, DishVO, UnitVO } from '../types'

const loading = ref(false)
const dishes = ref<DishVO[]>([])
const total = ref(0)
const categories = ref<DishCategoryVO[]>([])
const units = ref<UnitVO[]>([])
const specGroups = ref<AttrGroupVO[]>([])
const methodGroups = ref<AttrGroupVO[]>([])
const query = reactive<{
  pageNum: number
  pageSize: number
  keyword: string
  categoryId?: string
  status?: number
  soldOut?: number
}>({ pageNum: 1, pageSize: 10, keyword: '', categoryId: undefined, status: undefined, soldOut: undefined })

const dialogVisible = ref(false)
const dialogTitle = ref('新增菜品')
const editingId = ref<string | null>(null)
const saving = ref(false)
const form = reactive({
  categoryId: undefined as string | undefined,
  unitId: null as string | null,
  dishCode: '',
  name: '',
  price: 0,
  cost: 0,
  imageUrl: '',
  description: '',
  financeCategory: '',
  soldOut: 0,
  status: 1,
  sortNo: 0,
  specGroupIds: [] as string[],
  methodGroupIds: [] as string[]
})

const categoryOptions = computed(() => {
  const options: Array<{ value: string; label: string }> = []
  const walk = (nodes: DishCategoryVO[], depth: number) => {
    nodes.forEach((node) => {
      options.push({ value: node.id, label: `${'　'.repeat(depth)}${node.name}` })
      walk(node.children ?? [], depth + 1)
    })
  }
  walk(categories.value, 0)
  return options
})

async function loadDishes() {
  loading.value = true
  try {
    const result = await pageDishes(query)
    dishes.value = result.records
    total.value = result.total
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    loading.value = false
  }
}

async function loadOptions() {
  try {
    categories.value = await listDishCategories()
  } catch {
    categories.value = []
  }
  try {
    units.value = await listUnits()
  } catch {
    units.value = []
  }
  try {
    specGroups.value = await listAttrGroups('SPEC')
  } catch {
    specGroups.value = []
  }
  try {
    methodGroups.value = await listAttrGroups('METHOD')
  } catch {
    methodGroups.value = []
  }
}

function resetForm() {
  form.categoryId = undefined
  form.unitId = null
  form.dishCode = ''
  form.name = ''
  form.price = 0
  form.cost = 0
  form.imageUrl = ''
  form.description = ''
  form.financeCategory = ''
  form.soldOut = 0
  form.status = 1
  form.sortNo = 0
  form.specGroupIds = []
  form.methodGroupIds = []
}

function openCreate() {
  editingId.value = null
  dialogTitle.value = '新增菜品'
  resetForm()
  dialogVisible.value = true
}

function openEdit(row: DishVO) {
  editingId.value = row.id
  dialogTitle.value = '编辑菜品'
  form.categoryId = row.categoryId
  form.unitId = row.unitId
  form.dishCode = row.dishCode ?? ''
  form.name = row.name
  form.price = row.price
  form.cost = row.cost
  form.imageUrl = row.imageUrl ?? ''
  form.description = row.description ?? ''
  form.financeCategory = row.financeCategory ?? ''
  form.soldOut = row.soldOut
  form.status = row.status
  form.sortNo = row.sortNo
  form.specGroupIds = [...row.specGroupIds]
  form.methodGroupIds = [...row.methodGroupIds]
  dialogVisible.value = true
}

async function save() {
  if (!form.name.trim()) {
    ElMessage.warning('请填写菜品名称')
    return
  }
  if (!form.categoryId) {
    ElMessage.warning('请选择菜品分类')
    return
  }
  saving.value = true
  try {
    const payload = {
      categoryId: form.categoryId,
      unitId: form.unitId,
      dishCode: form.dishCode.trim(),
      name: form.name.trim(),
      price: Number(form.price) || 0,
      cost: Number(form.cost) || 0,
      imageUrl: form.imageUrl,
      description: form.description,
      financeCategory: form.financeCategory,
      soldOut: form.soldOut,
      status: form.status,
      sortNo: form.sortNo,
      specGroupIds: form.specGroupIds,
      methodGroupIds: form.methodGroupIds
    }
    if (editingId.value) {
      await updateDish(editingId.value, payload)
    } else {
      await createDish(payload)
    }
    ElMessage.success('保存成功')
    dialogVisible.value = false
    await loadDishes()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  } finally {
    saving.value = false
  }
}

async function toggleStatus(row: DishVO) {
  const next = row.status === 1 ? 0 : 1
  try {
    await updateDishStatus(row.id, { status: next })
    ElMessage.success(next === 1 ? '已上架' : '已下架')
    await loadDishes()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

async function toggleSoldOut(row: DishVO) {
  const next = row.soldOut === 1 ? 0 : 1
  try {
    await updateDishStatus(row.id, { soldOut: next })
    ElMessage.success(next === 1 ? '已标记沽清' : '已取消沽清')
    await loadDishes()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

async function remove(row: DishVO) {
  try {
    await ElMessageBox.confirm(`确认删除菜品「${row.name}」？`, '提示', { type: 'warning' })
  } catch {
    return
  }
  try {
    await deleteDish(row.id)
    ElMessage.success('已删除')
    await loadDishes()
  } catch {
    // 错误提示由 axios 拦截器统一处理
  }
}

function search() {
  query.pageNum = 1
  loadDishes()
}

onMounted(() => {
  loadDishes()
  loadOptions()
})
</script>

<template>
  <el-card shadow="never">
    <template #header>
      <div class="card-header">
        <span>菜品列表</span>
        <div class="actions">
          <el-input
            v-model="query.keyword"
            placeholder="名称或编码"
            clearable
            style="width: 160px"
            @keyup.enter="search"
          />
          <el-select v-model="query.categoryId" placeholder="分类" clearable style="width: 150px">
            <el-option
              v-for="option in categoryOptions"
              :key="option.value"
              :label="option.label"
              :value="option.value"
            />
          </el-select>
          <el-select v-model="query.status" placeholder="状态" clearable style="width: 110px">
            <el-option label="上架" :value="1" />
            <el-option label="下架" :value="0" />
          </el-select>
          <el-select v-model="query.soldOut" placeholder="沽清" clearable style="width: 110px">
            <el-option label="正常" :value="0" />
            <el-option label="沽清" :value="1" />
          </el-select>
          <el-button @click="search">查询</el-button>
          <el-button v-permission="'dish:create'" type="primary" @click="openCreate">新增菜品</el-button>
        </div>
      </div>
    </template>

    <el-table v-loading="loading" :data="dishes" stripe>
      <el-table-column prop="name" label="菜品名称" min-width="140" />
      <el-table-column prop="dishCode" label="编码" width="110" />
      <el-table-column prop="categoryName" label="分类" width="120" />
      <el-table-column prop="unitName" label="单位" width="90" />
      <el-table-column label="售价" width="100">
        <template #default="{ row }">¥{{ Number(row.price).toFixed(2) }}</template>
      </el-table-column>
      <el-table-column label="成本" width="100">
        <template #default="{ row }">¥{{ Number(row.cost).toFixed(2) }}</template>
      </el-table-column>
      <el-table-column label="上架" width="90">
        <template #default="{ row }">
          <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">
            {{ row.status === 1 ? '上架' : '下架' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="沽清" width="90">
        <template #default="{ row }">
          <el-tag :type="row.soldOut === 1 ? 'danger' : 'info'" size="small">
            {{ row.soldOut === 1 ? '已沽清' : '正常' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="230">
        <template #default="{ row }">
          <el-button v-permission="'dish:update'" link type="primary" @click="openEdit(row)">
            编辑
          </el-button>
          <el-button v-permission="'dish:status'" link type="warning" @click="toggleStatus(row)">
            {{ row.status === 1 ? '下架' : '上架' }}
          </el-button>
          <el-button v-permission="'dish:status'" link type="warning" @click="toggleSoldOut(row)">
            {{ row.soldOut === 1 ? '取消沽清' : '沽清' }}
          </el-button>
          <el-button v-permission="'dish:delete'" link type="danger" @click="remove(row)">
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
        @current-change="loadDishes"
        @size-change="search"
      />
    </div>

    <el-dialog v-model="dialogVisible" :title="dialogTitle" width="680px">
      <el-form label-width="90px">
        <el-row :gutter="12">
          <el-col :span="12">
            <el-form-item label="菜品名称" required>
              <el-input v-model="form.name" placeholder="请输入菜品名称" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="菜品编码">
              <el-input v-model="form.dishCode" placeholder="可选，租户内唯一" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="分类" required>
              <el-select v-model="form.categoryId" placeholder="选择分类" style="width: 100%">
                <el-option
                  v-for="option in categoryOptions"
                  :key="option.value"
                  :label="option.label"
                  :value="option.value"
                />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="单位">
              <el-select v-model="form.unitId" clearable placeholder="选择单位" style="width: 100%">
                <el-option v-for="unit in units" :key="unit.id" :label="unit.name" :value="unit.id" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="售价">
              <el-input-number v-model="form.price" :min="0" :precision="2" style="width: 100%" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="成本">
              <el-input-number v-model="form.cost" :min="0" :precision="2" style="width: 100%" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="财务分类">
              <el-input v-model="form.financeCategory" placeholder="例如 主食" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="排序">
              <el-input-number v-model="form.sortNo" :min="0" style="width: 100%" />
            </el-form-item>
          </el-col>
          <el-col :span="24">
            <el-form-item label="图片地址">
              <el-input v-model="form.imageUrl" placeholder="图片 URL" />
            </el-form-item>
          </el-col>
          <el-col :span="24">
            <el-form-item label="描述">
              <el-input v-model="form.description" type="textarea" :rows="2" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="规格">
              <el-select v-model="form.specGroupIds" multiple placeholder="选择规格组" style="width: 100%">
                <el-option
                  v-for="group in specGroups"
                  :key="group.id"
                  :label="group.name"
                  :value="group.id"
                />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="做法">
              <el-select v-model="form.methodGroupIds" multiple placeholder="选择做法组" style="width: 100%">
                <el-option
                  v-for="group in methodGroups"
                  :key="group.id"
                  :label="group.name"
                  :value="group.id"
                />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="状态">
              <el-radio-group v-model="form.status">
                <el-radio :value="1">上架</el-radio>
                <el-radio :value="0">下架</el-radio>
              </el-radio-group>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="沽清">
              <el-switch v-model="form.soldOut" :active-value="1" :inactive-value="0" />
            </el-form-item>
          </el-col>
        </el-row>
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
