## Üç boyutlu açılış ekranının gölgelendiricileri (menu_3b.gd). Taslağın (three.js, menu3d/src) aynısı.
## Renkler doğrusal hesaplanır, parlaklığın dörtte biri yazılır (parlak yerler kesilmesin); son() okurken geri açar.
extends RefCounted

const ORTAK := """
uniform sampler2D gd:filter_linear,repeat_enable;
uniform float t;uniform float mor;uniform vec3 vurgu;
const float OL=4.;
vec3 ac(vec3 c){return pow((c+.055)/1.055,vec3(2.4))*OL;}
vec3 ko(vec3 x){return max(1.055*pow(max(x,vec3(0.)),vec3(.4166667))-.055,vec3(0.));}
vec3 ekle(vec3 c){const vec3 b=vec3(.05);return ko((c+b)/OL)-ko(b/OL);}
vec3 s2(vec3 c){return pow(c,vec3(2.2));}
float h21(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return textureLod(gd,(i+f+.5)/256.,0.).r;}
float fb(vec2 p){float s=0.,a=.5;for(int i=0;i<5;i++){s+=a*vn(p);p=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p+7.;a*=.5;}return s;}
"""

const KATI := """shader_type spatial;
render_mode unshaded,shadows_disabled,fog_disabled%s;
""" + ORTAK + """
uniform sampler2D golge:filter_nearest,repeat_disable;
uniform vec4 gx;uniform vec4 gy;uniform vec4 gz;
uniform vec4 nk[4];uniform vec3 nr[4];uniform float ns[4];
uniform float sn;uniform float sf;uniform float yelken=0.;
varying vec3 w;varying vec3 wn;
void vertex(){
	vec2 iy=MODEL_MATRIX[3].xz;
	VERTEX.xz+=UV.x*vec2(sin(t*.9+iy.x*.45+iy.y*.3)+.4*sin(t*2.3+iy.x*1.3),.5*cos(t*.8+iy.x*.4))*(1.-yelken);
	VERTEX.z+=yelken*(-VERTEX.x*.28*sin(t*1.6+VERTEX.x*4.+VERTEX.y*2.)-VERTEX.x*.12);
	w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;wn=mat3(MODEL_MATRIX)*NORMAL;
}
float gl(vec3 p){vec4 q=vec4(p,1.);vec2 u=vec2(dot(gx,q),dot(gy,q));float z=dot(gz,q)-.07,s=0.;
	for(int i=0;i<4;i++){vec2 o=vec2(float(i&1)-.5,float(i>>1)-.5)*1.3/1024.;s+=step(z,textureLod(golge,u+o,0.).r);}return s*.25;}
void fragment(){
	if(CAMERA_POSITION_WORLD.y<0.&&w.y<0.)discard;
	vec3 n=normalize(wn);if(!FRONT_FACING)n=-n;
	vec3 I=mix(vec3(.0685,.0232,.1329),vec3(.3231,.2623,.8714),.5*n.y+.5)*1.9;
	float a=max(dot(n,vec3(-.6753,.6331,.3798)),0.);if(a>0.)a*=gl(w+n*.05);I+=vec3(.6105,.5271,1.)*2.5*a;
	I+=vec3(1.,.2747,.552)*1.5*max(dot(n,vec3(.4341,.2412,-.8682)),0.);
	for(int i=0;i<4;i++){vec3 d=nk[i].xyz-w;float r=length(d);if(r>nk[i].w)continue;float k=1.-pow(r/nk[i].w,4.);I+=nr[i]*max(dot(n,d/r),0.)*k*k/max(pow(r,ns[i]),.01);}
	vec3 bk=normalize(CAMERA_POSITION_WORLD-w);float kn=pow(clamp(1.-dot(n,bk),0.,1.),3.)*smoothstep(-.2,.7,n.y)*smoothstep(.6,2.,w.y);
	vec3 c=COLOR.rgb*I*.3183+vec3(.30,.17,.62)*kn*.42;     // sırtlarda lavanta kenar ışığı
	c=mix(c,vec3(.2542,.1144,.4793),smoothstep(sn,sf,-VERTEX.z)*.92);
	ALBEDO=ko(c/OL);
}"""

const GOK := """shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
""" + ORTAK + """
uniform vec3 ay;uniform vec4 kay=vec4(0.,0.,0.,-1.);
varying vec3 d;
void vertex(){d=VERTEX;}
float yildiz(vec2 p,float esik){vec2 i=floor(p),f=fract(p)-.5;float h=h21(i);if(h<esik)return 0.;vec2 o=(vec2(h21(i+3.),h21(i+9.))-.5)*.7;
	float r=length(f-o),k=fract(h*917.);return smoothstep(.13*(.35+k),0.,r)*(.6+.4*sin(t*(.6+k*2.)+h*90.))*(.3+k);}
void fragment(){vec3 n=normalize(d);float e=max(n.y,0.),az=atan(n.x,-n.z);
	vec3 c=mix(s2(vec3(.80,.44,.60)),s2(vec3(.55,.27,.50)),smoothstep(0.,.055,e));
	c=mix(c,s2(vec3(.29,.133,.40)),smoothstep(.03,.17,e));c=mix(c,s2(vec3(.11,.06,.22)),smoothstep(.13,.36,e));c=mix(c,s2(vec3(.045,.027,.125)),smoothstep(.3,.75,e));
	c*=mix(.62,1.12,exp(-(az+.12)*(az+.12)*2.25));
	float g=smoothstep(.05,.3,e);vec2 y=vec2(az,e*1.35);
	float sy=dot(y,normalize(vec2(.55,-.84)))+.42,sam=exp(-sy*sy*22.)*(fb(y*7.)*.9+.1);
	c+=sam*g*vec3(.075,.04,.13);
	float ys=yildiz(y*62.,.84)+yildiz(y*110.+5.,.80)*.6+yildiz(y*190.,.86-sam*.25)*.4;c+=ys*g*vec3(.95,.88,1.15)*1.25;
	for(int i=0;i<2;i++){float k=float(i),x=az*2.1+k*1.7,m=.125+k*.05+.028*sin(x*1.6+t*.09+k*2.)+.03*(fb(vec2(x*1.7+t*.045,k*9.))-.5)*2.;
		float q=e-m,p=smoothstep(-.03,.03,q)*exp(-max(q,0.)*(13.-k*2.)),tel=.45+.55*fb(vec2(az*26.+k*31.+sin(t*.12)*.6,t*.10));
		float yer=smoothstep(-1.15,-.35,az)*(1.-smoothstep(.3,1.25,az));
		c+=mix(vurgu*vurgu,vec3(.10,.55,.38),k*.75)*p*tel*yer*(.30-.10*k)*(.8+.3*sin(t*.2+k*3.));}
	float a=acos(clamp(dot(n,ay),-1.,1.));
	c+=vec3(.50,.36,.72)*(exp(-a*15.)*.52+exp(-a*4.6)*.12);
	vec3 u=normalize(cross(ay,vec3(0.,1.,0.))),v=cross(u,ay);vec2 yp=vec2(dot(n,u),dot(n,v))/.047;
	float disk=1.-smoothstep(.97,1.02,length(yp));if(dot(n,ay)<=0.)disk=0.;if(disk>0.){float l=fb(yp*1.7+4.),kr=smoothstep(.42,.6,l);
		c=mix(c,mix(vec3(.98,.86,1.12),vec3(.50,.40,.74),kr*.85)*(1.-.28*dot(yp,yp)*.6),disk);}
	vec2 b=vec2(az*2.2+t*.006,e*15.);float bl=fb(b+vec2(0.,t*.008)),bm=smoothstep(.44,.66,bl)*smoothstep(.015,.07,e)*(1.-smoothstep(.11,.27,e));
	vec3 br=mix(s2(vec3(.23,.12,.34)),s2(vec3(.80,.47,.66)),(1.-smoothstep(.02,.14,e))*.75+.12)+vec3(.45,.36,.6)*exp(-a*5.)*.35;c=mix(c,br,bm*.72*(1.-disk*.55));
	if(kay.w>=0.){vec2 q=vec2(az,e)-kay.xy;vec2 yn=normalize(vec2(cos(kay.z),-sin(kay.z)));float bo=dot(q,yn)-kay.w*.5,en=abs(dot(q,vec2(-yn.y,yn.x)));
		c+=vec3(1.4,1.2,1.7)*(1.-smoothstep(0.,.0022,en))*smoothstep(-.16,0.,bo)*step(bo,0.)*sin(3.1416*min(kay.w,1.));}
	c+=vurgu*vurgu*mor*.03*(1.-e);ALBEDO=ko(c/OL);}"""

const SU := """shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled;
""" + ORTAK + """
uniform sampler2D yansima:filter_linear,repeat_disable;uniform sampler2D derin:filter_linear,repeat_disable;
uniform vec3 ay;uniform vec3 halka[4];uniform float yanki=99.;
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float dal(vec2 p){float s=0.;s+=vn(p*.55+vec2(t*.22,t*.10));s+=vn(p*1.3+vec2(-t*.30,t*.24))*.45;s+=vn(p*3.1+vec2(t*.5,-t*.4))*.10;s+=vn(p*7.+vec2(-t*.7,t*.6))*.018;return s;}
void fragment(){vec2 p=w.xz;vec3 g=w-CAMERA_POSITION_WORLD;float uz=length(g);g/=uz;float az=exp(-uz*.012);
	float e=.06+uz*.0035,h0=dal(p);vec2 n=vec2(dal(p+vec2(e,0.))-h0,dal(p+vec2(0.,e))-h0)/e;
	float hl=0.;for(int i=0;i<4;i++){float s=t-halka[i].z;if(s>0.&&s<6.){float r=length(p-halka[i].xy);for(int k=0;k<3;k++){float q=r-(s-float(k)*.42)*2.6;if(s>float(k)*.42)hl+=exp(-q*q*16.)*exp(-s*.75)*(1.-float(k)*.25);}vec2 yn=normalize(p-halka[i].xy+.001);n+=yn*hl*1.4;}}
	if(yanki<4.){vec2 o=vec2(p.x/1.42,p.y*1.12);float q=length(o)-(10.6+yanki*3.4),y2=exp(-q*q*5.)*smoothstep(0.,.35,yanki)*exp(-yanki*.75);hl+=y2*.9;n+=normalize(o+.001)*y2*1.2;}     // ışığın yankısı: adadan denize yayılan halka
	n*=az*.9+.1;vec2 kd=n*vec2(.020,.034)*(1.+3./(uz*.2+1.));
	vec3 y=ac(textureLod(yansima,clamp(vec2(SCREEN_UV.x+kd.x,1.-(SCREEN_UV.y+kd.y)),vec2(.001),vec2(.999)),0.).rgb);
	vec3 N=normalize(vec3(-n.x*.22,1.,-n.y*.22));float f=.05+.95*pow(clamp(1.-dot(-g,N),0.,1.),4.);f=mix(f,.86,1.-az);
	float d=textureLod(derin,p/50.+.5,0.).r*2.-1.2;if(abs(p.x)>24.8||abs(p.y)>24.8)d=-1.2;
	vec3 dc=mix(vec3(.010,.009,.042),vec3(.030,.026,.105),smoothstep(-4.,18.,p.y)*.4+h0*.16);dc=mix(dc,vec3(.055,.17,.26),smoothstep(-.62,-.05,d)*.8);
	vec3 c=mix(dc,y*vec3(.86,.84,1.),f*.9);
	vec3 H=normalize(ay-g);vec3 N2=normalize(vec3(-n.x*.5,1.,-n.y*.5));float sp=pow(max(dot(N2,H),0.),240.);vec3 ayr=mix(vec3(1.0,.84,1.15),vec3(.95,.30,1.9),clamp(mor*1.3,0.,1.));sp*=mix(1.,.35+1.9*step(.55,h21(floor(p*vec2(3.,1.6))+floor(t*6.))),clamp(mor,0.,1.));c+=ayr*sp*(.25+az);
	float kp=.5+.5*sin((d*13.+t*.9)+vn(p*1.6)*3.),kop=smoothstep(-.55,-.03,d)*smoothstep(.72,.97,kp+vn(p*5.+t*.2)*.22-.1);kop+=smoothstep(-.10,.02,d+vn(p*3.+t*.3)*.06);c+=vec3(.62,.55,.84)*clamp(kop,0.,1.)*.42;
	c+=vurgu*vurgu*(hl*1.7+mor*.022*(1.+h0));
	float ga=atan(g.x,-g.z)+.12;vec3 uf=s2(vec3(.74,.40,.57))*mix(.62,1.1,exp(-ga*ga*2.25));c=mix(uf,c,exp(-max(uz-34.,0.)*.0135));ALBEDO=ko(c/OL);}"""

const SIS := """shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
""" + ORTAK + """
uniform float k;varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec2 u=UV;float f=fb(vec2(w.x*.11+t*.035*(1.+k*.3)+k*9.,w.y*.55-t*.012));
	float a=smoothstep(.34,.8,f)*smoothstep(0.,.12,u.y)*(1.-smoothstep(.25,1.,u.y))*smoothstep(0.,.2,u.x)*(1.-smoothstep(.8,1.,u.x));
	ALBEDO=ko((mix(vec3(.30,.17,.42),vec3(.52,.30,.55),u.y*.6)+vurgu*vurgu*mor*.10)/OL);ALPHA=a*.42;}"""

const TOPLA := """shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled%s;
""" + ORTAK

const ALEV := """
void fragment(){vec2 p=vec2((UV.x-.5)*2.,UV.y);p.x+=(fb(vec2(p.x*2.,p.y*3.-t*1.9))-.48)*p.y*1.3;float en=.42*(1.-p.y)*(.35+p.y*2.4)*smoothstep(0.,.10,p.y)+.0001;
	float f=(1.-smoothstep(en*.15,en,abs(p.x)))*(1.-smoothstep(.35,1.,p.y+fb(p*4.-vec2(0.,t*2.6))*.5));
	vec3 c=mix(vec3(.85,.13,.03),vec3(1.5,.62,.12),smoothstep(.15,.6,f));c=mix(c,vec3(2.1,1.6,.75),smoothstep(.62,1.,f)*(1.-p.y));ALBEDO=ekle(c*f*1.5);ALPHA=1.;}"""

const ISIN := """
uniform float uc;uniform float guc;uniform float f;uniform vec3 s;uniform float us;
void fragment(){float k=pow(abs(dot(normalize(NORMAL),normalize(VERTEX))),us),y=UV.y;float b=smoothstep(uc-.012,uc+.03,y);
	float tel=.35+1.25*fb(vec2(UV.x*16.+f+t*.12,y*9.+t*.8))*(.6+.8*fb(vec2(y*26.+t*1.3,f)));ALBEDO=ekle(s*k*b*tel*guc*(1.-y*.35));ALPHA=1.;}"""

const HALE := """
uniform float guc;
void vertex(){POSITION=PROJECTION_MATRIX*(MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)+vec4(VERTEX.xy,0.,0.));}
void fragment(){float v=pow(max(0.,1.-length(UV-.5)*2.),2.6);ALBEDO=ekle(vec3(.3515,.1170,1.)*v*guc);ALPHA=1.;}"""

const NOKTA := """
uniform vec3 renk;uniform float boy;uniform float px;uniform float yay;uniform float guc=1.;uniform int tur;varying float a;
void vertex(){float f=UV.x,k=f*6.283;vec3 p=VERTEX;a=1.;
	if(tur==3){float q=fract(t*(.16+f*.2)+f*7.);p+=vec3(sin(q*7.+k)*.35*q+q*.5,q*2.6,cos(q*5.+k*2.)*.3*q);a=sin(q*3.14159);}
	p+=yay*vec3(sin(t*(.3+f*.3)+k),.5*sin(t*(.5+f*.2)+k*3.),cos(t*(.25+f*.35)+k*2.));
	if(tur==0)a=.55+.45*sin(t*.8+k*2.);if(tur==1)a=smoothstep(-.2,.9,sin(t*(.7+f)+k*5.));if(tur==2)a=.35+.35*sin(t*.5+k*4.);
	VERTEX=p;POINT_SIZE=max(1.5,boy*px*(.6+f*.8)/-(MODELVIEW_MATRIX*vec4(p,1.)).z);}
void fragment(){float r=length(POINT_COORD-.5)*2.;if(r>1.)discard;float k=exp(-r*r*5.)*.55+1.-smoothstep(.05,.3,r);ALBEDO=ekle(renk*k*a*guc);ALPHA=1.;}"""

const ZERRE := """
uniform float s;uniform float px;varying float a;
void vertex(){float f=UV.x,q=clamp((s-f*.5)/(1.8+f*1.8),0.,1.);vec3 p=vec3(VERTEX.x,0.,VERTEX.z)*(1.-pow(1.-q,3.))*2.1;p.y=VERTEX.y*q*(3.6-q*1.1);p.x+=sin(q*6.+f*20.)*.25;
	a=sin(q*3.14159);VERTEX=p;POINT_SIZE=max(1.5,px*(.05+f*.09)/-(MODELVIEW_MATRIX*vec4(p,1.)).z);}
void fragment(){float r=length(POINT_COORD-.5)*2.;ALBEDO=ekle(vec3(1.1,.62,1.7)*(1.-smoothstep(.1,1.,r))*a);ALPHA=1.;}"""

# ---- ekran geçişleri (2B): parlama ve son renk
const PARLA := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D k:filter_linear,repeat_disable;uniform vec2 y;uniform float ilk;
void fragment(){vec3 s=vec3(0.);float a=0.;for(int i=-6;i<=6;i++){float q=exp(-float(i*i)/16.);vec3 c=textureLod(k,UV+y*float(i),0.).rgb;c=pow((c+.055)/1.055,vec3(2.4))*4.;
	if(ilk>.5)c*=smoothstep(.92,.97,dot(c,vec3(.2126,.7152,.0722)));s+=c*q;a+=q;}COLOR=vec4(1.055*pow(s/a/4.,vec3(.4166667))-.055,1.);}"""

const SON := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D p1:filter_linear,repeat_disable;uniform sampler2D p2:filter_linear,repeat_disable;
uniform float acik=0.;uniform float dal=0.;uniform vec2 boy=vec2(1.);uniform float piksel=1.;
vec3 ac(vec3 c){return pow((c+.055)/1.055,vec3(2.4))*4.;}
vec3 ton(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
void fragment(){vec2 u=mix(UV,(floor(UV*boy)+.5)/boy,piksel);
	vec3 c=ac(textureLod(TEXTURE,u,0.).rgb)+.204*(2.*ac(textureLod(p1,u,0.).rgb)+3.*ac(textureLod(p2,u,0.).rgb));
	c=ton(c*.86);c=pow(c,vec3(1./2.2));float g=dot(c,vec3(.3,.59,.11));c=mix(vec3(g),c,1.16);
	vec2 q=u-.5;c*=1.-dot(q,q)*.62;c*=1.-(1.-smoothstep(0.,.5,u.x))*smoothstep(.15,.75,u.y)*.30;
	c=mix(vec3(.022,.012,.055),c,acik);c=mix(c,mix(vec3(.34,.19,.56),vec3(.055,.027,.12),smoothstep(.35,1.,dal)),smoothstep(0.,.5,dal));
	c+=(fract(sin(dot(FRAGCOORD.xy,vec2(12.9898,78.233)))*43758.5453)-.5)/255.;COLOR=vec4(c,1.);}"""
