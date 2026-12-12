/* Локальный сервер для теста «Клик Мастер» на телефоне.
   Запуск: start-server.cmd (Windows) или node server.js
   Порт: 8124, доступен всем устройствам в локальной сети. */
'use strict';

const http = require('http');
const fs = require('fs');
const path = require('path');
const os = require('os');

const ROOT = __dirname;
const PORT = 8124;
const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.json': 'application/json; charset=utf-8'
};

const server = http.createServer((req, res) => {
  let urlPath;
  try {
    urlPath = decodeURIComponent((req.url || '/').split('?')[0]);
  } catch (e) {
    res.writeHead(400); res.end('Bad request'); return;
  }

  let filePath = path.join(ROOT, urlPath);
  if (!filePath.startsWith(ROOT)) { res.writeHead(403); res.end('Forbidden'); return; }

  try {
    if (fs.statSync(filePath).isDirectory()) filePath = path.join(filePath, 'index.html');
  } catch (e) {
    res.writeHead(404); res.end('404 Not found'); return;
  }

  fs.readFile(filePath, (err, data) => {
    if (err) { res.writeHead(404); res.end('404 Not found'); return; }
    res.writeHead(200, {
      'Content-Type': MIME[path.extname(filePath).toLowerCase()] || 'application/octet-stream',
      'Cache-Control': 'no-store'
    });
    res.end(data);
  });
});

server.on('error', (err) => {
  if (err.code === 'EADDRINUSE') {
    console.log('Порт ' + PORT + ' уже занят.');
    console.log('Скорее всего, сервер уже запущен — просто откройте ссылку в браузере.');
    console.log('Если это не так, закройте другой процесс на порту ' + PORT + '.');
  } else {
    console.log('Ошибка сервера: ' + err.message);
  }
  process.exit(1);
});

server.listen(PORT, '0.0.0.0', () => {
  const ips = [];
  const nets = os.networkInterfaces();
  for (const name of Object.keys(nets)) {
    for (const net of nets[name] || []) {
      if (net.family === 'IPv4' && !net.internal) ips.push(net.address);
    }
  }

  console.log('');
  console.log('==============================================');
  console.log('  КЛИК МАСТЕР — локальный сервер запущен');
  console.log('==============================================');
  console.log('  На компьютере:');
  console.log('    http://127.0.0.1:' + PORT + '/index.html');
  if (ips.length) {
    console.log('');
    console.log('  На телефоне (та же Wi-Fi сеть):');
    ips.forEach((ip) => console.log('    http://' + ip + ':' + PORT + '/index.html'));
  } else {
    console.log('  LAN-адрес не найден — проверьте подключение к сети.');
  }
  console.log('');
  console.log('  Остановить сервер: Ctrl+C');
  console.log('==============================================');
  console.log('');
});
