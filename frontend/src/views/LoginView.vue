<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { fetchCaptcha } from '../api/auth'
import { useAuthStore } from '../stores/auth'
import type { CaptchaResponse } from '../types'

const auth = useAuthStore()
const route = useRoute()
const router = useRouter()

const loading = ref(false)
const captcha = ref<CaptchaResponse | null>(null)
const captchaEnabled = ref(false)
const form = reactive({
  tenantCode: 'demo',
  username: 'admin',
  password: 'admin123',
  captchaCode: ''
})

async function loadCaptcha() {
  try {
    captcha.value = await fetchCaptcha()
    captchaEnabled.value = Boolean(captcha.value.captchaId)
  } catch {
    captcha.value = null
    captchaEnabled.value = false
  } finally {
    form.captchaCode = ''
  }
}

onMounted(loadCaptcha)

async function submit() {
  if (!form.tenantCode || !form.username || !form.password) {
    ElMessage.warning('请填写租户编码、账号和密码')
    return
  }
  if (captchaEnabled.value && !form.captchaCode) {
    ElMessage.warning('请输入验证码')
    return
  }
  loading.value = true
  try {
    await auth.login({
      ...form,
      captchaId: captchaEnabled.value ? captcha.value?.captchaId : undefined
    })
    const redirect = typeof route.query.redirect === 'string' ? route.query.redirect : '/dashboard'
    router.replace(redirect)
  } catch {
    // 错误提示由 axios 拦截器统一处理
    await loadCaptcha()
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <div class="login-page">
    <div class="login-card">
      <div class="intro">
        <div class="logo">小鹿</div>
        <h1>连锁餐饮 SaaS 后台</h1>
        <p>总部 + 多门店统一管理，数据按租户安全隔离。</p>
      </div>
      <el-form class="form" label-position="top" @submit.prevent="submit">
        <el-form-item label="租户编码">
          <el-input v-model="form.tenantCode" placeholder="例如 demo" />
        </el-form-item>
        <el-form-item label="账号">
          <el-input v-model="form.username" placeholder="请输入账号" />
        </el-form-item>
        <el-form-item label="密码">
          <el-input
            v-model="form.password"
            type="password"
            show-password
            placeholder="请输入密码"
            @keyup.enter="submit"
          />
        </el-form-item>
        <el-form-item v-if="captchaEnabled" label="验证码">
          <div class="captcha-row">
            <el-input
              v-model="form.captchaCode"
              maxlength="4"
              placeholder="请输入验证码"
              @keyup.enter="submit"
            />
            <img
              v-if="captcha"
              :src="captcha.image"
              class="captcha-image"
              alt="验证码"
              title="点击刷新"
              @click="loadCaptcha"
            />
            <el-button v-else text @click="loadCaptcha">获取验证码</el-button>
          </div>
        </el-form-item>
        <el-button class="submit" type="primary" :loading="loading" @click="submit">
          登录
        </el-button>
        <p class="hint">演示账号：demo / admin / admin123</p>
      </el-form>
    </div>
  </div>
</template>

<style scoped>
.login-page {
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  background: linear-gradient(135deg, #1f2d3d 0%, #2f4f6f 60%, #409eff 100%);
}

.login-card {
  width: 860px;
  max-width: calc(100vw - 32px);
  min-height: 460px;
  display: flex;
  background-color: #fff;
  border-radius: 16px;
  overflow: hidden;
  box-shadow: 0 24px 60px rgba(0, 0, 0, 0.28);
}

.intro {
  flex: 1;
  padding: 56px 44px;
  color: #fff;
  background: linear-gradient(160deg, #409eff 0%, #1f6feb 100%);
  display: flex;
  flex-direction: column;
  justify-content: center;
}

.logo {
  width: 64px;
  height: 64px;
  line-height: 64px;
  text-align: center;
  font-size: 26px;
  font-weight: 700;
  border-radius: 16px;
  background-color: rgba(255, 255, 255, 0.18);
  margin-bottom: 24px;
}

.intro h1 {
  margin: 0 0 12px;
  font-size: 26px;
}

.intro p {
  margin: 0;
  line-height: 1.7;
  color: rgba(255, 255, 255, 0.82);
}

.form {
  flex: 1;
  padding: 48px 48px;
  display: flex;
  flex-direction: column;
  justify-content: center;
}

.captcha-row {
  display: flex;
  align-items: center;
  gap: 12px;
  width: 100%;
}

.captcha-image {
  width: 120px;
  height: 40px;
  cursor: pointer;
  border-radius: 6px;
  border: 1px solid #dcdfe6;
}

.submit {
  width: 100%;
  margin-top: 8px;
}

.hint {
  margin: 18px 0 0;
  font-size: 12px;
  color: #909399;
}

@media (max-width: 720px) {
  .intro {
    display: none;
  }
}
</style>
