export type FieldType = 'text' | 'number' | 'money' | 'select' | 'switch' | 'textarea' | 'date'

export interface FieldOption {
  label: string
  value: number
}

export interface FieldDef {
  prop: string
  label: string
  type: FieldType
  options?: FieldOption[]
  required?: boolean
  placeholder?: string
  width?: number
}

export interface ListResourceDef {
  kind: 'list'
  key: string
  title: string
  path: string
  permission: string
  fields: FieldDef[]
}

export interface FormResourceDef {
  kind: 'form'
  key: string
  title: string
  path: string
  permission: string
  description: string
  fields: FieldDef[]
}

export type BasicResourceDef = ListResourceDef | FormResourceDef

const YES_NO: FieldOption[] = [
  { label: '否', value: 0 },
  { label: '是', value: 1 }
]

const STATUS: FieldOption[] = [
  { label: '停用', value: 0 },
  { label: '启用', value: 1 }
]

export const listResources: ListResourceDef[] = [
  {
    kind: 'list',
    key: 'surcharge',
    title: '附加费设置',
    path: '/basic/table/surcharge',
    permission: 'basic:surcharge:list',
    fields: [
      { prop: 'surchargeCode', label: '编码', type: 'text', required: true, width: 110 },
      { prop: 'surchargeName', label: '名称', type: 'text', required: true, width: 130 },
      {
        prop: 'surchargeType',
        label: '类型',
        type: 'select',
        options: [
          { label: '茶位费', value: 1 },
          { label: '服务费', value: 2 },
          { label: '包间费', value: 3 },
          { label: '开瓶费', value: 4 },
          { label: '其他', value: 9 }
        ]
      },
      {
        prop: 'calcType',
        label: '计算方式',
        type: 'select',
        options: [
          { label: '按人', value: 1 },
          { label: '按桌', value: 2 },
          { label: '按比例', value: 3 }
        ]
      },
      { prop: 'amount', label: '固定金额', type: 'money' },
      { prop: 'rate', label: '比例', type: 'number' },
      { prop: 'minAmount', label: '最低收费', type: 'money' },
      { prop: 'maxAmount', label: '最高收费', type: 'money' },
      { prop: 'isAuto', label: '自动计入', type: 'switch' },
      { prop: 'isCanCancel', label: '可手工取消', type: 'switch' },
      { prop: 'sortNo', label: '排序', type: 'number' },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'unit',
    title: '单位设置',
    path: '/basic/dish/unit',
    permission: 'basic:unit:list',
    fields: [
      { prop: 'unitCode', label: '单位编码', type: 'text', required: true },
      { prop: 'unitName', label: '单位名称', type: 'text', required: true },
      {
        prop: 'unitType',
        label: '单位类型',
        type: 'select',
        options: [
          { label: '计数', value: 1 },
          { label: '重量', value: 2 },
          { label: '容量', value: 3 }
        ]
      },
      { prop: 'isDecimal', label: '允许小数', type: 'switch', options: YES_NO },
      { prop: 'sortNo', label: '排序', type: 'number' },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'flavor',
    title: '做法设置',
    path: '/basic/dish/flavor',
    permission: 'basic:flavor:list',
    fields: [
      { prop: 'groupName', label: '做法组名称', type: 'text', required: true },
      { prop: 'isRequired', label: '必选', type: 'switch', options: YES_NO },
      { prop: 'isMultiple', label: '多选', type: 'switch', options: YES_NO },
      { prop: 'maxSelect', label: '最多可选', type: 'number' },
      { prop: 'sortNo', label: '排序', type: 'number' },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'spec',
    title: '规格设置',
    path: '/basic/dish/spec',
    permission: 'basic:spec:list',
    fields: [
      { prop: 'groupName', label: '规格组名称', type: 'text', required: true },
      { prop: 'isMultiple', label: '多选', type: 'switch', options: YES_NO },
      { prop: 'sortNo', label: '排序', type: 'number' },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'tag',
    title: '菜品角标',
    path: '/basic/dish/tag',
    permission: 'basic:tag:list',
    fields: [
      { prop: 'tagName', label: '角标名称', type: 'text', required: true },
      { prop: 'tagColor', label: '颜色', type: 'text', placeholder: '#FF4D4F' },
      { prop: 'tagIcon', label: '图标地址', type: 'text' },
      {
        prop: 'tagType',
        label: '类型',
        type: 'select',
        options: [
          { label: '推荐', value: 1 },
          { label: '新品', value: 2 },
          { label: '招牌', value: 3 },
          { label: '优惠', value: 4 },
          { label: '自定义', value: 9 }
        ]
      },
      { prop: 'sortNo', label: '排序', type: 'number' },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'package',
    title: '套餐设置',
    path: '/basic/dish/package',
    permission: 'basic:package:list',
    fields: [
      { prop: 'packageNo', label: '套餐编码', type: 'text', required: true },
      { prop: 'packageName', label: '套餐名称', type: 'text', required: true, width: 150 },
      {
        prop: 'packageType',
        label: '套餐类型',
        type: 'select',
        options: [
          { label: '固定套餐', value: 1 },
          { label: '可选套餐', value: 2 }
        ]
      },
      { prop: 'salePrice', label: '销售价', type: 'money' },
      { prop: 'originalPrice', label: '原价', type: 'money' },
      { prop: 'costPrice', label: '成本价', type: 'money' },
      { prop: 'validFrom', label: '有效期起', type: 'date' },
      { prop: 'validTo', label: '有效期止', type: 'date' },
      { prop: 'sortNo', label: '排序', type: 'number' },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'multiEat',
    title: '一菜多吃设置',
    path: '/basic/dish/multi-eat',
    permission: 'basic:multiEat:list',
    fields: [
      { prop: 'dishId', label: '菜品ID', type: 'number', required: true },
      { prop: 'planName', label: '方案名称', type: 'text', required: true, width: 150 },
      { prop: 'planPrice', label: '方案价格', type: 'money' },
      { prop: 'isDefault', label: '默认方案', type: 'switch', options: YES_NO },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'financeCategory',
    title: '财务分类',
    path: '/basic/dish/finance-category',
    permission: 'basic:financeCategory:list',
    fields: [
      { prop: 'financeCode', label: '分类编码', type: 'text', required: true },
      { prop: 'financeName', label: '分类名称', type: 'text', required: true },
      { prop: 'taxRate', label: '税率', type: 'number', placeholder: '0.06 = 6%' },
      { prop: 'sortNo', label: '排序', type: 'number' },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'dishCommission',
    title: '菜品提成规则',
    path: '/basic/setting/dish-commission',
    permission: 'basic:dishCommission:list',
    fields: [
      { prop: 'dishId', label: '菜品ID', type: 'number', placeholder: '0=不限' },
      { prop: 'categoryId', label: '分类ID', type: 'number', placeholder: '0=不限' },
      { prop: 'ruleName', label: '规则名称', type: 'text', required: true },
      {
        prop: 'calcType',
        label: '计算方式',
        type: 'select',
        options: [
          { label: '固定额', value: 1 },
          { label: '比例', value: 2 }
        ]
      },
      { prop: 'commissionValue', label: '提成值', type: 'number' },
      {
        prop: 'applyRole',
        label: '适用角色',
        type: 'select',
        options: [
          { label: '收银员', value: 1 },
          { label: '服务员', value: 2 },
          { label: '点菜员', value: 3 },
          { label: '全部', value: 9 }
        ]
      },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'reserveCommission',
    title: '预订提成规则',
    path: '/basic/setting/reserve-commission',
    permission: 'basic:reserveCommission:list',
    fields: [
      { prop: 'ruleName', label: '规则名称', type: 'text', required: true },
      {
        prop: 'calcType',
        label: '计算方式',
        type: 'select',
        options: [
          { label: '固定额', value: 1 },
          { label: '比例', value: 2 }
        ]
      },
      { prop: 'commissionValue', label: '提成值', type: 'number' },
      { prop: 'minAmount', label: '门槛金额', type: 'money' },
      {
        prop: 'applyScope',
        label: '适用范围',
        type: 'select',
        options: [
          { label: '全部', value: 1 },
          { label: '指定餐段', value: 2 },
          { label: '指定桌台', value: 3 },
          { label: '指定包间', value: 4 }
        ]
      },
      { prop: 'applyRole', label: '适用角色', type: 'text', placeholder: '角色编码，逗号分隔' },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'mustOrder',
    title: '必点菜设置',
    path: '/basic/setting/must-order',
    permission: 'basic:mustOrder:list',
    fields: [
      { prop: 'dishId', label: '菜品ID', type: 'number', required: true },
      {
        prop: 'mustType',
        label: '类型',
        type: 'select',
        options: [
          { label: '必点', value: 1 },
          { label: '推荐', value: 2 }
        ]
      },
      { prop: 'minQty', label: '最少数量', type: 'number' },
      {
        prop: 'applyScope',
        label: '适用范围',
        type: 'select',
        options: [
          { label: '全部', value: 1 },
          { label: '餐段', value: 2 },
          { label: '桌台', value: 3 }
        ]
      },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'payment',
    title: '付款方式',
    path: '/basic/setting/payment',
    permission: 'basic:payment:list',
    fields: [
      { prop: 'payCode', label: '编码', type: 'text', required: true },
      { prop: 'payName', label: '名称', type: 'text', required: true },
      {
        prop: 'payType',
        label: '类型',
        type: 'select',
        options: [
          { label: '现金', value: 1 },
          { label: '扫码', value: 2 },
          { label: '银行卡', value: 3 },
          { label: '储值', value: 4 },
          { label: '挂账', value: 5 },
          { label: '团购', value: 6 },
          { label: '其他', value: 9 }
        ]
      },
      { prop: 'channelCode', label: '渠道编码', type: 'text' },
      { prop: 'isAllowRefund', label: '可退款', type: 'switch', options: YES_NO },
      { prop: 'isNeedCheck', label: '需核对', type: 'switch', options: YES_NO },
      { prop: 'isNeedChange', label: '需找零', type: 'switch', options: YES_NO },
      { prop: 'isOpenCashBox', label: '联动钱箱', type: 'switch', options: YES_NO },
      { prop: 'feeRate', label: '手续费率', type: 'number', placeholder: '0.006 = 0.6%' },
      { prop: 'sortNo', label: '排序', type: 'number' },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'remark',
    title: '常用备注',
    path: '/basic/setting/remark',
    permission: 'basic:remark:list',
    fields: [
      {
        prop: 'remarkType',
        label: '备注类型',
        type: 'select',
        options: [
          { label: '整单备注', value: 1 },
          { label: '菜品备注', value: 2 },
          { label: '退菜备注', value: 3 }
        ]
      },
      { prop: 'content', label: '备注内容', type: 'text', required: true, width: 220 },
      { prop: 'sortNo', label: '排序', type: 'number' },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'list',
    key: 'buffet',
    title: '自助餐收费规则',
    path: '/basic/setting/buffet',
    permission: 'basic:buffet:list',
    fields: [
      { prop: 'ruleName', label: '规则名称', type: 'text', required: true },
      { prop: 'adultPrice', label: '成人价', type: 'money' },
      { prop: 'childPrice', label: '儿童价', type: 'money' },
      { prop: 'childHeightLimit', label: '儿童身高上限', type: 'number' },
      { prop: 'freeChildHeight', label: '免票身高', type: 'number' },
      { prop: 'timeLimitMin', label: '限时(分钟)', type: 'number' },
      { prop: 'overTimeUnitMin', label: '超时单位(分钟)', type: 'number' },
      { prop: 'overTimePrice', label: '超时单价', type: 'money' },
      { prop: 'minGuestQty', label: '起用人数', type: 'number' },
      { prop: 'status', label: '状态', type: 'switch', options: STATUS }
    ]
  }
]

export const formResources: FormResourceDef[] = [
  {
    kind: 'form',
    key: 'scanOrder',
    title: '扫码点餐设置',
    path: '/basic/setting/scan-order',
    permission: 'basic:scanOrder:list',
    description: '控制顾客扫码后的点餐、支付与加菜流程，按门店生效。',
    fields: [
      { prop: 'isOpen', label: '开启扫码点餐', type: 'switch', options: YES_NO },
      {
        prop: 'tableQrMode',
        label: '桌码模式',
        type: 'select',
        options: [
          { label: '每桌一码', value: 1 },
          { label: '每桌多码', value: 2 },
          { label: '门店统一码', value: 3 }
        ]
      },
      {
        prop: 'needPhone',
        label: '手机号',
        type: 'select',
        options: [
          { label: '不需要', value: 0 },
          { label: '必填', value: 1 },
          { label: '选填', value: 2 }
        ]
      },
      { prop: 'payBeforeEat', label: '先付后食', type: 'switch', options: YES_NO },
      { prop: 'autoAddTeaFee', label: '自动加茶位费', type: 'switch', options: YES_NO },
      { prop: 'teaFeeAmount', label: '茶位费(元/人)', type: 'money' },
      { prop: 'callWaiterEnable', label: '呼叫服务员', type: 'switch', options: YES_NO },
      {
        prop: 'orderConfirmMode',
        label: '下单确认',
        type: 'select',
        options: [
          { label: '自动接单', value: 1 },
          { label: '人工确认', value: 2 }
        ]
      },
      { prop: 'isShowMemberPrice', label: '展示会员价', type: 'switch', options: YES_NO },
      { prop: 'isAllowRemark', label: '允许备注', type: 'switch', options: YES_NO },
      { prop: 'status', label: '启用状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'form',
    key: 'queue',
    title: '叫号取餐设置',
    path: '/basic/setting/queue',
    permission: 'basic:queue:list',
    description: '快餐、外带场景的取餐号与叫号播报规则。',
    fields: [
      { prop: 'queuePrefix', label: '取餐号前缀', type: 'text', placeholder: '如 A' },
      {
        prop: 'callVoice',
        label: '叫号语音',
        type: 'select',
        options: [
          { label: '关闭', value: 0 },
          { label: '本地语音', value: 1 },
          { label: 'TTS 播报', value: 2 }
        ]
      },
      { prop: 'callIntervalSec', label: '重复叫号间隔(秒)', type: 'number' },
      { prop: 'callTimesLimit', label: '最大叫号次数', type: 'number' },
      { prop: 'overWaitMin', label: '等待提醒(分钟)', type: 'number' },
      { prop: 'isSmsNotify', label: '短信通知', type: 'switch', options: YES_NO },
      { prop: 'isShowScreen', label: '投屏展示', type: 'switch', options: YES_NO },
      {
        prop: 'autoCallEnable',
        label: '自动叫号',
        type: 'select',
        options: [
          { label: '手动', value: 0 },
          { label: '自动', value: 1 }
        ]
      },
      { prop: 'status', label: '启用状态', type: 'switch', options: STATUS }
    ]
  },
  {
    kind: 'form',
    key: 'kds',
    title: 'KDS 设置',
    path: '/basic/setting/kds',
    permission: 'basic:kds:list',
    description: '后厨出品屏的展示方式、超时预警与语音播报。',
    fields: [
      {
        prop: 'screenMode',
        label: '屏幕模式',
        type: 'select',
        options: [
          { label: '全屏列表', value: 1 },
          { label: '按档口分屏', value: 2 },
          { label: '卡片模式', value: 3 }
        ]
      },
      { prop: 'autoStartSec', label: '自动转制作中(秒)', type: 'number' },
      { prop: 'timeoutWarnMin', label: '超时预警(分钟)', type: 'number' },
      { prop: 'timeoutAlertMin', label: '超时报警(分钟)', type: 'number' },
      { prop: 'showPrice', label: '显示金额', type: 'switch', options: YES_NO },
      { prop: 'mergeSameDish', label: '合并同菜品', type: 'switch', options: YES_NO },
      { prop: 'isVoice', label: '语音播报', type: 'switch', options: YES_NO },
      { prop: 'refreshSec', label: '刷新间隔(秒)', type: 'number' },
      {
        prop: 'sortType',
        label: '排序方式',
        type: 'select',
        options: [
          { label: '下单时间', value: 1 },
          { label: '桌号', value: 2 },
          { label: '菜品分类', value: 3 }
        ]
      },
      { prop: 'isShowTableNo', label: '显示桌号', type: 'switch', options: YES_NO },
      { prop: 'status', label: '启用状态', type: 'switch', options: STATUS }
    ]
  }
]
