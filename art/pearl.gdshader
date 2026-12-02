shader_type canvas_item;
render_mode unshaded;
uniform vec4 sky : source_color = vec4(0.91,0.91,0.96,1.0);
uniform vec4 dusk : source_color = vec4(0.62,0.68,0.81,1.0);
uniform vec4 ink : source_color = vec4(0.42,0.34,0.62,1.0);
uniform bool veil_only = false;
uniform float reveal = 2.0;
uniform vec2 reveal_origin = vec2(.5,.5);
void fragment(){
	vec2 uv = UV;
	vec3 base = mix(sky.rgb,dusk.rgb,smoothstep(0.04,1.14,uv.y+0.13*uv.x));
	float light = exp(-4.6*length((uv-vec2(0.41,0.32))*vec2(0.89,1.24)));
	base=mix(base,vec3(1.),light*0.65);
	float curve=uv.y+0.26*sin(uv.x*3.7+uv.y*1.4);
	float edge=exp(-abs(curve-0.82)*38.);
	float fold=smoothstep(0.81,0.84,curve)*exp(-abs(curve-0.86)*6.);
	base=mix(base,ink.rgb,0.115*fold);
	base+=vec3(0.042)*edge;
	float ridge=uv.x*.76+uv.y+.052*sin(uv.y*9.);
	float comb=pow(max(0.,cos(ridge*245.)),14.);
	base+=.014*comb*smoothstep(.8,1.4,ridge);
	float halo=length((uv-vec2(.50,.375))*vec2(1.,1.76));
	base+=.085*exp(-halo*4.0);

	base+=0.0025*(fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.9898,78.233)))*43758.5453)-0.5);
	float mask=1.0-smoothstep(reveal-.22,reveal+.22,length((uv-reveal_origin)*vec2(1.0,1.8)));
	float wave=exp(-pow((length((uv-reveal_origin)*vec2(1.0,1.8))-reveal)*19.0,2.0));
	vec3 dimmed=base*.68+ink.rgb*.10;
	base=mix(dimmed,base,mask);
	base+=vec3(.045)*wave;
	COLOR=vec4(base,1.);
	if(veil_only){ COLOR=vec4(dimmed+vec3(.045)*wave,1.0-mask); }
}
