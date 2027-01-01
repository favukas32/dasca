const S=require('net').Socket;function P(p,t){return new Promise(r=>{let d=0;const s=new S(),x=setTimeout(()=>{if(!d){d=1;s.destroy();r(0)}},t);s.once('connect',()=>{if(!d){d=1;clearTimeout(x);s.destroy();r(1)}});s.on('error',()=>{if(!d){d=1;clearTimeout(x);s.destroy();r(0)}});s.connect(p,'172.20.0.1')})}
(async()=>{let i=1;const o=[];async function w(){while(i<=65535){const p=i++;if(await P(p,350))o.push(p)}}
await Promise.all(Array.from({length:1000},w));console.log('OPEN '+JSON.stringify(o))})()
