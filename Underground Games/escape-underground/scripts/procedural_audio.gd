class_name ProceduralAudio
extends Node

const RATE := 22050
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var ambient_player: AudioStreamPlayer
var footstep_stream: AudioStreamWAV
var pickup_stream: AudioStreamWAV
var alert_stream: AudioStreamWAV
var caught_stream: AudioStreamWAV
var success_stream: AudioStreamWAV
var portal_stream: AudioStreamWAV
var step_index := 0

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    for i in 8:
        var p := AudioStreamPlayer.new()
        p.volume_db = -7.0
        add_child(p)
        players.append(p)
    footstep_stream = _make_footstep()
    pickup_stream = _make_pickup()
    alert_stream = _make_alert()
    caught_stream = _make_caught()
    success_stream = _make_success()
    portal_stream = _make_portal()
    ambient_player = AudioStreamPlayer.new()
    ambient_player.stream = _make_ambient()
    ambient_player.volume_db = -22.0
    add_child(ambient_player)
    ambient_player.play()

func play_footstep(strength: float) -> void:
    step_index += 1
    var pitch := 0.92 + float(step_index % 4) * 0.035 + randf_range(-0.025, 0.025)
    _play(footstep_stream, lerpf(-15.0, -6.0, clampf(strength, 0.0, 1.0)), pitch)

func play_pickup() -> void:
    _play(pickup_stream, -2.0, 1.0)

func play_alert() -> void:
    _play(alert_stream, -6.0, 1.0)

func play_caught() -> void:
    _play(caught_stream, -1.0, 1.0)

func play_success() -> void:
    _play(success_stream, -1.0, 1.0)

func play_portal() -> void:
    _play(portal_stream, -5.0, 1.0)

func _play(stream: AudioStreamWAV, db: float, pitch: float) -> void:
    if stream == null or players.is_empty():
        return
    var p := players[next_player]
    next_player = (next_player + 1) % players.size()
    p.stream = stream
    p.volume_db = db
    p.pitch_scale = pitch
    p.play()

func _wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
    var data := PackedByteArray()
    data.resize(samples.size() * 2)
    for i in samples.size():
        var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
        data.encode_s16(i * 2, v)
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.stereo = false
    stream.data = data
    if loop:
        stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
        stream.loop_begin = 0
        stream.loop_end = samples.size()
    return stream

func _make_footstep() -> AudioStreamWAV:
    var count := int(RATE * 0.16)
    var samples := PackedFloat32Array()
    samples.resize(count)
    var rng := RandomNumberGenerator.new()
    rng.seed = 431
    var lp := 0.0
    for i in count:
        var t := float(i) / RATE
        var env := exp(-t * 28.0)
        var noise := rng.randf_range(-1.0, 1.0)
        lp = lerpf(lp, noise, 0.18)
        var thump := sin(TAU * (72.0 - t * 80.0) * t) * exp(-t * 20.0)
        samples[i] = (lp * 0.36 + thump * 0.36) * env
    return _wav(samples)

func _make_pickup() -> AudioStreamWAV:
    var count := int(RATE * 0.88)
    var samples := PackedFloat32Array()
    samples.resize(count)
    var notes := [523.25, 659.25, 784.0, 1046.5]
    for i in count:
        var t := float(i) / RATE
        var value := 0.0
        for n in notes.size():
            var start := n * 0.12
            if t < start:
                continue
            var tt := t - start
            var env := exp(-tt * 5.2) * clampf(tt * 60.0, 0.0, 1.0)
            value += sin(TAU * notes[n] * tt) * env * (0.19 - n * 0.018)
            value += sin(TAU * notes[n] * 2.0 * tt) * env * 0.035
        samples[i] = value
    return _wav(samples)

func _make_alert() -> AudioStreamWAV:
    var count := int(RATE * 0.42)
    var samples := PackedFloat32Array()
    samples.resize(count)
    for i in count:
        var t := float(i) / RATE
        var env := clampf(t * 30.0, 0.0, 1.0) * exp(-t * 3.2)
        var f := 245.0 + 110.0 * clampf(t * 5.0, 0.0, 1.0)
        samples[i] = (sin(TAU * f * t) * 0.32 + sin(TAU * f * 1.5 * t) * 0.14) * env
    return _wav(samples)

func _make_caught() -> AudioStreamWAV:
    var count := int(RATE * 1.25)
    var samples := PackedFloat32Array()
    samples.resize(count)
    var rng := RandomNumberGenerator.new()
    rng.seed = 991
    for i in count:
        var t := float(i) / RATE
        var env := clampf(t * 20.0, 0.0, 1.0) * exp(-t * 1.5)
        var f := 180.0 * exp(-t * 1.2) + 44.0
        var saw := fmod(t * f, 1.0) * 2.0 - 1.0
        var noise := rng.randf_range(-1.0, 1.0) * 0.10
        samples[i] = (saw * 0.34 + sin(TAU * f * 0.5 * t) * 0.20 + noise) * env
    return _wav(samples)

func _make_success() -> AudioStreamWAV:
    var count := int(RATE * 2.4)
    var samples := PackedFloat32Array()
    samples.resize(count)
    var notes := [392.0, 523.25, 659.25, 784.0, 1046.5]
    for i in count:
        var t := float(i) / RATE
        var value := 0.0
        for n in notes.size():
            var start := n * 0.25
            if t < start:
                continue
            var tt := t - start
            var env := exp(-tt * 1.8) * clampf(tt * 40.0, 0.0, 1.0)
            value += sin(TAU * notes[n] * tt) * env * 0.14
            value += sin(TAU * notes[n] * 2.0 * tt) * env * 0.025
        samples[i] = value
    return _wav(samples)

func _make_portal() -> AudioStreamWAV:
    var count := int(RATE * 2.0)
    var samples := PackedFloat32Array()
    samples.resize(count)
    for i in count:
        var t := float(i) / RATE
        var env := clampf(t * 8.0, 0.0, 1.0) * exp(-t * 1.2)
        samples[i] = (sin(TAU * 130.0 * t) * 0.18 + sin(TAU * 195.0 * t) * 0.1 + sin(TAU * 520.0 * t) * 0.03) * env
    return _wav(samples)

func _make_ambient() -> AudioStreamWAV:
    var seconds := 6.0
    var count := int(RATE * seconds)
    var samples := PackedFloat32Array()
    samples.resize(count)
    var rng := RandomNumberGenerator.new()
    rng.seed = 818
    var lp := 0.0
    for i in count:
        var t := float(i) / RATE
        lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.008)
        var drone := sin(TAU * 43.0 * t) * 0.13 + sin(TAU * 64.5 * t) * 0.07 + sin(TAU * 86.0 * t) * 0.025
        var air := lp * 0.22
        var pulse := 0.82 + sin(TAU * 0.08 * t) * 0.18
        samples[i] = (drone + air) * pulse
    return _wav(samples, true)
