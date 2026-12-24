// Time of day, weather, falling things, and the lens: the picture is drawn
// to a texture, softened by distance, given a glow and graded.
import * as T from 'three';
import { U, lerp, clamp, smooth, rr } from './kit.js';

const C = (h) => new T.Color(h);
const TIMES = {
  day: { dir: [-0.62, 0.86, 0.5], sun: C('#ffeccb'), si: 3.3, sky: C('#d3e6f0'), gnd: C('#c9b592'), hi: 1.9, top: C('#a5cfe0'), bot: C('#f2eee0'), glow: 0, rim: 0.2, lit: 1, exp: 1.02, tint: C('#fffaf0') },
  dusk: { dir: [-0.93, 0.4, 0.42], sun: C('#ffae70'), si: 3.9, sky: C('#a3aee0'), gnd: C('#ab8a72'), hi: 1.4, top: C('#7e7fa8'), bot: C('#f5b183'), glow: 0.55, rim: 0.32, lit: 0.72, exp: 0.98, tint: C('#fff0e2') },
  night: { dir: [0.5, 0.88, 0.32], sun: C('#8fb0ff'), si: 1.15, sky: C('#4a6aa8'), gnd: C('#2a3048'), hi: 1.05, top: C('#0c1428'), bot: C('#27405c'), glow: 1, rim: 0.42, lit: 0.2, exp: 1.12, tint: C('#eef3ff') },
};
const FS = 'varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,0.,1.);}';

export class Sky {
  constructor(renderer, scene, camera, world) {
    Object.assign(this, { renderer, scene, camera, world, time: 'day', weather: 'clear', w: { day: 1, dusk: 0, night: 0 }, rain: 0, snowing: 0, snow: 0, wet: 0, q: 0 });
    this.sun = new T.DirectionalLight('#fff', 3); this.sun.castShadow = true; this.sun.shadow.mapSize.set(2048, 2048); this.sun.shadow.bias = -0.0006; this.sun.shadow.normalBias = 0.05; this.sun.shadow.radius = 3.2; scene.add(this.sun, this.sun.target);
    this.hemi = new T.HemisphereLight('#fff', '#888', 1); scene.add(this.hemi);
    // Real lights only where they matter most; the rest are painted pools.
    this.pts = [[8.6, 2.15, 2.75, 7, 26], [-6, 2.0, -5.1, 9, 34], [2.4, 2.7, -3.2, 9, 20]].map(([x, y, z, d, k]) => { const l = new T.PointLight('#ffb066', 0, d, 1.6); l.position.set(x, y, z); l.userData.k = k; scene.add(l); return l; });
    this.fill = new T.PointLight('#c9d4ff', 0, 11, 1.3); scene.add(this.fill); this.particles(); this.table(); this.lens();
  }
  table() {
    this.tableMat = new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { k: { value: 0.5 } }, vertexShader: 'varying vec2 p;void main(){p=position.xy;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
      fragmentShader: 'varying vec2 p;uniform float k;void main(){vec2 q=abs(p-vec2(1.6,-1.6))-vec2(17.,13.);float d=length(max(q,0.));gl_FragColor=vec4(.05,.05,.09,k*exp(-d*.33));}' });
    const m = new T.Mesh(new T.PlaneGeometry(90, 80), this.tableMat); m.rotation.x = -Math.PI / 2; m.position.y = -2.72; m.renderOrder = -5; this.scene.add(m);
  }
  particles() {
    const N = 2600, box = [26, 13, 24], pos = new Float32Array(N * 3), s = new Float32Array(N); for (let i = 0; i < N; i++) { pos.set([rr(0, box[0]), rr(0, box[1]), rr(0, box[2])], i * 3); s[i] = rr(0, 1); }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('s', new T.BufferAttribute(s, 1));
    const common = { uTime: U.uTime, c: { value: new T.Vector3() }, k: { value: 0 }, lit: { value: 1 }, px: { value: 1 } };
    this.snowMat = new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { ...common, k: { value: 0 } },
      vertexShader: `attribute float s;uniform float uTime,k,px;uniform vec3 c;varying float a;void main(){vec3 B=vec3(26.,13.,24.);vec3 p=position;p.y-=uTime*(.75+s*.6);p.x+=sin(uTime*.6+s*40.)*.5+uTime*.35;p.z+=cos(uTime*.5+s*31.)*.4;p=mod(p-c,B)+c;p-=B*.5;p.y+=B.y*.42;
        vec4 q=viewMatrix*vec4(p,1.);gl_Position=projectionMatrix*q;gl_PointSize=(1.+s*1.5)*px*62./-q.z;a=step(fract(s*17.3),k)*smoothstep(.0,.8,p.y+.2)*step(abs(p.x),18.6)*step(abs(p.z),14.6);}`,
      fragmentShader: 'varying float a;uniform float lit;void main(){float d=length(gl_PointCoord-.5)*2.;gl_FragColor=vec4(vec3(.96,.98,1.)*(.35+.75*lit),a*smoothstep(1.,.2,d)*.95);}' });
    const sn = new T.Points(g, this.snowMat); sn.frustumCulled = false; sn.renderOrder = 8; this.scene.add(sn); this.snowPts = sn;
    const lp = [], ls = [], le = []; for (let i = 0; i < 1500; i++) { const p = [rr(0, 26), rr(0, 13), rr(0, 24)], q = rr(0, 1); for (const e of [0, 1]) { lp.push(...p); ls.push(q); le.push(e); } }
    const rg = new T.BufferGeometry(); rg.setAttribute('position', new T.Float32BufferAttribute(lp, 3)); rg.setAttribute('s', new T.Float32BufferAttribute(ls, 1)); rg.setAttribute('e', new T.Float32BufferAttribute(le, 1));
    this.rainMat = new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { ...common, k: { value: 0 } },
      vertexShader: `attribute float s,e;uniform float uTime,k;uniform vec3 c;varying float a;void main(){vec3 B=vec3(26.,13.,24.);vec3 p=position;p.y-=uTime*(13.+s*4.);p.x+=uTime*1.6;p=mod(p-c,B)+c-B*.5;p.y+=B.y*.42;a=step(fract(s*17.3),k)*step(0.,p.y)*step(abs(p.x),18.)*step(abs(p.z),14.);p+=vec3(-.045,.42,0.)*e;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);a*=.2+.5*(1.-e);}`,
      fragmentShader: 'varying float a;uniform float lit;void main(){gl_FragColor=vec4(vec3(.8,.9,1.)*(.35+.65*lit),a*.62);}' });
    const ra = new T.LineSegments(rg, this.rainMat); ra.frustumCulled = false; ra.renderOrder = 8; this.scene.add(ra); this.rainPts = ra;
    // Steam and chimney smoke.
    const M = 60, sp = [], sv = []; for (let i = 0; i < M; i++) { const o = i < 34 ? this.world.steam : this.world.chimney; sp.push(o[0] + rr(-0.3, 0.3) * (i < 34 ? 1 : 0.3), o[1], o[2] + rr(-0.15, 0.15)); sv.push(rr(0, 1)); }
    const sg = new T.BufferGeometry(); sg.setAttribute('position', new T.Float32BufferAttribute(sp, 3)); sg.setAttribute('s', new T.Float32BufferAttribute(sv, 1));
    this.steamMat = new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { ...common }, vertexShader: 'attribute float s;uniform float uTime,px;varying float a;void main(){float t=fract(uTime*.22+s);vec3 p=position;p.y+=t*1.5;p.x+=sin(t*5.+s*20.)*.16*t+t*.35;vec4 q=viewMatrix*vec4(p,1.);gl_Position=projectionMatrix*q;gl_PointSize=(5.+t*17.)*px*62./-q.z*.62;a=smoothstep(0.,.15,t)*(1.-t);}', fragmentShader: 'varying float a;uniform float lit;void main(){float d=length(gl_PointCoord-.5)*2.;gl_FragColor=vec4(vec3(1.,.98,.95)*(.4+.6*lit),a*.24*smoothstep(1.,0.,d));}' });
    const st = new T.Points(sg, this.steamMat); st.frustumCulled = false; st.renderOrder = 7; this.scene.add(st);
  }
  lens() {
    const v2 = () => ({ value: new T.Vector2() }), tx = () => ({ value: null });
    this.quad = new T.Mesh(new T.PlaneGeometry(2, 2)); this.quad.frustumCulled = false; this.qs = new T.Scene(); this.qs.add(this.quad); this.qc = new T.Camera();
    const mk = (u, f) => new T.ShaderMaterial({ depthTest: false, depthWrite: false, uniforms: u, vertexShader: FS, fragmentShader: f });
    this.mBlur = mk({ t: tx(), d: v2(), th: { value: 0 } }, `varying vec2 v;uniform sampler2D t;uniform vec2 d;uniform float th;vec4 g(vec2 o){vec4 c=min(texture2D(t,v+o),vec4(12.));float l=max(c.r,max(c.g,c.b));if(th>0.)c.rgb*=smoothstep(th,th*1.7,l);return c;}
      void main(){vec4 c=g(vec2(0))*.1964;c+=(g(d*1.41)+g(-d*1.41))*.2969;c+=(g(d*3.29)+g(-d*3.29))*.0945;c+=(g(d*5.18)+g(-d*5.18))*.0104;gl_FragColor=c;}`);
    this.mOut = mk({ t: tx(), b: tx(), g: tx(), z: tx(), nf: v2(), foc: { value: 10 }, dof: { value: 1 }, top: { value: C('#fff') }, bot: { value: C('#fff') }, tint: { value: C('#fff') }, ex: { value: 1 }, star: { value: 0 }, asp: { value: 1 }, sat: { value: 1.06 }, uTime: U.uTime, cool: { value: 0 } }, `
      varying vec2 v;uniform sampler2D t,b,g,z;uniform vec2 nf;uniform float foc,dof,ex,star,asp,sat,uTime,cool;uniform vec3 top,bot,tint;
      float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
      vec3 film(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
      void main(){ float d=texture2D(z,v).x; float vz=nf.x*nf.y/(nf.y-d*(nf.y-nf.x)); vec4 s=texture2D(t,v),q=texture2D(b,v);
        float away=(vz-foc)/foc; float coc=clamp((abs(away)-.26)*1.2,0.,.8); coc=max(coc,smoothstep(.34,.5,abs(v.y-.47))*.75)*dof; if(d>.9999) coc=dof;
        vec4 c=mix(s,q,smoothstep(0.,1.,coc));
        vec3 bg=mix(bot,top,smoothstep(-.05,1.05,v.y)); vec2 sp=vec2(v.x*asp,v.y)*46.; vec2 ip=floor(sp); float r=h(ip); bg+=star*step(.93,r)*smoothstep(.12,.0,length(fract(sp)-vec2(.3+.4*h(ip+3.),.3+.4*h(ip+7.))))*(.6+.4*sin(uTime*2.+r*90.))*smoothstep(.3,.9,v.y)*1.2;
        vec3 col=c.rgb+bg*1.25*clamp(1.-c.a,0.,1.); col+=texture2D(g,v).rgb*.55; col*=ex*tint;
        col=film(col*.82); float l=dot(col,vec3(.2126,.7152,.0722)); col=mix(vec3(l),col,sat-.22*cool); col=mix(col,col*vec3(.93,.98,1.06),cool*.7);
        col=pow(col,vec3(1./2.2)); vec2 k=(v-.5)*vec2(1.05,1.15); col*=1.-dot(k,k)*.42; col+=(h(v*987.+fract(uTime))-.5)*.008; gl_FragColor=vec4(col,1.); }`);
    this.mPlain = this.mOut;
  }
  resize(w, h, pr) {
    for (const k of ['A', 'B1', 'B2', 'G1', 'G2']) this[k]?.dispose();
    const W = Math.max(2, Math.round(w * pr)), H = Math.max(2, Math.round(h * pr)), o = { type: T.HalfFloatType };
    this.A = new T.WebGLRenderTarget(W, H, { ...o, samples: this.q > 1 ? 0 : 4 }); this.A.depthTexture = new T.DepthTexture(W, H, T.UnsignedIntType);
    const r = (n) => new T.WebGLRenderTarget(Math.max(2, W >> n), Math.max(2, H >> n), { ...o, depthBuffer: false });
    this.B1 = r(1); this.B2 = r(1); this.G1 = r(3); this.G2 = r(3); this.asp = w / h; this.W = W; this.H = H;
    for (const m of [this.snowMat, this.rainMat, this.steamMat]) m.uniforms.px.value = pr * (h / 900);
  }
  set(time, weather, now) { this.time = time ?? this.time; this.weather = weather ?? this.weather; if (now) { for (const k in this.w) this.w[k] = k === this.time ? 1 : 0; this.rain = +(this.weather === 'rain'); this.snowing = +(this.weather === 'snow'); this.snow = this.snowing; this.wet = this.rain; } }
  update(dt, focus, span) {
    const go = (a, b, s) => a + clamp(b - a, -dt * s, dt * s);
    let sum = 0; for (const k in this.w) { this.w[k] = go(this.w[k], +(k === this.time), 0.55); sum += this.w[k]; }
    this.rain = go(this.rain, +(this.weather === 'rain'), 0.5); this.snowing = go(this.snowing, +(this.weather === 'snow'), 0.5);
    this.snow = go(this.snow, +(this.weather === 'snow'), this.weather === 'snow' ? 0.11 : 0.22); this.wet = go(this.wet, +(this.weather === 'rain'), this.weather === 'rain' ? 0.28 : 0.07);
    const mix = (f) => { let v = 0; for (const k in this.w) v += (f(TIMES[k]) * this.w[k]) / sum; return v; };
    const mc = (key, out) => { out.setRGB(0, 0, 0); for (const k in this.w) { const c = TIMES[k][key], w = this.w[k] / sum; out.r += c.r * w; out.g += c.g * w; out.b += c.b * w; } return out; };
    const dull = Math.max(this.rain, this.snowing * 0.3), glow = clamp(mix((t) => t.glow) + dull * 0.3 * (1 - mix((t) => t.glow))), lit = mix((t) => t.lit) * (1 - 0.22 * dull);
    this.glow = glow;
    mc('sun', this.sun.color); this.sun.intensity = mix((t) => t.si) * (1 - 0.72 * dull); this.sun.shadow.intensity = 1 - 0.25 * dull;
    const D = [0, 1, 2].map((i) => mix((t) => t.dir[i])), snap = (span * 2) / 2048; const fx = Math.round(focus.x / snap / 8) * snap * 8, fz = Math.round(focus.z / snap / 8) * snap * 8;
    this.sun.target.position.set(fx, 0, fz); this.sun.position.set(fx + D[0] * 34, D[1] * 34, fz + D[2] * 34); const sc = this.sun.shadow.camera; if (this.span !== span) { this.span = span; sc.left = -span; sc.right = span; sc.top = span; sc.bottom = -span; sc.near = 1; sc.far = 80; sc.updateProjectionMatrix(); }
    mc('sky', this.hemi.color); mc('gnd', this.hemi.groundColor); this.hemi.intensity = mix((t) => t.hi) * (1 + 0.42 * dull * lit);
    U.uSky.value.copy(this.hemi.color).multiplyScalar(0.25 + 0.75 * lit); U.uRim.value = mix((t) => t.rim); U.uSnow.value = this.snow; U.uWet.value = this.wet; U.uRain.value = this.rain; U.uWind.value = 0.5 + this.rain * 0.7; U.uTime.value += dt;
    const W = this.world; W.M.lamp.emissiveIntensity = 0.12 + 2.3 * glow; W.M.paper.emissiveIntensity = 0.02 + 1.25 * glow; for (const p of W.pools) p.material.opacity = p.userData.k * 0.42 * glow * glow * (1 - 0.45 * this.snow); for (const l of this.pts) l.intensity = l.userData.k * glow * glow * (1 - 0.6 * this.snow);
    this.fill.position.set(focus.x + 1.2, 3.1, focus.z + 3.6); this.fill.intensity = 15 * (this.w.night / sum) * (1 - 0.72 * this.snow); const sd = new T.Vector3(...D).normalize(); for (const m of W.waters) { const u = m.uniforms; u.uLit.value = lit; u.uGlow.value = glow * glow; u.uSun.value.copy(sd); u.uSunC.value.copy(this.sun.color).multiplyScalar(this.sun.intensity * 0.35); }
    this.snowMat.uniforms.k.value = this.snowing; this.snowPts.visible = this.snowing > 0.01; this.rainMat.uniforms.k.value = this.rain; this.rainPts.visible = this.rain > 0.01;
    for (const m of [this.snowMat, this.rainMat, this.steamMat]) { m.uniforms.lit.value = lit; m.uniforms.c.value.set(focus.x, 0, focus.z); }
    W.snowman.scale.setScalar(Math.max(0.001, smooth(0.35, 0.95, this.snow))); W.snowman.visible = this.snow > 0.36; W.fallen.visible = this.snow < 0.9;
    this.tableMat.uniforms.k.value = lerp(0.5, 0.62, 1 - lit);
    const o = this.mOut.uniforms; mc('top', o.top.value).lerp(C('#8d9aa6').multiplyScalar(0.35 + 0.65 * lit), dull * 0.6); mc('bot', o.bot.value).lerp(C('#c5ced4').multiplyScalar(0.3 + 0.7 * lit), dull * 0.6); mc('tint', o.tint.value); o.ex.value = mix((t) => t.exp) * (1 - 0.1 * this.snow * lit); o.star.value = (this.w.night / sum) * (1 - dull); o.cool.value = dull;
  }
  render(focus, dof) {
    const { renderer: R, camera, quad } = this, pass = (m, to) => { quad.material = m; R.setRenderTarget(to); R.render(this.qs, this.qc); };
    R.setRenderTarget(this.A); R.setClearColor(0, 0); R.clear(); R.render(this.scene, camera);
    const b = this.mBlur.uniforms, o = this.mOut.uniforms, bl = (src, a, c, w, h, s, th) => { b.t.value = src; b.d.value.set(s / w, 0); b.th.value = th; pass(this.mBlur, a); b.t.value = a.texture; b.d.value.set(0, s / h); b.th.value = 0; pass(this.mBlur, c); };
    if (this.q < 3) { bl(this.A.texture, this.B1, this.B2, this.B1.width, this.B1.height, 1.15, 0); bl(this.B2.texture, this.G1, this.G2, this.G1.width, this.G1.height, 1, 1.05); bl(this.G2.texture, this.G1, this.G2, this.G1.width, this.G1.height, 2.2, 0); }
    o.t.value = this.A.texture; o.b.value = this.B2.texture; o.g.value = this.G2.texture; o.z.value = this.A.depthTexture; o.nf.value.set(camera.near, camera.far); o.foc.value = focus; o.dof.value = this.q < 3 ? dof : 0; o.asp.value = this.asp; pass(this.mOut, null);
  }
}
