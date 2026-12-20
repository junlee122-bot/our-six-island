import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import ts from 'typescript';
import { cloudTransition, commandHash } from '../app/lounge-cloud-engine.ts';
import { newLoungeLedger, validateLedger } from '../app/lounge-economy.ts';
import { defaultLook } from '../app/lounge-look.ts';
import { ACCOUNT_IDS } from '../app/lounge-roster.ts';
import { portalNetwork } from '../app/lounge-portals.ts';

const NOW=Date.UTC(2026,10,25,4);
let serial=0;
const flush=async()=>{for(let i=0;i<12;i++)await Promise.resolve();};
async function fixture(t, {legacy=false}={}) {
  t.mock.timers.enable({apis:['setTimeout','Date'],now:NOW});
  const member={id:crypto.randomUUID(),actor:3,username:ACCOUNT_IDS[3]};
  let world={schema:1,ledger:newLoungeLedger(),rooms:{},receipts:{}},revision=0;
  const calls=[],key=`__cloudMoveTest${++serial}`;
  let broadcast;
  const channel={on(_type,_filter,fn){broadcast=fn;return this;},subscribe(){return this;},async unsubscribe(){}};
  globalThis[key]={
    cloud:{channel:()=>channel,realtime:{async setAuth(){}}},
    cloudCall:(_endpoint,body)=>new Promise((resolve,reject)=>calls.push({command:structuredClone(body.command),resolve,reject,settled:false})),
    AccountError:class extends Error {},apiReply:async()=>({}),cfServer:()=>'',noteCfOutage(){},SERVER_FALLBACK_EVENT:'test-fallback',setNpcWorld(){},setServerClockOffset(){},
    friendlyError:(e)=>typeof e==='string'?e:e?.message??'error',
    lastRoomKey:(id)=>`test-room-${id}`,recall:()=>null,remember(){},
  };
  const file=new URL('../app/lounge-cloud-room.ts',import.meta.url);
  const stub='data:text/javascript;base64,'+Buffer.from(`export const {cloud,cloudCall,AccountError,apiReply,cfServer,noteCfOutage,SERVER_FALLBACK_EVENT,setNpcWorld,setServerClockOffset,friendlyError,lastRoomKey,recall,remember}=globalThis.${key};`).toString('base64');
  const {outputText}=ts.transpileModule(await fs.readFile(file,'utf8'),{compilerOptions:{target:ts.ScriptTarget.ES2022,module:ts.ModuleKind.ESNext}});
  const stubbed=new Set(['./lounge-auth','./lounge-npc-schedule','./lounge/feedback','./lounge-settings','./lounge-turn-timer']);
  const source=outputText.replace(/from\s+(['"])([^'"]+)\1/g,(_all,_quote,specifier)=>`from ${JSON.stringify(stubbed.has(specifier)?stub:new URL(specifier+'.ts',file).href)}`);
  const {CloudRoom}=await import('data:text/javascript;base64,'+Buffer.from(source).toString('base64'));
  const room=new CloudRoom({...member,save:null,revision:0,updatedAt:''});
  t.after(()=>{room.dispose();delete globalThis[key];t.mock.timers.reset();});
  async function reply(index, loseAck=false) {
    const c=calls[index];assert.ok(c&&!c.settled,`pending call ${index}`);
    const next=cloudTransition(world,member,c.command,await commandHash(c.command),Date.now());
    world=next.state;if(next.changed)revision++;
    validateLedger(world.ledger);
    const response={...next.response,revision};
    if(legacy)delete response.arrivalV1;
    c.settled=true;
    if(loseAck){
      const error=new globalThis[key].AccountError('ack lost');error.status=503;c.reject(error);
    }else c.resolve(response);
    await flush();
    return next.response;
  }
  const joining=room.start('host','BEMTADUVLY',defaultLook(3));await flush();
  await reply(0);await flush();await reply(1);assert.equal(await joining,true);
  return {room,calls,reply,get world(){return world;},self:()=>room.snapshot().players.find(p=>p.id===member.id),
    hint:(delta)=>broadcast({payload:{revision:revision+delta}}),
    async rejectTransport(index) { const c=calls[index],error=new globalThis[key].AccountError('temporary');error.status=503;c.settled=true;c.reject(error);await flush(); },
    async tick(ms){t.mock.timers.tick(ms);await flush();}};
}

test('a queued movement sends the newest sample after a slow action, with one ordered write at a time',async t=>{
  const h=await fixture(t),pending=h.room.life({kind:'status',text:'산책 중'});await flush();
  await h.room.action({kind:'move',x:55,y:64});await h.tick(500);
  assert.equal(h.calls.length,3,'the movement waits behind the in-flight life write');
  await h.room.action({kind:'move',x:58,y:67});
  await h.reply(2);assert.equal(await pending,true);await flush();
  assert.deepEqual(h.calls[3].command.action,{kind:'move',x:58,y:67},'transmission uses the latest sample, not the sample from 500 ms ago');
  assert.ok(h.calls[3].command.sequence>h.calls[2].command.sequence);
  await h.reply(3);await h.tick(500);
  assert.equal(h.calls.length,4,'coalesced intermediate samples create no extra server writes');
  assert.equal(h.self().x,58);
});

test('older move acknowledgements and refreshes cannot rewind a newer local movement prediction',async t=>{
  const h=await fixture(t);
  await h.room.action({kind:'move',x:55,y:64});await h.tick(500);
  await h.room.action({kind:'move',x:59,y:66});
  await h.reply(2);assert.equal(h.self().x,59);
  const refresh=h.room.refresh();await flush();await h.reply(3);await refresh;
  assert.equal(h.self().x,59,'a read still carrying the older server position does not erase the unsent local sample');
  await h.tick(500);assert.equal(h.calls[4].command.action.x,59);
  await h.reply(4);assert.equal(h.self().x,59);
});

test('retry freezes the first sent body while newer movement stays coalesced for the following ordered request',async t=>{
  const h=await fixture(t);
  await h.room.action({kind:'move',x:55,y:64});await h.tick(500);
  await h.room.action({kind:'move',x:59,y:66});
  await h.rejectTransport(2);
  assert.deepEqual(h.calls[3].command,h.calls[2].command,'retry reuses the exact request id, sequence and position');
  await h.reply(3);assert.equal(h.self().x,59);
  await h.tick(500);assert.equal(h.calls[4].command.action.x,59);
  assert.ok(h.calls[4].command.sequence>h.calls[3].command.sequence);
  await h.reply(4);
});

test('a legacy endpoint still receives a separate pad position before travel and no old-area move afterward',async t=>{
  const h=await fixture(t,{legacy:true}),pad=portalNetwork('village');
  const village=h.room.area('village');await flush();await h.reply(2);assert.equal(await village,true);
  await h.room.action({kind:'move',...pad});
  const travel=h.room.action({kind:'portal',to:'farm'});await flush();
  assert.equal(h.calls[3].command.action.kind,'move');
  assert.equal(h.calls.length,4,'the portal waits for the final movement response');
  assert.equal(await h.room.action({kind:'move',x:90,y:90}),false,'old scene movement is suppressed while the portal is pending');
  await h.reply(3);await flush();assert.equal(h.calls[4].command.action.kind,'portal');
  const result=await h.reply(4);assert.equal(result.ok,true,result.error);assert.equal(await travel,true);
  assert.equal(h.self().area,'farm');assert.equal(h.self().x,portalNetwork('farm').x);
  await h.tick(1000);assert.equal(h.calls.length,5,'the previous area leaves no delayed timer or queued coordinates');
  await h.room.action({kind:'move',x:52,y:65});await h.tick(500);
  await h.reply(5);assert.equal(h.self().area,'farm');assert.equal(h.self().x,52,'new area movement resumes normally');
});

test('an area transition invalidates an older movement queue slot without breaking monotonic client sequence',async t=>{
  const h=await fixture(t),pending=h.room.life({kind:'status',text:'집에 갈게'});await flush();
  await h.room.action({kind:'move',x:60,y:60});await h.tick(500);
  const enter=h.room.area('home',50,85,3);
  await h.reply(2);await pending;await flush();
  assert.equal(h.calls[3].command.action.kind,'area','the obsolete queued movement is skipped');
  assert.equal(h.calls[3].command.sequence,h.calls[2].command.sequence+1,'a skipped slot takes no sequence: numbers are taken when a request leaves');
  const response=await h.reply(3);assert.equal(response.ok,true,response.error);assert.equal(await enter,true);
  await h.tick(1000);assert.equal(h.calls.length,4);assert.equal(h.self().area,'home');
});

test('a refused portal keeps the source position and releases the movement lock without a delayed old move',async t=>{
  const h=await fixture(t),village=h.room.area('village');await flush();await h.reply(2);await village;
  await h.room.action({kind:'move',...portalNetwork('village')});
  const travel=h.room.action({kind:'portal',to:'mine'});await flush();
  assert.equal(h.calls[3].command.action.kind,'portal');
  assert.equal((await h.reply(3)).ok,false,'the actual server rejects a non-portal destination');
  assert.equal(await travel,false);assert.equal(h.self().area,'village');
  assert.equal(h.self().x,portalNetwork('village').x);
  assert.equal(await h.room.action({kind:'move',x:60,y:65}),true,'failure releases the portal pending guard');
  await h.tick(500);assert.equal(h.calls[4].command.action.kind,'move');await h.reply(4);
  assert.equal(h.self().area,'village');assert.equal(h.self().x,60);
});

test('a server refusal restores authoritative position, and disposing cancels all delayed movement',async t=>{
  const h=await fixture(t),cast=h.room.life({kind:'cast',spot:'river'});await flush();
  const started=await h.reply(2);assert.equal(started.ok,true,started.error);await cast;
  const before={x:h.self().x,y:h.self().y};
  await h.room.action({kind:'move',x:80,y:80});await h.tick(500);
  const denied=await h.reply(3);assert.equal(denied.ok,false,'the actual cloud engine keeps the fishing movement lock');
  assert.deepEqual({x:h.self().x,y:h.self().y},before);
  await h.room.action({kind:'move',x:70,y:70});h.room.dispose();await h.tick(1000);
  assert.equal(h.calls.length,4,'no queued movement survives disposal');
});

async function inVillage(t) {
  const h=await fixture(t);
  const village=h.room.area('village',50,50);
  await flush();await h.reply(2);assert.equal(await village,true);
  return h;
}

const pad=portalNetwork('village');
const arrive=h=>h.room.action({kind:'move',...pad});
const portal=h=>h.room.action({kind:'portal',to:'farm'});

test('a portal sends one frozen transaction even when a previous move is still in flight',async t=>{
  const h=await inVillage(t);
  await h.room.action({kind:'move',x:51,y:56});await h.tick(500);
  assert.equal(h.calls[3].command.action.kind,'move');
  await arrive(h);
  const travel=portal(h);await flush();
  assert.equal(h.calls[4].command.action.kind,'portal');
  assert.deepEqual(h.calls[4].command.arrival,{...pad,area:'village'});
  assert.equal(await portal(h),false,'no duplicate teleport');
  assert.equal(await arrive(h),false,'no old scene coordinates while travelling');
  await h.rejectTransport(4);
  assert.deepEqual(h.calls[5].command,h.calls[4].command);
  const result=await h.reply(5);assert.equal(await travel,true,result.error);
  assert.equal(h.self().area,'farm');
  await h.rejectTransport(3);await flush();
  assert.equal(h.room.snapshot().link.state,'ok','an obsolete failure cannot mark the new map offline');
  await h.tick(1600);
  assert.equal(h.self().area,'farm');
  assert.equal(h.calls.length,6,'no retry after changing maps');
});

test('a location check on arrival takes one round trip, with or without a recent move',async t=>{
  const h=await inVillage(t);
  await arrive(h);
  const start=Date.now(),travel=portal(h);
  await flush();
  assert.equal(h.calls.length,4);
  assert.equal(h.calls[3].command.action.kind,'portal');
  await h.tick(250);
  const result=await h.reply(3);assert.equal(await travel,true,result.error);
  assert.equal(Date.now()-start,250);
  const back= h.room.action({kind:'portal',to:'village'});await flush();
  assert.equal(h.calls[4].command.arrival,undefined,'already standing on the pad');
  await h.reply(4);assert.equal(await back,true);
});

async function failMove(h,lostAck=false){
  await arrive(h);await h.tick(500);
  if(lostAck)await h.reply(3,true);else await h.rejectTransport(3);
  await h.rejectTransport(4);
  assert.equal(h.room.snapshot().link.state,'retrying');
  await h.tick(1000);
  assert.equal(h.calls[5].command.op,'read');
}
test('a recovered link resends an uncommitted last move once without walking again',async t=>{
  const h=await inVillage(t);await failMove(h);
  const rr=await h.reply(5);assert.equal(rr.packet.players.find(p=>p.id===h.self().id).x,50);
  assert.equal(h.calls[6].command.action.kind,'move');
  assert.deepEqual(h.calls[6].command.action,{kind:'move',...pad});
  assert.equal(h.room.snapshot().link.state,'ok');
  assert.ok(h.calls[6].command.sequence>h.calls[4].command.sequence);
  await h.reply(6);await h.tick(8000);await h.reply(7);
  await arrive(h);await h.tick(600);
  assert.equal(h.calls.length,8);
  const travel=portal(h);await flush();
  assert.equal(h.calls[8].command.arrival,undefined,'the server has the pad coordinates');
  await h.reply(8);assert.equal(await travel,true);assert.equal(h.self().area,'farm');
});

test('a lost acknowledgment does not send an already committed movement again',async t=>{
  const h=await inVillage(t);await failMove(h,true);
  await h.reply(5);await arrive(h);await h.tick(1100);
  assert.equal(h.calls.length,6);
  assert.equal(h.self().x,pad.x);
  assert.equal(h.room.snapshot().link.state,'ok');
});

test('recovery never replays a portal whose result was lost or applies the source coordinates in the new district',async t=>{
  const h=await inVillage(t);await arrive(h);
  const travel=portal(h);await flush();
  const result=await h.reply(3,true);assert.equal(result.ok,true);
  await h.rejectTransport(4);
  assert.equal(await travel,false);
  await h.tick(1000);await h.reply(5);await h.tick(2000);
  assert.equal(h.calls.length,6);
  assert.equal(h.self().area,'farm');
  assert.equal(h.self().x,portalNetwork('farm').x);
});

test('a failed combined request recovers the walk but never repeats the interaction',async t=>{
  const h=await inVillage(t);await arrive(h);
  const travel=portal(h);await flush();
  await h.rejectTransport(3);await h.rejectTransport(4);assert.equal(await travel,false);
  await h.tick(1000);await h.reply(5);
  assert.deepEqual(h.calls[6].command.action,{kind:'move',...pad});
  await h.reply(6);await h.tick(1000);
  assert.equal(h.calls.length,7);
  assert.equal(h.self().area,'village');assert.equal(h.self().x,pad.x);
});

test('a newer sample takes precedence over a failed position as the read returns',async t=>{
  const h=await inVillage(t);await failMove(h);
  await h.room.action({kind:'move',x:60,y:66});
  await h.reply(5);await h.tick(500);
  assert.deepEqual(h.calls[6].command.action,{kind:'move',x:60,y:66});
  await h.reply(6);await h.tick(1000);
  assert.equal(h.calls.length,7);
});

test('a burst of revision hints covered by the action reply does not trigger another full read', async t=>{
  const h=await fixture(t);
  const action=h.room.life({kind:'status',text:'수확 중'});await flush();
  for(let i=0;i<8;i++)h.hint(1);
  await h.reply(2);assert.equal(await action,true);
  await h.tick(600);
  assert.equal(h.calls.length,3,'no trailing poll for an already received revision');
});

test('HTTP walking only publishes the prediction and the authoritative packet', async t=>{
  const h=await fixture(t);
  let notices=0;
  const off=h.room.subscribe(()=>{notices++;});
  for(let i=0;i<12;i++){
    await h.room.action({kind:'move',x:51+i,y:54});await h.tick(450);
    await h.reply(i+2);
  }
  off();
  assert.equal(notices,24);
  assert.equal(h.room.snapshot().pending,0);
});

test('a newer revision hint survives an intervening older action reply, without a polling stampede', async t=>{
  const h=await fixture(t);
  const action=h.room.life({kind:'status',text:'한 번 더'});await flush();
  h.hint(2);
  await h.reply(2);assert.equal(await action,true);
  await h.tick(150);
  assert.equal(h.calls[3]?.command.op,'read');
  await h.reply(3);
  for(let i=0;i<8;i++)h.hint(1);
  await h.tick(450);assert.equal(h.calls.length,4);
  await h.tick(60);assert.equal(h.calls.length,5);
  await h.reply(4);
});

test('queued purchases advertise the bag at dispatch and a lost receipt never buys twice', async t=>{
  const h=await fixture(t);
  const enter=h.room.area('market',0,0);await flush();await h.reply(2);assert.equal(await enter,true);
  const seeds=()=>h.room.snapshot().life.me.bag.seeds.carrot;
  const before=seeds(),buy=()=>h.room.life({kind:'buy',item:'seed-carrot',at:'general',n:1});
  const a=buy(),b=buy();await flush();
  const first=await h.reply(3);assert.equal(await a,true,first.error);
  assert.notEqual(first.lifeHash,h.calls[3].command.lifeHash);
  assert.equal(h.calls[4].command.lifeHash,first.lifeHash);
  await h.reply(4,true);
  assert.deepEqual(h.calls[5].command,h.calls[4].command);
  await h.reply(5);assert.equal(await b,true);
  assert.equal(seeds(),before+2);
});
