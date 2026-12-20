#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform PoseBlend {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 areaA;
    vec4 areaB;
    vec4 atlasA;
    vec4 atlasB;
    float weight;
};
layout(binding = 1) uniform sampler2D atlas;

vec4 readPose(vec4 area, vec4 region) {
    vec2 local = (qt_TexCoord0 - area.xy) / max(area.zw, vec2(.00001));
    if (any(lessThan(local, vec2(0.0))) || any(greaterThan(local, vec2(1.0))))
        return vec4(0.0);
    return texture(atlas, region.xy + region.zw * local);
}

void main() {
    // Qt textures are premultiplied. Blend once so two overlapping poses
    // retain their opacity while their silhouettes transition.
    fragColor = mix(readPose(areaA, atlasA), readPose(areaB, atlasB), weight) * qt_Opacity;
}
