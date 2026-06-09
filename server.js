const express = require('express');
const http = require('http');
const { Server } = require('socket.io');
const fs = require('fs');
const path = require('path');

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: { origin: '*' }
});

const DATA_FILE = path.join(__dirname, 'food-data.json');

// 读取持久化数据
function loadData() {
  try {
    if (fs.existsSync(DATA_FILE)) {
      const raw = fs.readFileSync(DATA_FILE, 'utf-8');
      return JSON.parse(raw);
    }
  } catch (err) {
    console.error('读取数据文件失败:', err.message);
  }
  return [];
}

// 保存数据到文件
function saveData(data) {
  try {
    fs.writeFileSync(DATA_FILE, JSON.stringify(data, null, 2), 'utf-8');
  } catch (err) {
    console.error('保存数据文件失败:', err.message);
  }
}

// 内存中的食物清单数据 [{id, name, quantity, updatedBy, updatedAt}]
let foodList = loadData();

// 静态文件服务
app.use(express.static(path.join(__dirname, 'public')));

// API: 获取清单（HTTP 备用）
app.get('/api/list', (req, res) => {
  res.json({ success: true, data: foodList });
});

io.on('connection', (socket) => {
  console.log(`[连接] 设备已连接: ${socket.id}，当前在线设备数: ${io.engine.clientsCount}`);

  // 新设备连接时，发送当前完整清单
  socket.emit('fullList', foodList);

  // 广播在线人数
  io.emit('onlineCount', io.engine.clientsCount);

  // 添加食物
  socket.on('addFood', (food) => {
    const newFood = {
      id: Date.now().toString(36) + Math.random().toString(36).slice(2, 7),
      name: food.name.trim(),
      quantity: parseInt(food.quantity) || 1,
      updatedBy: socket.id.slice(0, 6),
      updatedAt: new Date().toISOString()
    };

    // 检查是否已存在同名食物
    const existing = foodList.find(f => f.name === newFood.name);
    if (existing) {
      existing.quantity += newFood.quantity;
      existing.updatedBy = newFood.updatedBy;
      existing.updatedAt = newFood.updatedAt;
      io.emit('foodUpdated', existing);
    } else {
      foodList.push(newFood);
      io.emit('foodAdded', newFood);
    }
    saveData(foodList);
  });

  // 更新食物数量
  socket.on('updateQuantity', ({ id, quantity, delta }) => {
    const food = foodList.find(f => f.id === id);
    if (!food) return;

    if (delta !== undefined) {
      food.quantity += delta;
    } else {
      food.quantity = parseInt(quantity);
    }

    if (food.quantity <= 0) {
      // 数量为0时自动删除
      foodList = foodList.filter(f => f.id !== id);
      io.emit('foodDeleted', { id });
    } else {
      food.updatedBy = socket.id.slice(0, 6);
      food.updatedAt = new Date().toISOString();
      io.emit('foodUpdated', food);
    }
    saveData(foodList);
  });

  // 编辑食物名称
  socket.on('editName', ({ id, name }) => {
    const food = foodList.find(f => f.id === id);
    if (!food) return;
    food.name = name.trim();
    food.updatedBy = socket.id.slice(0, 6);
    food.updatedAt = new Date().toISOString();
    io.emit('foodUpdated', food);
    saveData(foodList);
  });

  // 删除食物
  socket.on('deleteFood', ({ id }) => {
    foodList = foodList.filter(f => f.id !== id);
    io.emit('foodDeleted', { id });
    saveData(foodList);
  });

  // 清空清单
  socket.on('clearList', () => {
    foodList = [];
    io.emit('listCleared');
    saveData(foodList);
  });

  // 断开连接
  socket.on('disconnect', () => {
    console.log(`[断开] 设备已断开: ${socket.id}，当前在线设备数: ${io.engine.clientsCount}`);
    io.emit('onlineCount', io.engine.clientsCount);
  });
});

const PORT = process.env.PORT || 3000;
server.listen(PORT, '0.0.0.0', () => {
  console.log(`
╔══════════════════════════════════════════╗
║     🍎 家庭食物清单共享工具已启动      ║
║                                          ║
║  本地访问:  http://localhost:${PORT}        ║
║  局域网访问: 使用下方IP地址              ║
╚══════════════════════════════════════════╝
  `);

  // 打印本机IP，方便手机扫码访问
  const os = require('os');
  const interfaces = os.networkInterfaces();
  console.log('📱 其他设备请通过以下地址访问：');
  Object.keys(interfaces).forEach((name) => {
    interfaces[name].forEach((iface) => {
      if (iface.family === 'IPv4' && !iface.internal) {
        console.log(`   → http://${iface.address}:${PORT}`);
      }
    });
  });
  console.log('');
  console.log('💡 同一家庭的所有设备访问同一地址即可实时共享食物清单');
  console.log('');
});
