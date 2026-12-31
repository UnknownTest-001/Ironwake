// Reliable browser renderer fallback. Keeps the C/WASM simulation authoritative.
const previousCanvas=document.getElementById("game-canvas");
const canvas=previousCanvas.cloneNode(false);
previousCanvas.replaceWith(canvas);
const overlay=document.getElementById("startup-overlay");
const message=document.getElementById("startup-message");
const progress=document.getElementById("startup-progress");
const ui={hull:document.getElementById("hull-value"),meter:document.getElementById("hull-meter"),score:document.getElementById("score-value"),remaining:document.getElementById("remaining-value"),heading:document.getElementById("heading-value"),compass:document.getElementById("compass"),sea:document.getElementById("sea-state"),time:document.getElementById("time-readout"),speed:document.getElementById("speed-readout")};
const ctx=canvas.getContext("2d",{alpha:false,desynchronized:true});
function status(s){if(message)message.textContent=s;if(progress)progress.style.width="100%";}
function clock(v){const n=((Math.floor(v*1440)%1440)+1440)%1440;return String(Math.floor(n/60)).padStart(2,"0")+":"+String(n%60).padStart(2,"0");}
function clamp(v,a,b){return Math.max(a,Math.min(b,v));}
function drawScene(s,w,h){
  const t=s[2],yaw=s[8]+s[9],pitch=s[10],boatX=s[4],boatZ=s[6],horizon=h*(.39+clamp(pitch,-.7,.4)*.12);
  const sky=ctx.createLinearGradient(0,0,0,horizon);sky.addColorStop(0,"#17384d");sky.addColorStop(.58,"#668a91");sky.addColorStop(1,"#e1b98d");ctx.fillStyle=sky;ctx.fillRect(0,0,w,horizon);
  const sunX=w*(.68+Math.sin(t*.008)*.025),sunY=horizon*.42,sun=ctx.createRadialGradient(sunX,sunY,2,sunX,sunY,w*.16);sun.addColorStop(0,"rgba(255,231,185,.9)");sun.addColorStop(.12,"rgba(255,211,155,.25)");sun.addColorStop(1,"rgba(255,211,155,0)");ctx.fillStyle=sun;ctx.fillRect(0,0,w,horizon);
  for(let i=0;i<7;i++){const x=((i*211-t*(.7+i*.08))%(w+260)+w+260)%(w+260)-130,y=horizon*(.12+(i%3)*.12);ctx.fillStyle="rgba(224,230,221,.075)";ctx.beginPath();ctx.ellipse(x,y,80+i%3*28,8+i%2*5,-.04,0,Math.PI*2);ctx.fill();}
  const sea=ctx.createLinearGradient(0,horizon,0,h);sea.addColorStop(0,"#527f83");sea.addColorStop(.2,"#155568");sea.addColorStop(1,"#061d31");ctx.fillStyle=sea;ctx.fillRect(0,horizon,w,h-horizon);
  const sunPath=ctx.createLinearGradient(sunX-100,horizon,sunX+100,h);sunPath.addColorStop(0,"rgba(241,204,150,0)");sunPath.addColorStop(.5,"rgba(241,204,150,.15)");sunPath.addColorStop(1,"rgba(241,204,150,0)");ctx.fillStyle=sunPath;ctx.fillRect(sunX-100,horizon,200,h-horizon);
  // Perspective wave bands converge toward the horizon and move with the C simulation clock.
  for(let row=0;row<42;row++){const f=row/42,y=horizon+Math.pow(f,1.65)*(h-horizon),amp=1+f*5,step=28+f*34;ctx.beginPath();for(let x=-step;x<=w+step;x+=step/2){const wave=Math.sin(x*.012+t*(.8+f*.4)+row*.71)*amp+Math.sin(x*.027-t*.55+row)*amp*.32;if(x===-step)ctx.moveTo(x,y+wave);else ctx.lineTo(x,y+wave);}ctx.strokeStyle="rgba(170,213,207,"+(.055+f*.10)+")";ctx.lineWidth=.7+f*.8;ctx.stroke();}
  // Island silhouettes from the live C world state.
  const islands=[];for(let i=0;i<24;i++){const b=16+i*4,dx=s[b]-boatX,dz=s[b+1]-boatZ,dist=Math.hypot(dx,dz),bearing=Math.atan2(dx,-dz)-yaw;let rel=Math.atan2(Math.sin(bearing),Math.cos(bearing));if(Math.abs(rel)<1.2&&dist>1)islands.push({x:w*.5+Math.tan(rel)*w*.40,y:horizon+clamp(1500/dist,2,h*.18),r:clamp(s[b+2]*w/(dist+80),3,w*.16),height:s[b+3],dist});}
  islands.sort((a,b)=>b.dist-a.dist);for(const a of islands){const baseY=clamp(a.y,horizon-2,horizon+h*.10),r=a.r,peak=clamp(r*(.28+a.height*.006),3,r*.75);ctx.fillStyle="#273d3b";ctx.beginPath();ctx.moveTo(a.x-r,baseY);ctx.quadraticCurveTo(a.x-r*.6,baseY-peak*.2,a.x-r*.28,baseY-peak*.78);ctx.quadraticCurveTo(a.x-r*.08,baseY-peak*1.12,a.x+r*.18,baseY-peak*.72);ctx.quadraticCurveTo(a.x+r*.6,baseY-peak*.3,a.x+r,baseY);ctx.closePath();ctx.fill();ctx.fillStyle="rgba(174,167,132,.18)";ctx.fillRect(a.x-r*.45,baseY-peak*.2,r*.9,Math.max(1,peak*.13));}
  // Signal beacons glint at their projected world bearings.
  for(let i=0;i<10;i++){const b=112+i*4;if(s[b+3]<.5)continue;const dx=s[b]-boatX,dz=s[b+2]-boatZ,dist=Math.hypot(dx,dz),bearing=Math.atan2(dx,-dz)-yaw,rel=Math.atan2(Math.sin(bearing),Math.cos(bearing));if(Math.abs(rel)<.9&&dist>20){const x=w*.5+Math.tan(rel)*w*.43,y=horizon+clamp(1050/dist,4,h*.14);ctx.fillStyle="rgba(100,226,235,.85)";ctx.beginPath();ctx.arc(x,y,clamp(3+8/(dist/100),3,8),0,Math.PI*2);ctx.fill();ctx.fillStyle="rgba(118,229,236,.15)";ctx.beginPath();ctx.arc(x,y,13,0,Math.PI*2);ctx.fill();}}
  // Wake trails and a readable, detailed vessel silhouette.
  const cx=w*.5,cy=h*.77,scale=Math.min(w/1100,h/650);ctx.save();ctx.translate(cx,cy);ctx.rotate(-s[8]);ctx.strokeStyle="rgba(199,228,218,.20)";ctx.lineWidth=2*scale;for(let side of [-1,1]){ctx.beginPath();ctx.moveTo(side*9*scale,12*scale);ctx.quadraticCurveTo(side*48*scale,40*scale,side*65*scale,95*scale);ctx.stroke();}
  ctx.fillStyle="#1a2428";ctx.beginPath();ctx.moveTo(0,-53*scale);ctx.quadraticCurveTo(15*scale,-28*scale,12*scale,35*scale);ctx.lineTo(5*scale,54*scale);ctx.quadraticCurveTo(0,59*scale,-5*scale,54*scale);ctx.lineTo(-12*scale,35*scale);ctx.quadraticCurveTo(-15*scale,-28*scale,0,-53*scale);ctx.fill();
  ctx.fillStyle="#a18c69";ctx.beginPath();ctx.moveTo(-8*scale,24*scale);ctx.lineTo(8*scale,24*scale);ctx.lineTo(5*scale,47*scale);ctx.lineTo(-5*scale,47*scale);ctx.closePath();ctx.fill();
  ctx.strokeStyle="#d5c5a0";ctx.lineWidth=2*scale;ctx.beginPath();ctx.moveTo(0,-48*scale);ctx.lineTo(0,27*scale);ctx.stroke();
  ctx.fillStyle="rgba(226,219,194,.88)";ctx.beginPath();ctx.moveTo(2*scale,-40*scale);ctx.lineTo(38*scale,8*scale);ctx.lineTo(2*scale,10*scale);ctx.closePath();ctx.fill();ctx.beginPath();ctx.moveTo(-2*scale,-30*scale);ctx.lineTo(-30*scale,7*scale);ctx.lineTo(-2*scale,10*scale);ctx.closePath();ctx.fill();ctx.restore();
  // Horizon reticle and subtle instrument marks.
  ctx.strokeStyle="rgba(226,235,224,.5)";ctx.lineWidth=1;ctx.beginPath();ctx.arc(w/2,h*.52,8*scale,0,Math.PI*2);ctx.moveTo(w/2-18*scale,h*.52);ctx.lineTo(w/2-10*scale,h*.52);ctx.moveTo(w/2+10*scale,h*.52);ctx.lineTo(w/2+18*scale,h*.52);ctx.stroke();
}
async function start(){
 try{
  status("Starting C/WASM sailing simulation and browser renderer.");
  if(!ctx)throw new Error("Canvas 2D context could not be created.");
  if(typeof window.CreateIronwakeModule!=="function")throw new Error("game.js did not expose CreateIronwakeModule.");
  const module=await window.CreateIronwakeModule({locateFile:p=>p.endsWith(".wasm")?"/game.wasm":p,print:m=>console.log("[Ironwake C]",m),printErr:m=>console.error("[Ironwake C]",m)});
  module._engine_init();module._engine_set_mode(0);
  const ptr=module._malloc(152*4);if(!ptr)throw new Error("Unable to allocate C render state.");
  const keys=new Map([["KeyW",0],["ArrowUp",0],["KeyS",1],["ArrowDown",1],["KeyA",2],["ArrowLeft",2],["KeyD",3],["ArrowRight",3],["Space",4],["ShiftLeft",4],["ControlLeft",5],["KeyX",5],["KeyE",6]]),held=new Set();
  window.addEventListener("keydown",e=>{if(e.code==="Escape"){location.href="/";return;}const k=keys.get(e.code);if(k!==undefined){e.preventDefault();if(!held.has(e.code))module._engine_set_key(k,1);held.add(e.code);}});
  window.addEventListener("keyup",e=>{const k=keys.get(e.code);if(k!==undefined){held.delete(e.code);module._engine_set_key(k,0);}});
  window.addEventListener("blur",()=>{for(const k of held)module._engine_set_key(keys.get(k),0);held.clear();});
  canvas.addEventListener("click",()=>canvas.requestPointerLock?.());
  document.addEventListener("mousemove",e=>{if(document.pointerLockElement===canvas)module._engine_set_mouse(e.movementX||0,e.movementY||0);});
  let last=performance.now(),running=true;
  function resize(){const d=Math.min(window.devicePixelRatio||1,2),w=Math.max(1,Math.floor(canvas.clientWidth*d)),h=Math.max(1,Math.floor(canvas.clientHeight*d));if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h;}return [canvas.width,canvas.height];}
  const observer=new ResizeObserver(resize);observer.observe(canvas);
  function frame(now){
   if(!running)return;
   try{
    const dt=clamp((now-last)/1000,0,.05);last=now;module._engine_step(dt);module._engine_copy_render_state(ptr,152);
    const s=new Float32Array(module.HEAPF32.buffer,ptr,152),[w,h]=resize();
    drawScene(s,w,h);
    const hull=Math.round(module._engine_get_hull_integrity()),heading=((module._engine_get_heading()*180/Math.PI)%360+360)%360;
    ui.hull.textContent=hull+"%";ui.meter.style.width=hull+"%";ui.score.textContent=module._engine_get_score();ui.remaining.textContent=module._engine_get_beacons_remaining();ui.heading.textContent=String(Math.round(heading)).padStart(3,"0")+"°";ui.compass.textContent=["N","NE","E","SE","S","SW","W","NW"][Math.round(heading/45)%8];ui.time.textContent=clock(module._engine_get_time_of_day());ui.speed.textContent=Math.abs(module._engine_get_speed()).toFixed(1)+" kn";ui.sea.textContent=s[15]>.72?"ROUGH":s[15]>.43?"MODERATE":"CALM";
    if(overlay)overlay.classList.add("hidden");
    requestAnimationFrame(frame);
   }catch(e){running=false;console.error("[Ironwake renderer]",e);status("Renderer stopped: "+(e?.message||String(e)));if(overlay)overlay.classList.remove("hidden");}
  }
  resize();status("C/WASM simulation online · browser scene renderer active.");requestAnimationFrame(frame);
  window.addEventListener("beforeunload",()=>{running=false;observer.disconnect();module._engine_shutdown();module._free(ptr);},{once:true});
 }catch(e){console.error("[Ironwake renderer startup]",e);status("Renderer failed: "+(e?.message||String(e)));if(overlay)overlay.classList.remove("hidden");}
}
start();
