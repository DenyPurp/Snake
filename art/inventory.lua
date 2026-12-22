local root=app.params["root"] or "J:/ProjectSnake"
local s=Sprite(192,48,ColorMode.RGB)
local palette={}
for k,v in pairs{ k="0b0a10", b="392335", d="615163", e="928398", a="d4cacc", w="fff3cc", h="774119", j="d08a31", l="ffce64", r="922639", t="ff5034", m="174651", n="388e87", p="95eed1", v="9b78fb" } do
 palette[k]=app.pixelColor.rgba(tonumber(v:sub(1,2),16),tonumber(v:sub(3,4),16),tonumber(v:sub(5),16),255)
end
local index=0
local function icon(id,rows)
 local layer=s:newLayer();layer.name=id
 local im=s:newCel(layer,1,Image(s.spec)).image
 local x0=index%8*24+math.floor((24-#rows[1])/2)
 local y0=math.floor(index/8)*24+math.floor((24-#rows)/2)
 for y,row in ipairs(rows) do for x=1,#row do
  local c=palette[row:sub(x,x)]
  if c then im:drawPixel(x0+x-1,y0+y-1,c) end
 end end
 index=index+1
end
icon("step",{"..........aee","........aeeed","......aeeeedb",".....aeeeddb.","....ae.edd...","...aeewddbb..","..aeewddbb...","..eewdd......",".eewddbb.....",".ewdbb.......",".wbb.........","l............"})
icon("ward",{"......l......",".....jwj.....","..j.jlllj.j..","...jllwllj...","..jhwwwwwhj..","..jh.mpm.hj..","..jh.mnm.hj..","..jh.mpm.hj..","..jh.mpm.hj..",".hjjjjjjjjjh.","..hhhhhhhhh..",".....jlj.....","......j......"})
icon("ember",{"......t......",".....tt......",".....tlt.....","..r.ttlt..r..","..tttllt.tr..",".rttllltttr..",".rtllwllltr..",".rtlwwwlltr..",".brlwwwltrb..","..bdllljbb...","...dbtrdd....","....bbbd....."})
icon("clock",{"jjjjjllljjjjj",".hdddddddddh.",".hewwwwwwaeh.",".h.eljljje.h.",".h..ejlje..h.",".h...ele...h.",".h....j....h.",".h...eje...h.",".h..e.je...h.",".h.e.jlj.e.h.",".he.jlllj.eh.",".hdddddddddh.","jjjjjllljjjjj"})
icon("wisdom",{"..........waa",".........wae.","........wae..",".......wae...","...jjjlae....","...hbbjh.....","..dvvvvvd....",".dvvvdddbb...","dvvaavvdddb..","dvavvvdddbb..","dvvvdddbbbb..",".dddbbbbbb..."})
icon("magnet",{"....n...p....","..p.n..p...n.","..npn.nn..nn.","...npnp..pn..","....npnpnn...","..n..npn.....","...nnnpj.....",".....jlj.....","....hjljh....","...hjh.hjh...","..jh.h.h.hj..",".h..h...h..h.","...h.....h..."})
icon("faith",{".....e.......","......a..e...",".....a..a....","....e....a...",".....a..e....","..jjjjllljj..",".jhhrtttrhhj.","hjjjjjjjjjjjh",".hjhjljljhjh.","..hjhjljhjh..","...hhjjjhh...",".....hjh.....","......l......"})
icon("speed",{"...........wl","..........wlj","......l..wlj.",".....lj.wlj..","..wwljjwlj...","...jllljj....","..jlljllj....",".jljjljljj...","..jlj.j..j...","..lj..j......",".lj..........","lj..........."})
icon("blood",{"jlllllllllllj","hrrttttttrrrh","hjrrrtttrrrjh",".jlrrrtrrrjh.",".hjlrrtrrjjh.","..hjjrrrjjh..","...hhjjjhh...",".....jlj.....",".....jrj.....",".....jlj.....","....jjljj....","..jlllllllj.."})
icon("bounty",{"....jjjjj....","...jllwllj...","..jlthhhtlj..","..jrhlllhrj..","..jrhjwjhrj..","..jrhlllhrj..","..hjthhhtjh..","...hjjjjjh...","...rrr.rrr...","..rtrr.rrtr..","..rrr...rrr..",".rr.......rr."})
icon("shield",{"......jl......","....jjlljj....","..jjppwwppjj..","kjonnooonnnojk","kjmnnooonnnmjk","kjmnnolloonmjk","kjmnolwwlonmjk","kjmnnolloonmjk",".jmnnolloonmj.",".ijnnolloonji.","..ijmnllnmji..","...ijmnnmji...","....ijmmji....",".....ijji.....","......ii......"})
local src=Image{fromFile=root.."/sprites/keeper.png"}
local layer=s:newLayer();layer.name="Chest items"
local im=s:newCel(layer,1,Image(s.spec)).image
for y=0,23 do for x=0,119 do im:drawPixel(72+x,24+y,src:getPixel(24+x,120+y)) end end
s:saveAs(root.."/art/inventory.aseprite")
s:saveCopyAs(root.."/sprites/inventory.png")
