-- Two 120x120 portraits, then 24px inventory icons. Run in Aseprite.
local s=Sprite(240,144,ColorMode.RGB)
local im,origin
local limit=120
local pal={}
for k,v in pairs{
 k="0b0a10",b="191520",d="302330",e="593740",a="78504a",f="a17257",c="d3aa7a",w="ffe7b0",
 h="492329",g="8d4624",j="d78a34",l="ffcb5c",u="fff9ce",r="6c152c",t="c52930",v="ff5533",
 m="10232b",n="214049",o="366968",p="7eac94",q="c7eccc",i="74d9ff"} do
 pal[k]=app.pixelColor.rgba(tonumber(v:sub(1,2),16),tonumber(v:sub(3,4),16),tonumber(v:sub(5),16),255)
end
local function layer(name,x)
 local l=s:newLayer();l.name=name
 im=s:newCel(l,1,Image(s.spec)).image;origin=x
end
local function px(x,y,c)
 x=math.floor(x+.5)+origin;y=math.floor(y+.5)
 if x>=0 and x<240 and y>=0 and y<limit then im:drawPixel(x,y,pal[c]) end
end
local function box(x,y,w,h,c)
 for j=0,h-1 do for i=0,w-1 do px(x+i,y+j,c) end end
end
local function line(x,y,u,v,c)
 local n=math.max(1,math.abs(x-u),math.abs(y-v))
 for i=0,n do px(x+(u-x)*i/n,y+(v-y)*i/n,c) end
end
local function poly(c,t)
 for y=0,143 do
  local xs={}
  local j=#t-1
  for i=1,#t,2 do
   if (t[i+1]>y)~=(t[j+1]>y) then
    table.insert(xs,t[i]+(y-t[i+1])*(t[j]-t[i])/(t[j+1]-t[i+1]))
   end
   j=i
  end
  table.sort(xs)
  for i=1,#xs,2 do for x=math.ceil(xs[i]),math.floor(xs[i+1]) do px(x,y,c) end end
 end
end
local function ring(x,y,r,c)
 for i=0,359 do local a=i*math.pi/180;px(x+math.cos(a)*r,y+math.sin(a)*r,c) end
end
local function gem(x,y,r)
 for i=-r,r do
  local h=r-math.abs(i)
  line(x+i,y-h,x+i,y+h,"g");px(x+i,y-h,"l")
  if h>=2 then line(x+i,y-h+2,x+i,y+h-1,i<0 and "t" or "r") end
 end
 line(x-1,y-r+3,x-r+3,y-1,"v");box(x-1,y-2,2,2,"w")
end
local function halo(x,y)
 for _,r in ipairs{34,36,41} do ring(x,y,r,r==36 and "j" or "g") end
 for i=0,31 do
  local a=i*math.pi/16
  local m,n=math.cos(a),math.sin(a)
  line(x+37*m,y+37*n,x+40*m,y+40*n,"g")
  if i%4==0 then line(x+41*m,y+41*n,x+46*m,y+46*n,"j") end
 end
end
layer("Ivory serpent - mail",0)
halo(54,56)
poly("k",{0,120,7,103,23,88,36,66,73,55,80,74,72,93,76,108,88,120})
for row=0,6 do
 for col=0,3 do
  local x=32+col*11-row*4+row%2*4; local y=66+row*8+col
  poly("e",{x,y,x+12,y,x+10,y+8,x+4,y+12,x,y+7})
  poly("d",{x+2,y+2,x+10,y+1,x+6,y+9,x+2,y+6})
  line(x+1,y+7,x+5,y+11,"a");line(x+6,y+10,x+10,y+6,"f")
 end
end
poly("a",{68,64,80,69,72,96,79,113,86,120,56,120,54,104})
for i=0,5 do
 local y=75+i*8; local x=math.floor(65-9*math.sin(i*.65))
 poly("c",{x,y,x+12,y-2,x+11,y+3,x+1,y+6})
 line(x+2,y+1,x+10,y-1,"w")
end
poly("g",{18,87,27,83,50,96,73,95,74,102,50,108,20,96})
line(21,86,48,99,"l");line(21,94,49,106,"j");line(51,99,73,96,"w")
gem(48,101,10)
layer("Crown and skull",0)
for i=0,2 do
 local x=3+i*16;local y=9+(i%2)*14
 poly("k",{x,y,x+9,y+20,x+35,47,x+29,59,x+6,44,x,26})
 poly("g",{x+2,y+5,x+10,y+21,x+33,47,x+27,54,x+7,42,x+2,27})
 poly("j",{x+2,y+5,x+10,y+21,x+31,46,x+14,40,x+6,30})
 line(x+3,y+10,x+9,y+24,"w");line(x+9,y+24,x+26,43,"l")
end
poly("k",{13,65,35,39,58,29,80,37,93,51,113,58,116,69,106,77,92,76,87,82,70,82,47,70,27,72})
poly("a",{16,64,37,41,58,31,79,38,92,53,112,59,114,68,106,73,74,68,53,61,29,70})
poly("c",{23,60,45,38,59,33,78,40,87,51,111,60,112,66,102,70,75,64,49,55})
poly("w",{46,42,58,34,76,40,84,49,69,42,62,43,75,49})
poly("w",{88,54,111,60,105,63,97,62})
poly("k",{52,51,65,47,78,52,84,61,72,63,61,59})
poly("r",{59,52,68,50,77,54,80,60,68,58})
poly("v",{62,52,70,52,77,56,78,59,69,56})
box(72,53,2,6,"k");box(69,53,2,2,"u")
poly("k",{100,65,108,62,106,66})
poly("c",{61,69,75,74,105,75,86,80,72,79})
for x=78,106,7 do
 local y=65+math.floor((x-78)/5)
 poly("w",{x,y,x+5,y+1,x+2,y+(x==85 and 11 or 6)})
end
for i=0,2 do
 local x=22+8*i
 poly("g",{x,60-i*5,x+12,49-i*4,x+19,61-i*4,x+11,73-i*4})
 line(x,60-i*5,x+12,49-i*4,"l")
end
gem(48,52,9)
line(82,49,90,56,"a");line(90,56,89,61,"a");line(92,59,96,59,"a")
line(53,61,63,65,"f");line(61,65,67,70,"f")
layer("Keeper - vestments",120)
halo(61,51)
poly("k",{5,120,18,89,36,78,26,65,31,36,44,18,64,10,85,23,98,53,93,75,112,90,119,120})
poly("n",{11,120,20,90,42,80,30,66,33,37,48,18,64,12,83,24,95,51,90,76,109,91,117,120})
poly("m",{26,120,38,83,68,66,84,43,88,73,70,95,101,84,89,103,97,120})
poly("o",{32,62,37,35,50,19,64,14,79,25,61,21,46,31})
poly("o",{85,34,94,57,84,70,87,52,76,67})
poly("k",{29,64,40,39,56,25,74,35,81,56,70,79,53,89,37,79})
for i=0,2 do
 line(29+i,64,41+i,38,i==1 and "l" or "g")
 line(41+i,38,56+i,24,i==1 and "l" or "g")
 line(56+i,24,75+i,36,i==1 and "j" or "h")
 line(75+i,36,83+i,54,i==1 and "g" or "h")
end
for i=0,4 do
 local y=80+i*6
 line(26,y,50,y+16,"o");line(51,y+16,88,y-3,"o")
 line(55,y+17,99,y,"m")
end
poly("r",{30,83,42,90,64,120,44,120})
poly("r",{75,85,98,79,81,120,58,120})
line(30,83,44,119,"j");line(97,80,80,119,"j")
for i=0,25 do
 local x=24+i*3;local y=math.floor(86+21*math.sin(i*math.pi/25))
 box(x,y,2,2,"j");px(x,y,"w")
end
gem(61,107,9)
layer("Keeper - bone mask",120)
poly("a",{36,56,46,39,56,32,70,41,75,55,67,69,49,81,40,73})
poly("c",{37,56,47,40,55,34,62,40,58,59,45,75,41,68})
poly("w",{38,56,49,40,55,35,49,50,43,57})
poly("k",{37,53,46,56,43,62,37,59})
poly("k",{51,57,69,48,64,57,56,61})
line(54,57,63,53,"j");box(58,54,2,3,"u");box(39,56,2,2,"l")
poly("w",{46,51,50,61,41,71})
line(48,67,59,63,"e")
for i=0,4 do line(49+i*3,68-i,48+i*3,76-i*2,"d") end
gem(54,42,5)
for i=0,2 do
 line(66+i*4,61,65+i*4,78+i*3,"g");box(64+i*4,78+i*3,3,3,"j")
end
local function flame(x,y)
 poly("g",{x-5,y,x-6,y-7,x+2,y-22,x+1,y-12,x+6,y-6,x+4,y})
 poly("j",{x-4,y,x-4,y-6,x+1,y-18,x,y-9,x+4,y-6,x+3,y})
 poly("u",{x-2,y,x-2,y-5,x+1,y-11,x+2,y})
end
layer("Votive",120)
box(14,80,6,40,"g");box(15,80,2,40,"l")
box(11,63,12,21,"f");box(12,64,7,20,"c");box(13,64,2,16,"w")
box(10,65,3,9,"w");box(18,64,2,11,"w");box(16,60,2,6,"k")
box(6,84,22,3,"g");box(7,84,20,1,"l")
flame(17,61)
limit=144
layer("Road sprite and loot",0)
local function stamp(x,t)
 for y,row in ipairs(t) do for i=1,#row do local c=row:sub(i,i);if pal[c] then px(x+i-1,120+y-1,c) end end end
end
stamp(0,{"..........jjj.........","........jjooojj.......",".......joppnnooj......","......jonjjjmnnoj.....",".....jonjwcajmnnj.....",".....jnjcwcaajmmj.....",".....jkjklckljmkj.....",".....jmjaccaejmmj.....","..l...jnjcaajmnj......",".lul..kmnjjjmnmk......","..w...knonnnnonk......",".ccc.jonrjnnjrrnj.....",".wca.ponrrjjrrrnoj....",".ccajnnnrrlrrrmnnj....","jjjjjmnmrrjrrmmnnj....","..j.jmmrrjjjrrmmnj....","..j.knmrrjljrrmmnnk...","..j.knmrjjljjrmmnnk...","..j.onmrjrrrjrmmnoj...","..jnnnmrjrrrjrmmnnj...","..jmmmrjjrrrjjrmmmk...","..jkjjjjkkkkkjjjjjk..."})
for i=0,4 do
 local x=36+24*i
 if i==0 then
  poly("i",{x,121,x+8,132,x,142,x-8,132});poly("n",{x,124,x+5,132,x,140,x-5,132});line(x,125,x,138,"u");line(x-4,132,x+4,132,"q")
 elseif i==1 then
  box(x-5,130,11,11,"d");box(x-5,130,2,11,"a");box(x+1,130,2,7,"e");box(x-6,130,13,2,"f")
  poly("j",{x-3,129,x+1,121,x+3,129});box(x-1,126,2,4,"u")
 elseif i==2 then
  ring(x+5,127,5,"j");ring(x+5,127,4,"l");line(x+1,130,x-9,140,"l");line(x+2,130,x-8,140,"g");line(x-6,137,x-3,140,"j");line(x-9,140,x-6,143,"j")
 elseif i==3 then
  poly("p",{x-3,126,x+3,126,x+3,130,x+8,135,x+6,141,x-6,141,x-8,135,x-3,130});box(x-4,124,9,3,"j");box(x-5,135,11,5,"q");box(x-1,130,2,8,"w");box(x-4,133,8,2,"w")
 else
  for r=1,9 do ring(x,132,r,r==9 and "l" or "g") end
  ring(x,132,7,"j");gem(x,132,5)
 end
end
local root=app.params["root"] or "J:/ProjectSnake"
s:saveAs(root.."/art/keeper.aseprite")
s:saveCopyAs(root.."/sprites/keeper.png")
