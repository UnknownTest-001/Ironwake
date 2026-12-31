#include "math3d.h"
#include <math.h>
Vec2 vec2_make(float x,float y){return (Vec2){x,y};}
Vec2 vec2_add(Vec2 a,Vec2 b){return vec2_make(a.x+b.x,a.y+b.y);}
Vec2 vec2_sub(Vec2 a,Vec2 b){return vec2_make(a.x-b.x,a.y-b.y);}
Vec2 vec2_scale(Vec2 v,float s){return vec2_make(v.x*s,v.y*s);}
float vec2_dot(Vec2 a,Vec2 b){return a.x*b.x+a.y*b.y;}
float vec2_length(Vec2 v){return sqrtf(vec2_dot(v,v));}
Vec2 vec2_normalize(Vec2 v){float n=vec2_length(v);return n>1e-7f?vec2_scale(v,1.0f/n):vec2_make(0,0);}
Vec3 vec3_make(float x,float y,float z){return (Vec3){x,y,z};}
Vec3 vec3_add(Vec3 a,Vec3 b){return vec3_make(a.x+b.x,a.y+b.y,a.z+b.z);}
Vec3 vec3_sub(Vec3 a,Vec3 b){return vec3_make(a.x-b.x,a.y-b.y,a.z-b.z);}
Vec3 vec3_scale(Vec3 v,float s){return vec3_make(v.x*s,v.y*s,v.z*s);}
Vec3 vec3_mul(Vec3 a,Vec3 b){return vec3_make(a.x*b.x,a.y*b.y,a.z*b.z);}
float vec3_dot(Vec3 a,Vec3 b){return a.x*b.x+a.y*b.y+a.z*b.z;}
Vec3 vec3_cross(Vec3 a,Vec3 b){return vec3_make(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);}
float vec3_length(Vec3 v){return sqrtf(vec3_dot(v,v));}
Vec3 vec3_normalize(Vec3 v){float n=vec3_length(v);return n>1e-7f?vec3_scale(v,1.0f/n):vec3_make(0,1,0);}
Vec3 vec3_lerp(Vec3 a,Vec3 b,float t){return vec3_add(a,vec3_scale(vec3_sub(b,a),t));}
Mat4 mat4_identity(void){Mat4 o={{0}};o.m[0]=o.m[5]=o.m[10]=o.m[15]=1;return o;}
Mat4 mat4_mul(Mat4 a,Mat4 b){Mat4 o={{0}};for(int c=0;c<4;c++)for(int r=0;r<4;r++)for(int k=0;k<4;k++)o.m[c*4+r]+=a.m[k*4+r]*b.m[c*4+k];return o;}
Mat4 mat4_translate(Vec3 t){Mat4 o=mat4_identity();o.m[12]=t.x;o.m[13]=t.y;o.m[14]=t.z;return o;}
Mat4 mat4_scale(Vec3 s){Mat4 o=mat4_identity();o.m[0]=s.x;o.m[5]=s.y;o.m[10]=s.z;return o;}
Mat4 mat4_rotate_y(float a){Mat4 o=mat4_identity();float c=cosf(a),s=sinf(a);o.m[0]=c;o.m[2]=-s;o.m[8]=s;o.m[10]=c;return o;}
Mat4 mat4_perspective_rh(float f,float aspect,float n,float z){Mat4 o={{0}};if(aspect<=0||n<=0||z<=n)return mat4_identity();float q=1.0f/tanf(f*0.5f);o.m[0]=q/aspect;o.m[5]=q;o.m[10]=z/(n-z);o.m[11]=-1;o.m[14]=z*n/(n-z);return o;}
Mat4 mat4_look_at_rh(Vec3 eye,Vec3 target,Vec3 up){Vec3 f=vec3_normalize(vec3_sub(target,eye)),r=vec3_normalize(vec3_cross(f,up)),u=vec3_cross(r,f);Mat4 o=mat4_identity();o.m[0]=r.x;o.m[4]=r.y;o.m[8]=r.z;o.m[1]=u.x;o.m[5]=u.y;o.m[9]=u.z;o.m[2]=-f.x;o.m[6]=-f.y;o.m[10]=-f.z;o.m[12]=-vec3_dot(r,eye);o.m[13]=-vec3_dot(u,eye);o.m[14]=vec3_dot(f,eye);return o;}
Vec4 mat4_transform_vec4(Mat4 m,Vec4 v){return (Vec4){m.m[0]*v.x+m.m[4]*v.y+m.m[8]*v.z+m.m[12]*v.w,m.m[1]*v.x+m.m[5]*v.y+m.m[9]*v.z+m.m[13]*v.w,m.m[2]*v.x+m.m[6]*v.y+m.m[10]*v.z+m.m[14]*v.w,m.m[3]*v.x+m.m[7]*v.y+m.m[11]*v.z+m.m[15]*v.w};}
Vec3 mat4_transform_point(Mat4 m,Vec3 p){Vec4 v=mat4_transform_vec4(m,(Vec4){p.x,p.y,p.z,1});if(fabsf(v.w)<1e-7f)return vec3_make(v.x,v.y,v.z);return vec3_make(v.x/v.w,v.y/v.w,v.z/v.w);}
static Plane normalize_plane(Plane p){float n=vec3_length(p.normal);if(n>1e-7f){p.normal=vec3_scale(p.normal,1/n);p.distance/=n;}return p;}
Frustum frustum_from_view_projection(Mat4 m){Frustum f;f.planes[0]=normalize_plane((Plane){vec3_make(m.m[3]+m.m[0],m.m[7]+m.m[4],m.m[11]+m.m[8]),m.m[15]+m.m[12]});f.planes[1]=normalize_plane((Plane){vec3_make(m.m[3]-m.m[0],m.m[7]-m.m[4],m.m[11]-m.m[8]),m.m[15]-m.m[12]});f.planes[2]=normalize_plane((Plane){vec3_make(m.m[3]+m.m[1],m.m[7]+m.m[5],m.m[11]+m.m[9]),m.m[15]+m.m[13]});f.planes[3]=normalize_plane((Plane){vec3_make(m.m[3]-m.m[1],m.m[7]-m.m[5],m.m[11]-m.m[9]),m.m[[15]-m.m[13]});f.planes[4]=normalize_plane((Plane){vec3_make(m.m[2],m.m[6],m.m[10]),m.m[14]});f.planes[5]=normalize_plane((Plane){vec3_make(m.m[3]-m.m[2],m.m[7]-m.m[6],m.m[11]-m.m[10]),m.m[15]-m.m[14]});return f;}
bool frustum_sphere_visible(const Frustum *f,Vec3 c,float r){if(!f)return true;for(int i=0;i<6;i++)if(vec3_dot(f->planes[i].normal,c)+f->planes[i].distance < -r)return false;return true;}
float math3d_clampf(float v,float lo,float hi){return v<lo?lo:(v>hi?hi:v);}
float math3d_lerpf(float a,float b,float t){return a+(b-a)*t;}
