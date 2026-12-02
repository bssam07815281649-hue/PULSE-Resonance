extends Node
# A pentatonic score built from a single original, precomputed plucked-glass note.
var voices=[]
var beat=0
var remaining=0.0
var score=[0,7,12,4,9,7,2,4,0,9,7,4,2,7,12,9]
func _ready():
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=22050
	var bytes=PackedByteArray()
	bytes.resize(66150)
	for i in range(33075):
		var t=i/22050.0
		var env=(1.0-exp(-t*18.0))*exp(-t*3.8)*minf(1.0,(1.5-t)*30.0)
		var wave=sin(TAU*220*t)+0.33*sin(TAU*440.9*t)+0.15*sin(TAU*661.4*t)
		bytes.encode_s16(i*2,int(wave*env*16000))
	stream.data=bytes
	for i in range(5):
		var v=AudioStreamPlayer.new()
		add_child(v)
		v.stream=stream
		voices.append(v)

func tick(dt,playing,combo,boss,volume):
	if volume==0:return
	remaining-=dt
	if remaining>0:return
	var semitone=score[beat%score.size()] + (2 if boss else 0)
	var v=voices[beat%4]
	v.pitch_scale=pow(2.,semitone/12.0)
	v.volume_db=linear_to_db(volume*0.045)
	v.play()
	if beat%4==0:
		voices[4].pitch_scale=0.5 if beat%8==0 else 0.67
		voices[4].volume_db=v.volume_db-1
		voices[4].play()
	beat+=1
	remaining=clampf(0.64-combo*0.009,0.32,0.64) if playing else 0.83
