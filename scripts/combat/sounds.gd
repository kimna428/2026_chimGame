extends Node
# 짧은 음을 최초 사용 시 합성한다. 전투의 난수 추첨과 분리한다.
const RATE := 22050
const CUES := {
	"cast":[516,930,0.11,0.03],
	"dash":[586,158,0.14,0.32],
	"shock":[1010,180,0.14,0.58],
	"impact":[320,106,0.065,0.23],
	"hurt":[175,75,0.20,0.16],
	"level":[554,1108,0.26,0.0],
}
var players := {}

func play_cue(key: String) -> void:
	if DisplayServer.get_name()=="headless": return
	if key not in players:
		var player := AudioStreamPlayer.new()
		player.stream = synth(CUES[key])
		player.volume_db = -15 if key=="impact" else -10
		add_child(player)
		players[key] = player
	var voice: AudioStreamPlayer = players[key]
	if not voice.playing: voice.play()

func synth(cue: Array) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	var size := roundi(RATE*cue[2])
	var pcm := PackedByteArray()
	pcm.resize(2*size)
	var noise := RandomNumberGenerator.new()
	noise.seed = 9043
	var phase := 0.0
	for i in size:
		var t := float(i)/size
		phase += TAU*lerpf(cue[0],cue[1],t)/RATE
		var envelope := minf(1,t*28)*pow(1-t,2)
		var sample := lerpf(sin(phase)*0.8+sin(phase*2)*0.2,noise.randf_range(-1,1),cue[3])
		pcm.encode_s16(i*2,roundi(sample*envelope*23000))
	wave.data = pcm
	return wave
