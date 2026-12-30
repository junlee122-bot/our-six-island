// The owner's one page: nine friends, and an invitation for each. The owner's
// key is typed in, kept only in the open page and sent only to this island.
const CSS = `:root{color-scheme:light}*{box-sizing:border-box}body{margin:0;background:#fbf4e4;color:#3a322b;font:17px/1.55 system-ui,"Apple SD Gothic Neo","Malgun Gothic",sans-serif}
main{max-width:640px;margin:0 auto;padding:36px 20px 60px}h1{font-size:28px;margin:0 0 4px}p{margin:0 0 20px;color:#7d7164}form{display:flex;gap:10px;flex-wrap:wrap}
input{flex:1 1 240px;font:inherit;padding:12px 16px;border:2px solid #d8cba9;border-radius:14px;background:#fffdf6}button{font:inherit;font-size:16px;padding:10px 16px;border:0;border-radius:14px;background:#27696f;color:#fff;cursor:pointer}
button.soft{background:#f0e6cb;color:#3a322b}button:focus-visible,input:focus-visible{outline:3px solid #e2703a;outline-offset:2px}button:disabled{opacity:.5}
ul{list-style:none;margin:0;padding:0}li{display:flex;flex-wrap:wrap;gap:10px;align-items:center;padding:14px 0;border-top:1px solid #e6dabb}li b{font-size:20px;min-width:56px}li span{flex:1 1 180px;color:#7d7164;font-size:15px}
#code{margin:0 0 24px;padding:20px;border-radius:18px;background:#fffdf6;border:2px solid #e2703a}#code output{display:block;font:700 30px/1.3 ui-monospace,Consolas,monospace;letter-spacing:.04em;overflow-wrap:anywhere;margin:4px 0 8px}#code p{margin:0 0 12px}#say{color:#b8502a;min-height:1.6em;margin:12px 0}[hidden]{display:none!important}`;
const JS = `const $=(s)=>document.querySelector(s);let key='';
const ask=async(path,who)=>{const r=await fetch('/owner/'+path,{method:who?'POST':'GET',headers:{authorization:'Bearer '+key,...(who?{'content-type':'application/json'}:{})},body:who?JSON.stringify({who}):undefined});const o=await r.json().catch(()=>({}));if(!r.ok)throw Object.assign(new Error(o.error||''),{status:r.status,wait:o.wait});return o};
const why=(e)=>$('#say').textContent=e.status===401?'열쇠가 맞지 않아요.':e.status===429?'여러 번 틀렸어요. '+Math.ceil((e.wait||60)/60)+'분 뒤에 다시 해 주세요.':e.status===503?'서버에 운영자 열쇠가 아직 없어요.':'섬에 닿지 못했어요. 잠시 뒤에 다시 해 주세요.';
const when=(t)=>{if(!t)return'';const d=Math.floor((Date.now()-t)/864e5);return d<1?'오늘 다녀감':d+'일 전 다녀감'};
const btn=(text,soft,act)=>{const b=document.createElement('button');b.type='button';b.textContent=text;if(soft)b.className='soft';b.onclick=async()=>{b.disabled=true;$('#say').textContent='';try{await act()}catch(e){why(e)}b.disabled=false};return b};
const give=async(path,who)=>{const o=await ask(path,who);$('#code').hidden=false;$('#code b').textContent=o.name+'의 초대 코드';$('#code output').textContent=o.code;$('#code p').textContent='한 번만 쓸 수 있고 '+o.days+'일 동안 살아 있어요. 이 화면을 닫으면 다시 볼 수 없어요.';$('#code').scrollIntoView({block:'nearest'});await list()};
async function list(){const o=await ask('friends');const ul=$('ul');ul.replaceChildren(...o.friends.map((f)=>{const li=document.createElement('li'),b=document.createElement('b'),s=document.createElement('span');b.textContent=f.name;s.textContent=[f.here?'지금 섬에 있어요':'',f.computers?'컴퓨터 '+f.computers+'대':'아직 들어온 적 없음',f.here?'':when(f.seen),f.invited?'보낸 코드가 있음':''].filter(Boolean).join(' · ');li.append(b,s,btn(f.computers?'컴퓨터 더하기':'초대 코드 만들기',!!f.computers,()=>give('invite',f.who)));if(f.computers)li.append(btn('잃어버렸어요',true,async()=>{if(confirm(f.name+'의 예전 컴퓨터를 모두 끊고 새 코드를 만들까요?'))await give('cut',f.who)}));return li}));$('form').hidden=true;$('#in').hidden=false}
$('form').onsubmit=async(e)=>{e.preventDefault();key=$('input').value.trim();$('#say').textContent='';try{await list();$('input').value=''}catch(x){why(x)}};
$('#copy').onclick=async()=>{await navigator.clipboard.writeText($('#code output').textContent);$('#copy').textContent='복사했어요';setTimeout(()=>$('#copy').textContent='복사하기',1500)};
$('#again').onclick=()=>list().catch(why);`;

export function page(): Response {
  const nonce = btoa(String.fromCharCode(...crypto.getRandomValues(new Uint8Array(16))));
  const html = `<!doctype html><html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>모시모시 섬 초대장</title><style nonce="${nonce}">${CSS}</style></head><body><main>
<h1>모시모시 섬 초대장</h1><p>친구마다 자기 이름이 적힌 코드로만 들어올 수 있어요.</p>
<form><input type="password" autocomplete="off" aria-label="운영자 열쇠" placeholder="운영자 열쇠" required><button>열기</button></form>
<div id="say" role="status"></div>
<section id="in" hidden><div id="code" hidden aria-live="polite"><b></b><output></output><p></p><button type="button" id="copy">복사하기</button></div><ul></ul><p></p><button type="button" class="soft" id="again">새로 보기</button></section>
</main><script nonce="${nonce}">${JS}</script></body></html>`;
  return new Response(html, { headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store', 'referrer-policy': 'no-referrer', 'x-content-type-options': 'nosniff', 'x-frame-options': 'DENY', 'content-security-policy': `default-src 'none'; style-src 'nonce-${nonce}'; script-src 'nonce-${nonce}'; connect-src 'self'; form-action 'none'; base-uri 'none'; frame-ancestors 'none'` } });
}
