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
# MyAI 0.12.0 secure credential persistence
The floating Android chat stores remembered Gemini keys in AES-GCM encrypted app-private preferences using Android Keystore. The trusted main web document receives a per-page message channel, restores its session key, and migrates previously remembered browser keys. The user can opt out or clear the remembered key. No account secrets or chat history are included in the APK.
Same Android app ID and permanent certificate. Device testing is pending. The source includes mock key lifecycle tests.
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
        versionCode 12
        versionName '0.12.0'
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
    #form{padding:4px!important;gap:4px!important}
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
            try{style();manager.updateViewLayout(bubble,params);}catch(Exception e){stopSelf();}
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
            bubble.setBackground(new android.graphics.drawable.GradientDrawable());
            android.graphics.drawable.GradientDrawable circle=new android.graphics.drawable.GradientDrawable();
            circle.setShape(android.graphics.drawable.GradientDrawable.OVAL);circle.setColor(0xff35423d);
            bubble.setBackground(circle);bubble.setClipToOutline(true);bubble.setElevation(dp(6));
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
        String css=org.json.JSONObject.quote(readAsset("overlay-charcoal.css",":root{background:#202224;color:#e8e9e7}"));
        view.evaluateJavascript("(function(){var s=document.getElementById('myai-native-charcoal');"
          +"if(!s){s=document.createElement('style');s.id='myai-native-charcoal';document.head.appendChild(s);}s.textContent="+css+";"
          +"var preference='system';try{preference=JSON.parse(localStorage.getItem('everthPrefs')||'{}').theme||'system';}catch(e){}"
          +"if(preference!=='light'){document.documentElement.dataset.theme='dark';var meta=document.querySelector('meta[name=theme-color]');if(meta)meta.content='#202224';}"
          +"var option=document.querySelector('#theme option[value=dark]');if(option)option.textContent='Soft charcoal';})()",null);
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
        header.addView(headerButton("⚙","Open MyAI settings",this::openSettings));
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
        settings.setUserAgentString(settings.getUserAgentString()+" MyAIOverlay/0.12");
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
            manager.addView(panel,panelParams);panelOpen=true;bubble.setVisibility(View.INVISIBLE);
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
        ImageView img=new ImageView(this);img.setImageResource(R.drawable.orb);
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
        stack.addView(text("App updates",20,0xffe8e9e7));
        updateStatus=text("Checking for updates…",14,0xffbfc5c3);stack.addView(updateStatus);
        stack.addView(button("Check for updates",false,this::checkUpdates));
        installUpdate=button("Install verified update",true,this::installAvailableUpdate);installUpdate.setVisibility(View.GONE);stack.addView(installUpdate);
        stack.addView(text("MyAI checks the official personal GitHub release. Android asks before installing. Future updates use the same signing key and preserve app data.",14,0xffbfc5c3));
        stack.addView(text("Customize",20,0xffe8e9e7));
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
mkdir -p "$(dirname app/src/main/res/drawable/orb.png)"
base64 -d > app/src/main/res/drawable/orb.png <<'MYAI_BINARY_EOF'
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
MYAI_BINARY_EOF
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
