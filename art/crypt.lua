-- Run from Aseprite batch mode. One pixel per cell, no resampling.
local root=app.params["root"] or "J:/ProjectSnake"
local s=Sprite(256,320,ColorMode.RGB)
local im,ox,oy
local pal={}
for k,v in pairs{
 k="09090d",a="131215",b="1b1b1e",c="252627",d="303130",e="41413b",f="595749",g="82765a",
 h="4b3023",i="8c5732",j="cc9043",l="ffd682",w="fff4c2",r="511c25",s="992535",t="f74d40",
 m="153436",n="24625a",o="45a786",p="a4eac3",u="405887",v="76cce2",z="e1fffc"
} do pal[k]=app.pixelColor.rgba(tonumber(v:sub(1,2),16),tonumber(v:sub(3,4),16),tonumber(v:sub(5),16),255) end
local function layer(name,x,y)
 local l=s:newLayer(); l.name=name
 im=Image(s.spec); s:newCel(l,1,im); im=l:cel(1).image;ox=x;oy=y
end
local function dot(x,y,c)
 if pal[c] and x+ox>=0 and x+ox<256 and y+oy>=0 and y+oy<320 then im:drawPixel(x+ox,y+oy,pal[c]) end
end
local function box(x,y,w,h,c)
 for j=y,y+h-1 do for i=x,x+w-1 do dot(i,j,c) end end
end
local function stamp(x,y,rows)
 for j,row in ipairs(rows) do for i=1,#row do dot(x+i-1,y+j-1,row:sub(i,i)) end end
end
local function ring(x,y,r,c)
 for i=0,360 do local a=i*math.pi/180;dot(x+math.floor(math.cos(a)*r+.5),y+math.floor(math.sin(a)*r+.5),c) end
end
math.randomseed(437)
local rnd=math.random
layer("Flagstones",0,0)
box(0,0,256,128,"a")
for y=0,127,16 do
 local x=0
 while x<256 do
  local w=math.min(256-x,rnd(2,5)*8)
  local base=rnd(1,4)==1 and "c" or "d"
  box(x+1,y+1,w-2,14,base);box(x+2,y+1,w-4,1,"e");box(x+1,y+3,1,10,"e")
  box(x+2,y+14,w-4,1,"b");box(x+w-2,y+2,1,12,"b")
  for j=1,w do
   local xx=x+rnd(1,w-3);local yy=y+rnd(1,14)
   box(xx,yy,rnd(1,2),1,rnd(1,4)==1 and "e" or "c")
  end
  if rnd(1,3)==1 then
   local xx=x+rnd(3,w-3)
   for j=1,rnd(4,12) do dot(xx,y+j,"b");dot(xx+1,y+j,"e");xx=xx+rnd(-1,1) end
  end
  x=x+w
 end
end
layer("Inlaid bronze",0,0)
for _,r in ipairs{9,14,32,35,41} do ring(128,64,r,"f") end
for i=0,11 do
 local a=i*math.pi/6
 for r=15,40 do
  if r<32 or r>35 then dot(128+math.floor(.5+r*math.cos(a)),64+math.floor(.5+r*math.sin(a)),"e") end
 end
 ring(128+math.floor(.5+24*math.cos(a)),64+math.floor(.5+24*math.sin(a)),3,"f")
end
for j=1,380 do dot(rnd(0,255),rnd(0,127),rnd(1,3)==1 and "f" or "b") end
layer("Cloister",0,128)
box(0,0,256,80,"k")
for x=0,255,64 do
 for side=-1,1,2 do
  for y=0,79 do
   local span=math.floor(24*math.sqrt(math.max(0,1-((32-math.min(32,y))/32)^2)))
   for j=span,31 do
    local xx=x+32+j*side
    local c="b"
    if j-span<7 then c=({"e","f","b","d","c","e","a"})[j-span+1] end
    if y%8==0 or rnd(1,12)==1 then c="a" end
    if xx<x+64 then dot(xx,y,c) end
   end
  end
  local p=x+32+side*25
  for i=-4,4 do box(p+i,29,1,48,({"a","e","c","f","e","d","b","d","a"})[i+5]) end
  for _,y in ipairs{28,30,69,72,76} do box(p-6,y,13,2,"c");box(p-6,y,13,1,"f") end
  for y=3,22+rnd(2,20),4 do stamp(x+31+side*11,y,{"gh","hh","ag","ah"}) end
 end
 if x%128==0 then
  for i=-7,7 do
   box(x+32+i,0,1,45-math.abs(i)+rnd(0,6), i%3==0 and "r" or "s")
   dot(x+32+i,42-math.abs(i),"j")
  end
  ring(x+32,23,5,"j");box(x+32,13,1,24,"l");box(x+28,31,9,1,"i")
 else
  ring(x+32,32,14,"h");ring(x+32,32,12,"i")
  for i=-11,11 do
   local y=22+math.abs(i)*2
   box(x+32+i,y,1,70-y,"c");dot(x+32+i,y,"g")
   box(x+32+i,y+1,1,4,"e")
   if math.abs(i)<6 then box(x+32+i,y+5,1,10,"k") end
   box(x+32+i,51+math.abs(i),1,18-math.abs(i),({"b","e","d","c"})[i%4+1])
  end
  for j=0,9 do for side=-1,1,2 do box(x+32+j*side,42+j,1,3,"g");dot(x+32+j*side,42+j,"f") end end
  box(x+17,70,31,3,"e");box(x+14,73,37,2,"c")
 end
end
layer("Votives",0,128)
for x=12,250,32 do
 for j=0,2 do
  local xx=x+j*4
  local y=rnd(49,62)
  box(xx, y,2,70-y,"i");box(xx,y,1,70-y,"g")
  stamp(xx-1,y-6,{".j..",".lj.","jlw.","jlwj",".ij.",".k.."})
 end
end
layer("Wyrm",0,208)
local head={
"kkk.....................",
"klljkk....kkkkkk........",
".kiwljkkkkoopponkk......",
"..kihjjnoonmnnonookk....",
"...kkimnpponnmkkkonnkk..",
"...kmnonoonmkkwlkkpoook.",
"..knoonmnnoonkkjkmoonnk.",
"..konmnjjmnponnmnoonmkok",
"..knmnljljmnoonnnmnnonok",
"..konmnjjmnponnmnoonmkok",
"..knoonmnnoonkkjkmoonnk.",
"...kmnonoonmkkwlkkpoook.",
"...kkimnpponnmkkkonnkk..",
"..kihjjnoonmnmnnookk....",
".kiwljkkkkoopponkk......",
"klljkk....kkkkkk........",
"kkk....................."}
stamp(0,0,head)
stamp(26,0,{
".....kkkkkk.....","...kknopponkk...","..knoponnoponk..",".knnonnmmnnonak.",
".konnmmnnmmnnok.","knnmnonjjonmnnnk","kononmjlljmnnonk","knnnmjlwwljmnnnk",
"kmnomnjlljnmonmk","kmnnmnnjjnnmnnmk","kmnmnonmmnonmnmk",".kmnnmnoonmnnmk.",
".kmmnnmmmmnnmmk.","..kkmmnnnnmmkk..","....kkmmmmkk....","......kkkk......"})
layer("Relics",0,208)
stamp(48,0,{"......j.j.....",".....ijlj.....",".....krsk.....","...kksttrkk...","..ksttssstsk..",".kstwwtssstsk.",".ktwlttssstsk.","ksttttsssrssrk","ktttsssssrsrrk","kssssssrsrsrrk",".krssrsrsrrrk.",".krrssrrrrrik.","..krrrrrrrik..","...kkihhhkk...",".....kjjk.....","......k......."})
stamp(66,0,{".......z.......","......vzv......",".....vzzvu.....","....vzzvvvu....","...vzvvzvvvu...","..vzuvuzuvuvu..",".vvuuvuzuvuuvu.","zvvvvvzzzvvvvvz",".uvuuvuzuvuuvv.","..uvuvuzuvuvu..","...uvvvzvvvu...","....uvvzvvu....",".....uvvvu.....","......uvu......",".......u......."})
stamp(84,0,{"......jl......","....jjlljj....","..jjppwwppjj..","kjonnooonnnojk","kjmnnooonnnmjk","kjmnnolloonmjk","kjmnolwwlonmjk","kjmnnolloonmjk",".jmnnolloonmj.",".ijnnolloonji.","..ijmnllnmji..","...ijmnnmji...","....ijmmji....",".....ijji.....","......ii......"})
stamp(102,0,{"....l......l..","...lj.....lj..","..lj.....lj...",".lji....lji...","ljiiiiijji....","....kljj....ll","...kljj...llj.","..kljj..llji..",".kljj.llji....","kljjllji......","ljllji........","llji..........","ji............"})
stamp(120,0,{"..kkkkkkkkkkk..",".kllljjjjjjjjk.","kiggggggggggik.","kjrrrrrrrrrrjk.","kjshhhhhhhhijk.","kjshrrjjrrhijk.","kjshrjlljrhijk.","kjshjlwwljhijk.","kjshrjlljrhijk.","kjshrrjjrrhijk.","kjshhhhhhhhijk.","kjrrrrrrrrrrjk.","kijjjjjjjjjjik.","kggwwwwwwwwwgk.","kijjjjjjjjjjik.",".kkkkkkkkkkkk.."})
layer("Balustrade",0,232)
for x=0,255,16 do
 for i,c in ipairs({"f","d","b","c","d","c","b","k"}) do box(x,i-1,15,1,c) end
 stamp(x+5,0,{"..g..",".ghg.","ghihg","hijih","ghihg",".ghg.","..h.."})
end
layer("Iron teeth",0,208)
stamp(142,0,{".....w.....",".....l.....","....wlg....","....wlg....","...lwlgh...","...llghh...","..jllgghh..","..jlggihh..",".ijlgiihhh.",".ijgiihrrh.","hjjiihrsrrh","rttsssssssr",".rrhkkkhrr."})
layer("Trap mechanism",-137,116)
for y=143,193 do for x=140,190 do
 local d=math.sqrt((x-165)^2+(y-168)^2)
 if d<25 then dot(x,y,rnd(1,5)==1 and "b" or "a") end
end end
for _,r in ipairs{19,22,23,24,25} do ring(165,168,r,({[19]="h",[22]="e",[23]="h",[24]="g",[25]="k"})[r]) end
for i=0,15 do local a=i*math.pi/8;dot(165+math.floor(.5+21*math.cos(a)),168+math.floor(.5+21*math.sin(a)),"j") end
s:saveAs(root.."/art/crypt.aseprite")
s:saveCopyAs(root.."/sprites/crypt.png")
