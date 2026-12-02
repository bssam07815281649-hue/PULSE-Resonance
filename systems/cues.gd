extends RefCounted
# Synthesized once at launch. The envelopes start and end at zero.
static func make_note(frequency,seconds,partials,decay):
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	var frames=int(seconds*wav.mix_rate)
	var bytes=PackedByteArray()
	bytes.resize(frames*2)
	for i in range(frames):
		var t=i/22050.
		var phase=TAU*frequency*t
		var env=minf(1,t*120)*minf(1,(seconds-t)*30)*exp(-t*decay)
		var signal_value=sin(phase)+.42*sin(phase*partials.x)+.19*sin(phase*partials.y)
		bytes.encode_s16(i*2,int(signal_value*env*6700))
	wav.data=bytes
	return wav

static func create():
	return {"tap":make_note(410,.15,Vector2(2,3),19),
		"bell":make_note(170,2.2,Vector2(2.013,3.985),2.1),
		"hit":make_note(290,.55,Vector2(2,3),6.5),
		"power":make_note(365,.65,Vector2(1.5,3),4.4),
		"miss":make_note(145,.34,Vector2(1.498,2.1),8),
		"boss":make_note(112,1.25,Vector2(1.51,2.07),3.7)}
