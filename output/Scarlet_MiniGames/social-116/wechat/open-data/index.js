'use strict'

// WeChat open data context: only the shared canvas ever leaves this context.
const KEY = 'scarlet_v1_best'
const SIZE = 7
const WIDTH = 304
const HEIGHT = 338
const ink = '#122725'
const paper = '#f4edda'
const gold = '#dfc38a'
const mist = '#afc6bb'
const jade = '#a7e0cb'
let entries = []
let mine = ''
let page = 0
let generation = 0
let loading = false
let open = false
let timer

function readScore(user) {
  const list = user && user.KVDataList
  if (!Array.isArray(list)) return null
  const pair = list.find(item => item && item.key === KEY)
  if (!pair) return null
  try {
    const score = JSON.parse(pair.value).wxgame.score
    return Number.isSafeInteger(score) && score >= 0 ? score : null
  } catch (_) {
    return null
  }
}

function userId(user) {
  return user && (user.openid || user.openId)
}

function rank(friends, self, personal) {
  const byId = new Map()
  const myId = userId(self)
  function add(user, id) {
    const score = readScore(user)
    if (score === null) return
    // A missing id must not merge unrelated players by nickname.
    const key = id || user
    const prev = byId.get(key)
    if (prev && prev.score >= score) return
    const me = Boolean(myId && id === myId)
    const name = (me ? '我' : String(user.nickname || user.nickName || '同游好友'))
      .replace(/[\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]/g, '').trim()
    byId.set(key, { name: name || '同游好友', score, me })
  }
  friends.forEach(user => add(user, userId(user)))
  // WeChat can already include the player. Never guess by nickname or score.
  if (myId) add(personal, myId)
  const rows = Array.from(byId.values()).sort((a, b) => b.score - a.score)
  rows.forEach((row, i) => {
    row.place = i && rows[i - 1].score === row.score ? rows[i - 1].place : i + 1
  })
  return rows
}

function pages() {
  return Math.max(1, Math.ceil(entries.length / SIZE))
}

function paint(title, note) {
  const canvas = wx.getSharedCanvas()
  const ctx = canvas.getContext('2d')
  ctx.clearRect(0, 0, canvas.width, canvas.height)
  if (!open) return
  ctx.save()
  ctx.scale(canvas.width / WIDTH, canvas.height / HEIGHT)
  ctx.textBaseline = 'middle'

  function box(x, y, w, h, color) {
    ctx.fillStyle = color
    ctx.fillRect(x, y, w, h)
  }
  function text(value, x, y, font, color, align, limit) {
    ctx.font = font + 'px sans-serif'
    ctx.fillStyle = color
    ctx.textAlign = align
    let label = String(value)
    if (limit && ctx.measureText(label).width > limit) {
      const chars = Array.from(label)
      while (chars.length && ctx.measureText(chars.join('') + '…').width > limit) chars.pop()
      label = chars.join('') + '…'
    }
    ctx.fillText(label, x, y)
  }

  box(0, 0, WIDTH, HEIGHT, ink)
  text('名次', 26, 16, 12, gold, 'center')
  text('同游好友', 57, 16, 12, gold, 'left')
  text('最高分', 291, 16, 12, gold, 'right')
  box(10, 31, 284, 1, '#5c6351')
  box(10, 299, 284, 1, '#5c6351')
  if (title) {
    text(title, 152, 152, 16, paper, 'center')
    text(note, 152, 180, 12, mist, 'center')
  } else {
    entries.slice(page * SIZE, (page + 1) * SIZE).forEach((row, i) => {
      const y = 52 + i * 38
      if (row.me) {
        box(5, y - 17, 294, 34, '#25493f')
        box(5, y - 17, 2, 34, jade)
      } else if (i % 2) {
        box(5, y - 17, 294, 34, '#192f2c')
      }
      const digits = String(row.score).replace(/\B(?=(\d{3})+(?!\d))/g, ',')
      const size = digits.length > 13 ? 11 : 14
      ctx.font = size + 'px sans-serif'
      const space = 291 - ctx.measureText(digits).width - 57 - 12
      text(row.place, 26, y, 14, row.place <= 3 ? gold : mist, 'center')
      text(row.name, 57, y, 14, row.me ? jade : paper, 'left', space)
      text(digits, 291, y, size, row.me ? jade : paper, 'right')
    })
    text('共 ' + entries.length + ' 人', 13, 319, 12, mist, 'left')
    text((page + 1) + ' / ' + pages(), 152, 319, 13, gold, 'center')
    text(mine, 291, 319, 12, jade, 'right')
  }
  ctx.restore()
}

function cancelTimeout() {
  if (timer != null && typeof clearTimeout === 'function') clearTimeout(timer)
  timer = null
}

function refresh() {
  cancelTimeout()
  const token = ++generation
  open = loading = true
  entries = []
  page = 0
  mine = ''
  paint('正在读取好友榜', '请稍候')
  const results = {}
  let pending = 3
  function finish() {
    if (token !== generation || !loading) return
    loading = false
    cancelTimeout()
    const friends = results.friends && results.friends.data
    if (!Array.isArray(friends)) {
      paint('好友榜暂不可用', '请检查微信授权和网络后刷新')
      return
    }
    const self = results.info && results.info.data && results.info.data[0]
    entries = rank(friends, self, results.personal)
    const me = entries.find(row => row.me)
    const personalOK = userId(self) && results.personal && Array.isArray(results.personal.KVDataList)
    mine = me ? '我 · 第 ' + me.place + ' 名' : personalOK ? '我 · 暂未上榜' : '本人排名未同步'
    if (entries.length) paint()
    else if (personalOK) paint('暂无上榜成绩', '完成一局后再来看看')
    else paint('暂无好友成绩', '本人排名未同步，请稍后刷新')
  }
  function request(method, key, options) {
    function done(value) {
      if (token !== generation || !loading || key in results) return
      results[key] = value
      if (--pending === 0) finish()
    }
    options.success = done
    options.fail = () => done(null)
    try {
      wx[method](options)
    } catch (_) {
      done(null)
    }
  }
  if (typeof setTimeout === 'function') timer = setTimeout(finish, 10000)
  request('getFriendCloudStorage', 'friends', { keyList: [KEY] })
  request('getUserCloudStorage', 'personal', { keyList: [KEY] })
  request('getUserInfo', 'info', { openIdList: ['selfOpenId'], lang: 'zh_CN' })
}

wx.onMessage(message => {
  if (!message || message.type !== 'scarlet.rank' || message.key !== KEY) return
  const action = message.action
  if (action === 'open' || (open && action === 'refresh')) {
    refresh()
  } else if (open && action === 'close') {
    generation++
    cancelTimeout()
    open = loading = false
    entries = []
    mine = ''
    paint()
  } else if (open && entries.length && (action === 'prev' || action === 'next')) {
    page = Math.max(0, Math.min(pages() - 1, page + (action === 'next' ? 1 : -1)))
    paint()
  }
})
