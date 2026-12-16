extends SceneTree
## Recreate the studio loops using godot --headless --xr-mode off --script tools/loops.gd.
## Requires ffmpeg on PATH. Reimport the project after regeneration.
func _initialize():
	DirAccess.make_dir_recursive_absolute("res://build")
	for variant in 2:
		var file := "build/beat%d.wav" % variant
		if make_loop(variant).save_to_wav("res://" + file) != OK:
			quit(1)
			return
		var code := OS.execute("ffmpeg", ["-v", "error", "-y", "-i", file, "-c:a",
			"libvorbis", "-q:a", "7", "assets/beat%d.ogg" % variant])
		if code:
			quit(code)
			return
	quit()


# Two four-second PCM loops share every melody sample. Only the drum timing changes.
func make_loop(variant: int) -> AudioStreamWAV:
	const RATE = 22050
	const TUNE = [0, 7, 12, 14, 7, 3, 10, 7, 5, 12, 15, 19, 12, 10, 7, 3]
	var bytes := PackedByteArray()
	bytes.resize(RATE * 4 * 2)
	for n in RATE * 4:
		var t := n / float(RATE)
		var beat := int(t * 4)
		var phase := fmod(t, .25)
		var freq := 220 * pow(2, TUNE[beat] / 12.)
		var melody := .26 * sin(TAU * freq * phase) * exp(-phase * 13) * minf(1, phase * 150)
		var drum := fmod(t, .5)
		if variant:
			drum = fmod(t, .375) if t < 3 else fmod(t, .25)
		var kick := .48 * sin(TAU * (64 * drum - 27 * drum * drum)) * exp(-drum * 19)
		bytes.encode_s16(n * 2, int(32767 * (melody + kick)))
	var clip := AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.data = bytes
	clip.loop_end = RATE * 4
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return clip
