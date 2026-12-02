extends RefCounted

const FILE = "user://resonance.json"
const INDEX_LIMITS = {"unlock":[1,20],"up":[0,5],"orb_levels":[1,5]}
const LIMITS = {"difficulty":4,"orb":19,"theme":3,"quality":2,"music":4,"volume":4}

static func read(defaults,path=FILE):
	for candidate in [path,path+".bak"]:
		if not FileAccess.file_exists(candidate): continue
		var parser=JSON.new()
		if parser.parse(FileAccess.get_file_as_string(candidate))!=OK or not parser.data is Dictionary:continue
		var src: Dictionary=parser.data
		var out=defaults.duplicate(true)
		for key in out:
			if not src.has(key):continue
			var v=src[key]
			match typeof(out[key]):
				TYPE_INT:
					if v is float or v is int:out[key]=clampi(int(v),0,LIMITS.get(key,2147483647))
				TYPE_BOOL,TYPE_STRING:
					if typeof(v)==typeof(out[key]):out[key]=v
				TYPE_ARRAY:
					if not v is Array:continue
					if INDEX_LIMITS.has(key):
						for i in range(mini(v.size(),out[key].size())):
							if v[i] is float or v[i] is int:out[key][i]=clampi(int(v[i]),INDEX_LIMITS[key][0],INDEX_LIMITS[key][1])
					else:
						out[key]=[]
						var limit={"owned":19,"powers":3,"claimed":3,"secrets":4,"daily_worlds":4}.get(key,2147483647)
						for item in v:
							if (item is float or item is int) and item>=0 and item<=limit and not int(item) in out[key]:out[key].append(int(item))
				TYPE_DICTIONARY:
					if v is Dictionary:
						for name in v:
							if v[name] is int or v[name] is float:out[key][name]=maxi(0,int(v[name]))
		if not 0 in out.owned:out.owned.push_front(0)
		if not out.orb in out.owned:out.orb=0
		if out.powers.size()>2:out.powers.resize(2)
		out.schema=2
		return out
	return defaults.duplicate(true)

static func write(data,path=FILE):
	var temp=path+".tmp"
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if not f:return false
	f.store_string(JSON.stringify(data))
	f.flush()
	if f.get_error()!=OK:return false
	f.close()
	if FileAccess.file_exists(path):
		var parser=JSON.new()
		if parser.parse(FileAccess.get_file_as_string(path))==OK and parser.data is Dictionary:
			if DirAccess.copy_absolute(path,path+".bak")!=OK:return false
	return DirAccess.rename_absolute(temp,path)==OK
