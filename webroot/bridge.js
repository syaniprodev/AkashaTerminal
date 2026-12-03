/* Akasha Terminal — bridge glue
   Real mode: window.AkashaBridge injected by the APK (RootBridge @JavascriptInterface).
   Sim mode: AkashaBridge absent → index.html runs prototype simulation unchanged. */
(function(){
'use strict';
const AB=window.AkashaBridge||null;
const CMD='/data/adb/akasha/scripts/akashactl';
/* UI tweak key → akashactl tweak id (module config/registry.json) + optional arg builder.
   {} arg is space-joined by akashactl (argv: apply <id> <arg...>). */
const MAP={
  gov:{id:'cpu.governor'},io:{id:'cpu.iosched'},cpup:{id:'cpu.limit'},
  a76min:{id:'cpu.freq.a76',f:v=>['min',v]},a76max:{id:'cpu.freq.a76',f:v=>['max',v]},
  a55min:{id:'cpu.freq.a55',f:v=>['min',v]},a55max:{id:'cpu.freq.a55',f:v=>['max',v]},
  bwmin:{id:'cpubw.freq',f:v=>['min',v]},bwmax:{id:'cpubw.freq',f:v=>['max',v]},
  core1:{id:'cpu.core',f:v=>['1',v]},core2:{id:'cpu.core',f:v=>['2',v]},
  core3:{id:'cpu.core',f:v=>['3',v]},core4:{id:'cpu.core',f:v=>['4',v]},
  core5:{id:'cpu.core',f:v=>['5',v]},core6:{id:'cpu.core',f:v=>['6',v]},
  core7:{id:'cpu.core',f:v=>['7',v]},core8:{id:'cpu.core',f:v=>['8',v]},
  gpumin:{id:'gpu.freq',f:v=>['min',v]},gpumax:{id:'gpu.freq',f:v=>['max',v]},
  gpup:{id:'gpu.limit'},gpugov:{id:'gpu.governor'},
  rammin:{id:'cpubw.freq',f:v=>['min',v]},rammax:{id:'cpubw.freq',f:v=>['max',v]},
  zram:{id:'zram.size'},zalg:{id:'zram.alg'},zfirst:{id:'zram.first'},
  swap:{id:'vm.swappiness'},vfs:{id:'vm.vfs_cache'},
  swf:{id:'swapfile.on'},swfsize:{id:'swapfile.size'},
  bypass:{id:'bat.bypass'},cutoff:{id:'bat.cutoff'},
  tcp:{id:'net.tcp'},mtu:{id:'net.mtu'},dns:{id:'net.dns'},saver:{id:'net.saver'},scan:{id:'net.scan'},
  owarm:{id:'net.wifi.owarm'},ecn:{id:'net.ecn'},
  thrm:{id:'thermal.hotplug'},tlim:{id:'thermal.limit'},
  boot:{id:'core.boot_apply'},cleanram:{id:'ram.clean'}
};
const norm=v=>typeof v==='boolean'?(v?1:0):(v==null?'':String(v));
const AK=window.AK={
  real:!!(AB&&AB.exec),
  last:null,errs:0,tjm:null,period:1000,
  j(args,bin){try{const out=bin?AB.exec(bin+' '+args):AB.exec(CMD+' '+args);return out?JSON.parse(out):null}catch(e){return null}},
  status(){return AK.last},
  root(){try{const s=(AB.rootStatus&&AB.rootStatus())||'';return /ok|granted|root/i.test(s)}catch(e){return false}},
  /* UI keys + pending P → [{id,key,args:[...]}] for akashactl */
  mapKeys(keys,P){const out=[];(keys||[]).forEach(k=>{const m=MAP[k];if(!m)return;const v=norm(P[k]);
    out.push({id:m.id,key:k,args:m.f?m.f(v):(v===''?[]:[v])})});return out},
  apply(list){const res=[];(list||[]).forEach(t=>{const a=(t.args&&t.args.length)?(' '+t.args.join(' ')):'';const o=AK.j('apply '+t.id+a);
    res.push({id:t.id,key:t.key,ok:!!(o&&o.ok),msg:(o&&o.msg)||''})});return res},
  revert(id){return AK.j('revert '+id)},
  conflicts(){return AK.j('conflicts')},
  exportLog(){return AK.j('export-log')},
  cleanRam(){return AK.j('apply ram.clean 1','su')},
  poll(){const st=AK.j('status');if(st&&st.ok!==false&&st.cpu){AK.last=st;AK.errs=0}else{AK.errs++}},
  start(period){if(!AK.real)return;AK.period=period||1000;AK.poll();
    AK.tjm=setInterval(AK.poll,AK.period);
    document.addEventListener('visibilitychange',()=>{if(document.hidden){if(AK.tjm)clearInterval(AK.tjm);AK.tjm=null}
      else if(!AK.tjm){AK.poll();AK.tjm=setInterval(AK.poll,AK.period)}})},
  setPeriod(period){AK.period=period||1000;if(AK.tjm){clearInterval(AK.tjm);AK.tjm=setInterval(AK.poll,AK.period)}}
};
})();
