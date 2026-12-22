// テスト用の小さなディスク装置（本物は devices.js。ポートの約束は同じ）
export class TestDisk{constructor(){this.f=new Map();this.ch={};this.x=0;this.st=0;this.p='';this.q=[]}
in(r){const c=this.ch[this.x];switch(r){case 0:return this.st;case 1:return this.q.shift()||0;case 2:return c&&c.r&&c.i<c.d.length?c.d[c.i++]:0;case 3:return c&&c.r&&c.i<c.d.length?0:0x80;case 6:return c?(c.r?1:2):0}return 0}
out(r,v){if(r===1){this.p+=String.fromCharCode(v);return}if(r===3){this.x=v;return}if(r===2){const c=this.ch[this.x];if(c&&!c.r)c.d.push(v);return}
const n=this.p.toUpperCase(),rd=(d)=>{this.ch[this.x]={r:true,d,i:0};this.st=0};this.st=0;switch(v){case 0:this.p='';break;case 1:{const f=this.f.get(n);if(!f)this.st=1;else rd(f.t==='B'||f.t==='P'?[...f.d]:[...f.d]);break}
case 2:this.ch[this.x]={n,t:'T',d:[]};break;case 7:{const f=this.f.get(n);this.ch[this.x]={n,t:'T',d:f?[...f.d]:[]};break}
case 3:{const c=this.ch[this.x];delete this.ch[this.x];if(c&&!c.r){if(this.x===0){const t=String.fromCharCode(c.d[0]),a=c.d[1]|c.d[2]<<8;this.f.set(c.n,{t,a,d:c.d.slice(3)})}else this.f.set(c.n,{t:c.t,a:0,d:c.d})}break}
case 4:this.ch[this.x]={n,d:[]};break;case 5:{const f=this.f.get(n);if(!f)this.st=1;else rd([f.t.charCodeAt(0),f.a&255,f.a>>8,f.d.length&255,f.d.length>>8,...f.d]);break}
case 6:rd([...[...this.f].map(([k,f])=>'\r'+f.t+' '+k+' '+f.d.length).join('')+'\r'].map(c=>c.charCodeAt(0)));break;case 8:this.st=this.ch[this.x]?0:5;break;case 9:if(!this.f.delete(n))this.st=1;break;case 10:{const[a,b]=n.split('\t');const f=this.f.get(a);if(!f)this.st=1;else{this.f.delete(a);this.f.set(b,f)}break}
case 13:this.ch[this.x].i--;break;case 11:case 12:{const c=this.ch[this.x],l=v===11?c.i||0:c.d.length;this.q=[l&255,l>>8]}}}}
