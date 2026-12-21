#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform Palette {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 accent;
    vec4 frameUv;
};

layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 pixel = texture(source, frameUv.xy + qt_TexCoord0 * frameUv.zw);
    vec3 rgb = pixel.rgb / max(pixel.a, 0.001);
    // Select the drawn magenta trim. Warm skin, neutrals and cool shadows
    // stay intact, and the original brightness variation survives the tint.
    float redFamily = smoothstep(0.055, 0.25, rgb.r - rgb.g)
                    * smoothstep(-0.075, 0.075, rgb.r - rgb.b);
    float coolRed = smoothstep(-0.045, 0.035, rgb.b - rgb.g);
    float saturatedRed = smoothstep(0.32, 0.65, rgb.r - rgb.g)
                       * (1.0 - smoothstep(0.20, 0.36, rgb.g));
    float trim = redFamily * max(coolRed, saturatedRed);
    float lightness = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
    float accentLightness = dot(accent.rgb, vec3(0.2126, 0.7152, 0.0722));
    vec3 tinted = clamp(accent.rgb + vec3(lightness - accentLightness), 0.0, 1.0);
    fragColor = vec4(mix(rgb, tinted, trim) * pixel.a, pixel.a) * qt_Opacity;
}
