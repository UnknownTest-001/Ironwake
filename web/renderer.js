const STATE_FLOATS = 152;
const FRAME_SECONDS_LIMIT = 0.05;
const INPUT = { forward: 0, backward: 1, left: 2, right: 3, throttleUp: 4, throttleDown: 5, interact: 6, pause: 7 };
const canvas = document.getElementById("game-canvas");
const overlay = document.getElementById("startup-overlay");
const startupMessage = document.getElementById("startup-message");
const startupProgress = document.getElementById("startup-progress");
const ui = {
  hull: document.getElementById("hull-value"), hullMeter: document.getElementById("hull-meter"),
  score: document.getElementById("score-value"), remaining: document.getElementById("remaining-value"),
  heading: document.getElementById("heading-value"), compass: document.getElementById("compass"),
  sea: document.getElementById("sea-state"), time: document.getElementById("time-readout"),
  speed: document.getElementById("speed-readout")
};
function setProgress(value, message) {
  if (startupProgress) startupProgress.style.width = String(Math.max(0, Math.min(100, value))) + "%";
  if (startupMessage && message) startupMessage.textContent = message;
}
function setFailure(message) {
  setProgress(100, message);
  if (overlay) overlay.classList.remove("hidden");
}
function compassPoint(degrees) {
  return ["N","NE","E","SE","S","SW","W","NW"][Math.round(degrees / 45) % 8];
}
function formatClock(time) {
  const total = Math.floor((time * 24 * 60) % (24 * 60));
  return String(Math.floor(total / 60)).padStart(2,"0") + ":" + String(total % 60).padStart(2,"0");
}
function setAction(module, action, pressed) { module._engine_set_key(action, pressed ? 1 : 0); }
function setupInputs(module) {
  const map = new Map([
    ["KeyW",INPUT.forward],["ArrowUp",INPUT.forward],["KeyS",INPUT.backward],["ArrowDown",INPUT.backward],
    ["KeyA",INPUT.left],["ArrowLeft",INPUT.left],["KeyD",INPUT.right],["ArrowRight",INPUT.right],
    ["Space",INPUT.throttleUp],["ShiftLeft",INPUT.throttleUp],["ControlLeft",INPUT.throttleDown],["KeyX",INPUT.throttleDown],["KeyE",INPUT.interact]
  ]);
  const down = new Set();
  window.addEventListener("keydown",(event)=>{
    if(event.code==="Escape"){document.exitPointerLock?.();window.location.href="/";return;}
    const action=map.get(event.code);
    if(action!==undefined){event.preventDefault();if(!down.has(event.code))setAction(module,action,true);down.add(event.code);}
  });
  window.addEventListener("keyup",(event)=>{
    const action=map.get(event.code);
    if(action!==undefined){down.delete(event.code);setAction(module,action,false);}
  });
  window.addEventListener("blur",()=>{
    for(const code of down){const action=map.get(code);if(action!==undefined)setAction(module,action,false);}
    down.clear();
  });
  canvas.addEventListener("click",()=>{if(document.pointerLockElement!==canvas)canvas.requestPointerLock?.();});
  document.addEventListener("mousemove",(event)=>{
    if(document.pointerLockElement===canvas)module._engine_set_mouse(event.movementX||0,event.movementY||0);
  });
}
function updateHud(module,state) {
  const hull=Math.round(module._engine_get_hull_integrity());
  const score=module._engine_get_score();
  const remaining=module._engine_get_beacons_remaining();
  const heading=((module._engine_get_heading()*180/Math.PI)%360+360)%360;
  const time=module._engine_get_time_of_day();
  const speed=Math.abs(state[11]||0);
  ui.hull.textContent=String(hull)+"%";ui.hullMeter.style.width=String(hull)+"%";
  ui.score.textContent=String(score);ui.remaining.textContent=String(remaining);
  ui.heading.textContent=String(Math.round(heading)).padStart(3,"0")+"°";
  ui.compass.textContent=compassPoint(heading);ui.time.textContent=formatClock(time);
  ui.speed.textContent=speed.toFixed(1)+" kn";
  ui.sea.textContent=state[15]>.72?"ROUGH":(state[15]>.43?"MODERATE":"CALM");
}
async function boot3D(){
  try{
    setProgress(12,"Starting the shared C/WASM simulation.");
    if(typeof window.CreateIronwakeModule!=="function")throw new Error("The WebAssembly module could not be loaded.");
    const module=await window.CreateIronwakeModule({
      locateFile:(path)=>path.endsWith(".wasm")?"/game.wasm":path,
      print:(message)=>console.log("[Ironwake] "+message),
      printErr:(message)=>console.error("[Ironwake] "+message)
    });
    module._engine_init();module._engine_set_mode(0);
    const statePointer=module._malloc(STATE_FLOATS*Float32Array.BYTES_PER_ELEMENT);
    if(!statePointer)throw new Error("Could not allocate the shared simulation render-state buffer.");
    setupInputs(module);

    setProgress(42,"Requesting a WebGPU adapter.");
    if(!navigator.gpu)throw new Error("WebGPU is unavailable in this browser. Try a current browser with WebGPU enabled.");
    const adapter=await navigator.gpu.requestAdapter({powerPreference:"high-performance"});
    if(!adapter)throw new Error("No compatible WebGPU adapter was found.");
    const device=await adapter.requestDevice();
    const context=canvas.getContext("webgpu");
    if(!context)throw new Error("The browser could not create a WebGPU canvas context.");
    const format=navigator.gpu.getPreferredCanvasFormat();

    setProgress(63,"Compiling the Gerstner water shader.");
    const response=await fetch("/shaders/water.wgsl",{cache:"no-cache"});
    if(!response.ok)throw new Error("Water shader request failed: "+response.status);
    const shaderText=await response.text();
    const shader=device.createShaderModule({label:"Ironwake water and coast",code:shaderText});
    const pipeline=device.createRenderPipeline({
      label:"Ironwake main water scene",layout:"auto",
      vertex:{module:shader,entryPoint:"vs_main"},
      fragment:{module:shader,entryPoint:"fs_main",targets:[{format:format}]},
      primitive:{topology:"triangle-list",cullMode:"none"}
    });
    const uniformBuffer=device.createBuffer({
      label:"Ironwake C simulation uniforms",size:STATE_FLOATS*4,
      usage:GPUBufferUsage.UNIFORM|GPUBufferUsage.COPY_DST
    });
    const bindGroup=device.createBindGroup({
      layout:pipeline.getBindGroupLayout(0),
      entries:[{binding:0,resource:{buffer:uniformBuffer}}]
    });

    function resize(){
      const dpr=Math.min(window.devicePixelRatio||1,2);
      const width=Math.max(1,Math.floor(canvas.clientWidth*dpr));
      const height=Math.max(1,Math.floor(canvas.clientHeight*dpr));
      if(canvas.width!==width||canvas.height!==height){
        canvas.width=width;canvas.height=height;
        context.configure({device:device,format:format,alphaMode:"opaque",usage:GPUTextureUsage.RENDER_ATTACHMENT});
      }
    }
    resize();
    const observer=new ResizeObserver(resize);observer.observe(canvas);
    setProgress(100,"The coast is in view. Take the helm.");
    requestAnimationFrame(()=>overlay?.classList.add("hidden"));

    let previous=performance.now();
    function frame(now){
      const dt=Math.min(FRAME_SECONDS_LIMIT,Math.max(0,(now-previous)/1000));previous=now;
      module._engine_step(dt);
      module._engine_copy_render_state(statePointer,STATE_FLOATS);
      const state=new Float32Array(module.HEAPF32.buffer,statePointer,STATE_FLOATS);
      state[0]=canvas.width;state[1]=canvas.height;
      device.queue.writeBuffer(uniformBuffer,0,new Float32Array(state));
      updateHud(module,state);
      const view=context.getCurrentTexture().createView();
      const encoder=device.createCommandEncoder({label:"Ironwake frame"});
      const pass=encoder.beginRenderPass({colorAttachments:[{
        view:view,clearValue:{r:0.012,g:0.055,b:0.073,a:1},loadOp:"clear",storeOp:"store"
      }]});
      pass.setPipeline(pipeline);pass.setBindGroup(0,bindGroup);pass.draw(3,1,0,0);pass.end();
      device.queue.submit([encoder.finish()]);
      requestAnimationFrame(frame);
    }
    requestAnimationFrame(frame);
    window.addEventListener("beforeunload",()=>{
      observer.disconnect();module._engine_shutdown();module._free(statePointer);device.destroy();
    },{once:true});
  }catch(error){
    console.error(error);setFailure(error?.message||"The 3D game could not start.");
  }
}
boot3D();
