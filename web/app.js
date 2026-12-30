import { analyze, inspectFile, recalculate } from './engine.js'
import samples from './samples.js'
import layouts from './layouts.js'
import version from './version.js'

const $ = (id) => document.getElementById(id)
const labels = {
  title: ['ACH 文件实验室', 'ACH file explorer'],
  intro: [
    '选择一行查看字段，或编辑原文，验证一笔交易如何影响整份文件。',
    'Select a record to inspect its fields, or edit a payment and check the totals.',
  ],
  privacy: ['仅在浏览器内处理', 'Processed in your browser'],
  open: ['打开本地文件', 'Open file'],
  raw: ['记录', 'Records'],
  edit: ['编辑原文', 'Edit source'],
  reset: ['还原', 'Reset'],
  apply: ['校验', 'Validate'],
  save: ['下载', 'Save'],
  report: ['校验报告', 'Validation report'],
  fix: ['重算控制总额', 'Recalculate controls'],
  fixNote: [
    '只重算总额、计数、哈希与填充，不更改交易明细。',
    'Updates counts, totals, hash and padding. Transaction data stays unchanged.',
  ],
  footer: [
    '仅供学习与测试，请使用模拟数据。校验结果不代表银行认证。',
    'Use fictional data only. A passing check does not guarantee bank acceptance.',
  ],
  payroll: ['工资发放', 'Payroll'],
  returns: ['退回', 'Return'],
  international: ['跨境汇款', 'International'],
  advice: ['会计通知', 'Advice'],
  broken: ['错误样本', 'Errors'],
  valid: ['校验通过', 'Valid'],
  invalid: ['需修正', 'Invalid'],
  pending: ['待校验', 'Pending'],
  draft: ['请先校验编辑后的内容。', 'Validate your edits to refresh the report.'],
  checked: ['已重算并重新校验。', 'Recalculated and checked.'],
  unchanged: ['控制记录无需更新。', 'Controls are already up to date.'],
  noFix: [
    '无法重算，请先修正记录格式或金额。',
    'Cannot recalculate. Check the record format and amounts first.',
  ],
  tooBig: ['演示仅支持 256 KiB 以内的 ACH 文本。', 'Choose an ACH text file up to 256 KiB.'],
  readError: ['无法读取，请使用 ASCII 文本文件。', 'Could not read this file. Use ASCII text.'],
  errors: ['诊断', 'Diagnostics'],
  clean: [
    '未发现错误。试试错误样本，查看具体问题。',
    'No issues found. Try the Errors sample to explore diagnostics.',
  ],
  credit: ['贷方合计', 'Total credits'],
  debit: ['借方合计', 'Total debits'],
  batch: ['批次', 'Batches'],
  entry: ['交易', 'Entries'],
  addenda: ['附加记录', 'Addenda'],
  block: ['区块', 'Blocks'],
  hash: ['明细哈希', 'Entry hash'],
  row: ['行', 'Line'],
  file: ['文件头', 'File header'],
  batchHead: ['批次头', 'Batch header'],
  detail: ['交易明细', 'Entry detail'],
  batchEnd: ['批次控制', 'Batch control'],
  fileEnd: ['文件控制', 'File control'],
  padding: ['填充行', 'Padding'],
  unknown: ['未知记录', 'Unknown record'],
  badWidth: [
    '记录须为 94 个可打印 ASCII 字符。',
    'A record must have 94 printable ASCII characters.',
  ],
  blank: ['空白', 'Blank'],
  draftHint: [
    '每行 94 个字符，保留末尾空格。',
    'Keep each line at 94 characters including trailing spaces.',
  ],
  loadHint: [
    '正在查看本地文件。点击还原可撤销编辑。',
    'Showing a local file. Reset restores the original.',
  ],
  samples: ['示例文件', 'Sample files'],
  nobytes: ['此行格式有误，暂无字段。', 'No field layout available for this line.'],
  jsonHint: ['结构化数据保留原始整数精度。', 'Structured data retains exact integer values.'],
}
const names = {
  iat_indicator: 'IAT 标志',
  foreign_exchange_indicator: '外汇标志',
  foreign_exchange_ref_indicator: '外汇参考标志',
  foreign_exchange_reference: '外汇参考号',
  iso_destination_country: '目的国代码',
  originator_identification: '发起方标识',
  iso_originating_currency: '原币种',
  iso_destination_currency: '目标币种',
  ach_operator_data: '清算机构数据',
  addenda_records_count: '附加记录数',
  reserved1: '保留位 1',
  reserved2: '保留位 2',
  ofac_screening_indicator: 'OFAC 筛查标志',
  secondary_ofac_indicator: '二次筛查标志',
  advice_routing_number: '通知路由号',
  file_identification: '文件标识',
  ach_operator_routing: '清算机构路由号',
  julian_day: '年内日序号',
  reference_info_1: '参考信息 1',
  reference_info_2: '参考信息 2',
  terminal_id_code: '终端编号',
  transaction_serial: '交易序列号',
  transaction_date: '交易日期',
  auth_code_or_exp: '授权码或到期日',
  terminal_location: '终端地址',
  terminal_city: '终端所在城市',
  terminal_state: '终端所在州',
  transaction_type_code: '交易类型代码',
  foreign_payment_amount: '外币支付金额',
  foreign_trace_number: '外部追踪号',
  receiving_name: '接收方名称',
  originator_name: '发起方名称',
  originator_street_address: '发起方街道地址',
  originator_city_state: '发起方城市与州',
  originator_country_postal: '发起方国家与邮编',
  odfi_name: '发起行名称',
  odfi_id_qualifier: '发起行标识类型',
  odfi_branch_country: '发起行分支机构所在国',
  rdfi_name: '接收行名称',
  rdfi_id_qualifier: '接收行标识类型',
  rdfi_branch_country: '接收行分支机构所在国',
  receiver_id_number: '接收方编号',
  receiver_street_address: '接收方街道地址',
  receiver_city_state: '接收方城市与州',
  receiver_country_postal: '接收方国家与邮编',
  foreign_correspondent_name: '境外代理行名称',
  id_qualifier: '标识类型',
  id_number: '标识号',
  branch_country: '分支机构所在国',
  change_code: '变更代码',
  corrected_data: '更正数据',
  record_type: '记录类型',
  transaction_code: '交易代码',
  rdfi_identification: '收款行标识',
  check_digit: '校验位',
  dfi_account_number: '收款账号',
  amount: '金额（分）',
  individual_name: '姓名',
  identification_number: '个人标识',
  discretionary_data: '自定义信息',
  addenda_indicator: '附加标志',
  trace_number: '追踪号',
  service_class_code: '服务类别',
  company_name: '公司名称',
  company_identification: '公司标识',
  company_discretionary_data: '公司自定义信息',
  company_entry_description: '交易说明',
  company_descriptive_date: '描述日期',
  effective_entry_date: '生效日期',
  settlement_date: '清算日',
  originator_status_code: '发起方状态',
  odfi_identification: '发起行标识',
  batch_number: '批次编号',
  batch_count: '批次数',
  block_count: '区块数',
  entry_addenda_count: '明细及附加总数',
  entry_hash: '明细哈希',
  total_debit: '借方合计（分）',
  total_credit: '贷方合计（分）',
  priority_code: '优先级',
  immediate_destination: '接收机构',
  immediate_origin: '发送机构',
  file_creation_date: '文件创建日期',
  file_creation_time: '创建时间',
  file_id_modifier: '文件标识',
  record_size: '记录长度',
  blocking_factor: '分块因子',
  format_code: '格式代码',
  immediate_destination_name: '接收机构名称',
  immediate_origin_name: '发送机构名称',
  reference_code: '参考编号',
  reserved: '保留位',
  message_auth_code: '报文认证码',
  addenda_type: '附加类型',
  payment_related_info: '支付信息',
  sequence_number: '序号',
  entry_detail_sequence: '明细序号',
  return_code: '退回原因',
  original_trace: '原始追踪号',
  original_dfi: '原始银行标识',
  addenda_information: '附加信息',
  date_of_death: '死亡日期',
  sec_code: 'SEC 代码',
  padding: '填充字符',
}
const types = { 1: 'file', 5: 'batchHead', 6: 'detail', 7: 'addenda', 8: 'batchEnd', 9: 'fileEnd' }
const tags = { payroll: 'PPD', returns: 'R01', international: 'IAT', advice: 'ADV', broken: '!' }
const colors = [
  '#7466de',
  '#1b97af',
  '#5775d4',
  '#b4782b',
  '#3f9690',
  '#e3764f',
  '#8270cc',
  '#2697b9',
]
const MAX = 262144
let english = !navigator.language.toLowerCase().startsWith('zh')
const t = (k) => labels[k][english ? 1 : 0]
const make = (tag, value, cls) => {
  const e = document.createElement(tag)
  if (value !== undefined) e.textContent = value
  if (cls) e.className = cls
  return e
}
const press = (node, active) => node.setAttribute('aria-pressed', String(active))
const money = (text, key) => {
  // Never convert a 20-column total to a binary floating-point value.
  const digits = text.match(new RegExp('"total_' + key + '_cents":\\s*(\\d+)'))[1]
  const cents = BigInt(digits)
  return '$' + (cents / 100n).toLocaleString('en-US') + '.' + String(cents % 100n).padStart(2, '0')
}
let active = 'payroll',
  original = samples.payroll,
  filename = 'payroll_ppd.ach'
let source = original,
  rows = [],
  report,
  selected = 2,
  mode = 'raw',
  currentField = 'amount'
let layoutsForRows = [],
  fieldDefs = [],
  issueLines = new Set()
const lineLabel = (i) => (english ? 'Line ' + (i + 1) : '第 ' + (i + 1) + ' 行')
const notice = (key) => {
  $('notice').hidden = !key
  $('notice').textContent = key ? t(key) : ''
}

function indexRows() {
  rows = source.split(/\r\n|\r|\n/)
  if (rows.at(-1) === '') rows.pop()
  if (!/[\r\n]/.test(source) && source.length > 94 && source.length % 94 === 0)
    rows = source.match(/.{94}/gs)
  if (!rows.length) rows = ['']
  let sec = '',
    hasAdv = false
  layoutsForRows = rows.map((line) => {
    if (line[0] === '5') {
      sec = line.slice(50, 53)
      hasAdv ||= sec === 'ADV'
    }
    if (/^9{94}$/.test(line)) return 'Padding'
    const variant = sec === 'IAT' ? 'Iat' : sec === 'ADV' ? 'Adv' : ''
    return {
      1: 'FileHeader',
      5: (sec === 'IAT' ? 'Iat' : '') + 'BatchHeader',
      6: variant + 'EntryDetail',
      7: 'Addenda' + line.slice(1, 3),
      8: (sec === 'ADV' ? 'Adv' : '') + 'BatchControl',
      9: (hasAdv ? 'Adv' : '') + 'FileControl',
    }[line[0]]
  })
}
function drawLine(i) {
  const node = $('lines').querySelector('[data-index="' + i + '"]')
  if (!node) return
  const line = rows[i]
  node.replaceChildren(make('b', String(i + 1).padStart(2, '0')))
  press(node, i === selected)
  const span = i === selected ? fieldDefs.find((x) => x[0] === currentField) : null
  if (span) {
    node.append(
      line.slice(0, span[1]),
      make('mark', line.slice(span[1], span[2])),
      line.slice(span[2]),
    )
  } else {
    node.append(make('i', line.slice(0, 1)), line.slice(1))
  }
}
function showLine(i, field, scroll = false) {
  const before = selected
  selected = Math.max(0, Math.min(rows.length - 1, i))
  const raw = rows[selected],
    kind = layoutsForRows[selected]
  const heading = kind === 'Padding' ? 'padding' : types[raw[0]] || 'unknown'
  $('detail-title').textContent =
    lineLabel(selected) + ' · ' + t(heading) + (raw[0] === '7' ? ' ' + raw.slice(1, 3) : '')
  const wellFormed = /^[ -~]{94}$/.test(raw)
  fieldDefs = wellFormed ? (kind === 'Padding' ? [['padding', 0, 94]] : layouts[kind] || []) : []
  currentField =
    fieldDefs.find((x) => x[0] === field)?.[0] ||
    fieldDefs.find((x) =>
      ['amount', 'total_credit', 'sec_code', 'file_creation_date', 'return_code'].includes(x[0]),
    )?.[0] ||
    fieldDefs[0]?.[0]
  const fields = $('fields'),
    ribbon = $('ribbon')
  fields.replaceChildren()
  ribbon.replaceChildren()
  ribbon.hidden = !fieldDefs.length
  $('range').textContent = wellFormed ? (english ? '94 bytes' : '94 字节') : ''
  if (!fieldDefs.length) fields.append(make('p', t(wellFormed ? 'nobytes' : 'badWidth')))
  fieldDefs.forEach(([key, lo, hi], idx) => {
    const label =
      (!english && names[key]) || key.replaceAll('_', ' ').replace(/^./, (s) => s.toUpperCase())
    const val = raw.slice(lo, hi).trim() || t('blank')
    const range = hi - lo === 1 ? String(hi) : lo + 1 + '–' + hi
    const segment = make('button'),
      chip = make('button')
    chip.append(make('span', label), make('small', range), make('strong', val))
    segment.style.flexGrow = hi - lo
    for (const control of [segment, chip]) {
      control.style.setProperty('--field', colors[idx % colors.length])
      control.title = label + ' · ' + range
      control.setAttribute('aria-label', label + ' ' + range + ' ' + val)
      control.dataset.field = key
      press(control, currentField === key)
      control.onclick = () => {
        currentField = key
        for (const b of document.querySelectorAll('[data-field]')) press(b, b.dataset.field === key)
        drawLine(selected)
        reveal()
      }
    }
    ribbon.append(segment)
    fields.append(chip)
  })
  drawLine(before)
  drawLine(selected)
  if (scroll) reveal()
}
function reveal() {
  const selectedNode = $('lines').querySelector('[aria-pressed=true]')
  const mark = selectedNode?.querySelector('mark') || selectedNode
  mark?.scrollIntoView({ block: 'nearest', inline: 'center' })
}
function drawRecords() {
  const pane = $('lines')
  pane.replaceChildren()
  const fragment = document.createDocumentFragment()
  for (let i = 0; i < rows.length; i++) {
    const btn = make('button')
    btn.dataset.index = i
    if (issueLines.has(i + 1)) btn.className = 'bad'
    else if (layoutsForRows[i] === 'Padding') btn.className = 'pad'
    btn.onclick = () => showLine(i)
    fragment.append(btn)
  }
  pane.append(fragment)
  for (const [i, node] of Array.from(pane.children).entries()) {
    press(node, false)
    node.append(
      make('b', String(i + 1).padStart(2, '0')),
      make('i', rows[i].slice(0, 1)),
      rows[i].slice(1),
    )
  }
}
function drawReport() {
  const stats = $('stats'),
    issues = $('issues'),
    badge = $('status')
  stats.replaceChildren()
  issues.replaceChildren()
  const pending = mode === 'edit'
  badge.className = pending ? 'pending' : report.valid ? '' : 'fail'
  badge.textContent = t(pending ? 'pending' : report.valid ? 'valid' : 'invalid')
  $('recalculate').disabled = pending || !!report.parse_error
  $('issues-title').textContent = t('errors')
  if (pending) {
    issues.append(make('p', t('draft')))
    stats.hidden = true
    return
  }
  stats.hidden = !!report.parse_error
  if (!report.parse_error) {
    for (const [label, value] of [
      ['credit', report.credit],
      ['debit', report.debit],
      ['batch', report.batch_count],
      ['entry', report.entry_count],
      ['addenda', report.addenda_count],
      ['block', report.block_count],
      ['hash', report.entry_hash],
    ]) {
      const large = ['credit', 'debit'].includes(label)
      const item = make('div', undefined, large ? 'sum' : 'stat')
      item.append(make('span', t(label)), make(large ? 'strong' : 'b', value))
      stats.append(item)
    }
  }
  const list = report.parse_error
    ? [
        {
          code: english ? 'Format' : '格式错误',
          message: report.parse_error,
          line: report.line,
          col: report.col,
        },
      ]
    : report.issues
  $('issues-title').textContent += ' · ' + list.length
  if (!list.length) issues.append(make('p', t('clean'), 'clean'))
  for (const issue of list) {
    const btn = make('button')
    btn.append(
      make(
        'b',
        issue.code + ' · ' + lineLabel(issue.line - 1) + (issue.col ? ' / ' + issue.col : ''),
      ),
      issue.message,
    )
    btn.onclick = () => {
      toggle('raw')
      const key =
        { rdfi_routing: 'rdfi_identification', totals: 'total_credit' }[issue.field] || issue.field
      showLine(issue.line - 1, key, true)
    }
    issues.append(btn)
  }
}
function toggle(next) {
  mode = next
  for (const id of ['raw', 'edit', 'json']) press($(id), id === mode)
  $('lines').hidden = mode !== 'raw'
  $('editor').hidden = mode !== 'edit'
  $('export').hidden = mode !== 'json'
  $('apply').hidden = mode !== 'edit'
  $('download').hidden = mode === 'edit'
  $('json').disabled = !!report.parse_error || mode === 'edit'
  $('raw').disabled = mode === 'edit'
  $('edit').disabled = mode === 'edit'
  document.querySelector('.details').hidden = mode !== 'raw'
  if (mode === 'json') $('export').textContent = inspectFile(source)
  if (mode === 'edit') {
    $('editor').value = source
    $('editor').focus()
  }
  drawReport()
}
function refresh(next, focusLine = 2) {
  if (new Blob([next]).size > MAX || next.split(/\r\n|\r|\n/).length > 3000) {
    notice('tooBig')
    return
  }
  notice('')
  source = next
  indexRows()
  const text = analyze(source)
  report = JSON.parse(text)
  if (!report.parse_error) {
    report.credit = money(text, 'credit')
    report.debit = money(text, 'debit')
  }
  issueLines = new Set(report.parse_error ? [report.line] : report.issues.map((x) => x.line))
  $('filename').textContent = filename
  $('linecount').textContent = rows.length + (english ? ' records' : ' 行')
  for (const btn of $('cases').children) press(btn, btn.dataset.key === active)
  drawRecords()
  toggle('raw')
  showLine(report.parse_error ? report.line - 1 : focusLine, 'amount')
  $('lines').scrollTop = 0
  $('lines').scrollLeft = 0
}
function choose(key) {
  active = key
  original = samples[key]
  filename =
    {
      payroll: 'payroll_ppd',
      broken: 'bad_hash',
      returns: 'return_r01',
      international: 'iat_outbound_gb',
      advice: 'adv_credit_advice',
    }[key] + '.ach'
  refresh(original)
}
function translate() {
  document.documentElement.lang = english ? 'en' : 'zh-CN'
  document.title = 'MoonACH · ' + t('title')
  for (const n of document.querySelectorAll('[data-t]')) n.textContent = t(n.dataset.t)
  $('version').textContent = 'v' + version
  $('lang').textContent = english ? '中文' : 'EN'
  $('editor').setAttribute('aria-label', t('edit'))
  $('lines').setAttribute('aria-label', t('raw'))
  $('cases').setAttribute('aria-label', t('samples'))
  $('cases').replaceChildren()
  for (const [key, tag] of Object.entries(tags)) {
    const btn = make('button')
    btn.dataset.key = key
    btn.append(make('span', tag), t(key))
    btn.onclick = () => choose(key)
    press(btn, key === active)
    $('cases').append(btn)
  }
}
$('lang').onclick = () => {
  english = !english
  translate()
  notice('')
  $('linecount').textContent = rows.length + (english ? ' records' : ' 行')
  if (mode === 'raw') showLine(selected, currentField)
  drawReport()
}
$('raw').onclick = () => toggle('raw')
$('edit').onclick = () => {
  notice('')
  toggle('edit')
}
$('json').onclick = () => toggle('json')
$('apply').onclick = () => refresh($('editor').value, selected)
$('reset').onclick = () => refresh(original)
$('recalculate').onclick = () => {
  const next = recalculate(source)
  if (!next) {
    notice('noFix')
    return
  }
  const same = next === source
  refresh(next, selected)
  notice(same ? 'unchanged' : 'checked')
}
$('open').onclick = () => $('file').click()
$('file').onchange = async () => {
  const file = $('file').files[0]
  if (!file) return
  $('file').value = ''
  if (file.size > MAX) {
    notice('tooBig')
    return
  }
  try {
    const text = await file.text()
    if (text.split(/\r\n|\r|\n/).length > 3000) {
      notice('tooBig')
      return
    }
    active = null
    filename = file.name
    original = text
    refresh(text)
    notice('loadHint')
  } catch {
    notice('readError')
  }
}
$('download').onclick = () => {
  const json = mode === 'json'
  const blob = new Blob([json ? inspectFile(source) : source], {
    type: json ? 'application/json' : 'text/plain',
  })
  const link = make('a')
  link.href = URL.createObjectURL(blob)
  link.download = filename.replace(/\.[^.]+$/, '') + (json ? '.json' : '.ach')
  link.click()
  setTimeout(() => URL.revokeObjectURL(link.href), 30000)
}
translate()
refresh(original)
