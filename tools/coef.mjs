// 関数の近似式の係数を求める（Remez 法の代わりに、チェビシェフ点で最小二乗を繰り返して誤差をならす）
export function fit(f,a,b,n,{odd=false,rel=true}={}){// odd: f(x)=x*P(x^2)
const N=400,xs=[],w=[];for(let i=0;i<N;i++){xs.push((a+b)/2+(b-a)/2*Math.cos(Math.PI*(i+.5)/N));w.push(1)}const B=(x,k)=>odd?x**(2*k+1):x**k;let c;
for(let it=0;it<60;it++){const A=Array.from({length:n},()=>Array(n+1).fill(0));xs.forEach((x,i)=>{const y=f(x),s=rel?1/Math.abs(y||1):1,W=w[i]*s*s;for(let r=0;r<n;r++){for(let q=0;q<n;q++)A[r][q]+=W*B(x,r)*B(x,q);A[r][n]+=W*B(x,r)*y}});
for(let i=0;i<n;i++){let p=i;for(let r=i+1;r<n;r++)if(Math.abs(A[r][i])>Math.abs(A[p][i]))p=r;[A[i],A[p]]=[A[p],A[i]];for(let r=0;r<n;r++)if(r!==i){const k=A[r][i]/A[i][i];for(let q=i;q<=n;q++)A[r][q]-=k*A[i][q]}}c=A.map((r,i)=>r[n]/r[i]);
let mx=0;const e=xs.map(x=>{let v=0;for(let k=0;k<n;k++)v+=c[k]*B(x,k);const y=f(x);const d=Math.abs(v-y)*(rel?1/Math.abs(y||1):1);mx=Math.max(mx,d);return d});xs.forEach((x,i)=>w[i]*=(e[i]/mx)*.5+.5);c.err=mx}return c}
if(process.argv[1].endsWith('coef.mjs')){const P=(n,c)=>console.log(n,c.err,c.join(' '));
P('2^x',fit(x=>2**x,0,1,8));P('ln',fit(z=>Math.log((1+z)/(1-z)),1e-9,.1716,4,{odd:true}));P('sin',fit(x=>Math.sin(2*Math.PI*x),1e-9,.25,5,{odd:true}));P('atn',fit(Math.atan,1e-9,1,9,{odd:true}));P('atn half',fit(Math.atan,1e-9,.4143,6,{odd:true}))}
