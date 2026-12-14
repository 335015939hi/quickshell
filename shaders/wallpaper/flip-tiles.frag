#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    vec2 resolution;
    vec4 matugenPrimary;
    vec4 matugenSecondary;
    vec4 matugenTertiary;
    vec4 matugenSurface;
    vec4 matugenOnSurface;
};
layout(binding = 1) uniform sampler2D fromSource;
layout(binding = 2) uniform sampler2D toSource;
float hash21(vec2 p) {
    p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y);
}
float noise21(vec2 p) {
    vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),
               mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0,1.0)),f.x),f.y);
}
float fbm(vec2 p) {
    float v=0.0,a=0.5; for(int i=0;i<4;++i){v+=noise21(p)*a;p=p*2.03+17.1;a*=0.5;} return v;
}
vec2 rotate2d(vec2 p,float a) {
    float c=cos(a),s=sin(a); return mat2(c,-s,s,c)*p;
}
void main() {
    vec2 uv=clamp(qt_TexCoord0,vec2(0.0),vec2(1.0));
    float aspect=resolution.x/max(resolution.y,1.0);
    vec2 centered=(uv-0.5)*vec2(aspect,1.0);
    float p=clamp(progress,0.0,1.0);
    vec4 oldColor=texture(fromSource,uv);
    vec4 newColor=texture(toSource,uv);
    float mask=p;
    vec3 paletteAnchor=(matugenPrimary.rgb+matugenSecondary.rgb+matugenTertiary.rgb
        +matugenSurface.rgb+matugenOnSurface.rgb)*0.2;
    newColor.rgb=mix(newColor.rgb,paletteAnchor,0.000001*p*(1.0-p));
vec2 g=uv*vec2(14.0,9.0),c=floor(g),q=fract(g)-0.5; float delay=0.08+hash21(c)*0.74; float t=clamp((p-delay)/(1.0-delay),0.0,1.0),w=abs(cos(3.14159*t)); vec2 q2=(c+vec2(q.x/max(w,0.06)+0.5,q.y+0.5))/vec2(14.0,9.0); vec2 tileUv=clamp(q2,0.0,1.0); vec4 oldTile=texture(fromSource,tileUv),newTile=texture(toSource,tileUv); newColor=mix(oldTile,newTile,smoothstep(0.46,0.54,t)); mask=smoothstep(0.0,0.12,t); newColor.rgb*=0.65+0.35*w; newColor.rgb=mix(newColor.rgb,matugenSurface.rgb,(1.0-w)*sin(3.14159*p)*0.2);
    if (p <= 0.0) mask=0.0;
    else if (p >= 1.0) mask=1.0;
    fragColor=mix(oldColor,newColor,clamp(mask,0.0,1.0))*qt_Opacity;
}
