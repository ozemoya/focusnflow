#!/usr/bin/env node
'use strict';

// This launcher deliberately has no project, deploy, billing or credential option.
const {spawn, spawnSync} = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');
const net = require('node:net');
const {createHash} = require('node:crypto');
const root = path.resolve(__dirname, '..');
const project = 'demo-focusnflow';
const state = path.join(root, 'preview-qa', 'local-demo-state');
const firebase = path.join(root, 'security/node_modules/firebase-tools/lib/bin/firebase.js');
const apk = path.join(root, 'build/local-demo/FocusNFlow_Local_Demo.apk');
const env = {...process.env, GCLOUD_PROJECT: project,
  FIRESTORE_EMULATOR_HOST: '127.0.0.1:8185',
  FIREBASE_AUTH_EMULATOR_HOST: '127.0.0.1:9099',
  FIREBASE_STORAGE_EMULATOR_HOST: '127.0.0.1:9199', FUNCTIONS_EMULATOR: 'true'};
delete env.GOOGLE_APPLICATION_CREDENTIALS;

function run(command, args, options = {}) {
  const result = spawnSync(command, args, {cwd: root, env, stdio: 'inherit', ...options});
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error(`Command exited with ${result.status ?? result.signal}.`);
}
function node(file) { run(process.execPath, [path.join(root, file)]); }
function busy(port) {
  return new Promise(resolve => {
    const socket = net.connect({host: '127.0.0.1', port});
    socket.once('connect', () => { socket.destroy(); resolve(true); });
    socket.once('error', () => resolve(false));
  });
}
async function ready() {
  const response = await fetch(`http://127.0.0.1:5001/${project}/us-east1/studyCommand`, {
    method: 'POST', headers: {'Content-Type': 'application/json'},
    body: JSON.stringify({data: {}}), signal: AbortSignal.timeout(30000),
  });
  if ((await response.json()).error?.status !== 'UNAUTHENTICATED') {
    throw new Error('The local command endpoint must reject anonymous requests.');
  }
}
async function main() {
  const action = process.argv[2];
  if (!['start', 'start-connected', 'seed', 'verify', 'build', 'build-connected', 'install', 'install-connected'].includes(action)) {
    if (action !== undefined && action !== '--help' && action !== '-h') {
      console.error(`Unknown local demo command: ${JSON.stringify(action)}`);
      process.exitCode = 1;
    }
    console.log('Usage: node scripts/local-demo.cjs start|seed|verify|build|install [emulator-ID]');
    console.log('Recording variant: start-connected, build-connected, install-connected. Free live services require an owner CLI session.');
    console.log('Local demo only. Start keeps services running; Ctrl+C exports private demo state.');
    console.log('Build creates a separate named APK; install updates the same Android package without clearing data.');
    return;
  }
  if (action === 'build' || action === 'build-connected') {
    const flutter = process.platform === 'win32' ? 'flutter.bat' : 'flutter';
    // Let Flutter regenerate release-only native plugins after integration tests.
    run(flutter, ['build', 'apk', '--release',
      '--dart-define=USE_FIREBASE_EMULATORS=true',
      ...(action === 'build-connected' ? ['--dart-define=CONNECT_FREE_FIREBASE_SERVICES=true'] : [])], {shell: process.platform === 'win32'});
    fs.mkdirSync(path.dirname(apk), {recursive: true});
    const output = action === 'build-connected' ? apk.replace('Local_Demo', 'Connected_Demo') : apk;
    fs.copyFileSync(path.join(root, 'build/app/outputs/flutter-apk/app-release.apk'), output);
    const sha256 = createHash('sha256').update(fs.readFileSync(output)).digest('hex');
    fs.writeFileSync(`${output}.sha256`, `${sha256}  ${path.basename(output)}\n`);
    console.log(`LOCAL DEMO APK: ${output}\nSHA-256: ${sha256}`);
    return;
  }
  if (action === 'install' || action === 'install-connected') {
    const device = process.argv[3];
    if (!/^emulator-\d+$/.test(device ?? '')) throw new Error('Specify one Android emulator, e.g. emulator-5556.');
    const input = action === 'install-connected' ? apk.replace('Local_Demo', 'Connected_Demo') : apk;
    if (!fs.existsSync(input)) {
      const buildAction = action === 'install-connected' ? 'build-connected' : 'build';
      throw new Error(`APK not found at ${path.relative(root, input)}. Run node scripts/local-demo.cjs ${buildAction} first.`);
    }
    const sdk = process.env.ANDROID_HOME ?? process.env.ANDROID_SDK_ROOT ??
      path.join(process.env.LOCALAPPDATA ?? '', 'Android/Sdk');
    const adb = path.join(sdk, 'platform-tools', process.platform === 'win32' ? 'adb.exe' : 'adb');
    run(adb, ['-s', device, 'install', '-r', input]);
    run(adb, ['-s', device, 'shell', 'am', 'start', '-n', 'com.example.focusnflow/.MainActivity']);
    return;
  }
  if (!fs.existsSync(firebase)) throw new Error('Install pinned dependencies: npm ci --prefix security and npm ci --prefix functions.');
  if (action === 'seed' || action === 'verify') {
    await ready();
    node(action === 'seed' ? 'security/seed-emulator.cjs' : 'security/workspace-smoke.mjs');
    return;
  }
  for (const port of [4400, 4500, 5001, 8185, 9099, 9199]) {
    if (await busy(port)) throw new Error(`Port ${port} is already in use. Stop the existing local service before starting a new demo.`);
  }
  fs.mkdirSync(path.dirname(state), {recursive: true});
  const args = [firebase, 'emulators:start', '--config', 'firebase.json', '--project', project,
    '--only', 'auth,firestore,functions,storage', '--export-on-exit', state];
  if (fs.existsSync(path.join(state, 'firebase-export-metadata.json'))) args.push('--import', state);
  console.log('Starting LOCAL Firebase services. No cloud deployment or billing change is made.');
  const child = spawn(process.execPath, args, {cwd: root, env, stdio: 'inherit'});
  let exited = false;
  child.once('error', error => { console.error(error.message); process.exitCode = 1; });
  child.once('exit', code => { exited = true; process.exitCode = code ?? 1; });
  // Firebase receives the console Ctrl+C too; leave it time to export its state.
  process.on('SIGINT', () => {});
  let healthy = false;
  for (let attempt = 0; attempt < 90 && !exited; attempt++) {
    try { await ready(); healthy = true; break; } catch (_) {
      await new Promise(resolve => setTimeout(resolve, 1000));
    }
  }
  if (!healthy) { child.kill('SIGINT'); throw new Error('Local services did not become ready; inspect the emulator output.'); }
  node('security/seed-emulator.cjs');
  if (action === 'start-connected') {
    spawn(process.execPath, [path.join(root, 'scripts/local-push-bridge.cjs')],
      {cwd: root, env: {...env, CONNECT_FREE_FIREBASE_SERVICES: 'yes'}, stdio: 'inherit'});
  }
  console.log('\nLOCAL DEMO READY. Use fictional email accounts only.');
  console.log(`In a second terminal: node scripts/local-demo.cjs ${action === 'start-connected' ? 'build-connected' : 'build'}`);
  console.log(`Then: node scripts/local-demo.cjs ${action === 'start-connected' ? 'install-connected' : 'install'} emulator-5556`);
  console.log('Checks: node scripts/local-demo.cjs verify');
  console.log('Keep this terminal open while demonstrating. Ctrl+C saves local emulator state.');
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
