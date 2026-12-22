-- Two 120x120 portraits, then 24px inventory icons. Run in Aseprite.
local s=Sprite(48,56,ColorMode.RGB)
local im,origin
local limit=56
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
layer("Halo",0)
ring(25,17,14,"g");ring(25,17,12,"j")
for i=0,15 do local a=i*math.pi/8;line(25+13*math.cos(a),17+13*math.sin(a),25+16*math.cos(a),17+16*math.sin(a),"j") end
layer("Mantle",0)
poly("k",{11,53,14,30,17,23,14,17,18,8,25,4,34,10,37,21,34,25,40,30,44,52,32,54})
poly("n",{12,51,16,30,22,25,36,28,40,37,42,50,33,52})
for i=0,4 do poly("m",{14+i*6,51,20+i*4,32,18+i*6,51}) end
poly("r",{16,25,25,32,36,24,33,51,22,52})
for i=0,3 do line(21+i*4,34,22+i*4,50,"h") end
line(17,26,25,34,"l");line(25,34,36,25,"j");gem(25,34,3)
line(27,39,27,48,"j");line(24,42,30,42,"j")
layer("Hood",0)
poly("o",{15,19,19,9,25,6,33,11,36,21,33,25,24,30})
poly("m",{16,19,24,8,31,11,34,22,26,28})
poly("k",{17,20,23,10,29,13,31,22,23,27})
poly("f",{18,20,23,12,29,16,28,22,22,25})
poly("w",{18,20,23,12,25,15,22,24})
line(19,18,21,19,"k");line(24,19,28,17,"k")
box(22,14,2,2,"r");line(25,22,25,24,"k");line(27,21,27,23,"k")
layer("Candle",0)
box(8,24,3,29,"k");box(9,24,1,28,"j");box(4,28,12,2,"g");box(4,28,12,1,"l")
box(7,19,5,9,"f");box(7,19,3,8,"w");box(10,19,2,4,"c")
poly("j",{6,17,10,8,10,12,13,17,10,19})
box(9,14,2,4,"u");box(8,34,7,5,"a");box(8,35,6,1,"c");box(8,37,5,1,"c")
local root=app.params["root"] or "J:/ProjectSnake"
s:saveAs(root.."/art/pilgrim.aseprite")
s:saveCopyAs(root.."/sprites/pilgrim.png")