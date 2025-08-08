shader_type spatial;
render_mode unshaded;
render_mode cull_disabled;
render_mode world_vertex_coords;

#define RayHit float

#include "noise.gdshaderinc"

float scene(vec3 p, float lod) {
  return smoothstep(0.5, 1.0, fbm(p / 100.0, mix(3, 1, lod)) * 0.5 + 0.5)
    * smoothstep(0, 100, p.y)
    * smoothstep(500, 100, p.y)
    ;
}

#define MAX_STEPS 500

uniform sampler2D blue_noise_tex;

uniform bool use_blue_noise = true;

vec4 ray_march (vec3 ro, vec3 rd, float max_d, vec3 cp, vec3 sd, vec2 uv) {
  float depth = 0.0;
  float step_size = max_d / float(MAX_STEPS);
  if (use_blue_noise) {
    float blue = texture(blue_noise_tex, 1.0 * uv / vec2(textureSize(blue_noise_tex, 0))).r;
    depth += fract(blue) * step_size;
  }
  vec4 res = vec4(0);
  for (int i = 0; i < MAX_STEPS; ++i) {
    vec3 p = ro + depth * normalize(rd);
    float lod = pow(smoothstep(0.0, 1000.0, depth), 0.5);
    float density = scene(p, lod);
    if (density > 0.0) {
      float diffuse = clamp((density - scene(p + 20.0 * sd, lod)) / 0.3, 0, 1);
      //float diffuse = 0.0;
      vec3 lin = vec3(0.60,0.60,0.75) * 1.1 + 0.8 * vec3(1.0,0.6,0.3) * diffuse;
      vec4 color = vec4(mix(vec3(1), vec3(0), density), density);
      color.rgb *= lin;
      color.rgb *= color.a;
      res += color * (1.0 - res.a);
    }
    depth += step_size;
  }
  return res;
}

void vertex() {
  VERTEX += CAMERA_POSITION_WORLD;
}

void fragment() {// construct the ray in view space
  vec3 ray_direction = normalize(-VIEW);
  //vec3 ray_origin_view = VERTEX - ray_direction * VERTEX.z/ray_direction.z;
  vec3 ray_origin = vec3(0);

  // transform ray to model space
  mat4 inv_modelview = inverse(VIEW_MATRIX);
  ray_origin = (inv_modelview * vec4(ray_origin, 1)).xyz;
  ray_direction = normalize( mat3(inv_modelview) * ray_direction);

  vec4 hit = ray_march(
    ray_origin + 100.0 * vec3(1, 0, 0) * TIME,
    ray_direction,
    8000.0,
    CAMERA_POSITION_WORLD,
    normalize(vec3(0, 1, 0)),
    FRAGCOORD.xy
  );
  
  ALBEDO = hit.rgb;
  ALPHA = hit.a;
  //ALPHA = clamp(surface_hit, 0, 1);
}
