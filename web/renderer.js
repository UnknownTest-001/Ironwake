const STATE_FLOATS = 152;
const FRAME_LIMIT = 0.05;
const canvas = document.getElementById("game-canvas");
const overlay = document.getElementById("startup-overlay");
const startupMessage = document.getElementById("startup-message");
const startupProgress = document.getElementById("startup-progress");
const hud = {
  hull: document.getElementById("hull-value"),
  hullMeter: document.getElementById("hull-meter"),
  score: document.getElementById("score-value"),
  remaining: document.getElementById("remaining-value"),
  heading: document.getElementById("heading-value"),
  compass: document.getElementById("compass"),
  sea: document.getElementById("sea-state"),
  time: document.getElementById("time-readout"),
  speed: document.getElementById("speed-readout")
};
const KEY_MAP = new Map([
  ["KeyW",0],["ArrowUp",0],["KeyS",1],["ArrowDown",1],
  ["KeyA",2],["ArrowLeft",2],["KeyD",3],["ArrowRight",3],
  ["Space",4],["ShiftLeft",4],["ControlLeft",5],["KeyX",5],["KeyE",6]
]);
let stopped = false;

function progress(value, message) {
  if (startupProgress) startupProgress.style.width = Math.max(0,Math.min(100,value)) + "%";
  if (startupMessage && message) startupMessage.textContent = message;
}
function showFatal(message) {
  stopped = true;
  progress(100, "WEBGPU COULD NOT START — " + message);
  overlay?.classList.remove("hidden");
  document.body.dataset.renderer = "error";
  console.error("[Ironwake WebGPU fatal]", message);
}
function clamp(v,lo,hi) { return Math.max(lo,Math.min(hi,v)); }
function v3(x,y,z) { return [x,y,z]; }
function sub(a,b) { return [a[0]-b[0],a[1]-b[1],a[2]-b[2]]; }
function add(a,b) { return [a[0]+b[0],a[1]+b[1],a[2]+b[2]]; }
function mul(a,k) { return [a[0]*k,a[1]*k,a[2]*k]; }
function dot(a,b) { return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]; }
function cross(a,b) { return [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]; }
function normalize(a) { const l=Math.hypot(a[0],a[1],a[2])||1; return mul(a,1/l); }
function lookAt(eye,target,up) {
  const f=normalize(sub(target,eye)),r=normalize(cross(f,up)),u=cross(r,f);
  return new Float32Array([
    r[0],u[0],-f[0],0, r[1],u[1],-f[1],0,
    r[2],u[2],-f[2],0, -dot(r,eye),-dot(u,eye),dot(f,eye),1
  ]);
}
function perspective(fov,aspect,near,far) {
  const f=1/Math.tan(fov/2),m=new Float32Array(16);
  m[0]=f/aspect;m[5]=f;m[10]=far/(near-far);m[11]=-1;m[14]=far*near/(near-far);
  return m;
}
function multiplyMatrix(a,b) {
  const out=new Float32Array(16);
  for(let c=0;c<4;c++)for(let r=0;r<4;r++)for(let k=0;k<4;k++)out[c*4+r]+=a[k*4+r]*b[c*4+k];
  return out;
}
function buildOceanGrid(segments=224,extent=1400) {
  const vertices=new Float32Array((segments+1)*(segments+1)*3);
  const indices=new Uint32Array(segments*segments*6);
  let v=0;
  for(let z=0;z<=segments;z++)for(let x=0;x<=segments;x++) {
    vertices[v++]=(x/segments-.5)*extent;
    vertices[v++]=0;
    vertices[v++]=(z/segments-.5)*extent;
  }
  let n=0;
  for(let z=0;z<segments;z++)for(let x=0;x<segments;x++) {
    const a=z*(segments+1)+x,b=a+1,c=a+segments+1,d=c+1;
    indices[n++]=a;indices[n++]=c;indices[n++]=b;
    indices[n++]=b;indices[n++]=c;indices[n++]=d;
  }
  return {vertices,indices};
}
function addTriangle(out,a,b,c,color) {
  const ab=sub(b,a),ac=sub(c,a);
  let normal=normalize(cross(ab,ac));
  for(const p of [a,b,c])out.push(p[0],p[1],p[2],normal[0],normal[1],normal[2],color[0],color[1],color[2]);
}
function addQuad(out,a,b,c,d,color) {
  addTriangle(out,a,b,c,color);addTriangle(out,a,c,d,color);
}
function addBox(out,cx,cy,cz,sx,sy,sz,color) {
  const x0=cx-sx/2,x1=cx+sx/2,y0=cy-sy/2,y1=cy+sy/2,z0=cz-sz/2,z1=cz+sz/2;
  addQuad(out,[x0,y0,z1],[x1,y0,z1],[x1,y1,z1],[x0,y1,z1],color);
  addQuad(out,[x1,y0,z0],[x0,y0,z0],[x0,y1,z0],[x1,y1,z0],color);
  addQuad(out,[x1,y0,z1],[x1,y0,z0],[x1,y1,z0],[x1,y1,z1],color);
  addQuad(out,[x0,y0,z0],[x0,y0,z1],[x0,y1,z1],[x0,y1,z0],color);
  addQuad(out,[x0,y1,z1],[x1,y1,z1],[x1,y1,z0],[x0,y1,z0],color);
  addQuad(out,[x0,y0,z0],[x1,y0,z0],[x1,y0,z1],[x0,y0,z1],color);
}
function buildBoatMesh() {
  const out=[];
  const sections=[[-5.4,0.10],[-4.2,1.25],[-2.4,1.82],[0,1.95],[2.5,1.55],[4.2,.85],[5.2,.12]];
  const ring=(z,w)=>[[-w,.16,z],[w,.16,z],[w*.54,-.43,z],[0,-.78,z],[-w*.54,-.43,z]];
  const rings=sections.map(([z,w])=>ring(z,w));
  const hull=[.19,.12,.075];
  for(let s=0;s<rings.length-1;s++)for(let i=0;i<5;i++) {
    const j=(i+1)%5,a=rings[s][i],b=rings[s][j],c=rings[s+1][j],d=rings[s+1][i];
    addQuad(out,a,b,c,d,hull);
  }
  // Timber deck, raised gunwales, cabin and bow fittings.
  addQuad(out,[-1.8,.17,-4.0],[-1.65,.17,3.7],[1.65,.17,3.7],[1.8,.17,-4.0],[.43,.31,.17]);
  addBox(out,0,.57,-1.25,1.42,.78,1.65,[.32,.25,.16]);
  addBox(out,0,.99,-1.25,.92,.08,.95,[.48,.39,.25]);
  addBox(out,-1.65,.45,-.2,.10,.45,7.0,[.34,.25,.15]);
  addBox(out,1.65,.45,-.2,.10,.45,7.0,[.34,.25,.15]);
  // Mast, cross spar and two canvas sails.
  addBox(out,0,3.62,.35,.15,7.0,.15,[.19,.18,.15]);
  addBox(out,0,5.25,.35,4.7,.10,.10,[.24,.20,.14]);
  addTriangle(out,[0,6.95,.25],[2.22,1.05,.25],[0,1.05,.25],[.84,.81,.68]);
  addTriangle(out,[0,6.65,.45],[-1.85,1.12,.45],[0,1.12,.45],[.73,.73,.64]);
  // Stern deck details and a warm bow cap.
  addBox(out,0,.30,-4.15,1.2,.22,.65,[.38,.28,.17]);
  addBox(out,0,.32,5.05,.30,.25,.28,[.58,.42,.23]);
  return new Float32Array(out);
}
function waveHeightAt(x,z,time,scale) {
  const wavelengths=[68,42,26,16,9.5,5.8,3.5,2.1],amplitudes=[1.05,.72,.49,.32,.21,.14,.085,.052];
  let height=0;
  for(let i=0;i<8;i++){
    const angle=.38+i*.79+.12*Math.sin(i*9.17),dx=Math.cos(angle),dz=Math.sin(angle),k=Math.PI*2/wavelengths[i];
    const phase=k*(dx*x+dz*z)-Math.sqrt(9.81*k)*(.62+.08*i)*time;
    height+=amplitudes[i]*scale*Math.sin(phase);
  }
  return height;
}
function buildBeaconMesh(state) {
  const out=[];
  for(let i=0;i<10;i++) {
    const b=112+i*4;
    if(state[b+3]<.5)continue;
    const x=state[b],z=state[b+2];
    const base=waveHeightAt(x,z,state[2],state[12])+0.15;
    const sides=8,r=.16,height=4.8;
    for(let j=0;j<sides;j++) {
      const a=j/sides*Math.PI*2,c=(j+1)/sides*Math.PI*2;
      const p0=[x+Math.cos(a)*r,base,z+Math.sin(a)*r];
      const p1=[x+Math.cos(c)*r,base,z+Math.sin(c)*r];
      const p2=[x+Math.cos(c)*r,base+height,z+Math.sin(c)*r];
      const p3=[x+Math.cos(a)*r,base+height,z+Math.sin(a)*r];
      addQuad(out,p0,p1,p2,p3,[.12,.52,.57]);
    }
    const top=base+height+.28,orb=.38;
    for(let j=0;j<sides;j++) {
      const a=j/sides*Math.PI*2,c=(j+1)/sides*Math.PI*2;
      addTriangle(out,[x,top+orb,z],[x+Math.cos(a)*orb,top,z+Math.sin(a)*orb],[x+Math.cos(c)*orb,top,z+Math.sin(c)*orb],[.12,1.8,2.0]);
    }
  }
  return new Float32Array(out);
}
function uploadBuffer(device,label,data,usage) {
  const buffer=device.createBuffer({label,size:Math.max(4,Math.ceil(data.byteLength/4)*4),usage:usage|GPUBufferUsage.COPY_DST});
  if(data.byteLength)device.queue.writeBuffer(buffer,0,data);
  return buffer;
}
async function loadShader(device) {
  const response=await fetch("/shaders/ocean_boat.wgsl?v=webgpu-ocean-1",{cache:"no-store"});
  if(!response.ok)throw new Error("Ocean/boat WGSL returned HTTP "+response.status);
  const shader=device.createShaderModule({label:"Ironwake ocean and vessel WGSL",code:await response.text()});
  const info=await shader.getCompilationInfo();
  const errors=info.messages.filter(m=>m.type==="error");
  if(errors.length)throw new Error(errors.map(e=>"WGSL line "+e.lineNum+": "+e.message).join(" | "));
  return shader;
}
function setInputs(module) {
  const held=new Set();
  window.addEventListener("keydown",e=>{
    if(e.code==="Escape"){document.exitPointerLock?.();location.href="/";return;}
    const key=KEY_MAP.get(e.code);
    if(key!==undefined){e.preventDefault();if(!held.has(e.code))module._engine_set_key(key,1);held.add(e.code);}
  });
  window.addEventListener("keyup",e=>{const key=KEY_MAP.get(e.code);if(key!==undefined){held.delete(e.code);module._engine_set_key(key,0);}});
  window.addEventListener("blur",()=>{for(const code of held)module._engine_set_key(KEY_MAP.get(code),0);held.clear();});
  canvas.addEventListener("click",()=>{if(document.pointerLockElement!==canvas)canvas.requestPointerLock?.();});
  document.addEventListener("mousemove",e=>{if(document.pointerLockElement===canvas)module._engine_set_mouse(e.movementX||0,e.movementY||0);});
}
function updateHud(module,state) {
  const hull=Math.round(module._engine_get_hull_integrity());
  const heading=((module._engine_get_heading()*180/Math.PI)%360+360)%360;
  hud.hull.textContent=hull+"%";hud.hullMeter.style.width=hull+"%";
  hud.score.textContent=String(module._engine_get_score());
  hud.remaining.textContent=String(module._engine_get_beacons_remaining());
  hud.heading.textContent=String(Math.round(heading)).padStart(3,"0")+"°";
  hud.compass.textContent=["N","NE","E","SE","S","SW","W","NW"][Math.round(heading/45)%8];
  const minute=((Math.floor(module._engine_get_time_of_day()*1440)%1440)+1440)%1440;
  hud.time.textContent=String(Math.floor(minute/60)).padStart(2,"0")+":"+String(minute%60).padStart(2,"0");
  hud.speed.textContent=Math.abs(module._engine_get_speed()).toFixed(1)+" kn";
  hud.sea.textContent=state[15]>.72?"ROUGH":state[15]>.43?"MODERATE":"CALM";
}
async function bootWebGPU() {
  let module=null,device=null,depthTexture=null;
  try {
    progress(5,"Starting the C/WASM sailing simulation.");
    if(typeof window.CreateIronwakeModule!=="function")throw new Error("The C/WASM module did not load.");
    module=await window.CreateIronwakeModule({
      locateFile:path=>path.endsWith(".wasm")?"/game.wasm":path,
      print:m=>console.log("[Ironwake C]",m),printErr:m=>console.error("[Ironwake C]",m)
    });
    module._engine_init();module._engine_set_mode(0);
    const statePtr=module._malloc(STATE_FLOATS*4);
    if(!statePtr)throw new Error("Could not allocate C simulation state.");
    setInputs(module);

    progress(18,"Requesting a WebGPU adapter.");
    if(!navigator.gpu)throw new Error("navigator.gpu is unavailable. This browser/device does not expose WebGPU.");
    let adapter=await navigator.gpu.requestAdapter({powerPreference:"high-performance"});
    if(!adapter)adapter=await navigator.gpu.requestAdapter({powerPreference:"low-power"});
    if(!adapter)adapter=await navigator.gpu.requestAdapter();
    if(!adapter)adapter=await navigator.gpu.requestAdapter({forceFallbackAdapter:true});
    if(!adapter)throw new Error("No WebGPU adapter was returned by the high-performance, low-power, default, or software-fallback requests.");
    device=await adapter.requestDevice();
    device.addEventListener("uncapturederror",event=>showFatal(event.error?.message||"Uncaptured WebGPU validation error."));
    device.lost.then(info=>{if(!stopped)showFatal("WebGPU device lost: "+(info.message||info.reason));});

    const context=canvas.getContext("webgpu");
    if(!context)throw new Error("Could not acquire a WebGPU canvas context.");
    const format=navigator.gpu.getPreferredCanvasFormat();
    const shader=await loadShader(device);

    progress(42,"Building the Gerstner ocean surface and vessel mesh.");
    const ocean=buildOceanGrid();
    const oceanVertex=uploadBuffer(device,"192 × 192 dynamic ocean grid",ocean.vertices,GPUBufferUsage.VERTEX);
    const oceanIndex=uploadBuffer(device,"ocean grid indices",ocean.indices,GPUBufferUsage.INDEX);
    const boatData=buildBoatMesh();
    const boatVertex=uploadBuffer(device,"sailing vessel hull, deck, mast and sails",boatData,GPUBufferUsage.VERTEX);
    const beaconVertex=device.createBuffer({label:"live emissive navigation beacons",size:10*72*9*4,usage:GPUBufferUsage.VERTEX|GPUBufferUsage.COPY_DST});
    const uniform=device.createBuffer({label:"C simulation, camera and world uniforms",size:672,usage:GPUBufferUsage.UNIFORM|GPUBufferUsage.COPY_DST});
    const bindGroupLayout=device.createBindGroupLayout({entries:[{binding:0,visibility:GPUShaderStage.VERTEX|GPUShaderStage.FRAGMENT,buffer:{type:"uniform"}}]});
    const pipelineLayout=device.createPipelineLayout({bindGroupLayouts:[bindGroupLayout]});
    const bindGroup=device.createBindGroup({layout:bindGroupLayout,entries:[{binding:0,resource:{buffer:uniform}}]});

    const skyPipeline=await device.createRenderPipelineAsync({
      label:"Atmospheric sky and sun",layout:pipelineLayout,
      vertex:{module:shader,entryPoint:"vs_sky"},
      fragment:{module:shader,entryPoint:"fs_sky",targets:[{format}]},
      primitive:{topology:"triangle-list",cullMode:"none"}
    });
    const oceanPipeline=await device.createRenderPipelineAsync({
      label:"Gerstner ocean + procedural island terrain",layout:pipelineLayout,
      vertex:{module:shader,entryPoint:"vs_ocean",buffers:[{arrayStride:12,attributes:[{shaderLocation:0,offset:0,format:"float32x3"}]}]},
      fragment:{module:shader,entryPoint:"fs_ocean",targets:[{format}]},
      primitive:{topology:"triangle-list",cullMode:"none"},
      depthStencil:{format:"depth32float",depthWriteEnabled:true,depthCompare:"less"}
    });
    const boatPipeline=await device.createRenderPipelineAsync({
      label:"Lit 3D sailing vessel",layout:pipelineLayout,
      vertex:{module:shader,entryPoint:"vs_boat",buffers:[{arrayStride:36,attributes:[
        {shaderLocation:0,offset:0,format:"float32x3"},
        {shaderLocation:1,offset:12,format:"float32x3"},
        {shaderLocation:2,offset:24,format:"float32x3"}
      ]}]},
      fragment:{module:shader,entryPoint:"fs_boat",targets:[{format}]},
      primitive:{topology:"triangle-list",cullMode:"none"},
      depthStencil:{format:"depth32float",depthWriteEnabled:true,depthCompare:"less"}
    });

    let beaconPipeline=null;
    try {
      beaconPipeline=await device.createRenderPipelineAsync({
        label:"Glowing 3D navigation beacons",layout:pipelineLayout,
        vertex:{module:shader,entryPoint:"vs_beacon",buffers:[{arrayStride:36,attributes:[
          {shaderLocation:0,offset:0,format:"float32x3"},
          {shaderLocation:1,offset:12,format:"float32x3"},
          {shaderLocation:2,offset:24,format:"float32x3"}
        ]}]},
        fragment:{module:shader,entryPoint:"fs_beacon",targets:[{format}]},
        primitive:{topology:"triangle-list",cullMode:"none"},
        depthStencil:{format:"depth32float",depthWriteEnabled:true,depthCompare:"less"}
      });
    } catch(e) { console.warn("[Ironwake beacons]",e); }

    const uniformData=new Float32Array(168);
    const dpr=Math.min(window.devicePixelRatio||1,1.75);
    let depthWidth=0,depthHeight=0;
    function resize() {
      const w=Math.max(1,Math.floor(canvas.clientWidth*dpr));
      const h=Math.max(1,Math.floor(canvas.clientHeight*dpr));
      if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h;}
      if(!depthTexture||depthWidth!==w||depthHeight!==h){
        context.configure({device,format,alphaMode:"opaque"});
        depthTexture?.destroy();
        depthTexture=device.createTexture({label:"WebGPU scene depth",size:{width:w,height:h,depthOrArrayLayers:1},format:"depth32float",usage:GPUTextureUsage.RENDER_ATTACHMENT});
        depthWidth=w;depthHeight=h;
      }
    }
    resize();
    const resizeObserver=new ResizeObserver(resize);resizeObserver.observe(canvas);
    let previous=performance.now(),beaconCount=0,frames=0;
    progress(91,"Launching the real WebGPU ocean and boat.");
    function frame(now) {
      if(stopped)return;
      try {
        const dt=clamp((now-previous)/1000,0,FRAME_LIMIT);previous=now;
        module._engine_step(dt);
        module._engine_copy_render_state(statePtr,STATE_FLOATS);
        const state=new Float32Array(module.HEAPF32.buffer,statePtr,STATE_FLOATS);
        const position=v3(state[4],state[5],state[6]);
        const yaw=state[8]+state[9],pitch=state[10];
        const forward=normalize(v3(Math.sin(yaw)*Math.cos(pitch),Math.sin(pitch),-Math.cos(yaw)*Math.cos(pitch)));
        const eye=add(sub(position,mul(forward,27)),v3(0,10,0));
        const target=add(position,add(mul(forward,10),v3(0,1.5,0)));
        const view=lookAt(eye,target,v3(0,1,0));
        const projection=perspective(Math.PI/3,canvas.width/Math.max(1,canvas.height),.1,1800);
        const viewProjection=multiplyMatrix(projection,view);
        uniformData.fill(0);
        uniformData.set(viewProjection,0);
        uniformData.set([state[4],state[5],state[6],state[8]],16);
        uniformData.set([state[7],state[11],state[2],state[12]],20);
        uniformData.set([eye[0],eye[1],eye[2],state[13]],24);
        uniformData.set([-.38,.46,-.80,state[15]],28);
        for(let i=0;i<24;i++)uniformData.set(state.subarray(16+i*4,20+i*4),32+i*4);
        for(let i=0;i<10;i++)uniformData.set(state.subarray(112+i*4,116+i*4),128+i*4);
        device.queue.writeBuffer(uniform,0,uniformData);
        updateHud(module,state);

        const beaconData=buildBeaconMesh(state);
        beaconCount=beaconData.length/9;
        if(beaconData.byteLength)device.queue.writeBuffer(beaconVertex,0,beaconData);
        const viewTexture=context.getCurrentTexture().createView();
        const encoder=device.createCommandEncoder({label:"Ironwake WebGPU ocean and boat frame"});
        const skyPass=encoder.beginRenderPass({colorAttachments:[{view:viewTexture,clearValue:{r:.012,g:.025,b:.05,a:1},loadOp:"clear",storeOp:"store"}]});
        skyPass.setBindGroup(0,bindGroup);skyPass.setPipeline(skyPipeline);skyPass.draw(3);skyPass.end();
        const pass=encoder.beginRenderPass({
          colorAttachments:[{view:viewTexture,loadOp:"load",storeOp:"store"}],
          depthStencilAttachment:{view:depthTexture.createView(),depthClearValue:1,depthLoadOp:"clear",depthStoreOp:"store"}
        });
        pass.setBindGroup(0,bindGroup);
        pass.setPipeline(oceanPipeline);pass.setVertexBuffer(0,oceanVertex);pass.setIndexBuffer(oceanIndex,"uint32");pass.drawIndexed(ocean.indices.length);
        pass.setPipeline(boatPipeline);pass.setVertexBuffer(0,boatVertex);pass.draw(boatData.length/9);
        if(beaconPipeline&&beaconCount){pass.setPipeline(beaconPipeline);pass.setVertexBuffer(0,beaconVertex);pass.draw(beaconCount);}
        pass.end();
        device.queue.submit([encoder.finish()]);
        if(frames===0){
          device.queue.onSubmittedWorkDone().then(()=>{
            if(stopped)return;
            overlay?.classList.add("hidden");
            document.body.dataset.renderer="webgpu";
            document.body.dataset.webgpuFrames="1";
            document.querySelector(".top-status")?.replaceChildren(document.createTextNode("WEBGPU / OPEN WATER"));
            console.info("[Ironwake] WebGPU frame completed: ocean, boat, islands and beacons are rendering.");
          }).catch(error=>showFatal("WebGPU frame submission failed: "+(error?.message||String(error))));
        }
        frames++;
        requestAnimationFrame(frame);
      } catch(error) {
        showFatal(error?.message||String(error));
      }
    }
    requestAnimationFrame(frame);
    window.addEventListener("beforeunload",()=>{stopped=true;resizeObserver.disconnect();depthTexture?.destroy();beaconVertex?.destroy();device?.destroy();module?._engine_shutdown();module?._free(statePtr);},{once:true});
  } catch(error) {
    showFatal(error?.message||String(error));
  }
}
bootWebGPU();
