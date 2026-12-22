'use strict';
const fs = require('fs');
const { execFileSync } = require('child_process');
for (const file of ['www/index.html', 'www/style.css', 'www/game.js']) {
  if (!fs.existsSync(file) || fs.statSync(file).size < 100) throw new Error('Missing or empty app file: ' + file);
}
execFileSync(process.execPath, ['--check', 'www/game.js'], { stdio: 'inherit' });
const game = fs.readFileSync('www/game.js', 'utf8');
const required = ['class DungeonGame', 'spawnBoss()', 'chooseRelic()', 'makeRoom()', 'drawEnemy(', 'requestAnimationFrame', 'enemyShots', 'this.traps'];
for (const feature of required) if (!game.includes(feature)) throw new Error('Missing gameplay feature: ' + feature);
const html = fs.readFileSync('www/index.html', 'utf8');
for (const id of ['game', 'joy', 'attack', 'dodge', 'begin', 'enter']) if (!html.includes('id="' + id + '"')) throw new Error('Missing UI control: ' + id);
console.log('Tearwell source validation passed: syntax, core game systems, and touch controls.');
