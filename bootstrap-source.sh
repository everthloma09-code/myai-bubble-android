#!/usr/bin/env bash
set -euo pipefail
# Reconstruct reviewed source. No credentials.
mkdir -p "$(dirname BUILD_ANDROID.ps1)"
cat > BUILD_ANDROID.ps1 <<'MYAI_SOURCE_EOF'
# Optional Windows personal APK build after Android Studio/SDK Platform 35 are installed.
# This script downloads the official Gradle distribution only if needed and checks its published SHA-256.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$Sdk = $env:ANDROID_HOME
if (-not $Sdk) { $Sdk = Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
if (-not (Test-Path (Join-Path $Sdk 'platforms\android-35\android.jar'))) {
    throw 'Install Android Studio and SDK Platform 35 first. Set ANDROID_HOME to the SDK directory.'
}
$env:ANDROID_HOME = $Sdk
if (-not $env:JAVA_HOME) {
    $Jbr = Join-Path $env:ProgramFiles 'Android\Android Studio\jbr'
    if (Test-Path (Join-Path $Jbr 'bin\java.exe')) { $env:JAVA_HOME = $Jbr }
}
if (-not $env:JAVA_HOME -or -not (Test-Path (Join-Path $env:JAVA_HOME 'bin\java.exe'))) {
    throw 'Set JAVA_HOME to a compatible JDK (17 recommended) or Android Studio JBR.'
}
$env:Path = (Join-Path $env:JAVA_HOME 'bin') + ';' + $env:Path
$Cache = Join-Path $env:LOCALAPPDATA 'MyAI\Gradle'
New-Item -ItemType Directory -Force -Path $Cache | Out-Null
$Gradle = Join-Path $Cache 'gradle-8.9\bin\gradle.bat'
if (-not (Test-Path $Gradle)) {
    $Zip = Join-Path $Cache 'gradle-8.9-bin.zip'
    $Url = 'https://services.gradle.org/distributions/gradle-8.9-bin.zip'
    Write-Host 'Downloading Gradle 8.9 from the official distribution service...'
    Invoke-WebRequest -Uri $Url -OutFile $Zip
    $Expected = (Invoke-RestMethod -Uri ($Url + '.sha256')).ToString().Trim().ToLowerInvariant()
    $Actual = (Get-FileHash -Algorithm SHA256 -Path $Zip).Hash.ToLowerInvariant()
    if ($Expected -notmatch '^[0-9a-f]{64}$' -or $Expected -ne $Actual) {
        Remove-Item $Zip -Force
        throw 'Gradle SHA-256 verification failed. No build was performed.'
    }
    Expand-Archive -Path $Zip -DestinationPath $Cache -Force
}
& $Gradle --no-daemon assembleDebug
if ($LASTEXITCODE -ne 0) { throw 'Gradle build did not succeed. Review the error output.' }
$APK = Join-Path $PSScriptRoot 'app\build\outputs\apk\debug\app-debug.apk'
if (-not (Test-Path $APK)) { throw 'APK not found after build.' }
Write-Host ('APK created: ' + $APK)
Get-FileHash -Algorithm SHA256 -Path $APK
MYAI_SOURCE_EOF
mkdir -p "$(dirname README.md)"
cat > README.md <<'MYAI_SOURCE_EOF'
# MyAI 0.14.0 abstract graphite orb
An original text-free charcoal orb with a thin graphite metallic rim, subtle luminous orbital ring and a muted sage core. No monogram or visible lettering. Retains credential persistence, compact chat layout, application ID and signing certificate. Real-device testing remains pending.
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/build.gradle)"
cat > app/build.gradle <<'MYAI_SOURCE_EOF'
plugins { id 'com.android.application' }
android {
    namespace 'com.everth.aibubble'
    compileSdk 35
    defaultConfig {
        applicationId 'com.everth.myai'
        minSdk 26
        targetSdk 35
        versionCode 17
        versionName '0.17.0'
    }
    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }
}
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/AndroidManifest.xml)"
cat > app/src/main/AndroidManifest.xml <<'MYAI_SOURCE_EOF'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <uses-permission android:name="android.permission.INTERNET"/>
  <uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES"/>
  <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW"/>
  <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
  <uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE"/>
  <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
  <application android:allowBackup="false" android:usesCleartextTraffic="false" android:hardwareAccelerated="true" android:label="MyAI" android:icon="@drawable/orb" android:theme="@style/AppTheme">
    <activity android:name=".MainActivity" android:exported="true">
      <intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter>
    </activity>
    <activity android:name=".PhotoStudioActivity" android:exported="false" android:configChanges="orientation|screenSize|keyboardHidden" />
    <provider android:name=".UpdateFileProvider" android:authorities="${applicationId}.updates" android:exported="false" android:grantUriPermissions="true"/>
    <service android:name=".BubbleService" android:exported="false" android:foregroundServiceType="specialUse">
      <property android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE" android:value="User enabled draggable floating assistant launcher"/>
    </service>
  </application>
</manifest>
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/assets/overlay-charcoal.css)"
cat > app/src/main/assets/overlay-charcoal.css <<'MYAI_SOURCE_EOF'
/* MyAI charcoal: warm graphite, soft white, muted sage accents. */
:root:not([data-theme="light"]){
 color-scheme:dark;background:#202224;color:#e8e9e7;
 --line:#3b3f41;--panel:#292c2e;--accent:#b7d5c6;
}
:root:not([data-theme="light"]) .app{background:radial-gradient(ellipse at 50% 18%,#292d30 0,transparent 55%)}
:root:not([data-theme="light"]) button{background:#303436;border-color:var(--line);color:#e8e9e7}
:root:not([data-theme="light"]) .iconbtn,:root:not([data-theme="light"]) .minor{background:transparent}
:root:not([data-theme="light"]) :is(.brand small,.status,footer small,.msg-label,.profile-choice small,.connector-status small){color:#b6bdbb}
:root:not([data-theme="light"]) :is(p,.skill-card small,.result-row small,.privacy-note){color:#bfc5c3}
:root:not([data-theme="light"]) .orb{background:radial-gradient(circle at 33% 28%,#e6f1e9,#b1c8be 26%,#678c81 53%,#354844 85%);box-shadow:0 0 38px #a1cbba30,inset 0 0 9px #d3e7dd80}
:root:not([data-theme="light"]) .orb i{border-color:#e2ede488}
:root:not([data-theme="light"]) .dot{background:#9ec9ae}
:root:not([data-theme="light"]) .dot.off{background:#dfbd91}
:root:not([data-theme="light"]) :is(.suggestions button,.workspace-nav button,.skill-card,.profile-choice,.result-row){background:#2b2f31;color:#e5e8e5}
:root:not([data-theme="light"]) .workspace-nav span,
:root:not([data-theme="light"]) :is(a,.sources a){color:#b7d5c6}
:root:not([data-theme="light"]) .msg-content{background:#2b2e30;color:#e8e9e7;border:1px solid #383d3f}
:root:not([data-theme="light"]) .user .msg-content{background:#394a45;color:#f0f3f0;border-color:#52675e}
:root:not([data-theme="light"]) .actions button{color:#b6bdbb;background:transparent}
:root:not([data-theme="light"]) .modes button{background:#292d2f;color:#d2d6d3}
:root:not([data-theme="light"]) :is(.modes .active,.primary,#send,.connector-tabs .selected){background:#b7d5c6;color:#23342c;border-color:#b7d5c6}
:root:not([data-theme="light"]) #form{background:#2a2e30;border-color:#4b5351}
:root:not([data-theme="light"]) #bubble{background:#35423d;border-color:#90ac9e;box-shadow:0 5px 18px #12141488}
:root:not([data-theme="light"]) dialog{background:#292c2e;border-color:#4c5351;color:#e8e9e7;box-shadow:0 12px 50px #11141488}
:root:not([data-theme="light"]) dialog::backdrop{background:#17191bba}
:root:not([data-theme="light"]) label{color:#d6dad7}
:root:not([data-theme="light"]) :is(input:not([type=checkbox]),select,#quickText,.settings-body textarea,#itemContent,#privateOutput,#backupText){background:#232628;border-color:#4d5552;color:#e8e9e7}
:root:not([data-theme="light"]) :is(input[type=checkbox],progress){accent-color:#b7d5c6}
:root:not([data-theme="light"]) :is(.danger,.remove-skill){color:#efb5b7}
:root:not([data-theme="light"]) :is(#local-status,#skillStatus,#docStatus,#workspaceStatus){color:#b7d5c6}
:root:not([data-theme="light"]) .profile-choice.selected{border-color:#a9c7b9;box-shadow:inset 0 0 0 1px #a9c7b9}
:root:not([data-theme="light"]) .install-button{background:#344740;color:#e9f2ec;border-color:#78998b}
:root:not([data-theme="light"]) :is(button,a,input,textarea,select):focus-visible{outline:2px solid #b7d5c6;outline-offset:3px}
#backupText{width:100%;margin-top:6px;border:1px solid var(--line);border-radius:12px;min-height:120px}
@media (max-height:440px){.welcome{margin-top:12px}.orb{height:54px;width:54px;margin-bottom:12px}.suggestions{margin-top:12px}.suggestions button{min-height:40px}header{padding-block:5px}}

/* Optional deeper dark theme, kept separate from the comfortable charcoal default. */
:root[data-theme="black"]{color-scheme:dark;background:#101112;color:#e5e8e7;--line:#303233;--panel:#1a1c1d;--accent:#b7d5c6}
:root[data-theme="black"] .app{background:#101112}
:root[data-theme="black"] :is(dialog,.msg-content,#form,.suggestions button,.workspace-nav button,.skill-card,.profile-choice,.result-row){background:#1b1d1e;border-color:#343738;color:#e5e8e7}
:root[data-theme="black"] .user .msg-content{background:#293c35;color:#edf2ed;border-color:#40564b}
:root[data-theme="black"] :is(input:not([type=checkbox]),select,.settings-body textarea,#quickText,#itemContent,#privateOutput,#backupText){background:#141617;color:#e5e8e7;border-color:#363a39}
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/assets/overlay-credentials.js)"
cat > app/src/main/assets/overlay-credentials.js <<'MYAI_SOURCE_EOF'
(function () {
  "use strict";
  const keyInput=document.getElementById("key"), remember=document.getElementById("remember"),
    save=document.getElementById("save"), settings=document.getElementById("settings"),
    clear=document.getElementById("clear"), dialog=document.getElementById("prefs");
  if (!keyInput || !remember || !save || !settings || !clear || !dialog ||
      typeof save.onclick!=="function" || typeof settings.onclick!=="function") return false;
  if (document.getElementById("myai-vault-status")) return false;
  const originalSave=save.onclick, originalSettings=settings.onclick, originalClear=clear.onclick;
  const label=remember.closest("label");
  if(label) {
    for(const n of [...label.childNodes]) if(n.nodeType===Node.TEXT_NODE) n.textContent="";
    label.append(" Remember key securely on this phone");
  }
  const status=document.createElement("small");
  status.id="myai-vault-status";status.setAttribute("role","status");
  status.textContent="Connecting secure Android storage…";
  (label||keyInput).after(status);
  let port, serial=0, ready=false, saved=false, busy=false;
  keyInput.readOnly=true;save.disabled=true;
  const nonce="__MYAI_CHANNEL_NONCE__";
  const pending=new Map();
  function call(action,key) {
    return new Promise((resolve,reject)=>{
      if(!port){reject(Error("Secure storage unavailable"));return;}
      const id=String(++serial);
      const timer=setTimeout(()=>{pending.delete(id);reject(Error("Secure storage timed out"));},5000);
      pending.set(id,{resolve,reject,timer});
      try{port.postMessage(JSON.stringify({action,id,key}));}
      catch(e){clearTimeout(timer);pending.delete(id);reject(e);}
    });
  }
  function removeLegacy(){try{localStorage.removeItem("everthKey");}catch(e){}}
  function updateStatus(){
    status.textContent=saved?"API key saved securely on this phone.":"Enter your API key once, then save it.";
  }
  function applyKey(value) {
    // The hosted app uses module-scoped state. Its own Settings and Save handlers
    // apply the key in memory without writing it to browser localStorage.
    const wasOpen=dialog.open;
    if(!wasOpen) originalSettings.call(settings);
    keyInput.value=value;
    remember.checked=false;
    originalSave.call(save);
    removeLegacy();
    if(wasOpen) originalSettings.call(settings);
    remember.checked=true;
  }
  settings.onclick=function(e){
    const result=originalSettings.call(this,e);
    remember.checked=true;
    if(ready)updateStatus();
    return result;
  };
  save.onclick=async function(e){
    e?.preventDefault();
    if(busy)return;
    if(!ready){status.textContent="Secure storage is still connecting. Try again shortly.";return;}
    busy=true;save.disabled=true;
    const value=keyInput.value.trim(), keep=remember.checked;
    try{
      await call(keep&&value?"save":"forget",keep?value:"");
      saved=Boolean(keep&&value);
      remember.checked=false;
      originalSave.call(save);
      removeLegacy();
      remember.checked=keep;
      updateStatus();
    }catch(error){status.textContent="Could not save the key securely. Please try again. Your previous saved key has not been intentionally removed.";}
    finally{busy=false;save.disabled=false;}
  };
  clear.onclick=function(e){
    let confirmed=false;
    const prior=window.confirm;
    window.confirm=function(message){confirmed=prior.call(window,message);return confirmed;};
    try{originalClear.call(this,e);}finally{window.confirm=prior;}
    if(confirmed)call("forget").then(()=>{saved=false;removeLegacy();updateStatus();}).catch(()=>{status.textContent="Unable to remove the secure key. Save an empty key to retry.";});
  };
  const onChannel=async function(event){
    // Native postWebMessage does not guarantee a JavaScript sender origin. The
    // fresh nonce is injected only into the trusted main frame by Android.
    if(event.data!==("MyAI credential channel v1:"+nonce) || !event.ports?.length)return;
    window.removeEventListener("message",onChannel);
    port=event.ports[0];
    port.onmessage=function(e){
      try{
        const value=JSON.parse(e.data), request=pending.get(value.id);
        if(!request)return;
        pending.delete(value.id);clearTimeout(request.timer);
        if(value.ok)request.resolve(value);else request.reject(Error("Secure storage failed"));
      }catch(error){}
    };
    try {
      const loaded=await call("load");
      let value=loaded.key||"";
      // Migrate an existing remembered browser key once; remove only after encryption succeeds.
      if(!value){
        let legacy="";
        try{legacy=JSON.parse(localStorage.getItem("everthKey")||'""')||"";}catch(e){}
        if(typeof legacy==="string"&&legacy.trim()){value=legacy.trim();await call("save",value);}
      }
      saved=Boolean(value);
      if(value)applyKey(value);
      ready=true;updateStatus();
    }catch(error){
      // Allow explicit re-save to recover from a damaged or invalidated device vault.
      ready=true;status.textContent="Secure key could not be restored. Enter your key and save it again.";
    }finally{keyInput.readOnly=false;save.disabled=false;}
  };
  window.addEventListener("message",onChannel);
  setTimeout(()=>{if(!port){status.textContent="Secure key storage did not connect. Refresh the floating window to retry.";keyInput.readOnly=false;}},7000);
  return true;
})();
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/assets/overlay-layout.js)"
cat > app/src/main/assets/overlay-layout.js <<'MYAI_SOURCE_EOF'
(function () {
  'use strict';
  if (document.getElementById('myai-compact-style')) return;
  const app = document.querySelector('.app');
  const prefs = document.getElementById('prefs');
  const body = prefs && prefs.querySelector('.settings-body');
  const nav = app && app.querySelector('.workspace-nav');
  const modes = app && app.querySelector('.modes');
  const status = app && app.querySelector('.status');
  const team = document.getElementById('team');
  const fresh = document.getElementById('new');
  const settings = document.getElementById('settings');
  if (!app || !body || !nav || !modes || !status || !team || !fresh || !settings ||
      !document.getElementById('chat') || !document.getElementById('form')) return;
  // Move the original controls, retaining their existing handlers and selected modes.
  const section = document.createElement('section');
  section.id = 'myai-compact-menu';
  const heading = (name) => {
    const h = document.createElement('h3');
    h.textContent = name;
    section.appendChild(h);
  };
  heading('Conversation');
  section.appendChild(status);
  const buttons = document.createElement('div');
  buttons.className = 'myai-settings-grid';
  buttons.append(team, fresh);
  section.appendChild(buttons);
  heading('Answer mode');
  section.appendChild(modes);
  heading('Tools');
  section.appendChild(nav);
  for (const b of [team, fresh, ...nav.querySelectorAll('button')]) {
    b.addEventListener('click', () => { if (prefs.open) prefs.close(); }, true);
  }
  body.prepend(section);
  const style = document.createElement('style');
  style.id = 'myai-compact-style';
  style.textContent = `
    html,body{height:100%;min-height:0;overflow:hidden}
    #bubble,#installApp,#footer-note,.app>header{display:none!important}
    .app{height:100dvh!important;min-height:0;max-width:none!important;padding:0 8px!important;display:flex;flex-direction:column}
    .app #chat{flex:1 1 0%;min-height:0;overflow-y:auto;padding:8px 0 12px!important;overscroll-behavior:contain}
    .app>footer{flex:0 0 auto;padding:4px 0!important}
    #form{padding:5px!important;gap:5px!important;align-items:flex-end;border-radius:18px}
    #form:focus-within{border-color:var(--accent)}
    #form #prompt{display:block;min-width:0;min-height:42px;max-height:none!important;resize:none;overflow-y:auto;box-sizing:border-box;padding:10px 8px;font-size:16px;line-height:1.45}
    #form #mic{flex-shrink:0;margin-bottom:0}
    #form #send{flex-shrink:0;margin-bottom:0}
    #chat{overflow-anchor:none;scroll-behavior:auto}
    #chat::after{content:"";display:block;height:var(--myai-reading-space,0px);pointer-events:none;flex:none}
    #chat .msg{margin-bottom:16px}
    #chat .msg.user .msg-content{max-width:89%;padding:11px 14px}
    #chat .msg.assistant .msg-content{max-width:100%;line-height:1.62}
    #chat .msg-content{overflow-wrap:anywhere}
    #chat .actions{flex-wrap:wrap}
    @media(max-height:340px){#form{padding:3px!important}#form #prompt{padding:6px 8px}#chat .msg{margin-bottom:10px}}
    #myai-compact-menu{display:grid;gap:8px;padding-bottom:14px;border-bottom:1px solid var(--line)}
    #myai-compact-menu h3{margin:8px 0 0}
    #myai-compact-menu .status{padding:0;min-height:24px}
    #myai-compact-menu .workspace-nav,#myai-compact-menu .modes,.myai-settings-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;padding:0;margin:0;overflow:visible}
    #myai-compact-menu button{min-height:44px;white-space:normal;padding:8px!important;font-size:14px!important;margin:0!important}
    dialog{max-height:94dvh!important;max-width:96vw!important;padding:14px!important;overflow-y:auto}
    .welcome{margin:12px auto!important}
    .welcome .orb{width:48px;height:48px;margin-bottom:8px}
    .welcome h1{font-size:23px}
    .suggestions{margin-top:10px!important}
  `;
  document.head.appendChild(style);

  // The native overlay keeps the existing app's send logic, history and AI provider.
  // It manages presentation only: compose, read, and preserve the latest exchange.
  const chat = document.getElementById('chat');
  const prompt = document.getElementById('prompt');
  const form = document.getElementById('form');
  if (!prompt || !form) return;
  let lastUserSignature = null, lastMessageCount = 0, manualReading = false;
  let manualOffset = 0, latestQuestion = null, scheduled = false, anchorPending = false;
  let priorHeight = 0;

  function resizePrompt() {
    const available = Math.max(116, app.clientHeight || window.innerHeight);
    const focused = document.activeElement === prompt;
    const max = Math.max(42, Math.min(144, Math.floor(available * 0.34)));
    const min = Math.min(max, focused ? 68 : 42);
    prompt.style.height = '0px';
    const wanted = Math.max(min, prompt.scrollHeight);
    prompt.style.height = Math.min(wanted, max) + 'px';
    prompt.style.overflowY = wanted > max ? 'auto' : 'hidden';
  }

  function positionInChat(node) {
    return node.getBoundingClientRect().top - chat.getBoundingClientRect().top + chat.scrollTop;
  }

  function updateReadingSpace() {
    if (!latestQuestion || !latestQuestion.isConnected) {
      chat.style.setProperty('--myai-reading-space', '0px');
      return;
    }
    const items = chat.querySelectorAll('.msg'), last = items[items.length - 1];
    // Leave enough room below a short exchange to keep the question at the top
    // without hiding any reply. Longer replies simply scroll normally.
    const span = last.getBoundingClientRect().bottom - latestQuestion.getBoundingClientRect().top;
    const extra = Math.max(0, Math.ceil(chat.clientHeight - span + 8));
    chat.style.setProperty('--myai-reading-space', extra + 'px');
  }

  function applyLayout() {
    scheduled = false;
    resizePrompt();
    updateReadingSpace();
    if (!latestQuestion || !latestQuestion.isConnected) return;
    const currentHeight = chat.clientHeight;
    if (anchorPending || (!manualReading && currentHeight !== priorHeight)) {
      chat.scrollTop = Math.max(0, positionInChat(latestQuestion) - 8);
    } else if (manualReading && anchorPending === false && currentHeight !== priorHeight) {
      chat.scrollTop = Math.max(0, positionInChat(latestQuestion) + manualOffset);
    }
    anchorPending = false;
    priorHeight = currentHeight;
  }
  function schedule() {
    if (!scheduled) { scheduled = true; requestAnimationFrame(applyLayout); }
  }
  function markReading() {
    // A physical scrolling gesture means the user controls the reading position.
    manualReading = true;
    if (latestQuestion?.isConnected) manualOffset = chat.scrollTop - positionInChat(latestQuestion);
  }
  chat.addEventListener('touchmove', markReading, {passive:true});
  chat.addEventListener('wheel', markReading, {passive:true});
  chat.addEventListener('pointerdown', markReading, {passive:true});
  chat.addEventListener('scroll', () => {
    if (manualReading && latestQuestion?.isConnected && !anchorPending)
      manualOffset = chat.scrollTop - positionInChat(latestQuestion);
  }, {passive:true});

  function readMessages(initial = false) {
    const all = [...chat.querySelectorAll('.msg')];
    const index = all.findLastIndex ? all.findLastIndex(m => m.classList.contains('user')) :
      all.map(m => m.classList.contains('user')).lastIndexOf(true);
    const next = index < 0 ? null : all[index];
    const signature = next ? index + ':' + (next.querySelector('.msg-content')?.textContent || next.textContent) : null;
    const newQuestion = signature !== lastUserSignature;
    latestQuestion = next;
    if (newQuestion || initial) {
      manualReading = false; manualOffset = 0; anchorPending = !!next;
      // Collapse the composer only after a genuine user message was appended.
      // Do not change focus just because history was restored on page load.
      if (!initial && next && all.length > lastMessageCount) prompt.blur();
    } else if (all.length !== lastMessageCount && next) {
      // The hosted app rebuilds the message DOM and scrolls to the bottom.
      // Reapply the reading position after the new reply is rendered.
      updateReadingSpace();
      if (manualReading) chat.scrollTop = Math.max(0, positionInChat(next) + manualOffset);
      else anchorPending = true;
    }
    lastUserSignature = signature;
    lastMessageCount = all.length;
    resizePrompt();
    updateReadingSpace();
    if (anchorPending && next) chat.scrollTop = Math.max(0, positionInChat(next) - 8);
    schedule();
  }
  prompt.addEventListener('input', schedule);
  prompt.addEventListener('focus', schedule);
  prompt.addEventListener('blur', schedule);
  form.addEventListener('submit', schedule);
  // Mutations are batched after the app has finished rebuilding the message list.
  new MutationObserver(() => readMessages()).observe(chat, {childList:true});
  if (typeof ResizeObserver !== 'undefined') {
    const observer = new ResizeObserver(() => {
      if (chat.clientHeight !== priorHeight) schedule();
    });
    observer.observe(chat);
  }
  window.addEventListener('resize', schedule, {passive:true});
  if (window.visualViewport) window.visualViewport.addEventListener('resize', schedule, {passive:true});
  readMessages(true);
})();
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/java/com/everth/aibubble/BubbleService.java)"
cat > app/src/main/java/com/everth/aibubble/BubbleService.java <<'MYAI_SOURCE_EOF'
package com.everth.aibubble;

import android.app.*;
import android.content.*;
import android.content.res.Configuration;
import android.graphics.PixelFormat;
import android.os.IBinder;
import android.os.Build;
import android.provider.Settings;
import android.view.*;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.FrameLayout;
import android.widget.TextView;
import android.widget.Button;
import android.webkit.*;
import android.net.Uri;
import android.view.inputmethod.InputMethodManager;
import android.widget.Toast;

public final class BubbleService extends Service {
    static volatile boolean running=false;
    static final String CHANNEL="myai_bubble";
    private WindowManager manager;
    private ImageView bubble;
    private WindowManager.LayoutParams params;
    private FrameLayout panel;
    private WebView chat;
    private WebMessagePort credentialPort;
    private CredentialVault credentialVault;
    private int credentialPageGeneration;
    private boolean panelOpen=false;
    private int preferredX,preferredY,preferredWidth,preferredHeight,imeBottom=0;
    private TextView resizeHandle;
    private WindowManager.LayoutParams panelParams;
    private AlertDialog jsDialog;
    private final android.os.Handler updateHandler=new android.os.Handler(android.os.Looper.getMainLooper());
    private final Runnable checkForUpdate=new Runnable(){
        @Override public void run(){
            if(!running)return;
            UpdateManager.check(BubbleService.this,(release,error)->{
                if(running&&release!=null){
                    NotificationManager nm=getSystemService(NotificationManager.class);
                    nm.notify(10,notification("MyAI "+release.version+" available. Tap to update."));
                }
            });
            updateHandler.postDelayed(this,6L*60*60*1000);
        }
    };
    private final String CHAT_HOST="everth-ai-bubble.pages.dev";
    private int dp(float n){return Math.round(n*getResources().getDisplayMetrics().density);}
    @Override public IBinder onBind(Intent i){return null;}
    private SharedPreferences prefs(){return getSharedPreferences(MainActivity.PREFS,MODE_PRIVATE);}
    private int size(){return dp(Math.max(48,Math.min(96,prefs().getInt("size",MainActivity.DEFAULT_SIZE))));}
    private int[] availableSize(){
        int w,h;
        if(Build.VERSION.SDK_INT>=30){
            WindowMetrics m=manager.getCurrentWindowMetrics();
            android.graphics.Insets inset=m.getWindowInsets().getInsetsIgnoringVisibility(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout());
            w=m.getBounds().width()-inset.left-inset.right;
            h=m.getBounds().height()-inset.top-inset.bottom;
        }else{
            android.util.DisplayMetrics metrics=new android.util.DisplayMetrics();manager.getDefaultDisplay().getMetrics(metrics);
            w=metrics.widthPixels;h=metrics.heightPixels;
        }
        return new int[]{Math.max(w,dp(220)),Math.max(h,dp(220))};
    }
    private void clamp(){
        int[] bounds=availableSize();int w=bounds[0],h=bounds[1];
        params.x=Math.max(0,Math.min(Math.max(0,w-params.width),params.x));
        params.y=Math.max(0,Math.min(Math.max(0,h-params.height),params.y));
    }
    private void style(){
        if(bubble==null)return;
        bubble.setImageResource(MainActivity.bubbleDrawable(prefs()));
        params.width=params.height=size();
        params.x=prefs().getInt("x",dp(12));params.y=prefs().getInt("y",dp(220));
        bubble.setAlpha(Math.max(.4f,Math.min(1f,prefs().getInt("opacity",MainActivity.DEFAULT_OPACITY)/100f)));
        clamp();
    }
    private Notification notification(String message){
        int piFlags=PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_UPDATE_CURRENT;
        PendingIntent open=PendingIntent.getActivity(this,0,new Intent(this,MainActivity.class),piFlags);
        PendingIntent stop=PendingIntent.getService(this,1,new Intent(this,BubbleService.class).setAction("STOP"),piFlags);
        return new Notification.Builder(this,CHANNEL).setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle("MyAI bubble is active").setContentText(message)
            .setContentIntent(open).setOngoing(true).addAction(new Notification.Action.Builder((android.graphics.drawable.Icon)null,"Stop bubble",stop).build()).build();
    }
    @Override public int onStartCommand(Intent intent,int flags,int id){
        if(intent!=null&&"STOP".equals(intent.getAction())){stopSelf();return START_NOT_STICKY;}
        if(!Settings.canDrawOverlays(this)){stopSelf();return START_NOT_STICKY;}
        if(bubble!=null){
            try{style();manager.updateViewLayout(bubble,params);applyCharcoal(chat);}catch(Exception e){stopSelf();}
            return START_NOT_STICKY;
        }
        NotificationManager nm=getSystemService(NotificationManager.class);
        nm.createNotificationChannel(new NotificationChannel(CHANNEL,"MyAI floating bubble",NotificationManager.IMPORTANCE_LOW));
        Notification n=notification("Tap the bubble to chat over your apps.");
        try{
            if(Build.VERSION.SDK_INT>=34)startForeground(10,n,android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE);else startForeground(10,n);
            manager=getSystemService(WindowManager.class);
            bubble=new ImageView(this);bubble.setImageResource(R.drawable.orb);bubble.setScaleType(ImageView.ScaleType.FIT_CENTER);
            bubble.setContentDescription("Open MyAI assistant");bubble.setClickable(true);
            android.graphics.drawable.GradientDrawable circle=new android.graphics.drawable.GradientDrawable();
            circle.setShape(android.graphics.drawable.GradientDrawable.OVAL);circle.setColor(0xff22272b);
            bubble.setBackground(circle);bubble.setClipToOutline(true);bubble.setElevation(dp(8));
            params=new WindowManager.LayoutParams(size(),size(),WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,PixelFormat.TRANSLUCENT);
            params.gravity=Gravity.TOP|Gravity.LEFT;style();
            bubble.setOnTouchListener(new View.OnTouchListener(){
                int sx,sy;float tx,ty;boolean moved;
                public boolean onTouch(View view,MotionEvent event){
                    switch(event.getActionMasked()){
                        case MotionEvent.ACTION_DOWN:sx=params.x;sy=params.y;tx=event.getRawX();ty=event.getRawY();moved=false;return true;
                        case MotionEvent.ACTION_MOVE:
                            float dx=event.getRawX()-tx,dy=event.getRawY()-ty;
                            if(Math.abs(dx)+Math.abs(dy)>dp(6))moved=true;
                            if(moved){
                                params.x=sx+(int)dx;params.y=sy+(int)dy;clamp();
                                try{manager.updateViewLayout(bubble,params);}catch(Exception e){stopSelf();}
                            }return true;
                        case MotionEvent.ACTION_UP:
                            if(moved)prefs().edit().putInt("x",params.x).putInt("y",params.y).apply();else view.performClick();
                            return true;
                        case MotionEvent.ACTION_CANCEL:return true;
                    }return false;
                }
            });
            bubble.setOnClickListener(view->showChat());
            manager.addView(bubble,params);running=true;updateHandler.post(checkForUpdate);
        }catch(Exception e){Toast.makeText(this,"Android could not show the floating bubble.",Toast.LENGTH_LONG).show();stopSelf();}
        return START_NOT_STICKY;
    }
    private boolean trusted(Uri uri){
        return uri!=null&&"https".equalsIgnoreCase(uri.getScheme())&&CHAT_HOST.equalsIgnoreCase(uri.getHost())&&(uri.getPort()==-1||uri.getPort()==443)&&uri.getUserInfo()==null;
    }
    private android.graphics.drawable.GradientDrawable background(int color,int radius){
        android.graphics.drawable.GradientDrawable d=new android.graphics.drawable.GradientDrawable();
        d.setColor(color);d.setCornerRadius(dp(radius));return d;
    }
    private Button headerButton(String label,String description,Runnable action){
        Button b=new Button(this);b.setText(label);b.setContentDescription(description);
        b.setAllCaps(false);b.setTextSize(17);b.setMinWidth(dp(42));b.setMinimumWidth(dp(42));
        b.setTextColor(0xffe8e9e7);b.setBackground(background(0xff394a45,10));
        b.setPadding(dp(7),0,dp(7),0);b.setOnClickListener(v->action.run());
        LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(dp(44),dp(38));lp.setMargins(dp(5),0,0,0);b.setLayoutParams(lp);
        return b;
    }
    private String readAsset(String filename,String fallback){
        try(java.io.InputStream in=getAssets().open(filename);java.io.ByteArrayOutputStream out=new java.io.ByteArrayOutputStream()){
            byte[] buffer=new byte[4096];int length;
            while((length=in.read(buffer))!=-1)out.write(buffer,0,length);
            return out.toString("UTF-8");
        }catch(java.io.IOException e){return fallback;}
    }
    private void applyCharcoal(WebView view){
        if(view==null||view.getUrl()==null||!trusted(Uri.parse(view.getUrl())))return;
        String css=org.json.JSONObject.quote(readAsset("overlay-charcoal.css",":root{background:#202224;color:#e8e9e7}"));
        String theme=org.json.JSONObject.quote(MainActivity.THEME_KEYS[MainActivity.themeIndex(prefs())]);
        view.evaluateJavascript("(function(){var s=document.getElementById('myai-native-charcoal');"
          +"if(!s){s=document.createElement('style');s.id='myai-native-charcoal';document.head.appendChild(s);}s.textContent="+css+";"
          +"window.myaiNativeTheme="+theme+";"
          +"if(window.myaiNativeAppearanceObserver)window.myaiNativeAppearanceObserver.disconnect();"
          +"function apply(){var t=window.myaiNativeTheme,r=document.documentElement;if(r.dataset.theme!==t)r.dataset.theme=t;"
          +"var meta=document.querySelector('meta[name=theme-color]');if(meta)meta.content=t==='light'?'#f2f6fc':t==='black'?'#101112':'#202224';"
          +"var select=document.getElementById('theme');if(select){select.value=t==='light'?'light':'dark';var label=select.closest('label');if(label)label.style.display='none';"
          +"if(!document.getElementById('myai-native-appearance-note')&&label){var n=document.createElement('small');n.id='myai-native-appearance-note';n.textContent='Change chat appearance using the MyAI gear menu.';label.after(n);}}}"
          +"apply();window.myaiNativeAppearanceObserver=new MutationObserver(apply);"
          +"window.myaiNativeAppearanceObserver.observe(document.documentElement,{attributes:true,attributeFilter:['data-theme']});"
          +"var settings=document.getElementById('settings');if(settings&&!settings.dataset.nativeAppearanceBound){settings.dataset.nativeAppearanceBound='1';settings.addEventListener('click',function(){setTimeout(apply,0);});}"
          +"})()",null);
    }
    private void showSettingsMenu(){
        if(!panelOpen)return;
        try{
            int selected=MainActivity.themeIndex(prefs());
            String[] options={"Chat settings (API key, skills, team)","Soft charcoal"+(selected==0?"  ✓":""),"AMOLED black"+(selected==1?"  ✓":""),"Soft light"+(selected==2?"  ✓":"")};
            jsDialog=new AlertDialog.Builder(new android.view.ContextThemeWrapper(this,android.R.style.Theme_Material_Dialog_Alert))
                .setTitle("MyAI settings").setItems(options,(dialog,which)->{
                    if(which==0){openSettings();return;}
                    prefs().edit().putString("chat_theme",MainActivity.THEME_KEYS[which-1]).apply();
                    applyCharcoal(chat);
                }).setNegativeButton("Cancel",null).create();
            jsDialog.getWindow().setType(WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY);
            jsDialog.show();
        }catch(Exception e){Toast.makeText(this,"Open MyAI > Customize > Choose chat theme.",Toast.LENGTH_LONG).show();}
    }
    private void closeCredentialPort(){
        if(credentialPort!=null){try{credentialPort.close();}catch(Exception ignored){}credentialPort=null;}
    }
    private void connectCredentialVault(WebView view){
        if(credentialVault==null)credentialVault=new CredentialVault(this);
        final int generation=credentialPageGeneration;
        final String nonce=java.util.UUID.randomUUID().toString();
        view.evaluateJavascript(readAsset("overlay-credentials.js","").replace("__MYAI_CHANNEL_NONCE__",nonce),ready->{
            if(!"true".equals(ready)||generation!=credentialPageGeneration||view!=chat||view.getUrl()==null||!trusted(Uri.parse(view.getUrl())))return;
            closeCredentialPort();
            WebMessagePort[] channel=view.createWebMessageChannel();
            credentialPort=channel[0];
            final WebMessagePort port=channel[0];
            port.setWebMessageCallback(new WebMessagePort.WebMessageCallback(){
                @Override public void onMessage(WebMessagePort sender,WebMessage message){
                    if(port!=credentialPort||view!=chat||view.getUrl()==null||!trusted(Uri.parse(view.getUrl())))return;
                    try{
                        String raw=message.getData();
                        if(raw==null||raw.length()>8192)return;
                        org.json.JSONObject request=new org.json.JSONObject(raw);
                        String action=request.optString("action");
                        org.json.JSONObject reply=new org.json.JSONObject();
                        reply.put("action",action);reply.put("id",request.optString("id"));
                        try{
                            if("load".equals(action)){reply.put("key",credentialVault.read());}
                            else if("save".equals(action)){credentialVault.save(request.getString("key"));}
                            else if("forget".equals(action)){credentialVault.clear();}
                            else return;
                            reply.put("ok",true);
                        }catch(Exception e){reply.put("ok",false);}
                        port.postMessage(new WebMessage(reply.toString()));
                    }catch(Exception ignored){}
                }
            });
            // Explicit HTTPS origin; the transferable channel is delivered only to the main document.
            try{view.postWebMessage(new WebMessage("MyAI credential channel v1:"+nonce,new WebMessagePort[]{channel[1]}),Uri.parse("https://"+CHAT_HOST));}
            catch(Exception e){closeCredentialPort();}
        });
    }
    private void buildPanel(){
        panel=new FrameLayout(this){
            @Override public boolean dispatchKeyEvent(KeyEvent e){
                if(e.getKeyCode()==KeyEvent.KEYCODE_BACK&&e.getAction()==KeyEvent.ACTION_UP){hideChat();return true;}
                return super.dispatchKeyEvent(e);
            }
        };
        panel.setBackground(background(0xff202224,18));panel.setClipToOutline(true);panel.setElevation(dp(10));
        LinearLayout layout=new LinearLayout(this);layout.setOrientation(LinearLayout.VERTICAL);
        panel.addView(layout,new FrameLayout.LayoutParams(-1,-1));
        LinearLayout header=new LinearLayout(this);header.setOrientation(LinearLayout.HORIZONTAL);
        header.setGravity(Gravity.CENTER_VERTICAL);header.setPadding(dp(10),dp(3),dp(5),dp(3));header.setBackgroundColor(0xff292c2e);
        TextView title=new TextView(this);title.setText("MyAI  ⋮⋮");title.setContentDescription("MyAI chat. Drag this header to move the window.");title.setTextSize(16);title.setTextColor(0xffe8e9e7);title.setTypeface(null,android.graphics.Typeface.BOLD);
        header.addView(title,new LinearLayout.LayoutParams(0,-1,1f));
        title.setGravity(Gravity.CENTER_VERTICAL);
        View.OnTouchListener move=geometryGesture(false);
        header.setOnTouchListener(move);title.setOnTouchListener(move);
        header.addView(headerButton("⚙","Open MyAI settings and appearance",this::showSettingsMenu));
        header.addView(headerButton("⛶","Expand conversation",this::maximizePanel));
        header.addView(headerButton("↻","Reload chat",()->{if(chat!=null)chat.reload();}));
        header.addView(headerButton("×","Collapse chat to bubble",this::hideChat));
        layout.addView(header,new LinearLayout.LayoutParams(-1,dp(44)));
        chat=new WebView(this);chat.setBackgroundColor(0xff202224);
        WebSettings settings=chat.getSettings();
        settings.setJavaScriptEnabled(true);settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(false);settings.setAllowContentAccess(false);
        settings.setAllowFileAccessFromFileURLs(false);settings.setAllowUniversalAccessFromFileURLs(false);
        settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        settings.setJavaScriptCanOpenWindowsAutomatically(false);settings.setSupportMultipleWindows(false);
        settings.setSafeBrowsingEnabled(true);
        settings.setUserAgentString(settings.getUserAgentString()+" MyAIOverlay/0.17");
        android.webkit.CookieManager.getInstance().setAcceptThirdPartyCookies(chat,false);
        chat.setWebViewClient(new WebViewClient(){
            @Override public boolean shouldOverrideUrlLoading(WebView w,WebResourceRequest request){
                if(!request.isForMainFrame())return false;
                if(trusted(request.getUrl()))return false;
                if(request.hasGesture())Toast.makeText(BubbleService.this,"External pages and account sign in are available from the full MyAI app.",Toast.LENGTH_LONG).show();
                return true;
            }
            @Override public void onPageStarted(WebView w,String url,android.graphics.Bitmap favicon){credentialPageGeneration++;closeCredentialPort();}
            @Override public void onPageFinished(WebView w,String url){
                if(!trusted(Uri.parse(url)))return;
                applyCharcoal(w);
                w.evaluateJavascript(readAsset("overlay-layout.js",""),null);
                connectCredentialVault(w);
            }
        });
        chat.setWebChromeClient(new WebChromeClient(){
            @Override public void onPermissionRequest(PermissionRequest request){request.deny();}
            @Override public boolean onJsConfirm(WebView view,String url,String message,JsResult result){
                if(!trusted(Uri.parse(url))||!panelOpen){result.cancel();return true;}
                try{
                    jsDialog=new AlertDialog.Builder(new android.view.ContextThemeWrapper(BubbleService.this,android.R.style.Theme_Material_Dialog_Alert))
                        .setTitle("MyAI").setMessage(message).setPositiveButton("Confirm",(d,x)->result.confirm())
                        .setNegativeButton("Cancel",(d,x)->result.cancel()).setOnCancelListener(d->result.cancel()).create();
                    jsDialog.getWindow().setType(WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY);jsDialog.show();
                }catch(Exception ex){result.cancel();}
                return true;
            }
            @Override public boolean onJsAlert(WebView view,String url,String message,JsResult result){
                Toast.makeText(BubbleService.this,message,Toast.LENGTH_SHORT).show();result.confirm();return true;
            }
            @Override public boolean onJsPrompt(WebView view,String url,String message,String defaultValue,JsPromptResult result){result.cancel();return true;}
        });
        layout.addView(chat,new LinearLayout.LayoutParams(-1,0,1f));
        LinearLayout footer=new LinearLayout(this);footer.setGravity(Gravity.END|Gravity.CENTER_VERTICAL);
        footer.setBackgroundColor(0xff292c2e);footer.setPadding(dp(8),0,dp(6),0);
        resizeHandle=new TextView(this);resizeHandle.setText("Resize ↘");resizeHandle.setTextSize(14);resizeHandle.setTextColor(0xffd8e4dd);
        resizeHandle.setGravity(Gravity.CENTER);resizeHandle.setBackground(background(0xff394a45,9));
        resizeHandle.setContentDescription("Drag the bottom right handle to resize the chat; tap to reset size.");
        resizeHandle.setClickable(true);resizeHandle.setOnClickListener(v->resetPanel());
        resizeHandle.setOnTouchListener(geometryGesture(true));
        Button photos=new Button(this);photos.setText("Photos");photos.setTextSize(13);photos.setAllCaps(false);
        photos.setTextColor(0xffe8e9e7);photos.setBackground(background(0xff394a45,9));photos.setPadding(0,0,0,0);
        photos.setContentDescription("Open free photo studio");
        photos.setOnClickListener(v->{hideChat();try{startActivity(new Intent(this,PhotoStudioActivity.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));}catch(Exception e){Toast.makeText(this,"Open MyAI and tap Photo studio.",Toast.LENGTH_SHORT).show();}});
        footer.addView(photos,new LinearLayout.LayoutParams(dp(74),dp(30)));
        View spacer=new View(this);footer.addView(spacer,new LinearLayout.LayoutParams(0,1,1));
        footer.addView(resizeHandle,new LinearLayout.LayoutParams(dp(100),dp(30)));
        layout.addView(footer,new LinearLayout.LayoutParams(-1,dp(32)));
        chat.loadUrl(MainActivity.URL);
    }
    private int[] panelBounds(){
        int[] a=availableSize();
        // Keyboard avoidance is temporary. The original geometry stays in preferences.
        return new int[]{a[0],Math.max(dp(120),a[1]-imeBottom)};
    }
    private int limit(int value,int low,int high){return Math.max(low,Math.min(high,value));}
    private int minWidth(int max){return Math.min(dp(280),max);}
    private int minHeight(int max){return Math.min(dp(340),max);}
    private void readPanelGeometry(){
        int[] screen=availableSize();
        int w=Math.min(dp(560),Math.max(minWidth(screen[0]),screen[0]-dp(8)));
        int h=Math.max(minHeight(screen[1]),screen[1]-dp(12));
        // Upgrade the previous cramped geometry once; leave all non-layout preferences intact.
        if(!prefs().getBoolean("panel_layout_v11",false)){
            prefs().edit().remove("panel_width").remove("panel_height").remove("panel_x").remove("panel_y")
                .putBoolean("panel_layout_v11",true).apply();
        }
        preferredWidth=prefs().getInt("panel_width",w);
        preferredHeight=prefs().getInt("panel_height",h);
        preferredX=prefs().getInt("panel_x",Math.max(0,(screen[0]-w)/2));
        preferredY=prefs().getInt("panel_y",Math.max(0,(screen[1]-h)/2));
    }
    private void rememberPanel(){
        prefs().edit().putInt("panel_width",preferredWidth).putInt("panel_height",preferredHeight)
            .putInt("panel_x",preferredX).putInt("panel_y",preferredY).apply();
    }
    private void openSettings(){
        if(chat==null||chat.getUrl()==null||!trusted(Uri.parse(chat.getUrl())))return;
        chat.evaluateJavascript("(function(){var b=document.getElementById('settings'),d=document.getElementById('prefs');if(b&&d&&!d.open)b.click();})()",null);
    }
    private void maximizePanel(){
        int[] screen=availableSize();
        preferredWidth=Math.max(minWidth(screen[0]),screen[0]-dp(4));
        preferredHeight=Math.max(minHeight(screen[1]),screen[1]-dp(4));
        preferredX=Math.max(0,(screen[0]-preferredWidth)/2);
        preferredY=Math.max(0,(screen[1]-preferredHeight)/2);
        rememberPanel();applyPanelGeometry();
    }
    private void resetPanel(){
        prefs().edit().remove("panel_width").remove("panel_height").remove("panel_x").remove("panel_y").apply();
        readPanelGeometry();applyPanelGeometry();
    }
    private void panelSize(){
        int[] size=panelBounds();
        panelParams.width=limit(preferredWidth,minWidth(size[0]),size[0]);
        panelParams.height=limit(preferredHeight,minHeight(size[1]),size[1]);
        panelParams.x=limit(preferredX,0,size[0]-panelParams.width);
        panelParams.y=limit(preferredY,0,size[1]-panelParams.height);
        panelParams.gravity=Gravity.TOP|Gravity.LEFT;
    }
    private void applyPanelGeometry(){
        if(!panelOpen||panelParams==null)return;
        try{panelSize();manager.updateViewLayout(panel,panelParams);}catch(Exception ignored){}
    }
    private View.OnTouchListener geometryGesture(final boolean resize){
        return new View.OnTouchListener(){
            float startX,startY;int x,y,w,h;boolean moved;
            @Override public boolean onTouch(View v,MotionEvent event){
                if(!panelOpen)return false;
                switch(event.getActionMasked()){
                    case MotionEvent.ACTION_DOWN:
                        startX=event.getRawX();startY=event.getRawY();
                        x=panelParams.x;y=panelParams.y;w=panelParams.width;h=panelParams.height;moved=false;return true;
                    case MotionEvent.ACTION_MOVE:
                        int dx=Math.round(event.getRawX()-startX),dy=Math.round(event.getRawY()-startY);
                        if(Math.abs(dx)+Math.abs(dy)>dp(4))moved=true;
                        if(moved){
                            int[] screen=panelBounds();
                            if(resize){
                                // Anchor the upper left corner while moving the lower right handle.
                                int maxW=Math.max(1,screen[0]-x),maxH=Math.max(1,screen[1]-y);
                                preferredWidth=limit(w+dx,Math.min(dp(280),maxW),maxW);
                                if(imeBottom==0)preferredHeight=limit(h+dy,Math.min(dp(340),maxH),maxH);
                                preferredX=x;preferredY=y;
                            }else{
                                preferredX=limit(x+dx,0,Math.max(0,screen[0]-w));
                                preferredY=limit(y+dy,0,Math.max(0,screen[1]-h));
                            }
                            applyPanelGeometry();
                        }return true;
                    case MotionEvent.ACTION_UP:
                        if(moved)rememberPanel();else if(resize)v.performClick();return true;
                    case MotionEvent.ACTION_CANCEL:
                        if(moved)rememberPanel();return true;
                }return false;
            }
        };
    }
    private void showChat(){
        if(panelOpen||!Settings.canDrawOverlays(this))return;
        try{
            if(panel==null)buildPanel();
            imeBottom=0;readPanelGeometry();
            panelParams=new WindowManager.LayoutParams(dp(320),dp(460),WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL|WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,PixelFormat.TRANSLUCENT);
            panelParams.softInputMode=WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE|WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_HIDDEN;
            panelSize();
            if(Build.VERSION.SDK_INT>=30)panel.setOnApplyWindowInsetsListener((v,insets)->{
                int ime=insets.getInsets(WindowInsets.Type.ime()).bottom;
                if(imeBottom!=ime){
                    imeBottom=ime;
                    panel.post(()->{if(panelOpen)applyPanelGeometry();});
                }
                return insets;
            });
            manager.addView(panel,panelParams);panelOpen=true;bubble.setVisibility(View.INVISIBLE);applyCharcoal(chat);
            panel.requestApplyInsets();panel.requestFocus();
        }catch(Exception e){hideChat();Toast.makeText(this,"Unable to open floating chat. Try again.",Toast.LENGTH_LONG).show();}
    }
    private void hideChat(){
        if(jsDialog!=null){try{jsDialog.cancel();}catch(Exception ignored){}jsDialog=null;}
        if(panel!=null&&panelOpen){
            try{
                InputMethodManager imm=(InputMethodManager)getSystemService(INPUT_METHOD_SERVICE);
                if(imm!=null)imm.hideSoftInputFromWindow(panel.getWindowToken(),0);
                manager.removeView(panel);
            }catch(Exception ignored){}
        }
        panelOpen=false;imeBottom=0;if(bubble!=null)bubble.setVisibility(View.VISIBLE);
    }
    @Override public void onConfigurationChanged(Configuration configuration){
        super.onConfigurationChanged(configuration);
        if(bubble!=null&&manager!=null)try{clamp();manager.updateViewLayout(bubble,params);if(panelOpen){imeBottom=0;applyPanelGeometry();panel.requestApplyInsets();}}catch(Exception e){stopSelf();}
    }
    @Override public void onDestroy(){
        running=false;updateHandler.removeCallbacks(checkForUpdate);hideChat();
        closeCredentialPort();
        if(chat!=null){try{chat.stopLoading();chat.destroy();}catch(Exception ignored){}chat=null;}
        panel=null;
        if(bubble!=null&&manager!=null){try{manager.removeView(bubble);}catch(Exception ignored){}}
        bubble=null;stopForeground(STOP_FOREGROUND_REMOVE);super.onDestroy();
    }
}
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/java/com/everth/aibubble/CredentialVault.java)"
cat > app/src/main/java/com/everth/aibubble/CredentialVault.java <<'MYAI_SOURCE_EOF'
package com.everth.aibubble;

import android.content.Context;
import android.content.SharedPreferences;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.Base64;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

/** Stores only encrypted credentials in app-private preferences. */
final class CredentialVault {
    private static final String ALIAS="MyAI_Gemini_Key_v1";
    private static final String SLOT="gemini_ciphertext";
    private final SharedPreferences data;
    CredentialVault(Context context){data=context.getSharedPreferences("myai_secure_credentials",Context.MODE_PRIVATE);}
    private SecretKey getKey() throws Exception {
        KeyStore ks=KeyStore.getInstance("AndroidKeyStore");ks.load(null);
        java.security.Key existing=ks.getKey(ALIAS,null);
        if(existing instanceof SecretKey)return (SecretKey)existing;
        KeyGenerator generator=KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES,"AndroidKeyStore");
        generator.init(new KeyGenParameterSpec.Builder(ALIAS,KeyProperties.PURPOSE_ENCRYPT|KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256).setRandomizedEncryptionRequired(true).build());
        return generator.generateKey();
    }
    boolean hasKey(){return data.contains(SLOT);}
    String read() throws Exception {
        String stored=data.getString(SLOT,null);if(stored==null)return "";
        byte[] raw=Base64.decode(stored,Base64.NO_WRAP);
        if(raw.length<29)throw new java.security.GeneralSecurityException("Invalid encrypted key");
        Cipher cipher=Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.DECRYPT_MODE,getKey(),new GCMParameterSpec(128,raw,0,12));
        return new String(cipher.doFinal(raw,12,raw.length-12),StandardCharsets.UTF_8);
    }
    void save(String value) throws Exception {
        if(value.isEmpty()){clear();return;}
        if(value.length()>4096)throw new IllegalArgumentException("Key too long");
        Cipher cipher=Cipher.getInstance("AES/GCM/NoPadding");cipher.init(Cipher.ENCRYPT_MODE,getKey());
        byte[] iv=cipher.getIV(),encrypted=cipher.doFinal(value.getBytes(StandardCharsets.UTF_8));
        if(iv.length!=12)throw new java.security.GeneralSecurityException("Unexpected IV length");
        byte[] raw=new byte[iv.length+encrypted.length];
        System.arraycopy(iv,0,raw,0,iv.length);System.arraycopy(encrypted,0,raw,iv.length,encrypted.length);
        if(!data.edit().putString(SLOT,Base64.encodeToString(raw,Base64.NO_WRAP)).commit())
            throw new java.io.IOException("Secure key could not be saved");
    }
    void clear() throws Exception {
        if(!data.edit().remove(SLOT).commit())throw new java.io.IOException("Secure key could not be removed");
    }
}
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/java/com/everth/aibubble/MainActivity.java)"
cat > app/src/main/java/com/everth/aibubble/MainActivity.java <<'MYAI_SOURCE_EOF'
package com.everth.aibubble;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.provider.Settings;
import android.view.Gravity;
import android.view.View;
import android.widget.*;

public final class MainActivity extends Activity {
    static final String PREFS="bubble", URL="https://everth-ai-bubble.pages.dev/";
    static final int DEFAULT_SIZE=64, DEFAULT_OPACITY=100;
    private static final int NOTIFICATION_REQUEST=71;
    private TextView status, sizeLabel, opacityLabel;
    private Button start, installUpdate;
    private TextView updateStatus;
    private UpdateManager.Release availableUpdate;
    private SharedPreferences prefs;
    static final String[] DESIGN_KEYS={"monogram","orb","ring"};
    static final String[] DESIGN_LABELS={"Graphite M","Abstract Orb","Minimal Ring"};
    static final int[] DESIGN_DRAWABLES={R.drawable.orb,R.drawable.orb_abstract,R.drawable.orb_ring};
    static int designIndex(SharedPreferences prefs){
        String selected=prefs.getString("bubble_design","monogram");
        for(int i=0;i<DESIGN_KEYS.length;i++)if(DESIGN_KEYS[i].equals(selected))return i;
        return 0;
    }
    static int bubbleDrawable(SharedPreferences prefs){return DESIGN_DRAWABLES[designIndex(prefs)];}
    static final String[] THEME_KEYS={"dark","black","light"};
    static final String[] THEME_LABELS={"Soft charcoal","AMOLED black","Soft light"};
    static int themeIndex(SharedPreferences prefs){
        String selected=prefs.getString("chat_theme","dark");
        for(int i=0;i<THEME_KEYS.length;i++)if(THEME_KEYS[i].equals(selected))return i;
        return 0;
    }
    private int dp(float n){return Math.round(n*getResources().getDisplayMetrics().density);}
    static Intent assistantIntent(){return new Intent(Intent.ACTION_VIEW,Uri.parse(URL));}
    private TextView text(String content,int size,int color){
        TextView t=new TextView(this);t.setText(content);t.setTextSize(size);t.setTextColor(color);
        t.setPadding(0,dp(8),0,dp(8));return t;
    }
    private GradientDrawable rounded(int color,int radius){
        GradientDrawable d=new GradientDrawable();d.setColor(color);d.setCornerRadius(dp(radius));return d;
    }
    private Button button(String label,boolean primary,Runnable action){
        Button b=new Button(this);b.setText(label);b.setAllCaps(false);b.setTextSize(16);
        b.setBackground(rounded(primary?0xffb7d5c6:0xff303436,14));b.setTextColor(primary?0xff23342c:0xffe8e9e7);
        LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(-1,dp(52));p.setMargins(0,dp(6),0,dp(6));
        b.setLayoutParams(p);b.setOnClickListener(v->action.run());return b;
    }
    private void checkUpdates(){
        if(updateStatus==null)return;
        updateStatus.setText("Checking GitHub for updates…");
        UpdateManager.check(this,(release,error)->{
            if(isFinishing()||isDestroyed())return;
            availableUpdate=release;
            installUpdate.setVisibility(release==null?View.GONE:View.VISIBLE);
            updateStatus.setText(error!=null?"Could not check for updates. Try again.":release==null?"MyAI is up to date.":"New version "+release.version+" is available.");
        });
    }
    private void installAvailableUpdate(){
        if(availableUpdate==null)return;
        if(!getPackageManager().canRequestPackageInstalls()){
            try{startActivity(new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,Uri.parse("package:"+getPackageName())));
                Toast.makeText(this,"Allow installation from MyAI, then return and tap Install update.",Toast.LENGTH_LONG).show();}
            catch(Exception e){Toast.makeText(this,"Allow installation from MyAI in Android settings.",Toast.LENGTH_LONG).show();}
            return;
        }
        installUpdate.setEnabled(false);updateStatus.setText("Downloading and verifying update…");
        UpdateManager.downloadAndVerify(this,availableUpdate,(file,error)->{
            if(isFinishing()||isDestroyed())return;
            installUpdate.setEnabled(true);
            if(error!=null){updateStatus.setText(error);return;}
            updateStatus.setText("Verified. Confirm the Android installation prompt.");
            try{
                Uri uri=Uri.parse("content://"+getPackageName()+".updates/update.apk");
                Intent intent=new Intent(Intent.ACTION_VIEW).setDataAndType(uri,"application/vnd.android.package-archive")
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                intent.setClipData(android.content.ClipData.newRawUri("MyAI update",uri));
                startActivity(intent);
            }catch(Exception e){updateStatus.setText("Android could not open the update installer.");}
        });
    }
    private void updateStatus(){
        if(status==null)return;
        boolean allowed=Settings.canDrawOverlays(this);
        status.setText(!allowed?"Permission needed":BubbleService.running?"Bubble is active":"Permission granted • Bubble is stopped");
        start.setEnabled(allowed);
        start.setAlpha(allowed?1f:.55f);
    }
    private void refreshBubble(){
        if(BubbleService.running)try{startService(new Intent(this,BubbleService.class).setAction("REFRESH"));}catch(Exception ignored){}
    }
    private void startBubble(){
        if(!Settings.canDrawOverlays(this)){Toast.makeText(this,"Allow floating permission first.",Toast.LENGTH_SHORT).show();return;}
        if(Build.VERSION.SDK_INT>=33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)!=PackageManager.PERMISSION_GRANTED){
            requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS},NOTIFICATION_REQUEST);
        }else launchBubble();
    }
    private void launchBubble(){
        if(!Settings.canDrawOverlays(this))return;
        try{
            startForegroundService(new Intent(this,BubbleService.class));
            status.postDelayed(this::updateStatus,800);
            Toast.makeText(this,"Drag the bubble or tap it to chat over other apps.",Toast.LENGTH_SHORT).show();
        }catch(Exception e){Toast.makeText(this,"Android could not start the bubble. Check permissions and try again.",Toast.LENGTH_LONG).show();}
    }
    @Override public void onRequestPermissionsResult(int request,String[] permissions,int[] results){
        super.onRequestPermissionsResult(request,permissions,results);
        if(request==NOTIFICATION_REQUEST)launchBubble();
    }
    @Override public void onCreate(Bundle saved){
        super.onCreate(saved);prefs=getSharedPreferences(PREFS,MODE_PRIVATE);
        ScrollView scroll=new ScrollView(this);scroll.setFillViewport(true);scroll.setBackgroundColor(0xff202224);
        LinearLayout stack=new LinearLayout(this);stack.setOrientation(LinearLayout.VERTICAL);
        stack.setPadding(dp(24),dp(24),dp(24),dp(30));scroll.addView(stack);
        if(Build.VERSION.SDK_INT>=35)scroll.setOnApplyWindowInsetsListener((v,insets)->{
            android.graphics.Insets bars=insets.getInsets(android.view.WindowInsets.Type.systemBars());
            v.setPadding(bars.left,bars.top,bars.right,bars.bottom);return insets;
        });
        ImageView img=new ImageView(this);img.setImageResource(bubbleDrawable(prefs));
        LinearLayout.LayoutParams ip=new LinearLayout.LayoutParams(dp(80),dp(80));ip.gravity=Gravity.CENTER;stack.addView(img,ip);
        TextView title=text("MyAI",28,0xffe8e9e7);title.setTypeface(null,Typeface.BOLD);title.setGravity(Gravity.CENTER);stack.addView(title);
        TextView sub=text("Your assistant, wherever you work.",15,0xffbfc5c3);sub.setGravity(Gravity.CENTER);stack.addView(sub);
        status=text("",15,0xffd8e4dd);status.setGravity(Gravity.CENTER);status.setBackground(rounded(0xff344740,12));stack.addView(status);
        stack.addView(text("Floating bubble",20,0xffe8e9e7));
        stack.addView(button("1. Allow floating permission",false,()->{
            try{startActivity(new Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,Uri.parse("package:"+getPackageName())));}
            catch(Exception e){Toast.makeText(this,"Open Android Settings and search Display over other apps.",Toast.LENGTH_LONG).show();}
        }));
        stack.addView(text("Select MyAI in Android settings and allow display over other apps. Return here afterward.",14,0xffbfc5c3));
        start=button("2. Start floating bubble",true,this::startBubble);stack.addView(start);
        stack.addView(button("Stop bubble",false,()->{stopService(new Intent(this,BubbleService.class));status.postDelayed(this::updateStatus,300);}));
        stack.addView(button("Open full MyAI in browser",false,()->{try{startActivity(assistantIntent());}catch(Exception e){Toast.makeText(this,"No browser available.",Toast.LENGTH_LONG).show();}}));
        stack.addView(button("Photo studio",true,()->startActivity(new Intent(this,PhotoStudioActivity.class))));
        stack.addView(text("App updates",20,0xffe8e9e7));
        updateStatus=text("Checking for updates…",14,0xffbfc5c3);stack.addView(updateStatus);
        stack.addView(button("Check for updates",false,this::checkUpdates));
        installUpdate=button("Install verified update",true,this::installAvailableUpdate);installUpdate.setVisibility(View.GONE);stack.addView(installUpdate);
        stack.addView(text("MyAI checks the official personal GitHub release. Android asks before installing. Future updates use the same signing key and preserve app data.",14,0xffbfc5c3));
        stack.addView(text("Customize",20,0xffe8e9e7));
        stack.addView(text("Chat appearance",16,0xffd6dad7));
        TextView themeLabel=text("Current: "+THEME_LABELS[themeIndex(prefs)],14,0xffbfc5c3);stack.addView(themeLabel);
        stack.addView(button("Choose chat theme",false,()->{
            new android.app.AlertDialog.Builder(this).setTitle("Chat appearance")
                .setSingleChoiceItems(THEME_LABELS,themeIndex(prefs),(dialog,which)->{
                    prefs.edit().putString("chat_theme",THEME_KEYS[which]).apply();
                    themeLabel.setText("Current: "+THEME_LABELS[which]);refreshBubble();dialog.dismiss();
                }).setNegativeButton("Cancel",null).show();
        }));
        stack.addView(text("Floating bubble design",16,0xffd6dad7));
        stack.addView(text("Choose a design. Changes apply immediately.",14,0xffbfc5c3));
        LinearLayout choices=new LinearLayout(this);choices.setOrientation(LinearLayout.VERTICAL);
        RadioButton[] selection=new RadioButton[DESIGN_KEYS.length];
        for(int i=0;i<DESIGN_KEYS.length;i++){
            final int index=i;
            LinearLayout row=new LinearLayout(this);row.setGravity(Gravity.CENTER_VERTICAL);
            row.setPadding(dp(12),dp(8),dp(12),dp(8));row.setBackground(rounded(0xff303436,14));
            LinearLayout.LayoutParams rp=new LinearLayout.LayoutParams(-1,dp(72));rp.setMargins(0,dp(4),0,dp(4));
            ImageView preview=new ImageView(this);preview.setImageResource(DESIGN_DRAWABLES[i]);
            row.addView(preview,new LinearLayout.LayoutParams(dp(52),dp(52)));
            RadioButton radio=new RadioButton(this);radio.setText(DESIGN_LABELS[i]);radio.setTextColor(0xffe8e9e7);
            radio.setTextSize(16);radio.setButtonTintList(android.content.res.ColorStateList.valueOf(0xffb7d5c6));
            LinearLayout.LayoutParams labelParams=new LinearLayout.LayoutParams(0,-1,1);labelParams.leftMargin=dp(12);
            row.addView(radio,labelParams);selection[i]=radio;
            radio.setChecked(i==designIndex(prefs));
            View.OnClickListener choose=v->{
                prefs.edit().putString("bubble_design",DESIGN_KEYS[index]).apply();
                for(int j=0;j<selection.length;j++)selection[j].setChecked(j==index);
                img.setImageResource(DESIGN_DRAWABLES[index]);refreshBubble();
            };
            radio.setOnClickListener(choose);row.setOnClickListener(choose);
            choices.addView(row,rp);
        }
        stack.addView(choices);
        sizeLabel=text("",15,0xffd6dad7);stack.addView(sizeLabel);
        SeekBar size=new SeekBar(this);size.setMax(48);size.setProgress(Math.max(0,Math.min(48,prefs.getInt("size",DEFAULT_SIZE)-48)));stack.addView(size);
        sizeLabel.setText("Bubble size: "+(48+size.getProgress())+" dp");
        size.setContentDescription("Bubble size");size.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
            public void onProgressChanged(SeekBar s,int v,boolean human){sizeLabel.setText("Bubble size: "+(48+v)+" dp");if(human){prefs.edit().putInt("size",48+v).apply();}}
            public void onStartTrackingTouch(SeekBar s){}public void onStopTrackingTouch(SeekBar s){refreshBubble();}
        });
        opacityLabel=text("",15,0xffd6dad7);stack.addView(opacityLabel);
        SeekBar opacity=new SeekBar(this);opacity.setMax(60);opacity.setProgress(Math.max(0,Math.min(60,prefs.getInt("opacity",DEFAULT_OPACITY)-40)));stack.addView(opacity);
        opacityLabel.setText("Visibility: "+(40+opacity.getProgress())+"%");
        opacity.setContentDescription("Bubble visibility");opacity.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
            public void onProgressChanged(SeekBar s,int v,boolean human){opacityLabel.setText("Visibility: "+(40+v)+"%");if(human){prefs.edit().putInt("opacity",40+v).apply();}}
            public void onStartTrackingTouch(SeekBar s){}public void onStopTrackingTouch(SeekBar s){refreshBubble();}
        });
        stack.addView(button("Reset bubble position",false,()->{prefs.edit().remove("x").remove("y").apply();refreshBubble();}));
        stack.addView(text("Drag the bubble to move • Tap to open chat • Drag the chat header to move it • Drag the Resize handle to adjust its size • Tap Resize to reset the window.",14,0xffbfc5c3));
        stack.addView(text("Privacy: MyAI Bubble does not read or record other apps. The floating chat uses an embedded web view, not Chrome. Its history and settings are separate from your browser. Some protected screens may hide overlays.",14,0xffbfc5c3));
        setContentView(scroll);updateStatus();checkUpdates();
    }
    @Override protected void onResume(){super.onResume();updateStatus();}
}
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/java/com/everth/aibubble/PhotoStudioActivity.java)"
cat > app/src/main/java/com/everth/aibubble/PhotoStudioActivity.java <<'MYAI_SOURCE_EOF'
package com.everth.aibubble;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.graphics.*;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.widget.*;
import java.io.*;
import java.net.HttpURLConnection;
import java.net.URL;
import org.json.*;

/** Local photo editing; only explicit Ask Gemini sends a reduced image to Google. */
public final class PhotoStudioActivity extends Activity {
    private static final int PICK=91, SAVE=92;
    private static final int BG=0xff202224, CARD=0xff303436, TEXT=0xffe8e9e7, MUTED=0xffbfc5c3, ACCENT=0xffb7d5c6;
    private Bitmap original, working, preview;
    private ImageView image;
    private SeekBar brightness,contrast,saturation;
    private TextView info, result;
    private EditText question;
    private Button ask;
    private LinearLayout tools;
    private int degrees=0;
    private boolean square=false;
    private int dp(float n){return Math.round(n*getResources().getDisplayMetrics().density);}
    private GradientDrawable bg(int color){GradientDrawable d=new GradientDrawable();d.setColor(color);d.setCornerRadius(dp(12));return d;}
    private TextView text(String value,int size,int color){TextView t=new TextView(this);t.setText(value);t.setTextSize(size);t.setTextColor(color);t.setPadding(0,dp(6),0,dp(6));return t;}
    private Button button(String label, boolean primary,Runnable action){
        Button b=new Button(this);b.setText(label);b.setAllCaps(false);b.setTextSize(15);b.setTextColor(primary?BG:TEXT);b.setBackground(bg(primary?ACCENT:CARD));b.setPadding(dp(8),0,dp(8),0);b.setOnClickListener(v->action.run());return b;
    }
    private void addButton(LinearLayout row,String label,boolean primary,Runnable action){
        LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(0,dp(46),1);p.setMargins(dp(3),dp(3),dp(3),dp(3));row.addView(button(label,primary,action),p);
    }
    private LinearLayout row(LinearLayout parent){LinearLayout l=new LinearLayout(this);l.setGravity(Gravity.CENTER_VERTICAL);parent.addView(l,new LinearLayout.LayoutParams(-1,-2));return l;}
    private SeekBar slider(String label,int max,int initial){
        TextView name=text(label,14,MUTED);tools.addView(name);SeekBar s=new SeekBar(this);s.setMax(max);s.setProgress(initial);
        s.setContentDescription(label);s.setProgressTintList(android.content.res.ColorStateList.valueOf(ACCENT));s.setThumbTintList(android.content.res.ColorStateList.valueOf(ACCENT));tools.addView(s);
        s.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
            public void onProgressChanged(SeekBar b,int v,boolean user){if(user)refreshPreview();}
            public void onStartTrackingTouch(SeekBar b){} public void onStopTrackingTouch(SeekBar b){}
        });return s;
    }
    @Override public void onCreate(Bundle state){
        super.onCreate(state);
        ScrollView scroll=new ScrollView(this);scroll.setFillViewport(true);scroll.setBackgroundColor(BG);
        if(android.os.Build.VERSION.SDK_INT>=35)scroll.setOnApplyWindowInsetsListener((v,i)->{android.graphics.Insets b=i.getInsets(android.view.WindowInsets.Type.systemBars());v.setPadding(b.left,b.top,b.right,b.bottom);return i;});
        LinearLayout root=new LinearLayout(this);root.setOrientation(LinearLayout.VERTICAL);root.setPadding(dp(16),dp(12),dp(16),dp(24));scroll.addView(root);
        TextView title=text("Photo studio",24,TEXT);title.setTypeface(null,Typeface.BOLD);root.addView(title);
        root.addView(text("Open a photo and edit it privately on your phone. Save a new copy when ready.",14,MUTED));
        LinearLayout top=row(root);addButton(top,"Choose photo",true,this::pick);addButton(top,"Close",false,this::finish);
        image=new ImageView(this);image.setBackground(bg(CARD));image.setScaleType(ImageView.ScaleType.FIT_CENTER);
        image.setContentDescription("Selected photo preview");root.addView(image,new LinearLayout.LayoutParams(-1,dp(260)));
        info=text("No photo selected",13,MUTED);root.addView(info);
        tools=new LinearLayout(this);tools.setOrientation(LinearLayout.VERTICAL);tools.setVisibility(View.GONE);root.addView(tools);
        LinearLayout transforms=row(tools);addButton(transforms,"Rotate left",false,()->{degrees=(degrees+270)%360;refreshPreview();});addButton(transforms,"Rotate right",false,()->{degrees=(degrees+90)%360;refreshPreview();});
        LinearLayout crop=row(tools);addButton(crop,"Square crop",false,()->{square=!square;refreshPreview();});addButton(crop,"Reset",false,this::reset);
        brightness=slider("Brightness",200,100);contrast=slider("Contrast",200,100);saturation=slider("Color intensity",200,100);
        LinearLayout filters=row(tools);addButton(filters,"B&W",false,()->{saturation.setProgress(0);refreshPreview();});addButton(filters,"Enhance",false,()->{brightness.setProgress(108);contrast.setProgress(115);saturation.setProgress(112);refreshPreview();});
        LinearLayout save=row(tools);addButton(save,"Save edited copy",true,this::save);
        tools.addView(text("Ask Gemini about this photo",18,TEXT));
        tools.addView(text("Optional online analysis uses your existing Gemini key and available Google free quota. Photos are sent to Google only when you confirm; local editing stays on your phone.",13,MUTED));
        question=new EditText(this);question.setTextColor(TEXT);question.setHintTextColor(MUTED);question.setHint("Describe this image or suggest edits…");question.setMinLines(2);tools.addView(question);
        LinearLayout online=row(tools);ask=button("Ask Gemini",false,this::confirmAsk);online.addView(ask,new LinearLayout.LayoutParams(-1,dp(46)));
        result=text("",15,TEXT);result.setTextIsSelectable(true);tools.addView(result);
        setContentView(scroll);
    }
    private void pick(){try{Intent i=new Intent(Intent.ACTION_OPEN_DOCUMENT).setType("image/*").addCategory(Intent.CATEGORY_OPENABLE);startActivityForResult(i,PICK);}catch(Exception e){info.setText("No photo picker is available.");}}
    private void save(){if(original==null)return;try{Intent i=new Intent(Intent.ACTION_CREATE_DOCUMENT).setType("image/jpeg").addCategory(Intent.CATEGORY_OPENABLE).putExtra(Intent.EXTRA_TITLE,"MyAI_edited_"+System.currentTimeMillis()+".jpg");startActivityForResult(i,SAVE);}catch(Exception e){info.setText("No file picker is available.");}}
    @Override protected void onActivityResult(int code,int status,Intent data){
        super.onActivityResult(code,status,data);if(status!=RESULT_OK||data==null||data.getData()==null)return;
        Uri uri=data.getData();
        if(code==PICK){
            try{
                Bitmap selected;
                if(android.os.Build.VERSION.SDK_INT>=28){
                    selected=ImageDecoder.decodeBitmap(ImageDecoder.createSource(getContentResolver(),uri),(decoder,meta,src)->{
                        decoder.setAllocator(ImageDecoder.ALLOCATOR_SOFTWARE);
                        int w=meta.getSize().getWidth(),h=meta.getSize().getHeight();
                        float scale=Math.min(1f,2048f/Math.max(w,h));decoder.setTargetSize(Math.max(1,Math.round(w*scale)),Math.max(1,Math.round(h*scale)));
                    });
                }else{
                    BitmapFactory.Options o=new BitmapFactory.Options();o.inJustDecodeBounds=true;
                    try(InputStream stream=getContentResolver().openInputStream(uri)){BitmapFactory.decodeStream(stream,null,o);}
                    if(o.outWidth<1||o.outHeight<1)throw new IOException("invalid photo");o.inSampleSize=1;
                    while(Math.max(o.outWidth,o.outHeight)/o.inSampleSize>2048)o.inSampleSize*=2;o.inJustDecodeBounds=false;
                    try(InputStream stream=getContentResolver().openInputStream(uri)){selected=BitmapFactory.decodeStream(stream,null,o);}
                }
                if(selected==null)throw new IOException("unsupported photo");original=selected;result.setText("");tools.setVisibility(View.VISIBLE);reset();
            }catch(Exception|OutOfMemoryError e){info.setText("Could not open this image. Try a smaller JPEG or PNG.");}
        }else if(code==SAVE&&original!=null){
            try{Bitmap edited=render(2048);try(OutputStream out=getContentResolver().openOutputStream(uri)){if(out==null||!edited.compress(Bitmap.CompressFormat.JPEG,93,out))throw new IOException("save failed");}if(edited!=original)edited.recycle();info.setText("Edited photo saved. Original unchanged.");}catch(Exception|OutOfMemoryError e){info.setText("Could not save photo. Please try again.");}
        }
    }
    private void reset(){degrees=0;square=false;brightness.setProgress(100);contrast.setProgress(100);saturation.setProgress(100);refreshPreview();}
    private Bitmap render(int limit){
        Bitmap source=original;
        int w=source.getWidth(),h=source.getHeight();if(square){int side=Math.min(w,h);source=Bitmap.createBitmap(source,(w-side)/2,(h-side)/2,side,side);}
        w=source.getWidth();h=source.getHeight();float scale=Math.min(1f,limit/(float)Math.max(w,h));
        Matrix m=new Matrix();m.postScale(scale,scale);m.postRotate(degrees);
        Bitmap transformed=Bitmap.createBitmap(source,0,0,w,h,m,true);
        if(source!=original&&source!=transformed)source.recycle();
        Bitmap output=Bitmap.createBitmap(transformed.getWidth(),transformed.getHeight(),Bitmap.Config.ARGB_8888);
        Canvas c=new Canvas(output);c.drawColor(Color.WHITE);
        Paint paint=new Paint(Paint.ANTI_ALIAS_FLAG|Paint.FILTER_BITMAP_FLAG);
        ColorMatrix cm=new ColorMatrix();cm.setSaturation(saturation.getProgress()/100f);
        float k=contrast.getProgress()/100f,offset=128*(1-k)+(brightness.getProgress()-100)*1.7f;
        cm.postConcat(new ColorMatrix(new float[]{k,0,0,0,offset,0,k,0,0,offset,0,0,k,0,offset,0,0,0,1,0}));
        paint.setColorFilter(new ColorMatrixColorFilter(cm));c.drawBitmap(transformed,0,0,paint);
        if(transformed!=original)transformed.recycle();return output;
    }
    private void refreshPreview(){
        if(original==null||saturation==null)return;
        try{Bitmap next=render(768);image.setImageBitmap(next);if(preview!=null)preview.recycle();preview=next;
            info.setText(original.getWidth()+" × "+original.getHeight()+" px • "+(square?"Square crop":"Original ratio")+" • "+degrees+"°");
        }catch(Exception|OutOfMemoryError e){info.setText("Preview unavailable. Try a smaller photo.");}
    }
    private void confirmAsk(){
        if(original==null)return;
        if(!new CredentialVault(this).hasKey()){result.setText("Save and remember your Gemini API key in MyAI chat settings first.");return;}
        new AlertDialog.Builder(this).setTitle("Send photo to Gemini?")
          .setMessage("Your selected, edited photo and question will be sent to Google for analysis. Use an unbilled Gemini project to avoid charges. Free quota and model availability vary. Avoid sensitive photos.")
          .setNegativeButton("Cancel",null).setPositiveButton("Send photo",(d,w)->analyze()).show();
    }
    private void analyze(){
        final String prompt=question.getText().toString().trim();final byte[] imageBytes;
        try{Bitmap b=render(1024);ByteArrayOutputStream out=new ByteArrayOutputStream();b.compress(Bitmap.CompressFormat.JPEG,85,out);b.recycle();imageBytes=out.toByteArray();}
        catch(Exception|OutOfMemoryError e){result.setText("Could not prepare photo.");return;}
        ask.setEnabled(false);result.setText("Analyzing photo…");
        new Thread(()->{
            String answer;HttpURLConnection connection=null;
            try{
                String key=new CredentialVault(this).read();if(key.isEmpty())throw new IOException("Missing key");
                connection=(HttpURLConnection)new URL("https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-lite:generateContent").openConnection();
                connection.setRequestMethod("POST");connection.setConnectTimeout(15000);connection.setReadTimeout(35000);connection.setDoOutput(true);connection.setInstanceFollowRedirects(false);
                connection.setRequestProperty("Content-Type","application/json");connection.setRequestProperty("x-goog-api-key",key);
                JSONArray parts=new JSONArray().put(new JSONObject().put("text",prompt.isEmpty()?"Describe the photo, read any visible text, and suggest practical edits.":prompt))
                  .put(new JSONObject().put("inlineData",new JSONObject().put("mimeType","image/jpeg").put("data",android.util.Base64.encodeToString(imageBytes,android.util.Base64.NO_WRAP))));
                JSONObject payload=new JSONObject().put("contents",new JSONArray().put(new JSONObject().put("parts",parts))).put("generationConfig",new JSONObject().put("maxOutputTokens",1200));
                try(OutputStream out=connection.getOutputStream()){out.write(payload.toString().getBytes(java.nio.charset.StandardCharsets.UTF_8));}
                int code=connection.getResponseCode();
                if(code!=200){answer=code==429?"Gemini quota reached. Local editing is still free.":code==401||code==403?"Gemini key or free access unavailable. Check your project in AI Studio.":code==404?"Photo analysis model unavailable for your project. Local edits still work.":"Gemini could not analyze this photo (HTTP "+code+").";}
                else{
                    ByteArrayOutputStream out=new ByteArrayOutputStream();try(InputStream in=connection.getInputStream()){byte[] buffer=new byte[4096];int n;while((n=in.read(buffer))!=-1){if(out.size()+n>1000000)throw new IOException("large response");out.write(buffer,0,n);}}
                    JSONObject response=new JSONObject(out.toString("UTF-8"));JSONArray candidates=response.optJSONArray("candidates");StringBuilder t=new StringBuilder();
                    if(candidates!=null&&candidates.length()>0){JSONArray p=candidates.getJSONObject(0).getJSONObject("content").getJSONArray("parts");for(int i=0;i<p.length();i++){String v=p.getJSONObject(i).optString("text");if(!v.isEmpty())t.append(v).append("\n");}}
                    answer=t.length()>0?t.toString().trim():"Gemini returned no text. Try a different question.";
                }
            }catch(Exception e){answer="Gemini analysis failed. Check your connection and saved key. Local editing remains available.";}finally{if(connection!=null)connection.disconnect();}
            final String output=answer;runOnUiThread(()->{if(!isFinishing()&&!isDestroyed()){result.setText(output);ask.setEnabled(true);}});
        }).start();
    }
}
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/java/com/everth/aibubble/UpdateFileProvider.java)"
cat > app/src/main/java/com/everth/aibubble/UpdateFileProvider.java <<'MYAI_SOURCE_EOF'
package com.everth.aibubble;

import android.content.*;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;
import java.io.File;
import java.io.FileNotFoundException;

public final class UpdateFileProvider extends ContentProvider {
    @Override public boolean onCreate(){return true;}
    private File file(Uri uri)throws FileNotFoundException{
        if(uri==null||!"/update.apk".equals(uri.getPath()))throw new FileNotFoundException();
        File f=new File(getContext().getCacheDir(),"verified-updates/update.apk");
        if(!f.isFile())throw new FileNotFoundException();return f;
    }
    @Override public ParcelFileDescriptor openFile(Uri uri,String mode)throws FileNotFoundException{
        if(!"r".equals(mode))throw new FileNotFoundException();
        return ParcelFileDescriptor.open(file(uri),ParcelFileDescriptor.MODE_READ_ONLY);
    }
    @Override public String getType(Uri uri){return "/update.apk".equals(uri.getPath())?"application/vnd.android.package-archive":null;}
    @Override public Cursor query(Uri uri,String[] projection,String selection,String[] selectionArgs,String sortOrder){
        String[] cols=projection==null?new String[]{OpenableColumns.DISPLAY_NAME,OpenableColumns.SIZE}:projection;
        MatrixCursor cursor=new MatrixCursor(cols);
        try{File f=file(uri);Object[] row=new Object[cols.length];for(int i=0;i<cols.length;i++){if(OpenableColumns.DISPLAY_NAME.equals(cols[i]))row[i]="MyAI-update.apk";else if(OpenableColumns.SIZE.equals(cols[i]))row[i]=f.length();}cursor.addRow(row);}catch(FileNotFoundException ignored){}
        return cursor;
    }
    @Override public Uri insert(Uri uri,ContentValues values){throw new UnsupportedOperationException();}
    @Override public int delete(Uri uri,String selection,String[] args){throw new UnsupportedOperationException();}
    @Override public int update(Uri uri,ContentValues values,String selection,String[] args){throw new UnsupportedOperationException();}
}
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/java/com/everth/aibubble/UpdateManager.java)"
cat > app/src/main/java/com/everth/aibubble/UpdateManager.java <<'MYAI_SOURCE_EOF'
package com.everth.aibubble;

import android.content.Context;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import java.io.*;
import java.net.URL;
import javax.net.ssl.HttpsURLConnection;
import java.security.MessageDigest;
import java.util.Arrays;
import org.json.*;

final class UpdateManager {
    private static final String REPO="https://github.com/everthloma09-code/myai-bubble-android/releases/download/";
    private static final String API="https://api.github.com/repos/everthloma09-code/myai-bubble-android/releases/latest";
    private static final Handler MAIN=new Handler(Looper.getMainLooper());
    static final class Release {
        final String version,url,digest;
        Release(String v,String u,String d){version=v;url=u;digest=d;}
    }
    interface Done<T>{void result(T value,String error);}
    private static HttpsURLConnection connect(String url)throws Exception{
        HttpsURLConnection c=(HttpsURLConnection)new URL(url).openConnection();
        c.setConnectTimeout(15000);c.setReadTimeout(20000);c.setRequestProperty("User-Agent","MyAI-Android-Updater");
        c.setInstanceFollowRedirects(true);
        if(c.getResponseCode()!=200){c.disconnect();throw new IOException("Download unavailable");}
        return c;
    }
    private static int compare(String a,String b){
        String[] x=a.replaceFirst("^v","").split("\\."),y=b.replaceFirst("^v","").split("\\.");
        for(int i=0;i<3;i++){int n=i<x.length?Integer.parseInt(x[i]):0,m=i<y.length?Integer.parseInt(y[i]):0;if(n!=m)return Integer.compare(n,m);}return 0;
    }
    static void check(Context context,Done<Release> done){new Thread(()->{
        Release release=null;String error=null;
        try{
            String current=context.getPackageManager().getPackageInfo(context.getPackageName(),0).versionName;
            HttpsURLConnection c=connect(API);
            ByteArrayOutputStream out=new ByteArrayOutputStream();
            try(InputStream in=c.getInputStream()){byte[] buf=new byte[8192];int n;while((n=in.read(buf))!=-1){if(out.size()+n>1000000)throw new IOException("Release metadata too large");out.write(buf,0,n);}}finally{c.disconnect();}
            JSONObject j=new JSONObject(out.toString("UTF-8"));String tag=j.getString("tag_name");
            if(tag.matches("v[0-9]+\\.[0-9]+\\.[0-9]+")&&compare(tag,current)>0&&!j.optBoolean("draft")&&!j.optBoolean("prerelease")){
                JSONArray assets=j.getJSONArray("assets");
                String[] p=tag.substring(1).split("\\.");
                String name="MyAI_Bubble_v"+p[0]+"."+p[1]+(p[2].equals("0")?"":"."+p[2])+".apk";
                for(int i=0;i<assets.length();i++){
                    JSONObject a=assets.getJSONObject(i);
                    String digest=a.optString("digest",""),url=a.optString("browser_download_url","");
                    if(name.equals(a.optString("name"))&&url.equals(REPO+tag+"/"+name)&&digest.matches("sha256:[a-fA-F0-9]{64}")){
                        release=new Release(tag.substring(1),url,digest.substring(7).toLowerCase(java.util.Locale.ROOT));break;
                    }
                }
                if(release==null)throw new IOException("No verifiable update asset");
            }
        }catch(Exception e){error="Could not check for updates.";}
        Release r=release;String err=error;MAIN.post(()->done.result(r,err));
    },"myai-release-check").start();}
    @SuppressWarnings("deprecation") private static Signature[] certs(PackageInfo p){
        if(Build.VERSION.SDK_INT>=28)return p.signingInfo==null?null:p.signingInfo.getApkContentsSigners();
        return p.signatures;
    }
    private static long version(PackageInfo p){return Build.VERSION.SDK_INT>=28?p.getLongVersionCode():p.versionCode;}
    private static String hex(byte[] a){StringBuilder b=new StringBuilder();for(byte x:a)b.append(String.format(java.util.Locale.ROOT,"%02x",x&255));return b.toString();}
    static void downloadAndVerify(Context context,Release release,Done<File> done){new Thread(()->{
        File dir=new File(context.getCacheDir(),"verified-updates"),tmp=new File(dir,"download.tmp"),apk=new File(dir,"update.apk");
        File result=null;String error=null;
        try{
            if(!dir.isDirectory()&&!dir.mkdirs())throw new IOException("Cannot create update storage");
            if(apk.exists()&&!apk.delete())throw new IOException("Cannot replace previous download");
            MessageDigest md=MessageDigest.getInstance("SHA-256");
            HttpsURLConnection c=connect(release.url);
            try(InputStream in=c.getInputStream();OutputStream out=new FileOutputStream(tmp)){
                byte[] b=new byte[16384];int n,total=0;while((n=in.read(b))!=-1){total+=n;if(total>20*1024*1024)throw new IOException("Update is unexpectedly large");out.write(b,0,n);md.update(b,0,n);}
            }finally{c.disconnect();}
            if(!hex(md.digest()).equals(release.digest))throw new SecurityException("Checksum mismatch");
            // Android identifies archive format, package name, version and signing certificate before installer sees it.
            if(!tmp.renameTo(apk))throw new IOException("Could not finish download");
            PackageManager pm=context.getPackageManager();
            int flags=Build.VERSION.SDK_INT>=28?PackageManager.GET_SIGNING_CERTIFICATES:PackageManager.GET_SIGNATURES;
            PackageInfo installed=pm.getPackageInfo(context.getPackageName(),flags),candidate=pm.getPackageArchiveInfo(apk.getAbsolutePath(),flags);
            if(candidate==null||!context.getPackageName().equals(candidate.packageName)||version(candidate)<=version(installed)
               ||certs(installed)==null||!Arrays.equals(certs(installed),certs(candidate)))throw new SecurityException("Update package or signature mismatch");
            result=apk;
        }catch(Exception e){tmp.delete();apk.delete();error="Update rejected or unavailable. Your installed app and data were not changed.";}
        File value=result;String err=error;MAIN.post(()->done.result(value,err));
    },"myai-update-download").start();}
}
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/res/drawable/orb.xml)"
cat > app/src/main/res/drawable/orb.xml <<'MYAI_SOURCE_EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:aapt="http://schemas.android.com/aapt"
    android:width="96dp" android:height="96dp"
    android:viewportWidth="96" android:viewportHeight="96">
    <!-- Graphite ceramic medallion with a restrained metallic edge. -->
    <path android:pathData="M48,1 A47,47 0,1 1,48 95 A47,47 0,1 1,48 1 Z">
        <aapt:attr name="android:fillColor">
            <gradient android:startX="15" android:startY="6" android:endX="79" android:endY="95"
                android:startColor="#737D7E" android:centerColor="#343C3F" android:endColor="#1A1E21" android:type="linear"/>
        </aapt:attr>
    </path>
    <path android:pathData="M48,3.8 A44.2,44.2 0,1 1,48 92.2 A44.2,44.2 0,1 1,48 3.8 Z">
        <aapt:attr name="android:fillColor">
            <gradient android:startX="15" android:startY="10" android:endX="84" android:endY="88"
                android:startColor="#353C40" android:centerColor="#252B2F" android:endColor="#191D20" android:type="linear"/>
        </aapt:attr>
    </path>
    <path android:pathData="M19,28 A35,35 0,0 1,75 24" android:fillColor="#00000000"
        android:strokeColor="#778384" android:strokeAlpha="0.38" android:strokeWidth="1.4" android:strokeLineCap="round"/>
    <!-- Original MyAI monogram: open geometric M, rounded terminals. -->
    <path android:pathData="M27,62 L27,34 Q27,31 30,34 L48,54 L65,34 Q68,31 68,35 L68,62"
        android:fillColor="#00000000" android:strokeColor="#E5EBE9" android:strokeWidth="6.2"
        android:strokeLineCap="round" android:strokeLineJoin="round"/>
    <path android:pathData="M48,69 A3.6,3.6 0,1 1,48 76.2 A3.6,3.6 0,1 1,48 69 Z"
        android:fillColor="#A5C9B8"/>
</vector>
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/res/drawable/orb_abstract.xml)"
cat > app/src/main/res/drawable/orb_abstract.xml <<'MYAI_SOURCE_EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:aapt="http://schemas.android.com/aapt"
    android:width="96dp" android:height="96dp"
    android:viewportWidth="96" android:viewportHeight="96">
    <!-- Graphite ceramic medallion with a restrained metallic edge. -->
    <path android:pathData="M48,1 A47,47 0,1 1,48 95 A47,47 0,1 1,48 1 Z">
        <aapt:attr name="android:fillColor">
            <gradient android:startX="14" android:startY="5" android:endX="83" android:endY="95"
                android:startColor="#828B8E" android:centerColor="#343A3D" android:endColor="#181C1F" android:type="linear"/>
        </aapt:attr>
    </path>
    <path android:pathData="M48,3.8 A44.2,44.2 0,1 1,48 92.2 A44.2,44.2 0,1 1,48 3.8 Z">
        <aapt:attr name="android:fillColor">
            <gradient android:centerX="34" android:centerY="25" android:gradientRadius="72"
                android:startColor="#42494D" android:centerColor="#252B2F" android:endColor="#181C1F" android:type="radial"/>
        </aapt:attr>
    </path>
    <!-- A luminous orbital ring and abstract core; no letters, names or text. -->
    <path android:pathData="M48,18 A30,30 0,1 1,48 78 A30,30 0,1 1,48 18 Z"
        android:fillColor="#00000000" android:strokeColor="#687379" android:strokeAlpha="0.65" android:strokeWidth="1.6"/>
    <path android:pathData="M22,44 A27,27 0,0 1,70 27" android:fillColor="#00000000"
        android:strokeColor="#D4DEDA" android:strokeAlpha="0.85" android:strokeWidth="2.8" android:strokeLineCap="round"/>
    <path android:pathData="M76,53 A28,28 0,0 1,27 70" android:fillColor="#00000000"
        android:strokeColor="#91A8A0" android:strokeAlpha="0.65" android:strokeWidth="2.4" android:strokeLineCap="round"/>
    <path android:pathData="M48,29 A19,19 0,1 1,48 67 A19,19 0,1 1,48 29 Z">
        <aapt:attr name="android:fillColor">
            <gradient android:centerX="42" android:centerY="38" android:gradientRadius="34"
                android:startColor="#AABCB8" android:centerColor="#4F6660" android:endColor="#252E30" android:type="radial"/>
        </aapt:attr>
    </path>
    <path android:pathData="M48,29 A19,19 0,1 1,48 67 A19,19 0,1 1,48 29 Z"
        android:fillColor="#00000000" android:strokeColor="#849B93" android:strokeAlpha="0.64" android:strokeWidth="0.8"/>
</vector>
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/res/drawable/orb_ring.xml)"
cat > app/src/main/res/drawable/orb_ring.xml <<'MYAI_SOURCE_EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android" xmlns:aapt="http://schemas.android.com/aapt" android:width="96dp" android:height="96dp" android:viewportWidth="96" android:viewportHeight="96">
    <path android:pathData="M48,1 A47,47 0,1 1,48 95 A47,47 0,1 1,48 1 Z">
        <aapt:attr name="android:fillColor"><gradient android:startX="12" android:startY="4" android:endX="86" android:endY="96" android:startColor="#747C80" android:centerColor="#34383B" android:endColor="#171A1D" android:type="linear"/></aapt:attr>
    </path>
    <path android:pathData="M48,4 A44,44 0,1 1,48 92 A44,44 0,1 1,48 4 Z">
        <aapt:attr name="android:fillColor"><gradient android:centerX="33" android:centerY="24" android:gradientRadius="74" android:startColor="#353B3F" android:endColor="#1A1D20" android:type="radial"/></aapt:attr>
    </path>
    <path android:pathData="M48,25 A23,23 0,1 1,48 71 A23,23 0,1 1,48 25 Z" android:fillColor="#00000000" android:strokeColor="#9CADA9" android:strokeWidth="3.5"/>
    <path android:pathData="M48,25 A23,23 0,0 1,71 48" android:fillColor="#00000000" android:strokeColor="#E9EEEB" android:strokeWidth="4.5" android:strokeLineCap="round"/>
    <path android:pathData="M48,44 A4,4 0,1 1,48 52 A4,4 0,1 1,48 44 Z" android:fillColor="#B7D5C6"/>
</vector>
MYAI_SOURCE_EOF
mkdir -p "$(dirname app/src/main/res/values/styles.xml)"
cat > app/src/main/res/values/styles.xml <<'MYAI_SOURCE_EOF'
<resources>
 <style name="AppTheme" parent="android:style/Theme.Material.NoActionBar">
  <item name="android:fontFamily">sans</item><item name="android:colorAccent">#B7D5C6</item>
  <item name="android:windowLightStatusBar">false</item><item name="android:statusBarColor">#202224</item><item name="android:navigationBarColor">#202224</item><item name="android:windowBackground">#202224</item>
 </style>
</resources>
MYAI_SOURCE_EOF
mkdir -p "$(dirname build.gradle)"
cat > build.gradle <<'MYAI_SOURCE_EOF'
plugins {
    id 'com.android.application' version '8.7.3' apply false
}
MYAI_SOURCE_EOF
mkdir -p "$(dirname gradle.properties)"
cat > gradle.properties <<'MYAI_SOURCE_EOF'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=false
MYAI_SOURCE_EOF
mkdir -p "$(dirname settings.gradle)"
cat > settings.gradle <<'MYAI_SOURCE_EOF'
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS); repositories { google(); mavenCentral() } }
rootProject.name = 'MyAIBubble'
include ':app'
MYAI_SOURCE_EOF
