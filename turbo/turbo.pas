{ TURBO.COM: menu and editor.  Written in the language it compiles. }
program turbo;
const rows=24; wid=79; tab=8;
type name=string[14]; str80=string[80]; line=string[255];
  blk=record adr,len:integer; mode,rsv:byte; fn:name; par:str80;
    err:byte; ln,pos,code,data,free:integer; msg:str80; efn:name end;
var q:blk; txt,tl,tmax:integer;      { text: address, length, room }
  top,cs,ol,cn,cx,cy,lx:integer;     { screen top, line start, old length, line no., column, row, left column }
  cl:line; chg,dirty,ins,ind,fin,blkon:boolean;
  bb,be:integer;                     { block: begin and end }
  work,main,cname:name; param:str80; mode:byte; c:char; f:file; fs,rs:string[30]; fo:string[10]; lastf:byte; compiled:boolean;
  sec:array[0..127] of byte;

function up(s:line):line;
var i:integer;
begin for i:=1 to length(s) do s[i]:=upcase(s[i]); up:=s end;

procedure key; begin read(kbd,c) end;

procedure ask(var s:str80; max:integer);  { one line of input, ESC keeps the old value }
var t:str80; k:char;
begin
  t:='';
  repeat
    read(kbd,k);
    if (k=#8) or (k=#127) then begin if length(t)>0 then begin delete(t,length(t),1); write(#8' '#8) end end
    else if (k>=' ') and (length(t)<max) then begin t:=t+k; write(k) end
  until (k=#13) or (k=#27) or (k=#3);
  if (k=#13) then s:=t; c:=k
end;

function defext(s,e:name):name;
begin if (s<>'') and (pos('.',s)=0) then s:=s+e; defext:=s end;

{ ---------- text ---------- }
function nextl(p:integer):integer;  { start of the next line, tl+1 when there is none }
begin
  while (p<tl) and (mem[txt+p]<>13) do p:=p+1;
  nextl:=p+1
end;
function prevl(p:integer):integer;
begin
  p:=p-1;
  while (p>0) and (mem[txt+p-1]<>13) do p:=p-1;
  if p<0 then p:=0; prevl:=p
end;
procedure getline;
var n:integer;
begin n:=nextl(cs)-1-cs; if n>255 then n:=255; ol:=n; move(mem[txt+cs],cl[1],n); cl[0]:=chr(n); chg:=false end;

function room(n:integer):boolean;
begin
  if tl+n>tmax then begin gotoxy(1,1); clreol; write('*** No room for more text.  Press ESC'); repeat key until c=#27; room:=false end
  else room:=true
end;
{ replace n bytes at p by m bytes; the caller fills them in }
function splice(p,n,m:integer):boolean;
begin
  splice:=true;
  if m>n then if not room(m-n) then begin splice:=false; exit end;
  if n<>m then begin
    move(mem[txt+p+n],mem[txt+p+m],tl-p-n);
    if bb>=p+n then bb:=bb+m-n else if bb>p then bb:=p;
    if be>=p+n then be:=be+m-n else if be>p then be:=p;
    if top>p then top:=top+m-n;
    tl:=tl+m-n
  end;
  dirty:=true; compiled:=false
end;
procedure putline;
var n:integer; o1,o2:integer;
begin
  if chg then begin
    n:=length(cl); while (n>0) and (cl[n]=' ') do n:=n-1;
    o1:=bb; o2:=be;
    if splice(cs,ol,n) then begin
      if (o1>cs) and (o1<=cs+ol) then if o1<=cs+n then bb:=o1 else bb:=cs+n;
      if (o2>cs) and (o2<=cs+ol) then if o2<=cs+n then be:=o2 else be:=cs+n;
      move(cl[1],mem[txt+cs],n); ol:=n
    end;
    chg:=false
  end
end;

{ ---------- screen ---------- }
procedure show(row,p:integer; cur:boolean);
var n,i,b,e:integer; t:line; on,w:boolean;
begin
  gotoxy(1,row+1);
  if p<=tl then begin
    if cur then t:=cl else begin n:=nextl(p)-1-p; if n>255 then n:=255; move(mem[txt+p],t[1],n); t[0]:=chr(n) end;
    n:=length(t); if n>lx+wid then n:=lx+wid;
    if blkon and (bb<be) and (be>p) and (bb<=p+n) then begin
      on:=false; b:=bb-p; e:=be-p;
      for i:=lx+1 to n do begin
        w:=(i>b) and (i<=e); if w<>on then begin if w then lowvideo else normvideo; on:=w end;
        if t[i]<' ' then write('^') else write(t[i])
      end; if on then normvideo
    end else for i:=lx+1 to n do if t[i]<' ' then write('^') else write(t[i])
  end;
  clreol
end;
procedure showall;
var i,p:integer;
begin p:=top; for i:=1 to rows do begin show(i,p,p=cs); if p<=tl then p:=nextl(p) end end;
procedure status;
begin
  gotoxy(1,1); lowvideo; write('Line ',cn,'  Col ',cx,'  ');
  if ins then write('Insert  ') else write('Overwrite  '); if ind then write('Indent  ');
  write(cname); normvideo; clreol; gotoxy(cx-lx,cy+1)
end;
procedure curs;  { keep the column on the screen }
var o:integer;
begin
  o:=lx;
  if cx-lx>wid then lx:=(cx-wid+15) and $FFF0 else if cx<=lx then lx:=(cx-1) and $FFF0;
  if lx<>o then showall
end;
procedure menu; forward;
{ find the row of cs; scroll when it is off the screen }
procedure place;
var p,i:integer;
begin
  p:=top; i:=1; while (p<cs) and (i<rows) do begin p:=nextl(p); i:=i+1 end;
  if (p<>cs) or (cs<top) then begin top:=cs; i:=1; while (i<rows div 2) and (top>0) do begin top:=prevl(top); i:=i+1 end; showall end;
  cy:=i
end;
procedure down;
begin
  if cs+ol<tl then begin
    putline; cs:=cs+ol+1; cn:=cn+1; getline;
    if cy<rows then cy:=cy+1 else begin top:=nextl(top); gotoxy(1,2); delline; show(rows,cs,true) end
  end
end;
procedure upl;
begin
  if cs>0 then begin
    putline; cs:=prevl(cs); cn:=cn-1; getline;
    if cy>1 then cy:=cy-1 else begin top:=cs; gotoxy(1,2); insline; show(1,cs,true) end
  end
end;
procedure setpos(p:integer);  { go to an offset }
var a:integer;
begin
  putline; if p>tl then p:=tl; if p<0 then p:=0;
  cs:=0; cn:=1; a:=nextl(0);
  while a<=p do begin cs:=a; cn:=cn+1; a:=nextl(a) end;
  getline; cx:=p-cs+1; place; curs
end;
function here:integer;
begin putline; if cx-1>ol then here:=cs+ol else here:=cs+cx-1 end;

procedure pad; begin while length(cl)<cx-1 do cl:=cl+' ' end;
procedure putch(k:char);
begin
  if length(cl)<250 then begin
    pad; chg:=true;
    if ins or (cx>length(cl)) then insert(k,cl,cx) else cl[cx]:=k;
    cx:=cx+1;
    if (cx>length(cl)) and (cx-lx<=wid) and not blkon then begin gotoxy(cx-1-lx,cy+1); if k<' ' then write('^') else write(k) end
    else if cx-lx<=wid then show(cy,cs,true);
    curs
  end
end;
procedure newline(stay:boolean);
var r:line; i:integer;
begin
  putline; i:=length(cl); if cx-1<i then i:=cx-1;
  if splice(cs+i,0,1) then begin
    mem[txt+cs+i]:=13; r:=cl; getline; show(cy,cs,true);
    if cy<rows then begin gotoxy(1,cy+2); insline; show(cy+1,cs+ol+1,false) end;
    if not stay then begin
      i:=1; if ind then while (i<=length(r)) and (r[i]=' ') and (i<cx) do i:=i+1;
      down;
      if i>1 then begin r:=copy(r,1,i-1); insert(r,cl,1); chg:=true; show(cy,cs,true) end;
      cx:=i; curs
    end
  end
end;
procedure joinl;  { join with the next line }
var r:line; n:integer;
begin
  putline;
  if cs+ol<tl then begin
    n:=nextl(cs+ol+1)-1-(cs+ol+1);
    if cx+n<250 then begin
      if cx-1<length(cl) then cl:=copy(cl,1,length(cl)) else pad;
      move(mem[txt+cs+ol+1],r[1],n); r[0]:=chr(n);
      if splice(cs+ol,n+1,0) then ; cl:=cl+r; chg:=true;
      showall
    end
  end
end;
procedure delch;
begin if cx<=length(cl) then begin delete(cl,cx,1); chg:=true; show(cy,cs,true) end else joinl end;
procedure backsp;
begin
  if cx>1 then begin cx:=cx-1; curs; if cx<=length(cl) then begin delete(cl,cx,1); chg:=true; show(cy,cs,true) end end
  else if cs>0 then begin upl; cx:=length(cl)+1; curs; joinl end
end;
procedure delln;
var n:integer;
begin
  putline; n:=nextl(cs)-cs; if cs+n>tl then n:=tl-cs;
  if splice(cs,n,0) then ; getline; cx:=1; curs;
  if top>cs then top:=cs; place; showall
end;
function wordc(k:char):boolean;
begin wordc:=k in ['A'..'Z','a'..'z','0'..'9','_'] end;
procedure wright;
begin
  if cx>length(cl) then begin if cs+ol<tl then begin down; cx:=1 end end
  else begin
    while (cx<=length(cl)) and wordc(cl[cx]) do cx:=cx+1;
    while (cx<=length(cl)) and not wordc(cl[cx]) do cx:=cx+1
  end; curs
end;
procedure wleft;
begin
  if cx>length(cl)+1 then cx:=length(cl)+1;
  if cx=1 then begin if cs>0 then begin upl; cx:=length(cl)+1 end end
  else begin
    cx:=cx-1; while (cx>1) and not wordc(cl[cx]) do cx:=cx-1;
    while (cx>1) and wordc(cl[cx-1]) do cx:=cx-1
  end; curs
end;
procedure page(d:integer);
var i:integer;
begin
  putline;
  for i:=1 to rows-2 do
    if d>0 then begin if cs+ol<tl then begin cs:=cs+ol+1; cn:=cn+1; if nextl(top)<=tl then top:=nextl(top); ol:=nextl(cs)-1-cs end end
    else if cs>0 then begin cs:=prevl(cs); cn:=cn-1; top:=prevl(top); if top>cs then top:=cs end;
  getline; i:=1; place; showall
end;
procedure prompt(s:str80); begin gotoxy(1,1); clreol; write(s) end;

procedure find(again:boolean);
var p,n,i,k:integer; s:str80; u,w,g,nn,hit:boolean; a,b:byte;
begin
  if not again then begin
    prompt('Find: '); if fs<>'' then write('(',fs,') '); s:=fs; ask(s,30); if c<>#13 then exit; if s<>'' then fs:=s;
    if lastf=2 then begin prompt('Replace with: '); s:=''; ask(s,30); if c<>#13 then exit; rs:=s end;
    prompt('Options (U W G N): '); s:=''; ask(s,10); fo:=up(s)
  end;
  if fs='' then exit;
  u:=pos('U',fo)>0; w:=pos('W',fo)>0; g:=pos('G',fo)>0; nn:=pos('N',fo)>0;
  p:=here; if g and not again then p:=0; n:=length(fs); s:=fs; if u then s:=up(s);
  repeat
    hit:=false; a:=ord(s[1]);
    while (p+n<=tl) and not hit do begin
      b:=mem[txt+p]; if u then b:=ord(upcase(chr(b)));
      if b=a then begin
        i:=1; hit:=true;
        while hit and (i<n) do begin b:=mem[txt+p+i]; if u then b:=ord(upcase(chr(b))); i:=i+1; if chr(b)<>s[i] then hit:=false end;
        if hit and w then begin if p>0 then if wordc(chr(mem[txt+p-1])) then hit:=false; if p+n<tl then if wordc(chr(mem[txt+p+n])) then hit:=false end
      end; if not hit then p:=p+1
    end;
    if hit then begin
      if lastf=2 then begin
        c:='Y'; if not nn then begin setpos(p); status; prompt('Replace (Y/N)? '); gotoxy(cx-lx,cy+1); key; c:=upcase(c) end;
        if c=#27 then g:=false;
        if c='Y' then begin putline; k:=length(rs); if splice(p,n,k) then begin move(rs[1],mem[txt+p],k); getline end; p:=p+k end else p:=p+n
      end else p:=p+n
    end
  until not hit or not g or (lastf=1);
  if hit then setpos(p) else begin
    if (lastf=2) and g then begin setpos(p) end
    else begin prompt('Not found.  Press ESC'); repeat key until c=#27 end
  end;
  getline; if lastf=2 then begin place; showall end
end;

{ ---------- files ---------- }
function load(n:name; at:integer; var len:integer):boolean;  { reads into the free room above the text }
var a,b,k:integer;
begin
  load:=false; {$I-} assign(f,n); reset(f); {$I+}
  if ioresult=0 then begin
    k:=filesize(f); if k>(tmax-at) shr 7 then begin k:=(tmax-at) shr 7; writeln; write('File too big') end;
    a:=txt+at; b:=a; if k>0 then blockread(f,mem[a],k); close(f); k:=k shl 7;
    { drop LF, stop at ^Z:  HL=from DE=to BC=count }
    inline($2A/a/$ED/$5B/b/$ED/$4B/k/$78/$B1/$28/$0F/$7E/$23/$0B/$FE/$1A/$28/$08/$FE/$0A/$28/$F1/$12/$13/$18/$ED/$ED/$53/b);
    len:=b-a; load:=true
  end
end;
procedure save(n:name; a,b:integer);
var i,p:integer; k:byte; g:name;
procedure o(x:byte); begin sec[p]:=x; p:=p+1; if p=128 then begin blockwrite(f,sec,1); p:=0 end end;
begin
  {$I-}
  if n=work then begin  { keep the old one as .BAK }
    g:=copy(n,1,pos('.',n))+'BAK'; if g<>n then begin assign(f,g); erase(f); i:=ioresult; assign(f,n); rename(f,g); i:=ioresult end
  end;
  assign(f,n); rewrite(f); p:=0; if b>a then
  for i:=txt+a to txt+b-1 do begin k:=mem[i]; o(k); if k=13 then o(10) end;
  repeat o(26) until p=0; close(f); {$I+}
  i:=ioresult; if i<>0 then begin writeln; write('Disk error ',i,'  Press ESC'); repeat key until c=#27 end
end;

{ ---------- editor ---------- }
procedure blkop(k:char);
var n,p,a:integer; s:str80;
begin
  p:=here; n:=be-bb;
  if k in ['C','V','Y','W'] then if not blkon or (n<=0) then exit;
  case k of
  'C','V':if (tl+n+n<=tmax) and not ((k='V') and (p>=bb) and (p<=be)) then begin
      move(mem[txt+bb],mem[txt+tmax-n],n);
      if k='V' then begin a:=bb; if splice(a,n,0) then ; if p>a then p:=p-n end;
      if splice(p,0,n) then begin move(mem[txt+tmax-n],mem[txt+p],n); bb:=p; be:=p+n end
    end;
  'Y':begin p:=bb; if splice(bb,n,0) then ; bb:=0; be:=0 end;
  'W':begin prompt('Write block to file: '); s:=''; ask(s,14); if (c=#13) and (s<>'') then save(defext(up(s),'.PAS'),bb,be) end;
  'R':begin prompt('Read block from file: '); s:=''; ask(s,14);
      if (c=#13) and (s<>'') then if load(defext(up(s),'.PAS'),tl,n) then if n>0 then begin
        if tl+n+n<=tmax then begin move(mem[txt+tl],mem[txt+tmax-n],n); if splice(p,0,n) then begin move(mem[txt+tmax-n],mem[txt+p],n); bb:=p; be:=p+n; blkon:=true end end
      end else begin prompt('File not found.  Press ESC'); repeat key until c=#27 end end
  end;
  cs:=0; cn:=1; cl:=''; ol:=0; chg:=false; if top>tl then top:=0;
  while (top>0) and (mem[txt+top-1]<>13) do top:=top-1;
  setpos(p); showall
end;
procedure edit;
var k:char; i:integer; e:boolean;
begin
  clrscr; normvideo; if cs>tl then cs:=0; e:=false; getline; place; showall; curs;
  repeat
    status; key; k:=c;
    if k=#0 then k:=' ';
    if k in [' '..'~'] then putch(k) else
    case k of
    ^S:if cx>1 then begin cx:=cx-1; curs end; ^D:if cx<250 then begin cx:=cx+1; curs end;
    ^E:upl; ^X:down; ^A:wleft; ^F:wright; ^R:page(-1); ^C:page(1);
    ^W:if top>0 then begin putline; top:=prevl(top); if cy<rows then cy:=cy+1 else begin cs:=prevl(cs); cn:=cn-1; getline end; gotoxy(1,2); insline; show(1,top,top=cs) end;
    ^Z:if nextl(top)<=tl then begin putline; top:=nextl(top); if cy>1 then cy:=cy-1 else begin cs:=nextl(cs); cn:=cn+1; getline end; gotoxy(1,2); delline; showall end;
    ^G:delch; #127,^H:backsp; ^Y:delln; ^N:newline(true); ^M:newline(false); ^V:ins:=not ins;
    ^T:if cx>length(cl) then joinl else begin
        if wordc(cl[cx]) then while (cx<=length(cl)) and wordc(cl[cx]) do delete(cl,cx,1) else delete(cl,cx,1);
        while (cx<=length(cl)) and (cl[cx]=' ') do delete(cl,cx,1); chg:=true; show(cy,cs,true) end;
    ^I:repeat putch(' ') until (cx-1) mod tab=0;
    ^P:begin key; putch(c) end;
    ^L:if lastf>0 then find(true);
    ^Q:begin key; case chr(ord(upcase(c)) and 31) of
        ^S:begin cx:=1; curs end; ^D:begin cx:=length(cl)+1; curs end;
        ^E:while cy>1 do upl; ^X:while (cy<rows) and (cs+ol<tl) do down;
        ^R:setpos(0); ^C:setpos(tl); ^Y:begin cl:=copy(cl,1,cx-1); chg:=true; show(cy,cs,true) end;
        ^F:begin lastf:=1; find(false) end; ^A:begin lastf:=2; find(false) end;
        ^B:setpos(bb); ^K:setpos(be); ^I:ind:=not ind end end;
    ^K:begin key; case chr(ord(upcase(c)) and 31) of
        ^B:begin bb:=here; blkon:=true; showall end; ^K:begin be:=here; blkon:=true; showall end;
        ^H:begin putline; blkon:=not blkon; showall end; ^T:begin while (cx>1) and wordc(cl[cx-1]) do cx:=cx-1; bb:=here; wright; be:=here; blkon:=true; showall end;
        ^C:blkop('C'); ^V:blkop('V'); ^Y:blkop('Y'); ^W:blkop('W'); ^R:blkop('R');
        ^D,^Q,^S,^X:e:=true end end
    end
  until e;
  putline; clrscr
end;

{ ---------- menu ---------- }
procedure uw(n:integer);  { 0..65535 }
var k:integer;
begin if n>=0 then write(n:6) else begin k:=(n shr 1) div 5; write(k:5,n-k*10:1) end; writeln(' bytes') end;
procedure hil(s:str80);
var i:integer;
begin for i:=1 to length(s) do if s[i]='~' then else begin if i>1 then if s[i-1]='~' then begin textcolor(6); write(s[i]); textcolor(7) end else write(s[i]) else write(s[i]) end end;
procedure menu;
begin
  clrscr; textcolor(5); writeln('RETRO PASCAL for CP/M   works like Turbo Pascal 3.0'); textcolor(7);
  writeln('Original software for the RETRO-Z80 emulator, not made by Borland'); writeln;
  hil('~Logged drive: '); writeln(chr(bdos(25)+65)); writeln;
  hil('~Work file: '); writeln(work); hil('~Main file: '); writeln(main); writeln;
  hil('~Edit     ~Compile  ~Run   ~Save'); writeln; writeln;
  hil('~Dir      ~Quit     compiler ~Options'); writeln; writeln;
  write('Text:'); uw(tl); write('Free:'); uw(tmax-tl)
end;
procedure askwork;
var s:str80;
begin
  writeln; write('Work file name: '); s:=''; ask(s,14); writeln;
  if (c=#13) and (s<>'') then begin
    s:=defext(up(s),'.PAS');
    if dirty and (work<>'') then begin write('Workfile ',work,' not saved.  Save (Y/N)? '); repeat key; c:=upcase(c) until c in ['Y','N']; writeln(c); if c='Y' then begin save(work,0,tl); dirty:=false end end;
    work:=s; write('Loading ',work); tl:=0; if not load(work,0,tl) then begin writeln; write('New file') end; writeln;
    dirty:=false; compiled:=false; top:=0; cs:=0; cn:=1; cx:=1; lx:=0; bb:=0; be:=0; blkon:=false; getline
  end
end;
procedure device(op:byte);  { the compiler is part of the emulator }
var a:integer;
begin a:=addr(q); port[$E5]:=lo(a); port[$E6]:=hi(a); port[$E4]:=op end;
procedure goerr;  { show the place of an error }
var p:integer;
begin
  write('  Press ESC'); repeat key until c=#27; p:=q.pos;
  if q.efn<>'' then begin if q.efn<>work then begin work:=''; dirty:=false; work:=q.efn; tl:=0; if load(work,0,tl) then ; top:=0; cs:=0; cn:=1; cx:=1; getline end end;
  if (q.efn<>'') or (main='') or (main=work) then begin cname:=work; top:=0; cs:=0; cn:=1; getline; clrscr; setpos(p); edit end
end;
function compile:boolean;
var s:integer;
begin
  compile:=false; q.fn:=work; q.adr:=txt; q.len:=tl; q.mode:=mode;
  if (main<>'') and (main<>work) then begin
    if dirty then begin writeln; write('Saving ',work); save(work,0,tl); dirty:=false end;
    q.fn:=main; q.len:=-1
  end;
  writeln; write('Compiling');  if mode=1 then write('  --> ',copy(q.fn,1,pos('.',q.fn)),'COM') else if mode=2 then write('  --> ',copy(q.fn,1,pos('.',q.fn)),'CHN');
  writeln; device(2); writeln;
  if q.err<>0 then begin write('Error ',q.err,': ',q.msg); if q.efn<>'' then write('  in ',q.efn); goerr end
  else begin writeln(q.ln:6,' lines'); writeln; write('Code: '); uw(q.code); write('Data: '); uw(q.data); write('Free: '); uw(q.free); compiled:=true; compile:=true end
end;
procedure run;
var ok:boolean; m:byte;
begin
  ok:=true; if not compiled or (mode<>0) then begin m:=mode; mode:=0; ok:=compile; mode:=m end;
  if ok then begin
    writeln; writeln('Running'); q.par:=param; device(3); normvideo;
    if q.err<>0 then begin writeln; write('Error position found.'); goerr end
  end
end;
procedure dir;
var i,j,k:integer; s:str80; m:name; fcb:array[0..35] of byte; op:byte;
begin
  writeln; write('Dir mask: '); s:=''; ask(s,14); writeln; m:=up(s);
  if (m='') or (length(m)=2) and (m[2]=':') then m:=m+'*.*';
  fillchar(fcb,36,0); fillchar(fcb[1],11,32);
  if copy(m,2,1)=':' then begin fcb[0]:=ord(m[1]) and 31; delete(m,1,2) end;
  j:=1;
  for i:=1 to length(m) do
    if m[i]='.' then j:=9
    else if m[i]='*' then begin if j<9 then k:=9 else k:=12; while j<k do begin fcb[j]:=63; j:=j+1 end end
    else if j<12 then begin fcb[j]:=ord(m[i]); j:=j+1 end;
  j:=0; op:=17; writeln;
  repeat
    bdos(26,addr(sec)); i:=bdos(op,addr(fcb)); op:=18;
    if i<4 then begin
      for k:=1 to 11 do begin write(chr(sec[i*32+k] and 127)); if k=8 then write('.') end;
      j:=j+1; if j mod 5=0 then writeln else write('   ')
    end
  until i>=4;
  bdos(26,$80); if j=0 then write('No file'); writeln
end;
procedure options;
var s:str80;
begin
  repeat
    clrscr;
    if mode=0 then write('Compile -->  ') else write('             '); hil('~Memory'); writeln;
    if mode=1 then write('Compile -->  ') else write('             '); hil('~Com-file'); writeln;
    if mode=2 then write('Compile -->  ') else write('             '); hil('c~Hn-file'); writeln; writeln;
    hil('~Parameters: '); writeln(param); writeln; hil('~Quit'); writeln; writeln; write('>'); key; c:=upcase(c);
    case c of 'M':mode:=0; 'C':mode:=1; 'H':mode:=2; 'P':begin writeln; write('Parameters: '); s:=''; ask(s,60); param:=s; c:=' ' end end;
    if c in ['M','C','H'] then compiled:=false
  until (c='Q') or (c=#13) or (c=#27);
  menu
end;
procedure logged;
var s:str80;
begin
  writeln; write('New drive: '); s:=''; ask(s,1); s:=up(s); if s<>'' then if s[1] in ['A'..'E'] then bdos(14,ord(s[1])-65);
  writeln
end;
var s:str80; ok:boolean;
begin
  txt:=heapptr; tmax:=stackptr-txt-1024; if tmax<0 then tmax:=32700; tl:=0; work:=''; main:=''; mode:=0; fs:=''; rs:=''; fo:=''; param:='';
  ins:=true; ind:=true; dirty:=false; compiled:=false; blkon:=false; bb:=0; be:=0; top:=0; cs:=0; cn:=1; cx:=1; lx:=0; lastf:=0; getline;
  if paramcount>0 then begin
    work:=defext(paramstr(1),'.PAS'); if not load(work,0,tl) then tl:=0; getline
  end;
  menu;
  fin:=false;
  repeat
    writeln; write('>'); key; c:=upcase(c); if c>' ' then write(c);
    case c of
    'L':logged; 'W':askwork; 'M':begin writeln; write('Main file name: '); s:=''; ask(s,14); if c=#13 then main:=defext(up(s),'.PAS'); compiled:=false; writeln end;
    'E':begin if work='' then askwork; if work<>'' then begin cname:=work; edit; writeln('Text:',tl:6,' bytes') end end;
    'C':begin if (work='') and (main='') then askwork; if (work<>'') or (main<>'') then ok:=compile end;
    'R':begin if (work='') and (main='') then askwork; if (work<>'') or (main<>'') then run end;
    'S':if work<>'' then begin writeln; write('Saving ',work); save(work,0,tl); dirty:=false; writeln end;
    'D':dir; 'O':options;
    'Q':begin
        fin:=true;
        if dirty then begin writeln; write('Workfile ',work,' not saved.  Save (Y/N)? '); repeat key; c:=upcase(c) until c in ['Y','N',#27]; if c=#27 then fin:=false; if c='Y' then save(work,0,tl) end
      end;
    ' ',#13,#27:menu end
  until fin;
  writeln
end.
