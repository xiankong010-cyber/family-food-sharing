/* ============================================
   家庭食物清单共享工具 - 前端逻辑
   ============================================ */

// ---------- DOM 元素 ----------
const foodNameInput = document.getElementById('foodName');
const foodQuantityInput = document.getElementById('foodQuantity');
const addBtn = document.getElementById('addBtn');
const foodListEl = document.getElementById('foodList');
const emptyState = document.getElementById('emptyState');
const totalItemsEl = document.getElementById('totalItems');
const totalQuantityEl = document.getElementById('totalQuantity');
const onlineCountEl = document.getElementById('onlineCount');
const connectionStatus = document.getElementById('connectionStatus');
const clearBtn = document.getElementById('clearBtn');
const toast = document.getElementById('toast');

// ---------- 本地食物数据（与服务器同步） ----------
let foodList = [];
let toastTimer = null;

// ---------- 连接到服务器 ----------
const socket = io({
  transports: ['websocket', 'polling'],
  reconnection: true,
  reconnectionAttempts: Infinity,
  reconnectionDelay: 1000,
  reconnectionDelayMax: 5000,
});

// ---------- 连接事件 ----------
socket.on('connect', () => {
  connectionStatus.textContent = '✅ 已连接 · 实时同步中';
  connectionStatus.style.color = 'var(--primary-dark)';
  console.log('[Socket] 已连接到服务器');
});

socket.on('disconnect', () => {
  connectionStatus.textContent = '⚠️ 连接断开 · 尝试重连中...';
  connectionStatus.style.color = 'var(--danger)';
  console.log('[Socket] 连接断开');
});

socket.on('connect_error', () => {
  connectionStatus.textContent = '❌ 无法连接到服务器';
  connectionStatus.style.color = 'var(--danger)';
});

// ---------- 数据事件 ----------

// 接收完整清单（首次连接时）
socket.on('fullList', (list) => {
  foodList = list;
  renderList();
});

// 食物被添加
socket.on('foodAdded', (food) => {
  foodList.push(food);
  renderList();
  showToast(`📥 「${food.name}」已添加到清单`);
});

// 食物被更新
socket.on('foodUpdated', (food) => {
  const index = foodList.findIndex(f => f.id === food.id);
  if (index !== -1) {
    const oldQty = foodList[index].quantity;
    foodList[index] = food;
    renderList();

    // 高亮更新的条目
    const itemEl = document.querySelector(`[data-id="${food.id}"]`);
    if (itemEl) {
      itemEl.classList.add('updated-flash');
      setTimeout(() => itemEl.classList.remove('updated-flash'), 600);
    }

    if (oldQty !== food.quantity) {
      const diff = food.quantity - oldQty;
      const verb = diff > 0 ? '增加' : '减少';
      showToast(`🔄 「${food.name}」${verb}了 ${Math.abs(diff)} 个`);
    }
  }
});

// 食物被删除
socket.on('foodDeleted', ({ id }) => {
  const food = foodList.find(f => f.id === id);
  foodList = foodList.filter(f => f.id !== id);
  renderList();
  if (food) {
    showToast(`🗑️ 「${food.name}」已从清单移除`);
  }
});

// 清单被清空
socket.on('listCleared', () => {
  foodList = [];
  renderList();
  showToast('🗑️ 清单已清空');
});

// 在线人数更新
socket.on('onlineCount', (count) => {
  onlineCountEl.textContent = count;
});

// ---------- 渲染清单 ----------
function renderList() {
  // 清空列表（保留 emptyState）
  foodListEl.querySelectorAll('li:not(.empty-state)').forEach(el => el.remove());

  if (foodList.length === 0) {
    emptyState.style.display = '';
    totalItemsEl.textContent = '0';
    totalQuantityEl.textContent = '0';
    return;
  }

  emptyState.style.display = 'none';

  let totalQty = 0;
  foodList.forEach((food) => {
    totalQty += food.quantity;
    const li = createFoodItem(food);
    foodListEl.appendChild(li);
  });

  totalItemsEl.textContent = foodList.length;
  totalQuantityEl.textContent = totalQty;
}

// ---------- 创建食物列表项 ----------
function createFoodItem(food) {
  const li = document.createElement('li');
  li.setAttribute('data-id', food.id);

  // 根据食物名称匹配图标
  const icon = getFoodIcon(food.name);

  // 格式化更新时间
  const timeStr = food.updatedAt
    ? new Date(food.updatedAt).toLocaleTimeString('zh-CN', { hour: '2-digit', minute: '2-digit' })
    : '';

  li.innerHTML = `
    <span class="food-icon">${icon}</span>
    <div class="food-info">
      <div class="food-name">${escapeHtml(food.name)}</div>
      <div class="food-meta">${timeStr ? '更新于 ' + timeStr : ''}</div>
    </div>
    <div class="quantity-control">
      <button class="qty-btn qty-minus" data-action="decrease">−</button>
      <span class="qty-value">${food.quantity}</span>
      <button class="qty-btn qty-plus" data-action="increase">+</button>
    </div>
    <button class="btn-delete" data-action="delete" title="删除">✕</button>
  `;

  // 事件绑定
  li.querySelector('[data-action="decrease"]').addEventListener('click', () => {
    socket.emit('updateQuantity', { id: food.id, delta: -1 });
  });

  li.querySelector('[data-action="increase"]').addEventListener('click', () => {
    socket.emit('updateQuantity', { id: food.id, delta: 1 });
  });

  li.querySelector('[data-action="delete"]').addEventListener('click', () => {
    if (confirm(`确定要删除「${food.name}」吗？`)) {
      socket.emit('deleteFood', { id: food.id });
    }
  });

  // 长按编辑名称（移动端友好）
  let longPressTimer;
  const foodNameEl = li.querySelector('.food-name');
  foodNameEl.addEventListener('pointerdown', () => {
    longPressTimer = setTimeout(() => {
      const newName = prompt('修改食物名称：', food.name);
      if (newName && newName.trim() && newName.trim() !== food.name) {
        socket.emit('editName', { id: food.id, name: newName.trim() });
      }
    }, 800);
  });
  foodNameEl.addEventListener('pointerup', () => clearTimeout(longPressTimer));
  foodNameEl.addEventListener('pointermove', () => clearTimeout(longPressTimer));
  foodNameEl.addEventListener('pointerleave', () => clearTimeout(longPressTimer));

  return li;
}

// ---------- 食物图标映射 ----------
function getFoodIcon(name) {
  const n = name.toLowerCase();
  const map = {
    '牛奶': '🥛', '奶': '🥛',
    '鸡蛋': '🥚', '蛋': '🥚',
    '面包': '🍞', '吐司': '🍞',
    '苹果': '🍎',
    '大米': '🍚', '米': '🍚', '饭': '🍚',
    '鸡肉': '🍗', '鸡': '🍗',
    '青菜': '🥬', '菜': '🥬', '蔬菜': '🥬',
    '牛肉': '🥩', '猪': '🥩', '肉': '🥩',
    '鱼': '🐟', '虾': '🦐', '海鲜': '🦐',
    '水': '💧', '饮料': '🧃', '果汁': '🧃', '可乐': '🥤',
    '面': '🍜', '面条': '🍜', '方便面': '🍜',
    '水果': '🍇', '香蕉': '🍌', '橙子': '🍊', '葡萄': '🍇',
    '草莓': '🍓', '西瓜': '🍉', '桃子': '🍑',
    '奶酪': '🧀', '黄油': '🧈',
    '油': '🫗', '盐': '🧂', '糖': '🍬',
    '咖啡': '☕', '茶': '🍵',
    '冰淇淋': '🍦', '蛋糕': '🎂', '饼干': '🍪', '巧克力': '🍫',
    '土豆': '🥔', '玉米': '🌽', '胡萝卜': '🥕', '番茄': '🍅',
    '洋葱': '🧅', '大蒜': '🧄',
    '啤酒': '🍺', '酒': '🍷',
    '纸巾': '🧻', '纸': '🧻',
    '洗衣液': '🧴', '肥皂': '🧼',
  };

  for (const [key, emoji] of Object.entries(map)) {
    if (n.includes(key)) return emoji;
  }

  // 默认图标
  return '📦';
}

// ---------- 添加食物 ----------
function addFood() {
  const name = foodNameInput.value.trim();
  const quantity = parseInt(foodQuantityInput.value) || 1;

  if (!name) {
    foodNameInput.focus();
    foodNameInput.style.borderColor = 'var(--danger)';
    setTimeout(() => { foodNameInput.style.borderColor = ''; }, 1500);
    return;
  }

  socket.emit('addFood', { name, quantity });

  // 重置表单
  foodNameInput.value = '';
  foodQuantityInput.value = '1';
  foodNameInput.focus();
}

// ---------- Toast 提示 ----------
function showToast(message) {
  if (toastTimer) clearTimeout(toastTimer);
  toast.textContent = message;
  toast.classList.add('show');
  toastTimer = setTimeout(() => {
    toast.classList.remove('show');
  }, 2000);
}

// ---------- HTML 转义 ----------
function escapeHtml(str) {
  const div = document.createElement('div');
  div.textContent = str;
  return div.innerHTML;
}

// ---------- 事件监听 ----------
addBtn.addEventListener('click', addFood);
foodNameInput.addEventListener('keydown', (e) => {
  if (e.key === 'Enter') {
    e.preventDefault();
    addFood();
  }
});

// 快捷添加
document.querySelectorAll('.hint-chip').forEach((chip) => {
  chip.addEventListener('click', () => {
    foodNameInput.value = chip.dataset.name;
    foodQuantityInput.value = '1';
    addFood();
  });
});

// 清空清单
clearBtn.addEventListener('click', () => {
  if (foodList.length === 0) return;
  if (confirm(`确定要清空全部 ${foodList.length} 种食物吗？此操作不可恢复。`)) {
    socket.emit('clearList');
  }
});

// 页面加载时聚焦输入框
foodNameInput.focus();

console.log('🍎 家庭食物清单共享工具已就绪');
