#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <SDL.h>
#include <SDL_syswm.h>
#include <webgpu/webgpu.h>
#include "renderer.h"
#include "engine.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    WGPUInstance instance;
    WGPUSurface surface;
    WGPUAdapter adapter;
    WGPUDevice device;
    WGPUQueue queue;
    WGPUTextureFormat format;
    WGPURenderPipeline pipeline;
    WGPUBindGroupLayout bind_layout;
    WGPUPipelineLayout pipeline_layout;
    WGPUBindGroup bind_group;
    WGPUBuffer uniforms;
    int width;
    int height;
    bool ready;
} RendererState;
static RendererState g_r;

typedef struct { WGPUAdapter value; } AdapterResult;
typedef struct { WGPUDevice value; } DeviceResult;
static void adapter_done(WGPURequestAdapterStatus status,WGPUAdapter adapter,WGPUStringView message,void *u1,void *u2){
    (void)message;(void)u2;AdapterResult *r=(AdapterResult*)u1;if(status==WGPURequestAdapterStatus_Success)r->value=adapter;
}
static void device_done(WGPURequestDeviceStatus status,WGPUDevice device,WGPUStringView message,void *u1,void *u2){
    (void)message;(void)u2;DeviceResult *r=(DeviceResult*)u1;if(status==WGPURequestDeviceStatus_Success)r->value=device;
}
static bool wait_future(WGPUInstance instance,WGPUFuture future){
    WGPUFutureWaitInfo wait=WGPU_FUTURE_WAIT_INFO_INIT;wait.future=future;
    WGPUWaitStatus status=wgpuInstanceWaitAny(instance,1,&wait,UINT64_MAX);
    return status==WGPUWaitStatus_Success && wait.completed;
}
static char *read_text(const char *path){
    FILE *f=fopen(path,"rb");if(!f)return NULL;
    if(fseek(f,0,SEEK_END)!=0){fclose(f);return NULL;}long size=ftell(f);rewind(f);
    if(size<=0){fclose(f);return NULL;}char *data=(char*)malloc((size_t)size+1);if(!data){fclose(f);return NULL;}
    size_t n=fread(data,1,(size_t)size,f);fclose(f);data[n]='\0';return data;
}
static WGPUStringView sv(const char *s){return (WGPUStringView){s,WGPU_STRLEN};}
static bool create_water_pipeline(void){
    char *code=read_text("shaders/water.wgsl");
    if(!code){fprintf(stderr,"Ironwake: unable to load shaders/water.wgsl\n");return false;}
    WGPUShaderSourceWGSL wgsl=WGPU_SHADER_SOURCE_WGSL_INIT;wgsl.code.data=code;wgsl.code.length=WGPU_STRLEN;
    WGPUShaderModuleDescriptor shader_desc=WGPU_SHADER_MODULE_DESCRIPTOR_INIT;shader_desc.nextInChain=&wgsl.chain;
    WGPUShaderModule shader=wgpuDeviceCreateShaderModule(g_r.device,&shader_desc);free(code);if(!shader)return false;

    WGPUBindGroupLayoutEntry uniform_entry=WGPU_BIND_GROUP_LAYOUT_ENTRY_INIT;
    uniform_entry.binding=0;uniform_entry.visibility=WGPUShaderStage_Vertex|WGPUShaderStage_Fragment;
    uniform_entry.buffer.type=WGPUBufferBindingType_Uniform;uniform_entry.buffer.minBindingSize=IW_RENDER_STATE_FLOATS*sizeof(float);
    WGPUBindGroupLayoutDescriptor bgl_desc=WGPU_BIND_GROUP_LAYOUT_DESCRIPTOR_INIT;
    bgl_desc.entryCount=1;bgl_desc.entries=&uniform_entry;
    g_r.bind_layout=wgpuDeviceCreateBindGroupLayout(g_r.device,&bgl_desc);
    if(!g_r.bind_layout){wgpuShaderModuleRelease(shader);return false;}

    WGPUPipelineLayoutDescriptor layout_desc=WGPU_PIPELINE_LAYOUT_DESCRIPTOR_INIT;
    layout_desc.bindGroupLayoutCount=1;layout_desc.bindGroupLayouts=&g_r.bind_layout;
    g_r.pipeline_layout=wgpuDeviceCreatePipelineLayout(g_r.device,&layout_desc);
    if(!g_r.pipeline_layout){wgpuShaderModuleRelease(shader);return false;}

    WGPUColorTargetState target=WGPU_COLOR_TARGET_STATE_INIT;
    target.format=g_r.format;target.writeMask=WGPUColorWriteMask_All;
    WGPUFragmentState fragment=WGPU_FRAGMENT_STATE_INIT;
    fragment.module=shader;fragment.entryPoint=sv("fs_main");fragment.targetCount=1;fragment.targets=&target;
    WGPUVertexState vertex=WGPU_VERTEX_STATE_INIT;
    vertex.module=shader;vertex.entryPoint=sv("vs_main");
    WGPURenderPipelineDescriptor desc=WGPU_RENDER_PIPELINE_DESCRIPTOR_INIT;
    desc.layout=g_r.pipeline_layout;desc.vertex=vertex;desc.fragment=&fragment;
    desc.primitive.topology=WGPUPrimitiveTopology_TriangleList;
    desc.primitive.frontFace=WGPUFrontFace_CCW;desc.primitive.cullMode=WGPUCullMode_None;
    desc.multisample.count=1;
    g_r.pipeline=wgpuDeviceCreateRenderPipeline(g_r.device,&desc);
    wgpuShaderModuleRelease(shader);
    return g_r.pipeline!=NULL;
}
static void configure_surface(void){
    WGPUSurfaceConfiguration config=WGPU_SURFACE_CONFIGURATION_INIT;
    config.device=g_r.device;config.format=g_r.format;config.usage=WGPUTextureUsage_RenderAttachment;
    config.width=(uint32_t)g_r.width;config.height=(uint32_t)g_r.height;
    config.presentMode=WGPUPresentMode_Fifo;config.alphaMode=WGPUCompositeAlphaMode_Auto;
    wgpuSurfaceConfigure(g_r.surface,&config);
}
bool renderer_init(struct SDL_Window *window){
    memset(&g_r,0,sizeof(g_r));g_r.width=1600;g_r.height=900;
    SDL_SysWMinfo wm;SDL_VERSION(&wm.version);
    if(!SDL_GetWindowWMInfo((SDL_Window*)window,&wm)||wm.subsystem!=SDL_SYSWM_WINDOWS){
        fprintf(stderr,"Ironwake's native WebGPU surface currently requires the Windows SDL backend.\n");return false;
    }
    WGPUInstanceDescriptor instance_desc=WGPU_INSTANCE_DESCRIPTOR_INIT;
    g_r.instance=wgpuCreateInstance(&instance_desc);if(!g_r.instance)return false;
    WGPUSurfaceSourceWindowsHWND source=WGPU_SURFACE_SOURCE_WINDOWS_HWND_INIT;
    source.hinstance=GetModuleHandleA(NULL);source.hwnd=wm.info.win.window;
    WGPUSurfaceDescriptor surface_desc=WGPU_SURFACE_DESCRIPTOR_INIT;surface_desc.nextInChain=&source.chain;
    g_r.surface=wgpuInstanceCreateSurface(g_r.instance,&surface_desc);if(!g_r.surface)return false;

    WGPURequestAdapterOptions options=WGPU_REQUEST_ADAPTER_OPTIONS_INIT;options.compatibleSurface=g_r.surface;
    AdapterResult ar={NULL};WGPURequestAdapterCallbackInfo acb=WGPU_REQUEST_ADAPTER_CALLBACK_INFO_INIT;
    acb.mode=WGPUCallbackMode_WaitAnyOnly;acb.callback=adapter_done;acb.userdata1=&ar;
    WGPUFuture adapter_future=wgpuInstanceRequestAdapter(g_r.instance,&options,acb);
    if(!wait_future(g_r.instance,adapter_future)||!ar.value){fprintf(stderr,"Ironwake: no compatible WebGPU adapter.\n");return false;}
    g_r.adapter=ar.value;

    WGPUDeviceDescriptor dd=WGPU_DEVICE_DESCRIPTOR_INIT;dd.label=sv("Ironwake WebGPU device");
    DeviceResult dr={NULL};WGPURequestDeviceCallbackInfo dcb=WGPU_REQUEST_DEVICE_CALLBACK_INFO_INIT;
    dcb.mode=WGPUCallbackMode_WaitAnyOnly;dcb.callback=device_done;dcb.userdata1=&dr;
    WGPUFuture device_future=wgpuAdapterRequestDevice(g_r.adapter,&dd,dcb);
    if(!wait_future(g_r.instance,device_future)||!dr.value){fprintf(stderr,"Ironwake: WebGPU device request failed.\n");return false;}
    g_r.device=dr.value;g_r.queue=wgpuDeviceGetQueue(g_r.device);if(!g_r.queue)return false;

    WGPUSurfaceCapabilities caps=WGPU_SURFACE_CAPABILITIES_INIT;
    if(wgpuSurfaceGetCapabilities(g_r.surface,g_r.adapter,&caps)!=WGPUStatus_Success||caps.formatCount==0){fprintf(stderr,"Ironwake: surface has no supported formats.\n");return false;}
    g_r.format=caps.formats[0];wgpuSurfaceCapabilitiesFreeMembers(caps);
    configure_surface();

    WGPUBufferDescriptor buffer_desc=WGPU_BUFFER_DESCRIPTOR_INIT;
    buffer_desc.label=sv("Ironwake simulation uniforms");
    buffer_desc.usage=WGPUBufferUsage_Uniform|WGPUBufferUsage_CopyDst;
    buffer_desc.size=(uint64_t)IW_RENDER_STATE_FLOATS*sizeof(float);
    g_r.uniforms=wgpuDeviceCreateBuffer(g_r.device,&buffer_desc);
    if(!g_r.uniforms||!create_water_pipeline())return false;

    WGPUBindGroupEntry entry=WGPU_BIND_GROUP_ENTRY_INIT;
    entry.binding=0;entry.buffer=g_r.uniforms;entry.offset=0;entry.size=(uint64_t)IW_RENDER_STATE_FLOATS*sizeof(float);
    WGPUBindGroupDescriptor group_desc=WGPU_BIND_GROUP_DESCRIPTOR_INIT;
    group_desc.layout=g_r.bind_layout;group_desc.entryCount=1;group_desc.entries=&entry;
    g_r.bind_group=wgpuDeviceCreateBindGroup(g_r.device,&group_desc);
    g_r.ready=g_r.bind_group!=NULL;
    return g_r.ready;
}
void renderer_render(const GameState *game,const PlayerState *player,const GameTime *time,const ProceduralAssets *assets){
    (void)game;(void)player;(void)time;(void)assets;if(!g_r.ready)return;
    float values[IW_RENDER_STATE_FLOATS];engine_copy_render_state(values,IW_RENDER_STATE_FLOATS);
    values[0]=(float)g_r.width;values[1]=(float)g_r.height;
    wgpuQueueWriteBuffer(g_r.queue,g_r.uniforms,0,values,sizeof(values));
    WGPUSurfaceTexture surface_texture=WGPU_SURFACE_TEXTURE_INIT;
    wgpuSurfaceGetCurrentTexture(g_r.surface,&surface_texture);
    if(surface_texture.status!=WGPUSurfaceGetCurrentTextureStatus_SuccessOptimal&&surface_texture.status!=WGPUSurfaceGetCurrentTextureStatus_SuccessSuboptimal)return;
    WGPUTextureView view=wgpuTextureCreateView(surface_texture.texture,NULL);
    if(!view){wgpuTextureRelease(surface_texture.texture);return;}
    WGPURenderPassColorAttachment color=WGPU_RENDER_PASS_COLOR_ATTACHMENT_INIT;
    color.view=view;color.loadOp=WGPULoadOp_Clear;color.storeOp=WGPUStoreOp_Store;
    color.clearValue=(WGPUColor){0.014,0.060,0.082,1.0};
    WGPURenderPassDescriptor pass_desc=WGPU_RENDER_PASS_DESCRIPTOR_INIT;
    pass_desc.colorAttachmentCount=1;pass_desc.colorAttachments=&color;
    WGPUCommandEncoder encoder=wgpuDeviceCreateCommandEncoder(g_r.device,NULL);
    WGPURenderPassEncoder pass=wgpuCommandEncoderBeginRenderPass(encoder,&pass_desc);
    wgpuRenderPassEncoderSetPipeline(pass,g_r.pipeline);
    wgpuRenderPassEncoderSetBindGroup(pass,0,g_r.bind_group,0,NULL);
    wgpuRenderPassEncoderDraw(pass,3,1,0,0);
    wgpuRenderPassEncoderEnd(pass);
    WGPUCommandBuffer command=wgpuCommandEncoderFinish(encoder,NULL);
    wgpuQueueSubmit(g_r.queue,1,&command);
    wgpuSurfacePresent(g_r.surface);
    wgpuCommandBufferRelease(command);wgpuRenderPassEncoderRelease(pass);wgpuCommandEncoderRelease(encoder);
    wgpuTextureViewRelease(view);wgpuTextureRelease(surface_texture.texture);
}
void renderer_resize(int width,int height){if(!g_r.ready||width<1||height<1)return;g_r.width=width;g_r.height=height;configure_surface();}
void renderer_shutdown(void){
    if(g_r.bind_group)wgpuBindGroupRelease(g_r.bind_group);
    if(g_r.pipeline)wgpuRenderPipelineRelease(g_r.pipeline);
    if(g_r.pipeline_layout)wgpuPipelineLayoutRelease(g_r.pipeline_layout);
    if(g_r.bind_layout)wgpuBindGroupLayoutRelease(g_r.bind_layout);
    if(g_r.uniforms)wgpuBufferRelease(g_r.uniforms);
    if(g_r.queue)wgpuQueueRelease(g_r.queue);
    if(g_r.device)wgpuDeviceRelease(g_r.device);
    if(g_r.adapter)wgpuAdapterRelease(g_r.adapter);
    if(g_r.surface)wgpuSurfaceRelease(g_r.surface);
    if(g_r.instance)wgpuInstanceRelease(g_r.instance);
    memset(&g_r,0,sizeof(g_r));
}
