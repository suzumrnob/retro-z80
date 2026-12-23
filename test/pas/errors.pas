{$R+} type c=(aa,bb); var i,j:integer; a:array[1..10] of integer; s:string[5]; r:real; b:1..5; n:char; p:^integer;
procedure deep(n:integer); var q:array[1..50] of integer; begin q[1]:=n; deep(n+1) end;
begin
 write('n? '); read(i); write('r? '); readln(r); write('s? '); readln(s); writeln; writeln(i,r:8:2,'[',s,']');
 write('c? '); read(kbd,n); writeln(n); while not keypressed do; read(kbd,n); writeln('key ',n);
 case i of 1:a[i+10]:=1; 2:b:=i+9; 3:j:=j div (i-3); 4:r:=sqrt(-r); 5:r:=ln(0); 6:deep(1); 7:i:=trunc(r*1e6); 8:while true do new(p); 9:r:=exp(200); 10:halt; 11:begin repeat writeln('loop') until false end end; writeln('end')
end.
