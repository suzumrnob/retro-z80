{ 実行時ライブラリのうち、この Pascal 自身で書いた部分。使う手続きだけがプログラムに入る }
type _s=string[255];
_fib=record flg,dev:byte; rsz,pos,siz:integer; bp,dty:byte; sec:integer; fcb:array[0..35] of byte; buf:array[0..127] of byte end;
_nod=record nx,sz:integer end;
var _hp:integer absolute '__HP'; _fl:integer absolute '__FRL'; _ior:byte absolute '__IOR';
const _p10:array[0..5] of real=(1E32,1E16,1E8,1E4,1E2,1E1);
_n10:array[0..5] of integer=(32,16,8,4,2,1);
{ ----- 数学 ----- }
function _sqrt(x:real):real;
var y:real; e:byte absolute x; f:byte absolute y; i:integer;
begin
 if x<0 then _asm('LD A,3|JP __RTE');
 if x=0 then _sqrt:=0 else begin
  y:=x; f:=(e+128) shr 1;
  for i:=1 to 6 do y:=(y+x/y)*0.5;
  _sqrt:=y
 end
end;
function _sin(x:real):real;
var y:real;
begin
 x:=frac(x*0.15915494309189533577);
 if x<0 then x:=x+1;
 if x>0.75 then x:=x-1 else if x>0.25 then x:=0.5-x;
 x:=x*6.28318530717958648; y:=x*x;
 _sin:=(((((((y*2.8114572543455E-15-7.6471637318198E-13)*y+1.6059043836822E-10)*y-2.5052108385442E-8)*y+2.7557319223986E-6)*y-1.9841269841270E-4)*y+8.3333333333333E-3)*y-0.16666666666666667)*y*x+x
end;
function _cos(x:real):real;
begin _cos:=_sin(x+1.57079632679489662) end;
function _ln(x:real):real;
var n:integer; e:byte absolute x; y,z:real;
begin
 if x<=0 then _asm('LD A,4|JP __RTE');
 n:=e-128; e:=128;
 if x<0.70710678118654752 then begin x:=x*2; n:=n-1 end;
 z:=(x-1)/(x+1); y:=z*z;
 _ln:=((((((((y*0.0588235294117647+0.0666666666666667)*y+0.0769230769230769)*y+0.0909090909090909)*y+0.111111111111111)*y+0.142857142857143)*y+0.2)*y+0.333333333333333)*y+1)*z*2+n*0.69314718055994531
end;
function _exp(x:real):real;
var n:integer; y:real; e:byte absolute y;
begin
 x:=x*1.44269504088896341;
 if x>127 then _asm('LD A,1|JP __RTE');
 if x<-127 then _exp:=0 else begin
  n:=round(x); x:=(x-n)*0.69314718055994531;
  y:=(((((((((x*2.755731922E-7+2.755731922E-6)*x+2.480158730159E-5)*x+1.984126984127E-4)*x+1.388888888889E-3)*x+8.333333333333E-3)*x+0.0416666666666667)*x+0.166666666666667)*x+0.5)*x+1)*x+1;
  n:=n+e; if n<=0 then y:=0 else e:=n;
  _exp:=y
 end
end;
function _arctan(x:real):real;
var y,b:real; neg,inv:boolean;
begin
 neg:=x<0; if neg then x:=-x;
 inv:=x>1; if inv then x:=1/x;
 b:=0;
 if x>0.26794919243112 then begin b:=0.52359877559829887; x:=(x*1.7320508075688773-1)/(x+1.7320508075688773) end;
 y:=x*x;
 x:=b+(((((((((-0.0526315789473684*y+0.0588235294117647)*y-0.0666666666666667)*y+0.0769230769230769)*y-0.0909090909090909)*y+0.111111111111111)*y-0.142857142857143)*y+0.2)*y-0.333333333333333)*y+1)*x;
 if inv then x:=1.57079632679489662-x;
 if neg then _arctan:=-x else _arctan:=x
end;
{ ----- 数と文字列 ----- }
procedure _fmtr(x:real;w,d:integer;var s:_s;max:integer);
var e,i,k,n,p:integer; neg:boolean; g:array[0..14] of byte; t:_s;
procedure put(c:char);
begin p:=p+1; t[p]:=c end;
procedure dig(i:integer);
begin if (i<1) or (i>13) then put('0') else put(chr(g[i]+48)) end;
begin
 neg:=x<0; if neg then x:=-x;
 e:=0; p:=0;
 fillchar(g,sizeof(g),0);
 if x<>0 then begin
  if x>=10 then begin for i:=0 to 5 do while x>=_p10[i] do begin x:=x/_p10[i]; e:=e+_n10[i] end end
  else if x<1 then for i:=0 to 5 do while x*_p10[i]<10 do begin x:=x*_p10[i]; e:=e-_n10[i] end;
  if x>=10 then begin x:=x/10; e:=e+1 end;
  if x<1 then begin x:=x*10; e:=e-1 end;
  _asm('LD HL,%x|LD DE,%g+1|LD B,13|CALL __RDIG')
 end;
 if d>24 then d:=-1;
 if d<0 then begin k:=w-7; if k>10 then k:=10; if k<1 then k:=1; n:=k+1 end
 else n:=e+1+d;
 { n 桁に丸める }
 if n>11 then i:=12 else i:=n+1;
 if i>=1 then begin
  if g[i]>=5 then begin
   k:=i-1; g[k]:=g[k]+1;
   while (k>0) and (g[k]=10) do begin g[k]:=0; k:=k-1; g[k]:=g[k]+1 end;
   if g[0]=1 then begin for k:=13 downto 1 do g[k]:=g[k-1]; g[0]:=0; e:=e+1; if d>=0 then n:=n+1; i:=i+1 end
  end;
  for k:=i to 13 do g[k]:=0
 end else fillchar(g,sizeof(g),0);
 if d<0 then begin
  if neg then put('-');
  dig(1); put('.');
  for i:=2 to n do dig(i);
  put('E');
  if e<0 then begin put('-'); e:=-e end else put('+');
  put(chr(e div 10+48)); put(chr(e mod 10+48))
 end else begin
  if neg then begin for i:=1 to n do if (i<14) and (g[i]<>0) then k:=-1; if (k=-1) then put('-') end;
  if e<0 then put('0') else for i:=1 to e+1 do dig(i);
  if d>0 then begin put('.'); for i:=e+2 to e+1+d do dig(i) end
 end;
 k:=w-p; if k<0 then k:=0;
 if k>max then k:=max;
 if k+p>max then p:=max-k;
 for i:=1 to k do s[i]:=' ';
 move(t[1],s[k+1],p); s[0]:=chr(k+p)
end;
procedure _stri(v,w:integer;var s:_s;max:integer);
var t:_s;
begin
 _asm('LD HL,(%v)|CALL __ITOS|LD DE,%t|LD A,20|CALL __SASG');
 while (length(t)<w) and (length(t)<max) do t:=' '+t;
 if length(t)>max then t[0]:=chr(max);
 move(t,s,length(t)+1)
end;
procedure _valr(var s:_s;var x:real;var c:integer);
var i,n,e,k:integer; y:real; neg,en,any:boolean;
begin
 i:=1; n:=length(s); y:=0; e:=0; neg:=false; any:=false;
 while (i<=n) and (s[i]=' ') do i:=i+1;
 if i<=n then if s[i]='-' then begin neg:=true; i:=i+1 end else if s[i]='+' then i:=i+1;
 while (i<=n) and (s[i] in ['0'..'9']) do begin if y<1E11 then y:=y*10+(ord(s[i])-48) else e:=e+1; any:=true; i:=i+1 end;
 if (i<=n) and (s[i]='.') then begin
  i:=i+1;
  while (i<=n) and (s[i] in ['0'..'9']) do begin if y<1E11 then begin y:=y*10+(ord(s[i])-48); e:=e-1 end; any:=true; i:=i+1 end
 end;
 if any and (i<=n) and (s[i] in ['E','e']) then begin
  i:=i+1; en:=false; k:=0;
  if i<=n then if s[i]='-' then begin en:=true; i:=i+1 end else if s[i]='+' then i:=i+1;
  if (i>n) or not (s[i] in ['0'..'9']) then any:=false;
  while (i<=n) and (s[i] in ['0'..'9']) do begin if k<100 then k:=k*10+ord(s[i])-48; i:=i+1 end;
  if en then e:=e-k else e:=e+k
 end;
 if any and (i>n) then begin
  c:=0;
  if (e>60) and (y<>0) then e:=60;
  for k:=0 to 5 do begin
   while e>=_n10[k] do begin y:=y*_p10[k]; e:=e-_n10[k] end;
   while e<=-_n10[k] do begin y:=y/_p10[k]; e:=e+_n10[k] end
  end;
  if neg then x:=-y else x:=y
 end else c:=i
end;
procedure _insert(var a,s:_s;max,p:integer);
var n,m,k:integer;
begin
 n:=length(a); m:=length(s);
 if n>0 then begin
  if p<1 then p:=1; if p>m then p:=m+1;
  if p+n-1>max then n:=max-p+1;
  if n>0 then begin
   k:=m-p+1; if p+n+k-1>max then k:=max-p-n+1;
   if k>0 then move(s[p],s[p+n],k) else k:=0;
   move(a[1],s[p],n);
   s[0]:=chr(p+n+k-1)
  end
 end
end;
{ ----- ヒープ ----- }
procedure _getm(var p:integer;n:integer);
var a,b:integer; q,r:^_nod;
begin
 n:=(n+3) and $FFFC; if n=0 then n:=4;
 b:=0; a:=_fl;
 while a<>0 do begin
  q:=ptr(a);
  if q^.sz=n then begin
   if b=0 then _fl:=q^.nx else begin r:=ptr(b); r^.nx:=q^.nx end;
   p:=a; exit
  end;
  if hi(q^.sz-n)<128 then if q^.sz>n then begin
   q^.sz:=q^.sz-n; p:=a+q^.sz; exit
  end;
  b:=a; a:=q^.nx
 end;
 a:=_hp+n;
 _asm('LD HL,(%a)|LD DE,300|ADD HL,DE|JR C,GMX|SBC HL,SP|JR C,GMO|GMX: LD A,0FFH|JP __RTE|GMO:');
 p:=_hp; _hp:=a
end;
procedure _freem(var p:integer;n:integer);
var a,b,k:integer; q,r:^_nod;
begin
 n:=(n+3) and $FFFC; if n=0 then n:=4;
 k:=p; b:=0; a:=_fl;
 while (a<>0) and (ord(ptr(a))<>0) and ((a xor $8000)<(k xor $8000)) do begin b:=a; q:=ptr(a); a:=q^.nx end;
 q:=ptr(k); q^.sz:=n; q^.nx:=a;
 if (a<>0) and (k+n=a) then begin r:=ptr(a); q^.sz:=n+r^.sz; q^.nx:=r^.nx end;
 if b=0 then _fl:=k else begin
  r:=ptr(b);
  if b+r^.sz=k then begin r^.sz:=r^.sz+q^.sz; r^.nx:=q^.nx; k:=b; q:=r end else r^.nx:=k
 end;
 if k+q^.sz=_hp then begin { いちばん上ならヒープを縮める }
  _hp:=k; b:=0; a:=_fl;
  while a<>k do begin b:=a; r:=ptr(a); a:=r^.nx end;
  if b=0 then _fl:=0 else begin r:=ptr(b); r^.nx:=0 end
 end
end;
function _maxavl:integer;
var a,m,k:integer; q:^_nod;
begin
 m:=stackptr-_hp-300; if (m>0) and (m<4) then m:=0;
 a:=_fl;
 while a<>0 do begin q:=ptr(a); k:=q^.sz; if (k xor $8000)>(m xor $8000) then m:=k; a:=q^.nx end;
 _maxavl:=m
end;
function _memavl:integer;
var a,m:integer; q:^_nod;
begin
 m:=stackptr-_hp-300; a:=_fl;
 while a<>0 do begin q:=ptr(a); m:=m+q^.sz; a:=q^.nx end;
 _memavl:=m
end;
{ ----- ファイル ----- }
function _sio(var f:_fib;n,adr,op:integer):integer;
begin
 f.fcb[33]:=lo(n); f.fcb[34]:=hi(n); f.fcb[35]:=0;
 bdos(26,adr); _sio:=bdos(op,addr(f.fcb)); bdos(26,$80)
end;
procedure _ffil(var f:_fib);
begin
 if _sio(f,f.sec,addr(f.buf),33)<>0 then f.buf[0]:=26 else f.sec:=f.sec+1;
 f.bp:=0
end;
procedure _ffls(var f:_fib);
begin
 if _sio(f,f.sec,addr(f.buf),34)<>0 then _ior:=$F0;
 f.sec:=f.sec+1; f.bp:=0; f.dty:=0
end;
procedure _sync(var f:_fib);
begin
 if f.dty<>0 then begin if _sio(f,f.sec,addr(f.buf),34)<>0 then _ior:=$F0; f.dty:=0 end
end;
procedure _gsec(var f:_fib;n:integer);
begin
 if f.sec<>n then begin
  _sync(f);
  if _sio(f,n,addr(f.buf),33)<>0 then fillchar(f.buf,128,0);
  f.sec:=n
 end
end;
procedure _assign(var f:_fib;var s:_s);
const dn:array[0..8] of array[1..4] of char=('CON:','TRM:','KBD:','LST:','AUX:','USR:','PRN:','PUN:','RDR:');
dv:array[0..8] of byte=(1,1,2,3,4,1,3,4,4);
var i,k,n:integer; c:char; t:string[8];
begin
 fillchar(f,48,0); fillchar(f.fcb[1],11,32); f.bp:=128;
 n:=length(s); t:='';
 for i:=1 to n do if i<9 then t:=t+upcase(s[i]);
 for i:=0 to 8 do if t=dn[i] then f.dev:=dv[i];
 if f.dev=0 then begin
  i:=1;
  if (n>1) and (s[2]=':') then begin f.fcb[0]:=ord(upcase(s[1])) and 31; i:=3 end;
  k:=1;
  while i<=n do begin
   c:=upcase(s[i]);
   if c='.' then k:=9 else if c>' ' then begin if (k<>9) and (k<12) or (k=9) and true then f.fcb[k]:=ord(c); k:=k+1 end;
   i:=i+1
  end;
 end
end;
procedure _close(var f:_fib);
var h:array[0..1] of integer absolute $80;
begin
 if f.flg=0 then begin _ior:=4; exit end;
 if f.dev=0 then begin
  if f.rsz=0 then begin
   if f.flg and 2<>0 then begin
    if f.bp>127 then _ffls(f);
    fillchar(f.buf[f.bp],128-f.bp,26); _ffls(f)
   end
  end else if f.rsz>0 then if f.flg>127 then begin
   _gsec(f,0); move(f.siz,f.buf[0],2); move(f.rsz,f.buf[2],2); f.dty:=1; _sync(f)
  end;
  if f.flg and $82<>0 then if bdos(16,addr(f.fcb))=255 then _ior:=$FF
 end;
 f.flg:=0
end;
procedure _open(var f:_fib;k,md:integer);
var a:integer;
begin
 if f.flg and 2<>0 then if f.dev=0 then _close(f);
 f.flg:=1+md; f.pos:=0; f.dty:=0; f.rsz:=k;
 if f.dev<>0 then begin if f.dev=1 then f.flg:=3; exit end;
 fillchar(f.fcb[12],24,0); a:=addr(f.fcb);
 if md=1 then begin
  bdos(19,a); fillchar(f.fcb[12],24,0);
  if bdos(22,a)=255 then begin _ior:=$F1; f.flg:=0; exit end;
  f.siz:=0
 end else begin
  if bdos(15,a)=255 then begin _ior:=1; f.flg:=0; exit end;
  bdos(35,a); f.siz:=f.fcb[33]+f.fcb[34] shl 8
 end;
 if k=0 then begin f.sec:=0; if md=0 then f.bp:=128 else f.bp:=0 end
 else begin
  f.flg:=3; f.sec:=-1; if md=1 then f.flg:=131;
  if k<0 then f.rsz:=-128 else if md=0 then begin
   _gsec(f,0); move(f.buf[0],f.siz,2); move(f.buf[2],a,2);
   if a<>k then begin _ior:=$90; f.flg:=0 end
  end
 end
end;
procedure _brw(var f:_fib;adr,wr:integer);
var a,b,q,r,n,s,o:integer;
begin
 if f.flg=0 then begin _ior:=4; exit end;
 if (wr=0) and (f.pos>=f.siz) then begin _ior:=$99; exit end;
 q:=f.rsz shr 7; r:=f.rsz and 127; a:=f.pos shr 7; b:=(f.pos and 127)*r+4;
 s:=f.pos*q+a*r+b shr 7; o:=b and 127; n:=f.rsz;
 while n>0 do begin
  _gsec(f,s); b:=128-o; if b>n then b:=n;
  if wr=0 then move(f.buf[o],mem[adr],b) else begin move(mem[adr],f.buf[o],b); f.dty:=1 end;
  adr:=adr+b; n:=n-b; s:=s+1; o:=0
 end;
 f.pos:=f.pos+1;
 if wr<>0 then begin f.flg:=131; if f.pos>f.siz then f.siz:=f.pos end
end;
procedure _blk(var f:_fib;adr,n,res,op:integer);
var i:integer; r:^integer;
begin
 if f.flg=0 then _ior:=4 else begin
  i:=0;
  while i<n do begin
   if (op=33) and (f.pos>=f.siz) then begin if res=0 then _ior:=$99; n:=0 end
   else if _sio(f,f.pos,adr,op)<>0 then begin if res=0 then if op=33 then _ior:=$99 else _ior:=$F0; n:=0 end
   else begin i:=i+1; adr:=adr+128; f.pos:=f.pos+1; if f.pos>f.siz then f.siz:=f.pos end
  end;
  if op=34 then f.flg:=131;
  if res<>0 then begin r:=ptr(res); r^:=i end
 end
end;
procedure _blkrd(var f:_fib;adr,n,res:integer);
begin _blk(f,adr,n,res,33) end;
procedure _blkwr(var f:_fib;adr,n,res:integer);
begin _blk(f,adr,n,res,34) end;
procedure _flush(var f:_fib);
begin if f.rsz>0 then _sync(f) end;
procedure _seek(var f:_fib;n:integer);
begin if (n<0) or (n>f.siz) then _ior:=$91 else f.pos:=n end;
function _fpos(var f:_fib):integer;
begin _fpos:=f.pos end;
function _fsize(var f:_fib):integer;
begin _fsize:=f.siz end;
function _eofb(var f:_fib):boolean;
begin _eofb:=f.pos>=f.siz end;
procedure _erase(var f:_fib);
begin fillchar(f.fcb[12],24,0); if bdos(19,addr(f.fcb))=255 then _ior:=1 end;
procedure _rename(var f:_fib;var s:_s);
var g:_fib;
begin
 _assign(g,s); move(g.fcb,f.fcb[16],16); f.fcb[16]:=0;
 if bdos(23,addr(f.fcb))=255 then _ior:=1;
 move(g.fcb[1],f.fcb[1],11)
end;
procedure _execf(var f:_fib);
begin
 fillchar(f.fcb[12],24,0);
 if bdos(15,addr(f.fcb))=255 then _ior:=1 else begin f.fcb[32]:=0; _asm('LD HL,(%f)|LD DE,12|ADD HL,DE|JP __EXEC') end
end;
