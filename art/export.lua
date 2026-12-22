-- Export the edited crypt.aseprite document without rebuilding the layers.
local sprite = app.activeSprite
assert(sprite and app.fs.fileName(sprite.filename) == "crypt.aseprite", "Open art/crypt.aseprite first")
local project = app.fs.filePath(app.fs.filePath(sprite.filename))
sprite:saveCopyAs(project.."/sprites/crypt.png")
