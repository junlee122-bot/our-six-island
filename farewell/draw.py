"""Writes farewell/site/index.html and favicon.svg, the page that is left of 범타듀 밸리.

The title is drawn as godot/title.gd of 범타듀밸리2 draws it: same letters, same lean, same colours. Every word becomes
an outline, so the page needs no font. To change a word, change it here and run (needs: pip install fonttools):
    python3 farewell/draw.py YeonSung.ttf      # the font: godot/fonts/YeonSung.ttf on the island's branch, OFL
bg.webp is that game's first page with its words taken out; og.jpg is a 1200x630 picture of this page.
"""
import math, os, sys
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'site')
font=TTFont(sys.argv[1]); gs=font.getGlyphSet(); cmap=font.getBestCmap(); U=font['head'].unitsPerEm
adv=lambda ch,px: gs[cmap[ord(ch)]].width*px/U
def glyph(ch,px,tx,ty,turn=0.):
    s=px/U; c,n=math.cos(turn),math.sin(turn); pen=SVGPathPen(gs,lambda v:('%.1f'%v).rstrip('0').rstrip('.'))
    gs[cmap[ord(ch)]].draw(TransformPen(pen,(s*c,s*n,s*n,-s*c,tx,ty))); return pen.getCommands()
def line(text,px,cx,y):
    x=cx-sum(adv(c,px) for c in text)/2; out=[]
    for ch in text:
        if ch!=' ': out.append(glyph(ch,px,x,y))
        x+=adv(ch,px)
    return ''.join(out)
DANCE=[(-5,0),(3.5,-9),(-2,-13),(4,-7),(-3.5,3),(6,-8)]
px=176; k=px/150; word='범타듀밸리2'; gap=px*-.015
w=sum(adv(c,px)+gap for c in word)-gap; x=left=0.; y=0.; per=[]
for ch,(deg,up) in zip(word,DANCE):
    cw=adv(ch,px); t=math.radians(deg); mx,my=x+cw/2,y+up*k-px*.36
    ox,oy=-cw/2,px*.36; c,n=math.cos(t),math.sin(t)
    per.append(glyph(ch,px,mx+ox*c-oy*n,my+ox*n+oy*c,t)); x+=cw+gap
right=x; letters=''.join(per)
f=lambda v:('%.1f'%v)
def blossom(cx,cy,r,turn,c='#f7aebb',eye='#ffd77a'):
    return ''.join(f'<circle cx="{f(cx+math.cos(turn+i*math.tau/5-math.pi/2)*r*.72)}" cy="{f(cy+math.sin(turn+i*math.tau/5-math.pi/2)*r*.72)}" r="{f(r*.56)}" fill="{c}"/>' for i in range(5))+f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r*.4)}" fill="{eye}"/>'
u='에서 만나요'; upx=54*k; uw=sum(adv(c,upx) for c in u); mx,my=(left+right)/2,y+77*k; hw=uw/2+36*k; hh=37*k
def band(dy,g,c,op=''):
    b=lambda q:5*k*(q/hw)**2
    a=[(-hw-g+(2*hw+2*g)*i/24) for i in range(25)]
    p=[(mx+q,my+dy+b(q)-hh-g) for q in a]+[(mx+q,my+dy+b(q)+hh+g) for q in reversed(a)]
    return f'<path d="M{"L".join(f(a)+" "+f(b) for a,b in p)}z" fill="{c}"{op}/>'
def tail(sx,g,c):
    ax,ay=mx+sx*(hw-20*k-g),my+15*k-hh-g
    p=[(0,0),(sx*(64*k+3*g),4*k),(sx*(46*k+g),hh+g+4*k),(sx*(64*k+3*g),2*hh+2*g+4*k),(0,2*hh+2*g)]
    return f'<path d="M{"L".join(f(ax+a)+" "+f(ay+b) for a,b in p)}z" fill="{c}"/>'
# an outline of N in Godot reaches N/4 to each side
st=lambda wide,c,drop=0,op='':f'<use href="#n" fill="{c}" stroke="{c}" stroke-width="{f(wide*k/2)}"{op}'+(f' transform="translate(0 {f(drop*k)})"' if drop else '')+'/>'
B=(left-62,-px*1.12,right-left+124,px*1.12+my+hh+30)
logo=f'''<svg class="logo" viewBox="{' '.join(f(v) for v in B)}" aria-hidden="true"><defs><path id="n" d="{letters}"/><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="{f(-px*.02)}" x2="0" y2="{f(-px*.52)}"><stop offset="0" stop-color="#ffcc8f"/><stop offset=".5" stop-color="#ffe5bf"/><stop offset="1" stop-color="#fffbed"/></linearGradient></defs>
<g stroke-linejoin="round">{st(46,'#33141f',12,' opacity=".1"')}{st(38,'#33141f',9,' opacity=".16"')}{st(38,'#fff4dc')}{st(25,'#17494b',3)}{st(24,'#27696f')}</g>
{blossom(left-8*k,y-118*k,25*k,.2,'#fff4dc','#fff4dc')}{blossom(left-8*k,y-118*k,19*k,.2)}{blossom(right+12*k,y-4*k,18*k,.7,'#fff4dc','#fff4dc')}{blossom(right+12*k,y-4*k,13*k,.7,'#fbd0a0','#e2703a')}
{tail(-1,4*k,'#fff4dc')}{tail(-1,0,'#b8502a')}{tail(1,4*k,'#fff4dc')}{tail(1,0,'#b8502a')}{band(5*k,4*k,'#33141f',' opacity=".18"')}{band(0,4*k,'#fff4dc')}{band(0,0,'#e2703a')}
<path d="{line(u,upx,mx,my+upx*.36)}" fill="#fff8e8"/><use href="#n" fill="url(#g)"/></svg>'''
L=['범타듀 밸리는 여기서 문을 닫아요','함께 놀아 줘서 고마웠어요']
lw=max(sum(adv(c,40) for c in s) for s in L)
words=f'<svg class="words" viewBox="{f(-lw/2-10)} -40 {f(lw+20)} 112" aria-hidden="true"><path d="{line(L[0],40,0,0)}{line(L[1],40,0,54)}" fill="#fff" stroke="#27696f" stroke-width="7" stroke-linejoin="round" paint-order="stroke"/></svg>'
petals=''.join(f'<i style="left:{l}%;animation-duration:{d}s,{s}s;animation-delay:-{o}s,-{o/2}s;--z:{z}"></i>' for l,d,s,o,z in [(4,17,4.1,2,1),(13,21,5.2,9,.8),(21,15,3.7,6,1.15),(33,23,4.9,15,.7),(46,19,4.4,3,.95),(57,25,5.6,20,.75),(68,18,4.2,11,1.05),(79,22,5,7,.8),(90,20,4.6,14,.9)])
html=f'''<!doctype html>
<html lang="ko">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src 'self'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'">
<meta name="referrer" content="no-referrer">
<title>범타듀밸리2에서 만나요</title>
<meta name="description" content="{L[0]}. {L[1]}.">
<meta name="theme-color" content="#b795a8">
<link rel="icon" href="./favicon.svg" type="image/svg+xml">
<link rel="preload" href="./bg.webp" as="image" type="image/webp">
<meta property="og:type" content="website">
<meta property="og:locale" content="ko_KR">
<meta property="og:title" content="범타듀밸리2에서 만나요">
<meta property="og:description" content="{L[0]}. {L[1]}.">
<meta property="og:url" content="https://junlee122-bot.github.io/our-six-island/">
<meta property="og:image" content="https://junlee122-bot.github.io/our-six-island/og.jpg">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="노을 지는 바닷가 의자에 앉은 친구와 ‘범타듀밸리2에서 만나요’">
<meta name="twitter:card" content="summary_large_image">
<style>
html,body{{margin:0;height:100%;background:#b795a8}}
main{{position:fixed;inset:0;overflow:hidden;background:linear-gradient(#a98a9f,#e7b9a0 62%,#cfa964 84%)}}
.bg{{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;object-position:27% 100%}}
svg{{position:absolute;display:block;transform:translateX(-50%)}}
/* as on the game's first page: the words keep to the right of the bench */
.logo{{left:63.5%;top:8%;width:min(47vw,92vh)}}
.words{{left:63.5%;bottom:17.5%;width:min(29vw,56vh)}}
.sr{{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%);white-space:nowrap}}
.petals i{{position:absolute;top:-4%;width:calc(11px*var(--z));height:calc(14px*var(--z));border-radius:80% 15% 75% 30%;background:#fbc6cf;opacity:.9;animation:fall linear infinite,sway ease-in-out infinite alternate}}
@keyframes fall{{to{{top:104%}}}}
@keyframes sway{{from{{transform:translateX(-3vw) rotate(-50deg)}}to{{transform:translateX(3vw) rotate(130deg)}}}}
/* upright screens: the bench in the middle, all words in the sky above it */
@media (max-aspect-ratio:7/5){{
.logo{{left:50%;top:max(7%,env(safe-area-inset-top));width:min(92vw,62vh)}}
.words{{left:50%;bottom:auto;top:calc(max(7%,env(safe-area-inset-top)) + min(92vw,62vh)*.5);width:min(64vw,44vh)}}
}}
@media (prefers-reduced-motion:reduce){{.petals{{display:none}}}}
</style>
</head>
<body>
<main>
<img class="bg" src="./bg.webp" width="1920" height="1080" alt="">
<div class="petals" aria-hidden="true">{petals}</div>
<h1 class="sr">범타듀밸리2에서 만나요</h1>
<p class="sr">{L[0]}. {L[1]}.</p>
{logo}
{words}
</main>
</body>
</html>
'''
open(OUT+'/index.html','w').write(html)
open(OUT+'/favicon.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">{blossom(32,33,25,0,"#fff4dc","#fff4dc")}{blossom(32,33,20.5,0)}</svg>\n')
