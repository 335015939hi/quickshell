#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float randomSeed;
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
vec2 c=floor(uv*resolution/24.0); vec2 seedOffset=vec2(randomSeed*127.1,randomSeed*311.7); float n=hash21(c+seedOffset); float b=mix(24.0,1.0,p); vec2 pixelUv=(floor(uv*resolution/b)+0.5)*b/resolution; vec2 q=mix(pixelUv,uv,p); newColor=texture(toSource,clamp(q,0.0,1.0)); float threshold=mix(-0.05,1.05,p); mask=smoothstep(n-0.045,n+0.045,threshold);
    if (p <= 0.0) mask=0.0;
    else if (p >= 1.0) mask=1.0;
    fragColor=mix(oldColor,newColor,clamp(mask,0.0,1.0))*qt_Opacity;
}
