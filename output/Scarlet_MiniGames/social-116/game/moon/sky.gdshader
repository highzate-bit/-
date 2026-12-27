shader_type canvas_item;
render_mode unshaded;

// World clock, not TIME: pause also freezes the water, clouds and scroll.
uniform float clock_s;
uniform float flare;
uniform float dusk;
uniform float route;
uniform float nightfall;
uniform bool simple;
uniform float cover;

float hash(vec2 p) {
	vec3 a=fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 p) {
	vec2 i=floor(p), u=fract(p);
	u=u*u*(3.0-2.0*u);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),u.x),
	           mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),u.x),u.y);
}
float mist(vec2 p) {
	float f=noise(p);
	f+=0.51*noise(p*2.15+25.);
	f+=0.24*noise(p*4.5+11.);
	return f*.57;
}

// Shared compositional space, in brush units. No solar or lunar discs.
// Rim highlights are dry rock and paper, not light sources.
uniform float edition;

float mound(float x,float center,float r) {
	float d=(x-center)/r;
	return 1./(1.+d*d*d*d);
}
float mountain(float x, float z, float offset){
	float a=x*.022+z*18.6+offset;
	float ridge=noise(vec2(a,2.))*.52 +noise(vec2(a*2.6,5.))*.26+
		noise(vec2(a*7.3,8.))*.13+noise(vec2(a*20.,17.))*.06+
		noise(vec2(a*48.,6.))*.03;
	return ridge;
}
void fragment(){
	vec2 p=UV*vec2(360.,640.);
	float t=clock_s;
	bool scene=cover>.5;
	float shore=scene?235.:315.+27.*cos(route*1.68);
	float h=p.y-shore;
	float fibre=hash(floor(p*1.65))-.5;
	float tooth=noise(p*vec2(.28,1.33))-.5;
	float rough=fibre*.054+tooth*.046;
	vec3 ink=vec3(.059,.119,.116);
	vec3 paper=vec3(.982,.944,.851);
	vec3 blue=vec3(.276,.393,.369);
	vec3 mineral=vec3(.251,.410,.360);
	if(!scene){
		if(dusk>.5)mineral=vec3(.245,.36,.464);
		if(dusk>1.5)mineral=vec3(.176,.390,.396);
		if(dusk>2.5)mineral=vec3(.43,.314,.269);
		mineral+=vec3(.035,.015,.009)*sin(route*3.47);
		mineral=mix(mineral,vec3(.321,.288,.326),nightfall*.48);
		ink=vec3(.035,.078,.091);
	}
	vec3 col;
	if(h<0.){
		float a=p.y/shore;
		float cloud=simple?.44:mist(vec2(p.x*.012+t*.017,p.y*.035));
		// Reserve a band of mist for the negative space between two ink washes.
		vec3 celadon=mix(mineral,paper,.25);
		vec3 base=scene?mix(paper,vec3(.78,.821,.739),.46*a):mix(ink,celadon,.48+a*.55);
		col=base+(cloud-.5)*(scene?.084:.037);
		float fog=simple?.45:mist(vec2(p.x*.008+t*.026,p.y*.166+.86*cloud));
		// Vertical hemp-fibre texture follows the rock faces as the scroll pans.
		float travel=scene?0.:route*47.+t*1.45;
		float drag=sin(p.y*.045)*1.4+noise(p*vec2(.028,.015))*7.;
		float hemp=simple?.45:mist(vec2(p.x*.071+drag*.07+p.y*.02,p.y*.011));
		float wet=noise(vec2(p.x*.026+drag*.093,p.y*.061+hemp));
		float streak=noise(vec2((p.x+drag+travel)*.288,p.y*.027));
		float chisel=simple?.5:noise(vec2((p.x+travel+p.y*.14+drag)*.96,p.y*.09));
		float rock=(.67*streak+.33*chisel-.5);
		for(int i=0;i<6;i++){
			float z=float(i);
			float x=p.x+travel*(.29+z*.134);
			float body=mountain(x+rock*3.,z,scene?6.11+edition:0.);
			float height;
			if(scene){
				// Open interval of rice paper at upper left for the inscription.
				float left=mound(x,36.-z*7.,52.-z*2.);
				float cliff=mound(x,322.-z*8.,81.-z*9.);
				float tooth_peak=mound(x,267.+z*12.,18.+z*1.9);
				float valley=mound(x,163.,55.);
				height=(38.+left*40.+cliff*103.+tooth_peak*68.-valley*16.)*(.49+.87*body);
				height+=23.-z*12.8;
				height=min(height,61.+body*28.+smoothstep(208.,306.,x)*(85.+body*54.));
				height+=rock*(6.+9.*cliff);
				height-=smoothstep(0.,1.,cliff)*z*3.;
				if(i==5)height=3.+left*31.+mound(x,365.,66.)*(29.+body*15.)+body*9.;
			} else {
				float side=pow(abs(p.x-180.)/180.,1.75);
				// Distant shoulders, two close ridges, a negative-space pass in the centre.
				float pass=mound(p.x,177.+sin(route*2.3+z*.55)*53.,56.+2.*z);
				height=(77.+side*89.+body*118.+14.*sin(z*13.+route))-z*29.-pass*27.;
				height+=9.*(hemp-.5)+5.*rock;
			}
			float ridge=shore-max(0.,height);
			float d=p.y-ridge;
			float fade=smoothstep(1.,66.,d);
			float curl=sin(p.y*.103+p.x*.018+z*2.5+2.*cloud);
			float veil=smoothstep(.22,.93,fog+.24*curl)*smoothstep(8.,39.,d);
			vec3 dye=mix(blue,ink,z*.196);
			if(scene){
				dye=mix(dye,base,.55-z*.097);
				dye=mix(dye,base,(.57*fade+.46*veil)*(1.-z*.161));
				dye+=vec3(.14,.174,.151)*rock*(.56+.15*z);
				dye+=(hemp-.5)*.135+(wet-.5)*.067;
				dye=mix(dye,base,.17*veil);
				dye-=.059*(1.-smoothstep(.15,3.6,d))*smoothstep(.12,.82,streak);
				dye+=rough*.8;
			} else {
				dye=mix(celadon,ink,.29+.139*z);
				float ink_run=(hemp-.5)*.095+(wet-.5)*.052+rock*.091;
				dye+=ink_run*(1.-.085*z);
				dye=mix(dye,base,(.30*fade+.30*veil)*(.93-.145*z));
				dye-=.036*(1.-smoothstep(.14,2.8,d))*smoothstep(.09,.79,streak);
			}
			col=mix(col,dye,smoothstep(-.6,.67,d+1.85*fibre));
		}
		float cloudline=smoothstep(.51,.85,fog)*smoothstep(125.,192.,p.y)*(1.-smoothstep(211.,234.,p.y));
		if(scene)col=mix(col,base,.57*cloudline);
		else {
			float drift=1.-smoothstep(.0,32.,abs(h+64.+11.*cloud+sin(p.x*.033)*6.));
			col=mix(col,base,.20*cloudline+.22*drift*smoothstep(.2,.71,fog));
			col=mix(col,celadon,smoothstep(-42.,-1.,h)*(.19+.19*fog));
		}
		col+=rough*(scene?1.:.45);
	} else {
		float v=log(1.+h*.022)*92.-t*1.38;
		float current=noise(vec2(p.x*.036,v));
		float streak=noise(vec2(p.x*.011,v*2.5));
		float reflect=mound(p.x+(current-.5)*38.,148.,81.);
		if(scene){
			col=mix(ink,vec3(.48,.596,.551),exp(-h*.017));
			col+=vec3(.36,.313,.223)*reflect*exp(-h*.023);
			col+=((current-.5)*.22+(streak-.5)*.17+rough)*exp(-h*.034);
			col=mix(col,ink,smoothstep(256.,307.,p.y));
			float pigment=simple?.5:mist(vec2(p.x*.018,p.y*.013));
			col+=rough*.235+(pigment-.5)*.037;
			// A woven silk margin, only under the book UI.
			col+=vec3(.16,.18,.12)*.27*exp(-abs(p.x-180.)*.007)*smoothstep(270.,496.,p.y);
			if(p.y>288.){
				float edge=1.-smoothstep(0.,58.,min(p.x,360.-p.x));
				vec2 cells=vec2(mod(p.x+floor(p.y/10.)*11.,22.)-11.,mod(p.y,10.)-11.);
				float yarn=length(cells);
				col+=edge*vec3(.23,.21,.14)*.16*(1.-smoothstep(.1,.64,abs(mod(yarn,3.)-1.5)));
			}
		}else{
			float fade=exp(-h*.010);
			float island=mound(p.x+current*14.,154.+38.*sin(route),67.);
			float brush=noise(vec2(p.x*.066+current*.39+streak*.21,h*.033));
			float shine=reflect*.34+island*.66;
			col=mix(ink,mineral,(.47+.31*shine)*fade+.12);
			col+=((current-.5)*.13+(streak-.5)*.077+(brush-.5)*.15)*fade;
			col+=vec3(.36,.34,.26)*max(0.,current-.46)*shine*fade;
			col+=rough*.23;
			col+=vec3(.25,.29,.26)*(1.-smoothstep(.0,1.5,h))*(.18+.18*streak);
		}
	}
	if(!scene){
		// Chapter-specific reed catkins, fine rain, silver ripples and ash.
		if(!simple) {
			vec2 tile=vec2(52.,85.);
			vec2 flow=vec2(8.+dusk*7.,-23.-41.*dusk);
			if(dusk>2.5)flow.y=39.;
			else if(dusk>.5 && dusk<1.5)flow.y=-203.;
			vec2 q=p+flow*t;
			vec2 k=floor(q/tile);
			float f=hash(k+route);
			vec2 delta=mod(q,tile)-vec2(10.+hash(k-1.)*30.,16.+f*46.);
			vec2 axis=vec2(.72,.67);
			if(dusk>.5)axis=vec2(-.12,1.);
			if(dusk>1.5)axis=vec2(1.,.07);
			if(dusk>2.5)axis=vec2(.5,.86);
			float extent=dusk>.5 && dusk<1.5?10.:2.5;
			float speck=length(delta-axis*clamp(dot(delta,axis),-extent,extent));
			col+=mix(vec3(.08,.114,.117),mineral*.38,.6)*f*(1.-smoothstep(.1,1.2,speck));
		}
		col*=1.-.26*smoothstep(78.,320.,p.y);
		col*=1.-.08*smoothstep(141.,186.,abs(p.x-180.));
		col+=vec3(.062,.112,.112)*flare;
	}
	COLOR=vec4(col,1.);
}
