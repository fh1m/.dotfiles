#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform Palette {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 accent;
};

layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 pixel = texture(source, qt_TexCoord0);
    vec3 rgb = pixel.rgb / max(pixel.a, 0.001);
    // Select the drawn magenta trim. Warm skin, neutrals and cool shadows
    // stay intact, and the original brightness variation survives the tint.
    float trim = smoothstep(0.07, 0.25, min(rgb.r, rgb.b) - rgb.g)
               * smoothstep(0.02, 0.17, rgb.r - rgb.b);
    float lightness = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
    float accentLightness = dot(accent.rgb, vec3(0.2126, 0.7152, 0.0722));
    vec3 tinted = clamp(accent.rgb + vec3(lightness - accentLightness), 0.0, 1.0);
    fragColor = vec4(mix(rgb, tinted, trim) * pixel.a, pixel.a) * qt_Opacity;
}
