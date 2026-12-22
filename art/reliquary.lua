-- Aseprite batch script. Original 64 x 24 atlas, facing east.
local s=Sprite(64,24,ColorMode.RGB)
local palette={}
for k,v in pairs{ k="09090c", b="251c23", d="47303a", e="765151", g="a76b30", j="e5ae54", l="ffdf87", a="85766a", c="c8b99a", w="fff0c1", r="922639", t="ff5034", u="fffec9" } do
 palette[k]=app.pixelColor.rgba(tonumber(v:sub(1,2),16),tonumber(v:sub(3,4),16),tonumber(v:sub(5),16),255)
end
local function mirror(name,offset,rows)
 local layer=s:newLayer();layer.name=name
 local image=s:newCel(layer,1,Image(s.spec)).image
 for y,row in ipairs(rows) do
  for x=1,#row do
   local c=palette[row:sub(x,x)]
   if c then
    image:drawPixel(offset+x-1,y-1,c)
    image:drawPixel(offset+x-1,2*#rows-y-1,c)
   end
  end
 end
end
mirror("Reliquary mask",0,{
"....kk.....................",
"...kjlk....................",
"k..kgjlk...................",
"kjkkbgjlk....kkkk..........",
"kgjlkbgjlkkkkaccwkk........",
".kgjlkgjwlcwwccaccwk.......",
"..kbjjjggcccaakkkaccwkk....",
"...kbgwwgcckkkrtukacccwk...",
"...kbgccajkdbrrkkcwwcackk..",
"..kbggajljgccaaacccaaakack.",
"..kdgjlgugljwwwcaabgggajwk.",
"..krrgjtttgjcaaagjlllljjjk."})
mirror("Garnet and old ivory",32,{
"......kkkkk......",
"....kkacccakk....",
"..kkaawwcwwaakk..",
".kggcccaacccggk..",
".kjgacagggacagjk.",
"kbgcaagljlgaacgbk",
"kdgacgjrrrjgcagdk",
"kegacglrtrlgcagek",
"kdgcagjtutjgacgdk"})
mirror("Tail",50,{
"...........kk.",
".........kkajk",
".......kkcckgk",
"...kkkkccabkjk",
"kkjjlllljjjggk"})
local root=app.params["root"] or "J:/ProjectSnake"
s:saveAs(root.."/art/reliquary.aseprite")
s:saveCopyAs(root.."/sprites/reliquary.png")
