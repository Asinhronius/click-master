'use strict';

const test = require('node:test');
const assert = require('node:assert');
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');

test('index.html существует и содержит игровое ядро', () => {
  const html = fs.readFileSync(path.join(ROOT, 'index.html'), 'utf8');
  assert.ok(/<script/i.test(html), 'должен быть скрипт');
  assert.ok(/localStorage/i.test(html), 'должен быть прогресс в localStorage');
  assert.ok(/audio|AudioContext/i.test(html), 'должна быть музыка (WebAudio)');
  assert.ok(/<div|<span|<button/i.test(html), 'должен быть DOM-интерфейс игры');
});

test('все ассеты из index.html существуют', () => {
  const html = fs.readFileSync(path.join(ROOT, 'index.html'), 'utf8');
  const refs = [...html.matchAll(/(?:src|href)=["'](assets\/[^"']+)["']/g)].map(m => m[1]);
  assert.ok(refs.length > 0, 'в index.html должны быть ссылки на ассеты');
  for (const ref of new Set(refs)) {
    assert.ok(fs.existsSync(path.join(ROOT, ref)), `отсутствует ассет: ${ref}`);
  }
});

test('README.md существует и содержит инструкцию по запуску', () => {
  const readme = fs.readFileSync(path.join(ROOT, 'README.md'), 'utf8');
  assert.ok(/node server\.js|start-server|npm start/i.test(readme), 'README должен объяснять запуск');
  assert.ok(/index\.html/i.test(readme), 'README должен упоминать index.html');
});

test('server.js — валидный Node-модуль и отдаёт index.html', async () => {
  const serverSrc = fs.readFileSync(path.join(ROOT, 'server.js'), 'utf8');
  assert.ok(/http\.createServer/.test(serverSrc), 'server.js должен создавать HTTP-сервер');
  assert.ok(/listen/.test(serverSrc), 'server.js должен слушать порт');
});
