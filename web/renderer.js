const STATE_FLOATS=152;
const FRAME_SECONDS_LIMIT=0.05;
const INPUT={forward:0,backward:1,left:2,right:3,throttleUp:4,throttleDown:5,interact:6};
const canvas=document.getElementById("game-canvas");
const overlay=document.getElementById("startup-overlay");
const startupMessage=document.getElementById("startup-message");
const startupProgress=document.getElementById("startup-progress");
const ui={
  hull:document.getElementById("hull-value"),hullMeter:document.getElementById("hull-meter"),
  score:document.getElementById("score-value"),remaining:document.getElementById("remaining-value"),
  heading:document.getElementById("heading-value"),compass:document.getElementById("compass"),
  sea:document.getElementById("sea-state"),time:document.getElementById("time-readout"),
  speed:document.getElementById("speed-readout")
};
function progress(value,message){
  if(startupProgress)startupProgress.style.width=String(Math.max(0,Math.min(100,value)))+"%";
  if(startupMessage&&message)startupMessage.textContent=message;
}
function fail(message){progress(100,message);if(overlay)overlay.classList.remove("hidden");}
function compassPoint(degrees){return["N","NE","E","SE","S","SW","W","NW"][Math.round(degrees/45)%8];}
function clock(value){const n=Math.floor((value*1440)%1440);return String(Math.floor(n/60)).padStart(2,"0")+":"+String(n%60).padStart(2,"0");}
function setupInputs(module){
  const map=new Map([
    ["KeyW",0],["ArrowUp",0],["KeyS",1],["ArrowDown",1],["KeyA",2],["ArrowLeft",2],
    ["KeyD",3],["ArrowRight",3],["Space",4],["ShiftLeft",4],["ControlLeft",5],["KeyX",5],["KeyE",6]
  ]);
  const held=new Set();
  window.addEventListener("keydown",e=>{
    if(e.code==="Escape"){document.exitPointerLock?.();window.location.href="/";return;}
    const a=map.get(e.code);if(a!==undefined){e.preventDefault();if(!held.has(e.code))module._engine_set_key(a,1);held.add(e.code);}
  });
  window.addEventListener("keyup",e=>{const a=map.get(e.code);if(a!==undefined){held.delete(e.code);module._engine_set_key(a,0);}});
  window.addEventListener("blur",()=>{for(const code of held){const a=map.get(code);if(a!==undefined)module._engine_set_key(a,0);}held.clear();});
  canvas.addEventListener("click",()=>{if(document.pointerLockElement!==canvas)canvas.requestPointerLock?.();});
  document.addEventListener("mousemove",e=>{if(document.pointerLockElement===canvas)module._engine_set_mouse(e.movementX||0,e.movementY||0);});
}
function updateHud(module,s){
  const hull=Math.round(module._engine_get_hull_integrity());
  const score=module._engine_get_score();
  const remain=module._engine_get_beacons_remaining();
  const heading=((module._engine_get_heading()*180/Math.PI)%360+360)%360;
  ui.hull.textContent=String(hull)+"%";ui.hullMeter.style.width=String(hull)+"%";
  ui.score.textContent=String(score);ui.remaining.textContent=String(remain);
  ui.heading.textContent=String(Math.round(heading)).padStart(3,"0")+"°";ui.compass.textContent=compassPoint(heading);
  ui.time.textContent=clock(module._engine_get_time_of_day());
  ui.speed.textContent=Math.abs(s[11]||0).toFixed(1)+" kn";
  ui.sea.textContent=s[15]>.72?"ROUGH":(s[15]>.43?"MODERATE":"CALM");
}
function v3(x,y,z){return [x,y,z];}
function add(a,b){return[a[0]+b[0],a[1]+b[1],a[2]+b[2]];}
function sub(a,b){return[a[0]-b[0],a[1]-b[1],a[2]-b[2]];}
function mul(a,k){return[a[0]*k,a[1]*k,a[2]*k];}
function dot(a,b){return a[0]*b[0]+a[1]*b[1]+a[2]*b[2];}
function cross(a,b){return[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];}
function norm(a){const n=Math.hypot(a[0],a[1],a[2])||1;return mul(a,1/n);}
function matMul(a,b){
  const out=new Float32Array(16);
  for(let c=0;c<4;c++)for(let r=0;r<4;r++)for(let k=0;k<4;k++)out[c*4+r]+=a[k*4+r]*b[c*4+k];
  return out;
}
function lookAt(eye,target,up){
  const f=norm(sub(target,eye)),r=norm(cross(f,up)),u=cross(r,f);
  return new Float32Array([
    r[0],u[0],-f[0],0,
    r[1],u[1],-f[1],0,
    r[2],u[2],-f[2],0,
    -dot(r,eye),-dot(u,eye),dot(f,eye),1
  ]);
}
function perspective(fov,aspect,near,far){
  const f=1/Math.tan(fov/2),out=new Float32Array(16);
  out[0]=f/aspect;out[5]=f;out[10]=far/(near-far);out[11]=-1;out[14]=(far*near)/(near-far);
  return out;
}
function ortho(left,right,bottom,top,near,far){
  const out=new Float32Array(16);
  out[0]=2/(right-left);out[5]=2/(top-bottom);out[10]=1/(near-far);out[12]=-(right+left)/(right-left);
  out[13]=-(top+bottom)/(top-bottom);out[14]=near/(near-far);out[15]=1;
  return out;
}
function modelMatrix(x,y,z,sx,sy,sz,angle){
  const c=Math.cos(angle),s=Math.sin(angle);
  return new Float32Array([
    c*sx,0,-s*sx,0,
    0,sy,0,0,
    s*sz,0,c*sz,0,
    x,y,z,1
  ]);
}
function meshSphere(segments=16,rings=10){
  const vertices=[],indices=[];
  for(let y=0;y<=rings;y++){
    const v=y/rings,phi=v*Math.PI;
    for(let x=0;x<=segments;x++){
      const u=x/segments,theta=u*Math.PI*2;
      const nx=Math.sin(phi)*Math.cos(theta),ny=Math.cos(phi),nz=Math.sin(phi)*Math.sin(theta);
      vertices.push(nx,ny,nz,nx,ny,nz,u,v);
    }
  }
  for(let y=0;y<rings;y++)for(let x=0;x<segments;x++){
    const a=y*(segments+1)+x,b=a+segments+1;
    indices.push(a,b,a+1,a+1,b,b+1);
  }
  return{vertices:new Float32Array(vertices),indices:new Uint16Array(indices)};
}
function meshCube(){
  const vertices=[],indices=[];
  const faces=[
    {n:[0,0,1],p:[[-1,-1,1],[1,-1,1],[1,1,1],[-1,1,1]]},
    {n:[0,0,-1],p:[[1,-1,-1],[-1,-1,-1],[-1,1,-1],[1,1,-1]]},
    {n:[1,0,0],p:[[1,-1,1],[1,-1,-1],[1,1,-1],[1,1,1]]},
    {n:[-1,0,0],p:[[-1,-1,-1],[-1,-1,1],[-1,1,1],[-1,1,-1]]},
    {n:[0,1,0],p:[[-1,1,1],[1,1,1],[1,1,-1],[-1,1,-1]]},
    {n:[0,-1,0],p:[[-1,-1,-1],[1,-1,-1],[1,-1,1],[-1,-1,1]]}
  ];
  for(const face of faces){
    const base=vertices.length/8;
    for(let i=0;i<4;i++)vertices.push(...face.p[i],...face.n,(i===1||i===2)?1:0,(i>=2)?1:0);
    indices.push(base,base+1,base+2,base,base+2,base+3);
  }
  return{vertices:new Float32Array(vertices),indices:new Uint16Array(indices)};
}
function vertexBuffer(device,data,label){
  const b=device.createBuffer({label,size:data.byteLength,usage:GPUBufferUsage.VERTEX|GPUBufferUsage.COPY_DST});
  device.queue.writeBuffer(b,0,data);return b;
}
function indexBuffer(device,data,label){
  const b=device.createBuffer({label,size:data.byteLength,usage:GPUBufferUsage.INDEX|GPUBufferUsage.COPY_DST});
  device.queue.writeBuffer(b,0,data);return b;
}
function uploadRgba8(module,device,getter,size,label){
  const ptr=module[getter]();if(!ptr)throw new Error("C generated texture missing: "+getter);
  const texture=device.createTexture({label,size:{width:size,height:size,depthOrArrayLayers:1},format:"rgba8unorm",usage:GPUTextureUsage.TEXTURE_BINDING|GPUTextureUsage.COPY_DST});
  const bytes=new Uint8Array(module.HEAPU8.buffer,ptr,size*size*4);
  device.queue.writeTexture({texture},bytes,{offset:0,bytesPerRow:size*4,rowsPerImage:size},{width:size,height:size,depthOrArrayLayers:1});
  return texture;
}
function uploadEnvironment(module,device,size){
  const ptr=module._engine_get_environment_cubemap();if(!ptr)throw new Error("C generated HDR environment cube is missing.");
  const texture=device.createTexture({label:"procedural HDR sky cubemap",size:{width:size,height:size,depthOrArrayLayers:6},dimension:"2d",format:"rgba16float",usage:GPUTextureUsage.TEXTURE_BINDING|GPUTextureUsage.COPY_DST});
  const faceBytes=size*size*8;
  const all=new Uint8Array(module.HEAPU8.buffer,ptr,faceBytes*6);
  for(let face=0;face<6;face++){
    const faceData=all.subarray(face*faceBytes,(face+1)*faceBytes);
    device.queue.writeTexture({texture,origin:{x:0,y:0,z:face}},faceData,{offset:0,bytesPerRow:size*8,rowsPerImage:size},{width:size,height:size,depthOrArrayLayers:1});
  }
  return texture;
}
function buildInstances(state){
  const count=34;
  const data=new Float32Array(count*20);
  for(let i=0;i<24;i++){
    const b=16+i*4,x=state[b],z=state[b+1],radius=state[b+2],height=state[b+3];
    const matrix=modelMatrix(x,height*0.48,z,radius,height*0.52,radius,i*2.39996323);
    data.set(matrix,i*20);
    data.set([0.97,0.94,0.86,0],i*20+16);
  }
  for(let i=0;i<10;i++){
    const b=112+i*4,x=state[b],z=state[b+2],active=state[b+3]>0.5;
    const matrix=modelMatrix(x,active?2.5:-1000,z,0.42,2.4,0.42,i*0.37);
    const o=(24+i)*20;data.set(matrix,o);
    data.set(active?[0.26,0.93,1.0,1.45]:[0,0,0,0],o+16);
  }
  return data;
}
async function shaderModule(device,url,label){
  const response=await fetch(url,{cache:"no-cache"});
  if(!response.ok)throw new Error(label+" shader load failed ("+response.status+")");
  const module=device.createShaderModule({label,code:await response.text()});
  const info=await module.getCompilationInfo();
  const errors=info.messages.filter(m=>m.type==="error");
  if(errors.length)throw new Error(label+" WGSL: "+errors.map(m=>m.message+" at line "+m.lineNum).join("; "));
  return module;
}
async function boot3D(){
  let module=null,device=null;
  try{
    progress(8,"Starting the C/WASM simulation.");
    if(typeof window.CreateIronwakeModule!=="function")throw new Error("The WebAssembly module could not be loaded.");
    module=await window.CreateIronwakeModule({
      locateFile:path=>path.endsWith(".wasm")?"/game.wasm":path,
      print:m=>console.log("[Ironwake] "+m),printErr:m=>console.error("[Ironwake] "+m)
    });
    module._engine_init();module._engine_set_mode(0);
    const statePtr=module._malloc(STATE_FLOATS*4);
    if(!statePtr)throw new Error("Could not allocate simulation state.");
    setupInputs(module);

    progress(23,"Requesting a WebGPU adapter.");
    if(!navigator.gpu)throw new Error("WebGPU is unavailable in this browser.");
    const adapter=await navigator.gpu.requestAdapter({powerPreference:"high-performance"});
    if(!adapter)throw new Error("No compatible WebGPU adapter was found.");
    device=await adapter.requestDevice();
    const context=canvas.getContext("webgpu");
    if(!context)throw new Error("WebGPU canvas context creation failed.");
    const format=navigator.gpu.getPreferredCanvasFormat();

    progress(34,"Compiling the wave and coast shader.");
    const waterShader=await shaderModule(device,"/shaders/water.wgsl","Ironwake water");
    const waterPipeline=device.createRenderPipeline({
      label:"Water and coastal analytic scene",layout:"auto",
      vertex:{module:waterShader,entryPoint:"vs_main"},
      fragment:{module:waterShader,entryPoint:"fs_main",targets:[{format}]},
      primitive:{topology:"triangle-list",cullMode:"none"}
    });
    const waterUniform=device.createBuffer({label:"C simulation state",size:STATE_FLOATS*4,usage:GPUBufferUsage.UNIFORM|GPUBufferUsage.COPY_DST});
    const waterGroup=device.createBindGroup({layout:waterPipeline.getBindGroupLayout(0),entries:[{binding:0,resource:{buffer:waterUniform}}]});

    progress(47,"Uploading C-generated material maps and HDR environment.");
    const textureSize=module._engine_get_procedural_texture_size();
    const cubeSize=module._engine_get_cubemap_face_size();
    if(textureSize!==512||cubeSize!==256)throw new Error("Unexpected procedural asset dimensions.");
    const albedo=uploadRgba8(module,device,"_engine_get_albedo_texture",textureSize,"rock albedo");
    const normal=uploadRgba8(module,device,"_engine_get_normal_texture",textureSize,"rock tangent normal");
    const orm=uploadRgba8(module,device,"_engine_get_orm_texture",textureSize,"rock AO roughness metallic");
    const height=uploadRgba8(module,device,"_engine_get_height_texture",textureSize,"rock height");
    const environment=uploadEnvironment(module,device,cubeSize);
    const materialSampler=device.createSampler({addressModeU:"repeat",addressModeV:"repeat",magFilter:"linear",minFilter:"linear",mipmapFilter:"linear"});
    const environmentSampler=device.createSampler({addressModeU:"clamp-to-edge",addressModeV:"clamp-to-edge",magFilter:"linear",minFilter:"linear",mipmapFilter:"linear"});

    progress(59,"Compiling the instanced PBR and shadow pipelines.");
    const pbrShader=await shaderModule(device,"/shaders/pbr_instanced.wgsl","Ironwake PBR");
    const shadowShader=await shaderModule(device,"/shaders/shadow.wgsl","Ironwake shadow");
    const sceneUniform=device.createBuffer({label:"PBR view and sun matrices",size:44*4,usage:GPUBufferUsage.UNIFORM|GPUBufferUsage.COPY_DST});
    const shadowUniform=device.createBuffer({label:"Directional light view projection",size:16*4,usage:GPUBufferUsage.UNIFORM|GPUBufferUsage.COPY_DST});
    const instanceBuffer=device.createBuffer({label:"34 hardware instances",size:34*20*4,usage:GPUBufferUsage.VERTEX|GPUBufferUsage.COPY_DST});
    const vertexLayouts=[
      {arrayStride:32,stepMode:"vertex",attributes:[
        {shaderLocation:0,offset:0,format:"float32x3"},
        {shaderLocation:1,offset:12,format:"float32x3"},
        {shaderLocation:2,offset:24,format:"float32x2"}
      ]},
      {arrayStride:80,stepMode:"instance",attributes:[
        {shaderLocation:3,offset:0,format:"float32x4"},
        {shaderLocation:4,offset:16,format:"float32x4"},
        {shaderLocation:5,offset:32,format:"float32x4"},
        {shaderLocation:6,offset:48,format:"float32x4"},
        {shaderLocation:7,offset:64,format:"float32x4"}
      ]}
    ];
    const pbrPipeline=device.createRenderPipeline({
      label:"Instanced rock and signal beacon PBR",layout:"auto",
      vertex:{module:pbrShader,entryPoint:"vs_main",buffers:vertexLayouts},
      fragment:{module:pbrShader,entryPoint:"fs_main",targets:[{format}]},
      primitive:{topology:"triangle-list",cullMode:"none",frontFace:"ccw"},
      depthStencil:{format:"depth32float",depthWriteEnabled:true,depthCompare:"less"}
    });
    const shadowPipeline=device.createRenderPipeline({
      label:"Directional sunlight depth pass",layout:"auto",
      vertex:{module:shadowShader,entryPoint:"vs_main",buffers:[
        {arrayStride:32,stepMode:"vertex",attributes:[{shaderLocation:0,offset:0,format:"float32x3"}]},
        {arrayStride:80,stepMode:"instance",attributes:[
          {shaderLocation:1,offset:0,format:"float32x4"},
          {shaderLocation:2,offset:16,format:"float32x4"},
          {shaderLocation:3,offset:32,format:"float32x4"},
          {shaderLocation:4,offset:48,format:"float32x4"}
        ]}
      ]},
      primitive:{topology:"triangle-list",cullMode:"back",frontFace:"ccw"},
      depthStencil:{format:"depth32float",depthWriteEnabled:true,depthCompare:"less",depthBias:2,depthBiasSlopeScale:2}
    });
    const pbrGroupLayout=pbrPipeline.getBindGroupLayout(1);
    const materialTextures=[
      {binding:0,resource:albedo.createView()},
      {binding:1,resource:normal.createView()},
      {binding:2,resource:orm.createView()},
      {binding:3,resource:height.createView()},
      {binding:4,resource:materialSampler},
      {binding:5,resource:null},
      {binding:6,resource:environment.createView({dimension:"cube"})},
      {binding:7,resource:environmentSampler}
    ];
    const shadowBind=device.createBindGroup({
      layout:shadowPipeline.getBindGroupLayout(0),
      entries:[{binding:0,resource:{buffer:shadowUniform}}]
    });
    const pbrSceneBind=device.createBindGroup({
      layout:pbrPipeline.getBindGroupLayout(0),
      entries:[{binding:0,resource:{buffer:sceneUniform}}]
    });

    const sphere=meshSphere(18,12),cube=meshCube();
    const sphereVertex=vertexBuffer(device,sphere.vertices,"island low-poly sphere vertices");
    const sphereIndex=indexBuffer(device,sphere.indices,"island low-poly sphere indices");
    const cubeVertex=vertexBuffer(device,cube.vertices,"signal beacon vertices");
    const cubeIndex=indexBuffer(device,cube.indices,"signal beacon indices");
    const sphereCount=sphere.indices.length,cubeCount=cube.indices.length;
    const shadowSize=2048;
    const shadowTexture=device.createTexture({label:"2048 directional shadow map",size:{width:shadowSize,height:shadowSize,depthOrArrayLayers:1},format:"depth32float",usage:GPUTextureUsage.RENDER_ATTACHMENT|GPUTextureUsage.TEXTURE_BINDING});
    const shadowView=shadowTexture.createView();
    materialTextures[5]={binding:5,resource:shadowView};
    const materialGroup=device.createBindGroup({layout:pbrGroupLayout,entries:materialTextures});
    let depthTexture=null,depthView=null,depthWidth=0,depthHeight=0;

    function resize(){
      const dpr=Math.min(window.devicePixelRatio||1,2);
      const w=Math.max(1,Math.floor(canvas.clientWidth*dpr)),h=Math.max(1,Math.floor(canvas.clientHeight*dpr));
      if(canvas.width!==w||canvas.height!==h){
        canvas.width=w;canvas.height=h;
        context.configure({device,format,alphaMode:"opaque",usage:GPUTextureUsage.RENDER_ATTACHMENT});
      }
      if(!depthTexture||depthWidth!==w||depthHeight!==h){
        if(depthTexture)depthTexture.destroy();
        depthTexture=device.createTexture({label:"main depth buffer",size:{width:w,height:h,depthOrArrayLayers:1},format:"depth32float",usage:GPUTextureUsage.RENDER_ATTACHMENT});
        depthView=depthTexture.createView();depthWidth=w;depthHeight=h;
      }
    }
    function makeSceneMatrices(state){
      const pos=v3(state[4],state[5],state[6]);
      const yaw=state[8]+state[9],pitch=state[10];
      const forward=norm(v3(Math.sin(yaw)*Math.cos(pitch),Math.sin(pitch),-Math.cos(yaw)*Math.cos(pitch)));
      const eye=add(sub(pos,mul(forward,25)),v3(0,10,0));
      const target=add(pos,mul(forward,20));
      const view=lookAt(eye,target,v3(0,1,0));
      const projection=perspective(Math.PI/3,canvas.width/Math.max(1,canvas.height),0.1,1400);
      const viewProjection=matMul(projection,view);
      const sun=norm(v3(-0.38,0.46,-0.80));
      const lightEye=add(pos,mul(sun,320));
      const lightView=lookAt(lightEye,pos,v3(0,1,0));
      const lightProjection=ortho(-260,260,-260,260,1,700);
      const lightVP=matMul(lightProjection,lightView);
      const uniforms=new Float32Array(44);
      uniforms.set(viewProjection,0);uniforms.set(lightVP,16);
      uniforms.set([eye[0],eye[1],eye[2],1],32);
      uniforms.set([-sun[0],-sun[1],-sun[2],1.65],36);
      uniforms.set([1.0,0.91,0.78,1.0],40);
      return{uniforms,lightVP};
    }
    function drawInstances(pass,vertex,index,indices,first,count){
      pass.setVertexBuffer(0,vertex);pass.setVertexBuffer(1,instanceBuffer);pass.setIndexBuffer(index,"uint16");
      pass.drawIndexed(indices,count,0,0,first);
    }

    let previous=performance.now();
    progress(93,"Preparing instanced islands, signal beacons and sunlight shadows.");
    requestAnimationFrame(()=>overlay?.classList.add("hidden"));
    function frame(now){
      try {
      const dt=Math.min(FRAME_SECONDS_LIMIT,Math.max(0,(now-previous)/1000));previous=now;
      module._engine_step(dt);
      module._engine_copy_render_state(statePtr,STATE_FLOATS);
      const state=new Float32Array(module.HEAPF32.buffer,statePtr,STATE_FLOATS);
      state[0]=canvas.width;state[1]=canvas.height;
      const instanceData=buildInstances(state);
      device.queue.writeBuffer(instanceBuffer,0,instanceData);
      device.queue.writeBuffer(waterUniform,0,new Float32Array(state));
      const matrices=makeSceneMatrices(state);
      device.queue.writeBuffer(sceneUniform,0,matrices.uniforms);
      device.queue.writeBuffer(shadowUniform,0,matrices.lightVP);
      updateHud(module,state);

      const surfaceView=context.getCurrentTexture().createView();
      const encoder=device.createCommandEncoder({label:"Ironwake multi-pass scene"});
      const shadowPass=encoder.beginRenderPass({depthStencilAttachment:{
        view:shadowView,depthClearValue:1.0,depthLoadOp:"clear",depthStoreOp:"store"
      }});
      shadowPass.setPipeline(shadowPipeline);shadowPass.setBindGroup(0,shadowBind);
      drawInstances(shadowPass,sphereVertex,sphereIndex,sphereCount,0,24);
      drawInstances(shadowPass,cubeVertex,cubeIndex,cubeCount,24,10);
      shadowPass.end();

      const waterPass=encoder.beginRenderPass({colorAttachments:[{
        view:surfaceView,clearValue:{r:0.012,g:0.055,b:0.073,a:1},loadOp:"clear",storeOp:"store"
      }]});
      waterPass.setPipeline(waterPipeline);waterPass.setBindGroup(0,waterGroup);waterPass.draw(3,1,0,0);waterPass.end();

      const objectsPass=encoder.beginRenderPass({
        colorAttachments:[{view:surfaceView,loadOp:"load",storeOp:"store"}],
        depthStencilAttachment:{view:depthView,depthClearValue:1.0,depthLoadOp:"clear",depthStoreOp:"store"}
      });
      objectsPass.setPipeline(pbrPipeline);
      objectsPass.setBindGroup(0,pbrSceneBind);
      objectsPass.setBindGroup(1,materialGroup);
      drawInstances(objectsPass,sphereVertex,sphereIndex,sphereCount,0,24);
      drawInstances(objectsPass,cubeVertex,cubeIndex,cubeCount,24,10);
      objectsPass.end();
      device.queue.submit([encoder.finish()]);
      requestAnimationFrame(frame);
      } catch(error) {
        console.error("[Ironwake WebGPU frame]",error);
        try { module._engine_shutdown(); } catch(cleanupError) { console.warn("[Ironwake WebGPU cleanup]",cleanupError); }
        try { module._free(statePtr); } catch(cleanupError) { console.warn("[Ironwake WebGPU memory cleanup]",cleanupError); }
        try { device.destroy(); } catch(cleanupError) { console.warn("[Ironwake WebGPU device cleanup]",cleanupError); }
        progress(96,"WebGPU frame failed; switching to the compatibility renderer.");
        import("/webgl2-fallback.js").catch(fallbackError=>{
          console.error("[Ironwake compatibility renderer]",fallbackError);
          fail("Both renderers failed: "+(fallbackError?.message||String(fallbackError)));
        });
      }
    }
    resize();const observer=new ResizeObserver(resize);observer.observe(canvas);
    requestAnimationFrame(frame);
    window.addEventListener("beforeunload",()=>{
      observer.disconnect();module._engine_shutdown();module._free(statePtr);device.destroy();
    },{once:true});
  }catch(error){
    console.error("[Ironwake WebGPU]",error);
    progress(96,"WebGPU unavailable or failed; starting WebGL 2 compatibility renderer.");
    await import("/webgl2-fallback.js");
  }
}
boot3D();
