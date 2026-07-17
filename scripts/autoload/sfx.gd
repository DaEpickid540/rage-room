extends Node

## Every sound here is synthesized at runtime as raw PCM (short noise bursts
## and tones shaped by simple envelopes) rather than loaded from an audio
## file -- there are no imported assets anywhere else in this project either
## (see CREDITS.md), so this keeps the same "nothing to license" approach.

const MIX_RATE := 22050

var _hit_stream: AudioStreamWAV
var _break_stream: AudioStreamWAV
var _explosion_stream: AudioStreamWAV
var _fire_stream: AudioStreamWAV
var _spawn_stream: AudioStreamWAV
var _footstep_stream: AudioStreamWAV
var _flamethrower_stream: AudioStreamWAV

func _ready() -> void:
	_hit_stream = _make_hit_sound()
	_break_stream = _make_break_sound()
	_explosion_stream = _make_explosion_sound()
	_fire_stream = _make_fire_loop()
	_spawn_stream = _make_spawn_sound()
	_footstep_stream = _make_footstep_sound()
	_flamethrower_stream = _make_flamethrower_loop()

func play_hit(pos: Vector3, strength: float = 1.0) -> void:
	_play_at(_hit_stream, pos, -6.0, clamp(strength, 0.6, 1.4))

func play_break(pos: Vector3) -> void:
	_play_at(_break_stream, pos, -3.0)

func play_explosion(pos: Vector3) -> void:
	_play_at(_explosion_stream, pos, 3.0)

func play_spawn(pos: Vector3) -> void:
	_play_at(_spawn_stream, pos, -12.0)

func play_footstep(pos: Vector3) -> void:
	_play_at(_footstep_stream, pos, -16.0, randf_range(0.9, 1.1))

## Fire needs to loop for as long as an object burns, so callers that want a
## persistent crackle (Destructible) build their own AudioStreamPlayer3D with
## this stream instead of going through the one-shot play_* helpers above.
func get_fire_loop_stream() -> AudioStreamWAV:
	return _fire_stream

## Louder, denser noise loop for the flamethrower's own stream (as opposed to
## the quieter ambient crackle a burning object gets from get_fire_loop_stream).
func get_flamethrower_loop_stream() -> AudioStreamWAV:
	return _flamethrower_stream

func _play_at(stream: AudioStreamWAV, pos: Vector3, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not stream:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if not tree or not tree.current_scene:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch * randf_range(0.94, 1.06)
	player.max_distance = 22.0
	tree.current_scene.add_child(player)
	player.global_position = pos
	player.play()
	player.finished.connect(player.queue_free)

func _make_stream_from_samples(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var s: float = clamp(samples[i], -1.0, 1.0)
		bytes.encode_s16(i * 2, int(s * 32767.0))
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream

## Blunt impact: noise + a low thump, fast exponential decay.
func _make_hit_sound() -> AudioStreamWAV:
	var count := int(MIX_RATE * 0.14)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 26.0)
		var noise := randf() * 2.0 - 1.0
		var thump := sin(TAU * 85.0 * t)
		samples[i] = (noise * 0.55 + thump * 0.55) * env
	return _make_stream_from_samples(samples)

## Something breaking: brighter noise plus a couple of short high "glassy"
## resonances on top, decaying a bit slower than the hit thump.
func _make_break_sound() -> AudioStreamWAV:
	var count := int(MIX_RATE * 0.28)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 14.0)
		var noise := randf() * 2.0 - 1.0
		var ring := sin(TAU * 1400.0 * t) * 0.3 + sin(TAU * 2600.0 * t) * 0.2
		samples[i] = (noise * 0.5 + ring) * env
	return _make_stream_from_samples(samples)

## Explosion: a sharp noise crack up front, a low rumble (falling pitch sweep)
## underneath that carries the tail.
func _make_explosion_sound() -> AudioStreamWAV:
	var count := int(MIX_RATE * 0.9)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 4.0)
		var crack_env := exp(-t * 30.0)
		var noise := randf() * 2.0 - 1.0
		var freq: float = lerp(160.0, 45.0, clamp(t / 0.5, 0.0, 1.0))
		var rumble := sin(TAU * freq * t)
		samples[i] = clamp(noise * 0.35 * crack_env + rumble * 0.75 * env, -1.0, 1.0)
	return _make_stream_from_samples(samples)

## Looping crackle: filtered-ish noise with a slow amplitude flutter so it
## doesn't read as flat static.
func _make_fire_loop() -> AudioStreamWAV:
	var count := int(MIX_RATE * 1.2)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var prev := 0.0
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var flutter := sin(TAU * 6.0 * t) * 0.15 + 0.85
		var raw := randf() * 2.0 - 1.0
		# Light one-pole smoothing so it crackles instead of hissing.
		prev = lerp(prev, raw, 0.35)
		samples[i] = prev * 0.4 * flutter
	return _make_stream_from_samples(samples, true)

## Item spawning in: a quick rising blip.
func _make_spawn_sound() -> AudioStreamWAV:
	var duration := 0.1
	var count := int(MIX_RATE * duration)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 18.0) * (1.0 - exp(-t * 200.0))
		var freq: float = lerp(400.0, 900.0, t / duration)
		samples[i] = sin(TAU * freq * t) * env * 0.5
	return _make_stream_from_samples(samples)

## Flamethrower stream: a dense, hissing noise loop -- denser and louder than
## the ambient fire crackle, with a bit of low-end rumble under the hiss.
func _make_flamethrower_loop() -> AudioStreamWAV:
	var count := int(MIX_RATE * 0.5)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var prev := 0.0
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var hiss := randf() * 2.0 - 1.0
		prev = lerp(prev, hiss, 0.6)
		var rumble := sin(TAU * 70.0 * t) * 0.15
		samples[i] = clamp(prev * 0.55 + rumble, -1.0, 1.0)
	return _make_stream_from_samples(samples, true)

## Footstep: very short, soft noise thump.
func _make_footstep_sound() -> AudioStreamWAV:
	var count := int(MIX_RATE * 0.06)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(MIX_RATE)
		var env := exp(-t * 40.0)
		var noise := randf() * 2.0 - 1.0
		var thump := sin(TAU * 60.0 * t)
		samples[i] = (noise * 0.4 + thump * 0.4) * env
	return _make_stream_from_samples(samples)
