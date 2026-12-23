extends RefCounted

# 장치를 찍는 계산 셰이더를 돌린다. 방을 굽는 Tracer.gd 와 같은 자료 꼴(Kit.pack)을 읽지만, 빛을 모으지 않고 재질과 그늘만 잰다.
# 도형과 재질은 방과 같은 파일(gl/base, shape, matter)을 그대로 읽어 쓴다. 장치에만 쓰는 도형은 device_shape.comp 를 끼워 넣는다.
# 한 번에 오래 붙잡으면 이 컴퓨터의 화면이 멈칫하므로 일을 잘게 나눠 보낸다.

const SLICE_MS: float = 26.0
# 한 번에 보내는 광선의 한도. 크기는 바로 앞 조각의 빠르기로 어림하므로, 빈 하늘 뒤에 우거진 풀이 오면 수백 배 빗나간다.
# 조각 하나가 2초를 넘기면 윈도우가 그래픽 장치를 되살리고, 그때 카드를 쓰던 굽기가 모두 끊긴다.
const MOST: float = 160000.0
const SHEETS: int = 7          # 쌓는 판의 수(gl/base.comp 의 AccDir ~ AccVar)

var rd: RenderingDevice = null
var _shader: RID
var _pipe: RID
var _scene: Array[RID] = []
var _set_buf: RID
var _tex: RID
var _smp: RID
var _opt: PackedFloat32Array = PackedFloat32Array()
var _rays_per_ms: float = 40.0

func open() -> bool:
	rd = RenderingServer.create_local_rendering_device()
	if rd == null:
		return false
	_opt.resize(32 * 4)
	var code: String = _code()
	if code == "":
		return false
	var src := RDShaderSource.new()
	src.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	src.source_compute = code
	var spv: RDShaderSPIRV = rd.shader_compile_spirv_from_source(src)
	if spv.compile_error_compute != "":
		print("[BAKE] SHADER\n", spv.compile_error_compute)
		return false
	_shader = rd.shader_create_from_spirv(spv)
	_pipe = rd.compute_pipeline_create(_shader)
	return _pipe.is_valid()

func _code() -> String:
	var shape: String = FileAccess.get_file_as_string("res://tools/bake/gl/shape.comp")
	var head: String = "float shape(int ty, vec3 p,"
	var next: String = "struct Hit {"
	if shape.count(head) != 1 or shape.count(next) != 1:
		print("[BAKE] FAIL gl/shape.comp 에서 끼워 넣을 자리를 찾지 못했다")
		return ""
	shape = shape.replace(head, "float shape_room(int ty, vec3 p,").replace(next, FileAccess.get_file_as_string("res://tools/bake/device_shape.comp") + "\n" + next)
	return "\n".join([FileAccess.get_file_as_string("res://tools/bake/gl/base.comp"), shape,
		FileAccess.get_file_as_string("res://tools/bake/gl/matter.comp"), FileAccess.get_file_as_string("res://tools/bake/device.comp")])

func option(row: int, v: Vector4) -> void:
	for i in 4:
		_opt[row * 4 + i] = v[i]

func load_scene(data: Dictionary, glyphs: Image) -> void:
	for r in _scene:
		rd.free_rid(r)
	_scene.clear()
	for key in ["prims", "nodes", "lamps", "marks"]:
		var bytes: PackedByteArray = data[key]
		if bytes.size() < 64:
			bytes.resize(64)
		_scene.append(rd.storage_buffer_create(bytes.size(), bytes))
	if not _set_buf.is_valid():
		_set_buf = rd.storage_buffer_create(_opt.size() * 4)
		var s := RDSamplerState.new()
		s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
		s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
		_smp = rd.sampler_create(s)
		var f := RDTextureFormat.new()
		f.width = glyphs.get_width()
		f.height = glyphs.get_height()
		f.format = RenderingDevice.DATA_FORMAT_R8_UNORM
		f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
		_tex = rd.texture_create(f, RDTextureView.new(), [glyphs.get_data()])

# 네모 하나를 찍는다. at 은 왼쪽 위의 자리, size 는 화소 수, scale 은 1px 당 화소 수.
# 돌려주는 것은 판 일곱 장을 이어 붙인 실수 자료다. 순서는 device.comp 의 끝에 적은 대로다.
func shoot(at: Vector2, size: Vector2i, scale: float, spp: int) -> PackedByteArray:
	rd.buffer_update(_set_buf, 0, _opt.size() * 4, _opt.to_byte_array())
	var n: int = size.x * size.y
	var zero := PackedByteArray()
	zero.resize(n * 16)
	var acc: Array[RID] = []
	for i in SHEETS:
		acc.append(rd.storage_buffer_create(n * 16, zero))
	var spare: RID = rd.storage_buffer_create(64)
	var list: Array[RDUniform] = []
	var bind: Array = [[0, _scene[0]], [1, _scene[1]], [2, _scene[2]], [3, _scene[3]], [4, _set_buf],
		[5, acc[0]], [6, acc[1]], [7, acc[3]], [8, acc[4]], [9, acc[5]], [11, acc[2]], [12, acc[6]], [13, spare], [14, spare]]
	for e in bind:
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = int(e[0])
		u.add_id(e[1])
		list.append(u)
	var t := RDUniform.new()
	t.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	t.binding = 10
	t.add_id(_smp)
	t.add_id(_tex)
	list.append(t)
	var set_: RID = rd.uniform_set_create(list, _shader, 0)
	var done: int = 0
	while done < spp:
		var row: int = 0
		var per: int = 1
		while row < size.y:
			var most: float = minf(_rays_per_ms * SLICE_MS, MOST)
			var many: int = clampi(int(most / float(size.x)), 8, size.y)
			many = mini((many + 7) / 8 * 8, size.y - row)
			if row == 0 and many >= size.y:
				per = clampi(int(most / float(n)), 1, spp - done)
			var t0: int = Time.get_ticks_usec()
			var push := PackedInt32Array([0, row, size.x, size.y, done, per, 0, 0]).to_byte_array()
			push.append_array(PackedFloat32Array([at.x, at.y, scale, 0.0]).to_byte_array())
			var cl: int = rd.compute_list_begin()
			rd.compute_list_bind_compute_pipeline(cl, _pipe)
			rd.compute_list_bind_uniform_set(cl, set_, 0)
			rd.compute_list_set_push_constant(cl, push, push.size())
			rd.compute_list_dispatch(cl, (size.x + 7) / 8, (many + 7) / 8, 1)
			rd.compute_list_end()
			rd.submit()
			rd.sync()
			var ms: float = maxf(0.2, float(Time.get_ticks_usec() - t0) * 0.001)
			_rays_per_ms = clampf(lerpf(_rays_per_ms, float(size.x * many * per) / ms, 0.35), 1.0, 200000.0)
			OS.delay_usec(1200)
			row += many
		done += per
	var out := PackedByteArray()
	for r in acc:
		out.append_array(rd.buffer_get_data(r))
	rd.free_rid(set_)
	for r in acc:
		rd.free_rid(r)
	rd.free_rid(spare)
	return out
