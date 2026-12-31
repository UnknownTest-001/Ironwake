const WIDTH=800;
const HEIGHT=600;
const BYTES=WIDTH*HEIGHT*4;
const canvas=document.getElementById("radar-canvas");
const ctx=canvas.getContext("2d",{alpha:false});
const ui={
  status:document.getElementById("status-message"),
  hull:document.getElementById("hull-value"),
  heading:document.getElementById("heading-value"),
  score:document.getElementById("score-value"),
  time:document.getElementById("time-value")
};
function clock(value){
  const n=Math.floor((value*1440)%1440);
  return String(Math.floor(n/60)).padStart(2,"0")+":"+String(n%60).padStart(2,"0");
}
function setupInput(module){
  const codes=new Map([
    ["KeyW",0],["ArrowUp",0],["KeyS",1],["ArrowDown",1],["KeyA",2],["ArrowLeft",2],
    ["KeyD",3],["ArrowRight",3],["Space",4],["ShiftLeft",4],["ControlLeft",5],["KeyX",5],["KeyE",6]
  ]);
  const held=new Set();
  window.addEventListener("keydown",(e)=>{
    if(e.code==="Escape"){window.location.href="/";return;}
    const action=codes.get(e.code);
    if(action!==undefined){e.preventDefault();if(!held.has(e.code))module._engine_set_key(action,1);held.add(e.code);}
  });
  window.addEventListener("keyup",(e)=>{
    const action=codes.get(e.code);
    if(action!==undefined){held.delete(e.code);module._engine_set_key(action,0);}
  });
  window.addEventListener("blur",()=>{
    for(const code of held){const action=codes.get(code);if(action!==undefined)module._engine_set_key(action,0);}
    held.clear();
  });
}
async function boot2D(){
  try{
    if(typeof window.CreateIronwakeModule!=="function")throw new Error("The WebAssembly module failed to load.");
    const module=await window.CreateIronwakeModule({
      locateFile:(path)=>path.endsWith(".wasm")?"/game.wasm":path,
      print:(m)=>console.log("[Ironwake] "+m),
      printErr:(m)=>console.error("[Ironwake] "+m)
    });
    module._engine_init();module._engine_set_mode(1);setupInput(module);
    const pointer=module._engine_get_2d_framebuffer();
    if(!pointer)throw new Error("The C navigation framebuffer was not allocated.");
    const imageData=new ImageData(WIDTH,HEIGHT);
    let previous=performance.now();
    function frame(now){
      const dt=Math.min(.05,Math.max(0,(now-previous)/1000));previous=now;
      module._engine_step(dt);
      const pixels=new Uint8ClampedArray(module.HEAPU8.buffer,pointer,BYTES);
      imageData.data.set(pixels);ctx.putImageData(imageData,0,0);
      const heading=((module._engine_get_heading()*180/Math.PI)%360+360)%360;
      ui.hull.textContent=String(Math.round(module._engine_get_hull_integrity()))+"%";
      ui.heading.textContent=String(Math.round(heading)).padStart(3,"0")+"°";
      ui.score.textContent=String(module._engine_get_score());
      ui.time.textContent=clock(module._engine_get_time_of_day());
      requestAnimationFrame(frame);
    }
    ui.status.textContent="C/WASM navigation core running · 800 × 600";
    requestAnimationFrame(frame);
    window.addEventListener("beforeunload",()=>module._engine_shutdown(),{once:true});
  }catch(error){console.error(error);ui.status.textContent=error?.message||"The 2D navigation mode could not start.";}
}
boot2D();
