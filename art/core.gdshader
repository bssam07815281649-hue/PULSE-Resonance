shader_type canvas_item;
render_mode unshaded;
uniform vec4 tint : source_color;
uniform float mineral = 0.;
uniform float spin = 0.;
varying vec2 sphere_position;
void vertex(){sphere_position=VERTEX;}
void fragment(){
	vec2 p=sphere_position;
	float rr=dot(p,p);
	float z=sqrt(max(0.,1.-rr));
	vec3 n=normalize(vec3(p,z+0.001));
	float a=spin+mineral*1.27;
	vec3 q=vec3(cos(a)*n.x+sin(a)*n.z,n.y,-sin(a)*n.x+cos(a)*n.z);
	float lon=atan(q.z,q.x), lat=asin(clamp(q.y,-1.,1.));
	float vein=sin(lat*(9.+mod(mineral,5.))+2.*sin(lon*3.+lat*2.)+0.7*sin(lon*8.));
	float light=clamp(dot(n,normalize(vec3(-.54,-.66,.65))),0.,1.);
	vec3 pigment=mix(tint.rgb*0.29,tint.rgb,0.32+0.63*light);
	float family=mod(mineral,5.);
	vec2 facet=vec2(lon*2.85+lat*.88,lat*3.8-lon*.24);
	float face=fract(sin(dot(floor(facet),vec2(17.3,93.1)))*1637.23);
	float bevel=min(abs(fract(facet.x)-.5),abs(fract(facet.y)-.5));
	if(family<.5){
		pigment+=vec3(.21,.23,.31)*face*(.35+.65*light);
		vein=sin(lat*10.+2.3*sin(lon*3.)+face*.7);
	}else if(family<1.5){
		vein=sin(lon*9.+lat*5.+3.*sin(lat*4.+lon*2.));
		pigment+=vec3(.25,.10,.04)*smoothstep(.2,.92,vein);
	}else if(family<2.5){
		vein=sin(lon*4.+lat*7.+face*3.);
		pigment+=vec3(.24,.36,.43)*exp(-bevel*34.);
	}else if(family<3.5){
		vein=sin(lat*8.+5.*sin(lon+lat));
		pigment=mix(pigment,vec3(.60,.72,.95),.23*(1.-z));
	}else{
		vein=sin(15.*length(q.xy)+sin(lon*5.));
		pigment+=vec3(.36,.25,.12)*pow(max(0.,vein),5.);
	}
	float sheet=0.5+0.5*sin(lon*6.+floor((lat+1.6)*4.)*1.45);
	pigment=mix(pigment,mix(vec3(.64,.91,.97),vec3(.98,.76,.93),sheet),(.10+.32*sheet)*smoothstep(-.9,.9,vein));
	pigment+=vec3(.37,.36,.47)*exp(-abs(vein)*18.)*(.45+.55*light);
	pigment=mix(pigment,vec3(.91,.96,1.),pow(1.-z,2.25)*.89);
	float streak=exp(-pow((p.y+.53+.32*p.x+.38*p.x*p.x)/.075,2.))*exp(-pow((p.x+.28)/.48,2.));
	float spot=exp(-dot((p-vec2(-.39,-.51))*vec2(7.,12.),(p-vec2(-.39,-.51))*vec2(7.,12.)));
	pigment=mix(pigment,vec3(1.),clamp(.8*streak+spot+.22*pow(light,10.),0.,1.));
	COLOR=vec4(pigment,1.-smoothstep(1.-max(fwidth(rr),.001),1.,rr));
}
