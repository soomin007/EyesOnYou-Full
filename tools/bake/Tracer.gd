extends RefCounted

# 그래픽 카드로 빛을 추적해 그림을 굽는다. Godot 의 RenderingDevice 로 계산 셰이더(tools/bake/gl)를 돌린다.
# 한 번에 오래 붙잡으면 이 컴퓨터의 화면이 멈칫하므로, 일을 30 ms 안팎으로 잘게 나눠 보낸다.

const TILE: int = 1152        # 한 조각의 최대 크기(화소)
const PAD: int = 40           # 조각끼리 겹치는 너비. 다듬기가 이음매를 남기지 않게 한다
const SLICE_MS: float = 28.0
# 한 번에 보내는 광선의 한도. 크기는 바로 앞 조각의 빠르기로 어림하므로, 빈 하늘 뒤에 우거진 풀이 오면 수백 배 빗나간다.
# 조각 하나가 2초를 넘기면 윈도우가 그래픽 장치를 되살리고, 그때 카드를 쓰던 굽기가 모두 끊긴다.
const MOST: float = 160000.0

enum { COLOR = 0, BEAM = 1, TRUTH = 2, DEPTH = 3 }      # 빛까지 구운 그림, 안개 속 빛줄기만, 한 자리에서 본 정답 그림, 깊이와 그림 번호만

var rd: RenderingDevice = null
var _trace: RID
var _clean: RID
var _trace_pipe: RID
var _clean_pipe: RID
var _scene: Array[RID] = []
var _set_buf: RID
var _tex: RID
var _smp: RID
var _opt: PackedFloat32Array = PackedFloat32Array()
var _prims: PackedByteArray = PackedByteArray()
var _shown: PackedInt32Array = PackedInt32Array()
var busy_ms: float = 0.0
var worst_ms: float = 0.0         # 가장 오래 걸린 조각
var _rays_per_ms: float = 60.0    # 1 ms 에 처리한 화소 표본 수(첫 짐작값)

func open() -> bool:
	rd = RenderingServer.create_local_rendering_device()
	if rd == null:
		return false
	_opt.resize(32 * 4)
	_opt.fill(0.0)
	_trace = _compile(["base", "shape", "matter", "trace"])
	_clean = _compile(["base", "clean"])
	if not _trace.is_valid() or not _clean.is_valid():
		return false
	_trace_pipe = rd.compute_pipeline_create(_trace)
	_clean_pipe = rd.compute_pipeline_create(_clean)
	return true

func _compile(parts: Array) -> RID:
	var code: String = ""
	for p in parts:
		code += FileAccess.get_file_as_string("res://tools/bake/gl/%s.comp" % str(p)) + "\n"
	var src := RDShaderSource.new()
	src.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	src.source_compute = code
	var spv: RDShaderSPIRV = rd.shader_compile_spirv_from_source(src)
	if spv.compile_error_compute != "":
		print("[BAKE] SHADER ", parts, "\n", spv.compile_error_compute)
		return RID()
	return rd.shader_create_from_spirv(spv)

# 장면 자료를 올린다. 네 묶음은 Kit.pack() 이 만든다.
func load_scene(prims: PackedByteArray, nodes: PackedByteArray, lamps: PackedByteArray, marks: PackedByteArray, glyphs: Image) -> void:
	for r in _scene:
		rd.free_rid(r)
	_scene.clear()
	_prims = prims
	_shown = PackedInt32Array()
	for data in [prims, nodes, lamps, marks]:
		var bytes: PackedByteArray = data
		if bytes.size() < 64:
			bytes.resize(64)
		_scene.append(rd.storage_buffer_create(bytes.size(), bytes))
	if not _set_buf.is_valid():
		_set_buf = rd.storage_buffer_create(_opt.size() * 4)
		_smp = rd.sampler_create(_linear())
	if _tex.is_valid():
		rd.free_rid(_tex)
	var f := RDTextureFormat.new()
	f.width = glyphs.get_width()
	f.height = glyphs.get_height()
	f.format = RenderingDevice.DATA_FORMAT_R8_UNORM
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
	_tex = rd.texture_create(f, RDTextureView.new(), [glyphs.get_data()])

func _linear() -> RDSamplerState:
	var s := RDSamplerState.new()
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	return s

# 이번 그림에서 첫 광선이 볼 도형(싼 뒤의 번호). 나머지도 빛을 막고 되비추는 일은 그대로 한다.
func show(ids: PackedInt32Array) -> void:
	for i in _shown:
		_prims.encode_u32(i * 112 + 100, _prims.decode_u32(i * 112 + 100) & ~1)
	for i in ids:
		_prims.encode_u32(i * 112 + 100, _prims.decode_u32(i * 112 + 100) | 1)
	_shown = ids
	rd.buffer_update(_scene[0], 0, _prims.size(), _prims)

func option(row: int, v: Vector4) -> void:
	for i in 4:
		_opt[row * 4 + i] = v[i]

# 그림 하나의 네모를 굽는다. at 은 왼쪽 위의 그림 좌표, size 는 화소 수, scale 은 1px 당 화소 수, par 는 시차, mode 는 위의 넷 가운데 하나다.
# rects 는 그림에 보일 것이 있는 네모들이다. 하나도 걸치지 않는 조각은 굽지 않고 비워 둔다. 목록이 비면 모두 굽는다.
# 돌려주는 것은 [색과 투명도, 바탕색과 틈, 법선과 깊이] 세 장(RGBAH)이다. 빛줄기와 깊이는 첫 장만 뜻이 있다.
func shoot(at: Vector2, size: Vector2i, scale: float, par: float, spp: int, mode: int, passes: Array, rects: Array = []) -> Array[Image]:
	rd.buffer_update(_set_buf, 0, _opt.size() * 4, _opt.to_byte_array())
	var sheets: Array[Image] = []
	for i in (1 if mode == BEAM or mode == DEPTH else 3):
		sheets.append(Image.create(size.x, size.y, false, Image.FORMAT_RGBAH))
	var step: int = TILE - PAD * 2
	var y: int = 0
	while y < size.y:
		var x: int = 0
		while x < size.x:
			var lo := Vector2i(maxi(0, x - PAD), maxi(0, y - PAD))
			var hi := Vector2i(mini(size.x, x + step + PAD), mini(size.y, y + step + PAD))
			var keep := Rect2i(Vector2i(x, y) - lo, Vector2i(mini(step, size.x - x), mini(step, size.y - y)))
			var here := Rect2(at + Vector2(x, y) / scale, Vector2(keep.size) / scale)
			var any: bool = rects.is_empty()
			for r in rects:
				if here.intersects(r as Rect2):
					any = true
					break
			if not any:
				x += step
				continue
			var got: Array[Image] = _tile(at + Vector2(lo) / scale, hi - lo, scale, par, spp, mode, passes)
			for i in sheets.size():
				sheets[i].blit_rect(got[i], keep, Vector2i(x, y))
			x += step
		y += step
	return sheets

func _tile(at: Vector2, size: Vector2i, scale: float, par: float, spp: int, mode: int, passes: Array) -> Array[Image]:
	var beam: bool = mode == BEAM
	var n: int = size.x * size.y
	var zero := PackedByteArray()
	zero.resize(n * 16)
	var acc: Array[RID] = []
	for i in 7:
		acc.append(rd.storage_buffer_create(n * 16, zero))
	var work: RID = rd.storage_buffer_create(n * 32)
	var out: RID = rd.storage_buffer_create(n * 24)
	var bind: Array = []
	for i in 4:
		bind.append([i, _scene[i]])
	bind.append([4, _set_buf])
	# 5 직접, 6 간접, 7 안개, 8 바탕색, 9 법선, 11 정반사, 12 분산
	for e in [[5, 0], [6, 1], [7, 2], [8, 3], [9, 4], [11, 5], [12, 6]]:
		bind.append([e[0], acc[int(e[1])]])
	bind.append([13, work])
	bind.append([14, out])
	var sets: Array[RID] = []
	for sh in [_trace, _clean]:
		sets.append(_uniforms(sh, bind))
	# 표본을 쌓는다. 조각을 다시 띠로 나누고, 걸린 시간을 보아 띠의 높이를 맞춘다.
	var done: int = 0
	while done < spp:
		var row: int = 0
		while row < size.y:
			var most: float = minf(_rays_per_ms * SLICE_MS, MOST)
			var many: int = clampi(int(most / float(size.x)), 8, size.y)
			many = mini((many + 7) / 8 * 8, size.y - row)
			var per: int = 1
			if row == 0 and many >= size.y:
				per = clampi(int(most / float(n)), 1, spp - done)
			var t0: int = Time.get_ticks_usec()
			_run(_trace_pipe, sets[0], [0, row, size.x, size.y], [done, per, mode, 0], at, scale, par, size.x, many)
			var ms: float = maxf(0.2, float(Time.get_ticks_usec() - t0) * 0.001)
			busy_ms += ms
			worst_ms = maxf(worst_ms, ms)
			_rays_per_ms = clampf(lerpf(_rays_per_ms, float(size.x * many * per) / ms, 0.35), 4.0, 200000.0)
			OS.delay_usec(1500)
			row += many
			if per > 1:
				done += per - 1
		done += 1
	# 다듬는다. passes 는 [빛의 종류, 섞는 횟수]의 목록이다.
	for e in passes:
		var kind: int = int(e[0])
		if beam and kind != 3:
			continue
		_run(_clean_pipe, sets[1], [0, 0, size.x, size.y], [kind, 0, 10, 0], at, scale, par, size.x, size.y)
		var side: int = 0
		for k in int(e[1]):
			_run(_clean_pipe, sets[1], [0, 0, size.x, size.y], [kind, 1 << k, 11, side | (2 if beam else 0)], at, scale, par, size.x, size.y)
			side = 1 - side
		_run(_clean_pipe, sets[1], [0, 0, size.x, size.y], [kind, 0, 12, side], at, scale, par, size.x, size.y)
	_run(_clean_pipe, sets[1], [0, 0, size.x, size.y], [0, spp, 13, 7 if beam else (9 if mode == DEPTH else 0)], at, scale, par, size.x, size.y)
	var bytes: PackedByteArray = rd.buffer_get_data(out)
	var got: Array[Image] = []
	for i in (1 if beam or mode == DEPTH else 3):
		got.append(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBAH, bytes.slice(n * 8 * i, n * 8 * (i + 1))))
	for r in sets + acc + [work, out]:
		if rd.uniform_set_is_valid(r) or not sets.has(r):
			rd.free_rid(r)
	return got

func _uniforms(shader: RID, bind: Array) -> RID:
	var list: Array[RDUniform] = []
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
	return rd.uniform_set_create(list, shader, 0)

func _run(pipe: RID, set_: RID, tile: Array, samp: Array, at: Vector2, scale: float, par: float, w: int, h: int) -> void:
	var push := PackedInt32Array(tile + samp).to_byte_array()
	push.append_array(PackedFloat32Array([at.x, at.y, scale, par]).to_byte_array())
	var cl: int = rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl, pipe)
	rd.compute_list_bind_uniform_set(cl, set_, 0)
	rd.compute_list_set_push_constant(cl, push, push.size())
	rd.compute_list_dispatch(cl, (w + 7) / 8, (h + 7) / 8, 1)
	rd.compute_list_end()
	rd.submit()
	rd.sync()
