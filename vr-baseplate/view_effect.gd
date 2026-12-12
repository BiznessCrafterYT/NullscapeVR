extends CompositorEffect


var yellowwash := 0.0
var grayscale := false
var contrast := 0.0
var speed_lines := 0.0
var xr_fov_delta := 0.0
var intensity:= Vector3.ZERO
var shader:= RID()
var sampler:= RID()
var pipelines:= {}

func _init() -> void :
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	enabled = false

func prepare(rd: RenderingDevice) -> void :
	var source:= RDShaderSource.new()
	source.source_vertex = "#version 450\n\tlayout(location=0) out vec2 uv;\n\tvoid main(){\n\t\tuv = vec2((gl_VertexIndex << 1) & 2, gl_VertexIndex & 2);\n\t\tgl_Position = vec4(uv * 2.0 - 1.0, 0.0, 1.0);\n\t}"





	source.source_fragment = """
#version 450
	layout(location=0) in vec2 uv;
	layout(location=0) out vec4 color;
	layout(set=0,binding=0) uniform sampler2D scene;
	layout(push_constant,std430) uniform Params { vec4 effects; vec4 lens; vec4 status; } p;
	void main(){
		vec2 ray = (uv - p.lens.xy) / p.lens.zw;
		float angle = 2.7 * p.effects.x * exp(-1.35 * length(ray));
		float c = cos(angle), s = sin(angle);
		vec2 warped = p.lens.xy + p.lens.zw * (mat2(c,s,-s,c) * ray);
		vec2 offset = warped - p.lens.xy;
		vec2 edge = mix(p.lens.xy, 1.0 - p.lens.xy, step(vec2(0.0), offset));
		vec2 toward_edge = abs(offset) / max(edge, vec2(0.001));
		float frame_edge = max(toward_edge.x, toward_edge.y);
		// OpenXR supplies a fixed projection. Blend back to it at the image boundary.
		float widening = p.status.z * (1.0 - smoothstep(0.25, 0.98, frame_edge));
		color = texture(scene, warped + offset * widening);
		color.rgb = mix(color.rgb, vec3(1,0,0), p.effects.y);
		float aperture = 1.0 - smoothstep(0.44, 0.50, length((uv - p.lens.xy) * 2.0));
		color.rgb = mix(color.rgb, vec3(1,1,0), p.effects.w);
		color.rgb *= mix(1.0, 0.8 * aperture, p.effects.z);
		if (p.status.w > 0.0) color.rgb = max(vec3(0.0), (color.rgb - 0.5) * (1.0 + p.status.w) + 0.5);
		if (p.status.x > 0.0) color.rgb = vec3(dot(color.rgb, vec3(0.2126, 0.7152, 0.0722)));
		if (p.status.y > 0.0) {
			float sector = (atan(ray.y, ray.x) + 3.14159265) * (32.0 / 6.2831853);
			float variation = fract(sin(floor(sector) * 73.71) * 1043.17);
			float line = 1.0 - smoothstep(0.018, 0.070, abs(fract(sector) - 0.5));
			float inner = 0.64 + 0.22 * variation;
			float envelope = smoothstep(inner, inner + 0.10, frame_edge);
			color.rgb = mix(color.rgb, vec3(1.0), line * envelope * p.status.y * (0.36 + 0.44 * variation));
		}
	}
"""

	shader = rd.shader_create_from_spirv(rd.shader_compile_spirv_from_source(source))
	var state:= RDSamplerState.new()
	state.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	state.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	sampler = rd.sampler_create(state)

func draw(rd: RenderingDevice, input: RID, output: RID, params: PackedFloat32Array) -> void :
	var pass_info:= RDFramebufferPass.new()
	pass_info.color_attachments = PackedInt32Array([0])
	var fb:= FramebufferCacheRD.get_cache_multipass([output], [pass_info], 1)
	var format:= rd.framebuffer_get_format(fb)
	if not pipelines.has(format):
		var blend:= RDPipelineColorBlendState.new()
		blend.attachments = [RDPipelineColorBlendStateAttachment.new()]
		pipelines[format] = rd.render_pipeline_create(shader, format, -1, RenderingDevice.RENDER_PRIMITIVE_TRIANGLES, RDPipelineRasterizationState.new(), RDPipelineMultisampleState.new(), RDPipelineDepthStencilState.new(), blend)
	var uniform:= RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	uniform.add_id(sampler)
	uniform.add_id(input)
	var bindings:= UniformSetCacheRD.get_cache(shader, 0, [uniform])
	var list:= rd.draw_list_begin(fb)
	rd.draw_list_bind_render_pipeline(list, pipelines[format])
	rd.draw_list_bind_uniform_set(list, bindings, 0)
	rd.draw_list_set_push_constant(list, params.to_byte_array(), 48)
	rd.draw_list_draw(list, false, 1, 3)
	rd.draw_list_end()

func _render_callback(_type: int, data: RenderData) -> void :
	var rd:= RenderingServer.get_rendering_device()
	var buffers:= data.get_render_scene_buffers() as RenderSceneBuffersRD
	if not rd or not buffers: return
	if not shader.is_valid(): prepare(rd)
	var size:= buffers.get_internal_size()
	if size.x < 1 or size.y < 1: return
	var temp:= buffers.create_texture(&"status_view", &"scratch", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT, RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, false, false)
	for eye in buffers.get_view_count():
		var scene:= buffers.get_color_layer(eye)
		var proj:= data.get_render_scene_data().get_view_projection(eye)
		var widening := 0.0
		if not is_zero_approx(xr_fov_delta):
			var vertical_half_angle := atan(1.0 / absf(proj.y.y))
			widening = tan(vertical_half_angle + deg_to_rad(xr_fov_delta * 0.5)) / tan(vertical_half_angle) - 1.0
		var values:= PackedFloat32Array([intensity.x, intensity.y, intensity.z, yellowwash, 0.5 - proj.z.x * 0.5, 0.5 + proj.z.y * 0.5, absf(proj.x.x) * 0.5, absf(proj.y.y) * 0.5, float(grayscale), speed_lines, widening, contrast])
		draw(rd, scene, temp, values)
		draw(rd, temp, scene, PackedFloat32Array([0, 0, 0, 0, 0.5, 0.5, 1, 1, 0, 0, 0, 0]))

func _notification(what: int) -> void :
	if what == NOTIFICATION_PREDELETE:
		var rd:= RenderingServer.get_rendering_device()
		if rd and shader.is_valid():
			rd.free_rid(shader)
			rd.free_rid(sampler)
