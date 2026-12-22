-- TELAVIV_UNIVERSAL • 1.3.0 • client UI library
-- No remote dependencies. Embedded artwork at the end of this file.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Tweens = game:GetService("TweenService")
local Http = game:GetService("HttpService")
local Text = game:GetService("TextService")
local Player = Players.LocalPlayer
local UI, Window, Tab, Page, Section = {}, {}, {}, {}, {}
for _, class in ipairs({Window, Tab, Page, Section}) do class.__index = class end
local ROOT = "TELAVIV_UNIVERSAL"
UI.Name, UI.Version = ROOT, "1.3.0"
UI.Themes = {"Default", "Christmas", "New Years", "Easter", "Halloween", "Valentines", "TELAVIV"}
local presets = {
    Default = {"101BAA","101CA9"}, Christmas = {"B62C2B","20BC7C"},
    ["New Years"] = {"BD8F15","D5A328"}, Easter = {"8C67C9","8C67C9"},
    Halloween = {"DF5F04","DF5F04"}, Valentines = {"A92037","A92037"},
    TELAVIV = {"9D96FF","B8AEFF"}
}
local hex = Color3.fromHex
local white, black = hex("FFFFFF"), hex("000000")
local function palette(name)
    local p = assert(presets[name], "Unknown theme: "..tostring(name))
    local lavender = name == "TELAVIV"
    local a = hex(p[1])
    return {
        Accent = a, Select = hex(p[2]), Active = white,
        Inactive = hex(lavender and "A19DB6" or "8B8B98"),
        Background = hex(lavender and "070610" or "020204"),
        Success = hex("00743E"), Error = hex("A80D0B")
    }
end
local off, at = UDim2.fromOffset, UDim2.new
local function new(kind, parent, props)
    local obj = Instance.new(kind)
    for k,v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local function round(obj, radius)
    if radius then new("UICorner",obj,{CornerRadius = UDim.new(0,radius)}) end
    return obj
end
local function border(obj, alpha, color)
    return new("UIStroke",obj,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
        Color=color or white, Transparency=alpha or .91, Thickness=1})
end
local function panel(parent,x,y,w,h,color,alpha,radius,kind)
    local obj = new(kind or "Frame",parent,{Position=off(x,y), Size=off(w,h),
        BorderSizePixel=0, BackgroundColor3=color or white, BackgroundTransparency=alpha or 1})
    if kind == "TextButton" then obj.Text="" obj.AutoButtonColor=false end
    return round(obj,radius)
end
local function button(parent,x,y,w,h,fn,rad)
    local obj = panel(parent,x,y,w,h,nil,1,rad or 6,"TextButton")
    if fn then obj.Activated:Connect(fn) end
    return obj
end
local function label(parent,str,x,y,w,h,size,color,bold,align,edit)
    local obj = new(edit and "TextBox" or "TextLabel",parent,{
        BackgroundTransparency=1, BorderSizePixel=0, Position=off(x,y), Size=off(w,h),
        Text=tostring(str),TextSize=size or 12,TextColor3=color or white,
        Font=bold and Enum.Font.GothamMedium or Enum.Font.Gotham,
        TextXAlignment=align or Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd})
    if edit then obj.ClearTextOnFocus=false obj.PlaceholderColor3=hex("747482") end
    return obj
end
local center, right = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local function gradient(obj, a,b, angle)
    return new("UIGradient",obj,{Color=ColorSequence.new(a,b),Rotation=angle or 0})
end
local function fadeLine(parent,x,y,w,h)
    local f=panel(parent,x,y,w,h,white,.24)
    local k=NumberSequenceKeypoint.new
    new("UIGradient",f,{Transparency=NumberSequence.new({k(0,1),k(.5,0),k(1,1)})})
    return f
end
local function scroll(parent,x,y,w,h,horiz)
    local o=panel(parent,x,y,w,h,nil,1,nil,"ScrollingFrame")
    o.CanvasSize=off(0,0)
    o.ClipsDescendants=true
    o.ScrollBarThickness=horiz and 0 or 2
    o.ScrollBarImageColor3=hex("565460")
    o.ScrollBarImageTransparency=.5
    o.ScrollingDirection=horiz and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y
    o.ElasticBehavior=Enum.ElasticBehavior.Never
    return o
end
local function hover(b,opacity)
    b.MouseEnter:Connect(function() b.BackgroundTransparency=opacity or .966 end)
    b.MouseLeave:Connect(function() b.BackgroundTransparency=1 end)
    return b
end
local function safe(fn,...)
    if not fn then return end
    local ok,err=pcall(fn,...)
    if not ok then warn(ROOT.." / "..tostring(err)) end
end
local function copy(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in pairs(t) do out[k]=copy(v) end
    return out
end
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function contains(arr,v)
    for i,k in ipairs(arr) do if k==v then return i end end
end
local function measure(s,size)
    return math.ceil(Text:GetTextSize(s,size or 12,Enum.Font.GothamMedium,Vector2.new(2000,50)).X)
end

-- Cache files have fixed paths. No downloaded data is ever evaluated.
local artwork, iconKeys, cached, nativeSizes = {}, {}, {}, {}
local digits={}
do
    local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    for i=1,64 do digits[alphabet:sub(i,i)]=i-1 end
end
local function decode(s)
    local bytes={}
    for i=1,#s,4 do
        local a,b,c,d=digits[s:sub(i,i)],digits[s:sub(i+1,i+1)],digits[s:sub(i+2,i+2)],digits[s:sub(i+3,i+3)]
        local n=a*262144+b*4096+(c or 0)*64+(d or 0)
        bytes[#bytes+1]=string.char(math.floor(n/65536),math.floor(n/256)%256,n%256):sub(1,d and 3 or c and 2 or 1)
    end
    return table.concat(bytes)
end
local function ensureFolder(path)
    if isfolder and isfolder(path) then return end
    if makefolder then pcall(makefolder,path) end
end
local function fileAsset(key,art)
    local register=getcustomasset or getsynasset
    if type(writefile)~="function" then return end
    ensureFolder(ROOT)
    if key=="logo" and register and type(isfile)=="function" and isfile(ROOT.."/custom-logo.png") then
        local ok,uri=pcall(register,ROOT.."/custom-logo.png")
        if ok and uri then return uri end
    end
    local file=(key=="icons" and "icons-110") or key
    local path=ROOT.."/"..file..".png"
    local bytes=decode(art.png)
    local ok,old=pcall(function() return readfile(path) end)
    if not ok or old~=bytes then writefile(path,bytes) end
    if register then return register(path) end
end
-- Studio fallback. Rebuild the same alpha masks without a filesystem or a web request.
local function memoryAsset(key,art)
    local image=game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(art.w,art.h)})
    assert(image,"EditableImage unavailable")
    local data=decode(art.mask)
    local pixels=buffer.create(art.w*art.h*4)
    local i,ptr=1,0
    while i<=#data do
        local value=data:byte(i)
        local n=1
        if value==0 or value==255 then n=data:byte(i+1) i=i+1 end
        if value>0 then
            local color=16777215
            if key=="logo" then
                local y=math.floor(ptr/art.w)
                local t=clamp((y>75 and y-86 or y)/(y>75 and 27 or 72),0,1)
                color=math.floor(252-95*t)+math.floor(249-98*t)*256+255*65536
            end
            for j=ptr,ptr+n-1 do buffer.writeu32(pixels,j*4,color+value*16777216) end
        end
        ptr=ptr+n
        i=i+1
    end
    image:WritePixelsBuffer(Vector2.new(0,0),Vector2.new(art.w,art.h),pixels)
    return Content.fromObject(image)
end
local function asset(key)
    if cached[key]~=nil then return cached[key] end
    local ok,v=pcall(fileAsset,key,artwork[key])
    if (not ok or not v or v=="") and artwork[key].mask then ok,v=pcall(memoryAsset,key,artwork[key]) end
    cached[key]=ok and v~="" and v or false
    return cached[key]
end
local glyphs={crosshair="⊕",eye="◉",globe="◎",list="☰",settings="⚙",folder="▱",search="⌕",
    languages="文",user="♙",clock="◷",target="◎",sliders="☷",keyboard="⌨",chevron="⌄",
    check="✓",grid="⊞",compact="◫",sparkles="✧",heart="♥",plus="+",close="×",play="▷",star="☆"}
local function icon(win,parent,key,x,y,size,color,width)
    local logo=key=="logo"
    local src=win.Atlas
    if logo then src=win.Logo end
    local k=iconKeys[key]
    local o
    if src and (k or logo or key=="glow") then
        o=new("ImageLabel",parent,{BackgroundTransparency=1,Position=off(x,y),
            Size=off(width or size,size),ImageColor3=color or white})
        if type(src)=="string" then o.Image=src else o.ImageContent=src end
        if k then
            local dim=nativeSizes[key] or 24
            local pad=(24-dim)*.5
            if k<40 then o.ImageRectOffset=Vector2.new(k%10*24+pad,math.floor(k/10)*24+pad)
            else o.ImageRectOffset=Vector2.new(66+(k-40)*24+pad,97+pad) end
            o.ImageRectSize=Vector2.new(dim,dim)
        elseif key=="glow" then
            o.ImageRectOffset=Vector2.new(1,97)
            o.ImageRectSize=Vector2.new(62,62)
        else o.ScaleType=Enum.ScaleType.Fit end
    elseif key=="glow" then
        o=new("ImageLabel",parent,{BackgroundTransparency=1,Size=off(0,0)})
    else
        o=label(parent,logo and "TEL-AVIV" or (glyphs[key] or "◇"),x,y,width or size,size,
            logo and math.floor(size*.74) or size,color,true,center)
        if logo then gradient(o,white,hex("9D96FF"),90) end
    end
    o.Name=key
    return o
end
local function tint(o,c)
    if o:IsA("ImageLabel") then o.ImageColor3=c else o.TextColor3=c end
end
-- Original preset thumbnails and mascots share a separate colour texture.
local function sprite(win,parent,x,y,sx,sy,width,height)
    local img=new("ImageLabel",parent,{Name="ThemeArt",BackgroundTransparency=1,BorderSizePixel=0,
        Position=off(x,y),Size=off(width,height),ImageRectOffset=Vector2.new(sx,sy),
        ImageRectSize=Vector2.new(width,height),ImageColor3=white})
    if type(win.ThemeArt)=="string" then img.Image=win.ThemeArt else img.ImageContent=win.ThemeArt end
    return img
end
local function shade(win,parent,x,y,w,h,amount,soft,color)
    local padding=math.floor(soft*12+.5)
    local img=new("ImageLabel",parent,{Name="SoftShadow",BackgroundTransparency=1,BorderSizePixel=0,
        Position=off(x-padding,y-padding),Size=off(w+2*padding,h+2*padding),
        ImageTransparency=1-amount,ImageColor3=color or black,Active=false})
    if win.Shadow then
        if type(win.Shadow)=="string" then img.Image=win.Shadow else img.ImageContent=win.Shadow end
        img.ScaleType=Enum.ScaleType.Slice
        img.SliceCenter=Rect.new(28,28,36,36)
        img.SliceScale=soft
    end
    return img
end
function Window:_paint(fn)
    table.insert(self.painters,fn)
    fn(self.Colors)
end
function Window:_refresh()
    for _,paint in ipairs(self.painters) do paint(self.Colors) end
end
function Window:_move(obj,props,duration)
    if self.Paused then
        for k,v in pairs(props) do obj[k]=v end
    else Tweens:Create(obj,TweenInfo.new(duration or .15,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play() end
end
-- One reusable highlight per control. No per-click connections or transient objects.
function Window:_press(b,radius,strength)
    local lit=panel(b,0,0,0,0,white,1,radius or 6)
    lit.Name="PressLight" lit.ZIndex=4 lit.Size=at(1,0,1,0)
    local down,hot=false,false
    local scaler
    if strength then
        local size=b.Size
        b.Position=b.Position+off(size.X.Offset*.5,size.Y.Offset*.5)
        b.AnchorPoint=Vector2.new(.5,.5)
        scaler=new("UIScale",b,{Scale=1})
    end
    local function rest()
        if not b.Parent then return end
        down=false
        self:_move(lit,{BackgroundTransparency=hot and .966 or 1},.17)
        if scaler then self:_move(scaler,{Scale=1},.16) end
    end
    b.MouseEnter:Connect(function()
        hot=true
        if not down then self:_move(lit,{BackgroundTransparency=.966},.11) end
    end)
    b.MouseLeave:Connect(function() hot=false rest() end)
    b.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            down=true
            self:_move(lit,{BackgroundTransparency=.87},.055)
            if scaler then self:_move(scaler,{Scale=1-strength},.066) end
        end
    end)
    b.InputEnded:Connect(function(input)
        if down and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then rest() end
    end)
    b.Activated:Connect(function()
        if not b.Parent then return end
        if not self.Paused then lit.BackgroundTransparency=.84 end
        rest()
    end)
end
function Window:_listen(event,fn)
    table.insert(self.links,event:Connect(fn))
end
function Window:_text(obj,en)
    self.strings[obj]=en
    obj.Text=self:Translate(en)
end
function Window:Translate(key)
    return (self.Dictionary[self.Language] or {})[key] or key
end
function Window:SetLanguage(lang)
    self.Language=lang
    for o,s in pairs(self.strings) do o.Text=self:Translate(s) end
    safe(self.onLanguage,lang) self:_changed()
end
function Window:_release()
    local d=self.drag
    self.drag=nil
    if d and d.finish then d.finish() end
end
function Window:_close()
    if self.popup then
        local old=self.popup
        self.popup=nil
        self:_release()
        if self.onDismiss then local after=self.onDismiss self.onDismiss=nil after() end
        old:Destroy()
    end
end
function Window:_popup(anchor,w,h,modal)
    self:_close()
    local cover=button(self.stage,0,0,0,0,function() self:_close() end,0)
    cover.Size=at(1,0,1,0) cover.ZIndex=80
    cover.BackgroundColor3=black cover.BackgroundTransparency=modal and .54 or 1
    self.popup=cover
    local s=self.scale
    local screen=self.stage.AbsoluteSize
    local x,y=(screen.X/s-w)/2,(screen.Y/s-h)/2
    if anchor then
        local pos=anchor.AbsolutePosition-self.stage.AbsolutePosition
        x=pos.X/s
        y=(pos.Y+anchor.AbsoluteSize.Y)/s+5
        if y+h+6>screen.Y/s and pos.Y/s>h+6 then y=pos.Y/s-h-5 end
    end
    x=clamp(x,6,screen.X/s-w-6)
    y=clamp(y,6,screen.Y/s-h-6)
    local sh=shade(self,cover,x*s,y*s+4*s,w*s,h*s,.72,1.15*s)
    local p=button(cover,x*s,y*s,w,h,nil,10)
    p.BackgroundColor3=hex("0B0B10") p.BackgroundTransparency=.01
    p.Active=true
    new("UIScale",p,{Scale=s})
    border(p,.89)
    if not self.Paused then
        p.Position=off(x*s,(y-4)*s)
        self:_move(p,{Position=off(x*s,y*s)},.14)
    end
    return p
end
function Window:_drag(obj,fn,finish)
    obj.Active=true
    obj.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            local bounds=self.stage.AbsoluteSize
            self:_release()
            if self.dead or bounds.X<1 or bounds.Y<1 then return end
            local start=i.Position
            self.drag={input=i,finish=finish,update=function(pos) fn(pos,start,false) end}
            fn(start,start,true)
        end
    end)
end
function Window:_fit()
    self:_release()
    self:_close()
    local area=self.stage.AbsoluteSize
    if area.X<1 or area.Y<1 then return end
    local preview=self.dockedPreview
    local extra=preview and preview.Enabled and (preview.Width+preview.Gap) or 0
    local height=preview and preview.Enabled and math.max(520,preview.Height) or 520
    self.scale=math.min(self.Zoom*(self.Compact and .86 or 1),(area.X-8)/(760+extra),(area.Y-8)/height)
    self.scale=math.max(.02,self.scale)
    self.scaler.Scale=self.scale
    local w,h=760*self.scale,520*self.scale
    self.px=clamp(self.px or (area.X-w)/2,0,area.X-w)
    self.py=clamp(self.py or (area.Y-h)/2,0,area.Y-h)
    self.frame.Position=off(self.px,self.py)
    if self.dockedPreview then self.dockedPreview:Layout() end
end
function Window:SetScale(n,compact)
    self.Zoom=clamp(tonumber(n) or 1,.5,2)
    if compact~=nil then self.Compact=compact end
    self.px,self.py=nil,nil
    self:_fit() self:_changed()
end
function Window:SetVisible(v)
    self:_close()
    if self.capture then local old=self.capture self.capture=nil old:Paint() end
    self.frame.Visible=v
    self:_release()
    if self.blur then self.blur.Enabled=v and self.Blur>0 end
end
function Window:Toggle() self:SetVisible(not self.frame.Visible) end
function Window:SetBlur(n)
    self.Blur=clamp(n,0,40)
    if not self.blur and self.Blur>0 then
        self.blur=new("BlurEffect",game:GetService("Lighting"),{Name=ROOT})
    end
    if self.blur then self.blur.Size=self.Blur self.blur.Enabled=self.frame.Visible and self.Blur>0 end
end
function Window:Destroy()
    if self.dead then return end
    self.dead=true
    for _,c in ipairs(self.links) do c:Disconnect() end
    if self.blur then self.blur:Destroy() end
    self.motion={} self.keys={}
    if self.Gui then self.Gui:Destroy() end
    self.links={} self.painters={}
end

-- Theme decoration stays below the interactive controls.
function Window:_decorate()
    local holder=self.decor
    holder:ClearAllChildren()
    local theme=self.Theme
    self.motion={}
    local function animate(o,kind,n)
        table.insert(self.motion,{o,kind,n,o.Position})
    end
    for i=1,28 do
        local x,y=12+i*179%730,30+i*127%460
        local p=panel(holder,x,y,i%3==0 and 2 or 1,i%3==0 and 2 or 1,white,.90,2)
        animate(p,"dust",i)
    end
    if theme=="Christmas" then
        local lights={"CF4348","22BC78","EFC42D","418DF0","EF5878"}
        for i=0,11 do
            local x=20+65.2*i
            local c=hex(lights[i%5+1])
            local halo=icon(self,holder,"glow",x-11,-5,22,c)
            halo.ImageTransparency=.38
            local light=panel(holder,x-3.5,2,7,8,c,0,4)
            animate(light,"light",i) animate(halo,"halo",i)
        end
    elseif theme=="New Years" then
        for i=1,16 do
            local x,y=180+i*33,6+math.sin(i)*8+9
            local p=icon(self,holder,"glow",x-7,y-7,14,hex("F2BB3B"))
            animate(p,"halo",i)
        end
        local year=tostring(os.date("*t").year+1):gsub("(%d)","%1 ")
        label(holder,year,436,9,92,32,15,hex("D5A328"),true,center)
    elseif theme=="Easter" then
        if self.ThemeArt then
            animate(sprite(self,holder,141,5,267,3,24,40),"bob",1)
        else
            animate(icon(self,holder,"rabbit",139,6,37,hex("FFF8F3")),"bob",1)
            panel(holder,160,32,4,9,hex("FF9749"),0,2).Rotation=22
        end
    elseif theme=="Halloween" then
        if self.ThemeArt then animate(sprite(self,holder,468,6,295,2,38,44),"bob",1)
        else animate(icon(self,holder,"ghost",462,0,47,hex("ECE8E0")),"bob",1) end
    elseif theme=="Valentines" then
        for i=1,9 do
            local heart=icon(self,holder,"heart",i<=5 and 116+i*6 or 678-i*3,40-i*7%38,4+i%5,hex("D63250"))
            if heart:IsA("ImageLabel") then heart.ImageTransparency=.21+.10*(i%5) end
            animate(heart,"bob",i)
        end
    end
end
function Window:SetTheme(name)
    local colors=palette(name)
    self:_close()
    self.Theme=name self.Colors=colors
    self:_decorate()
    self:_refresh()
    safe(self.onTheme,name) self:_changed()
end
function Window:SetColor(key,c)
    assert(self.Colors[key] and typeof(c)=="Color3","Invalid color or palette key")
    self.Colors[key]=c
    self:_refresh() self:_changed()
end
function Window:Notify(title,body,kind,seconds)
    if self.dead or not self.Notifications then return end
    local tone=self.Colors[kind] or self.Colors.Accent
    local f=panel(self.notices,0,0,266,57,hex("090910"),.035,9)
    border(f,.75,tone)
    icon(self,f,kind=="Success" and "check" or kind=="Error" and "close" or "bell",12,18,19,tone:Lerp(white,.2))
    label(f,title,42,6,215,21,12,white,true)
    label(f,body or "",42,26,215,22,11,hex("B4B3C4"))
    local bar=panel(f,8,54,250,2,tone,.12,2)
    self:_move(bar,{Size=off(0,2)},seconds or 3)
    task.delay(seconds or 3,function() if f.Parent then f:Destroy() end end)
end
local function keyName(input)
    if input.KeyCode~=Enum.KeyCode.Unknown then return input.KeyCode.Name end
    if input.UserInputType==Enum.UserInputType.MouseButton1 then return "LMB" end
    if input.UserInputType==Enum.UserInputType.MouseButton2 then return "RMB" end
    if input.UserInputType==Enum.UserInputType.MouseButton3 then return "MMB" end
end
function Window:_inputs()
    self:_listen(Input.InputBegan,function(i,handled)
        local k=keyName(i)
        if not k then return end
        if self.capture then
            local bind=self.capture
            self.capture=nil
            if k=="Backspace" or k=="Delete" then bind:Set("")
            elseif k~="Escape" then bind:Set(k) else bind:Paint() end
            return
        end
        if k=="Escape" and self.popup then self:_close() return end
        if handled or Input:GetFocusedTextBox() then return end
        if k==self.Key then self:Toggle() return end
        if self.popup then return end
        for _,b in ipairs(self.keys) do
            if b.key.Value==k then
                if b.mode.Value=="Hold" then
                    if b.before==nil then b.before=b.ctrl.Value end
                    b.ctrl:Set(true)
                else b.ctrl:Set(not b.ctrl.Value) end
            end
        end
    end)
    self:_listen(Input.InputChanged,function(i)
        local d=self.drag
        if d and (i==d.input or (d.input.UserInputType==Enum.UserInputType.MouseButton1
            and i.UserInputType==Enum.UserInputType.MouseMovement)) then d.update(i.Position) end
    end)
    self:_listen(Input.InputEnded,function(i)
        if self.drag and (self.drag.input==i or (i.UserInputType==Enum.UserInputType.MouseButton1
            and self.drag.input.UserInputType==i.UserInputType)) then self:_release() end
        local k=keyName(i)
        for _,b in ipairs(self.keys) do
            if b.key.Value==k and b.before~=nil then b.ctrl:Set(b.before) b.before=nil end
        end
    end)
    self:_listen(Input.WindowFocusReleased,function()
        self:_release()
        for _,b in ipairs(self.keys) do
            if b.before~=nil then b.ctrl:Set(b.before) b.before=nil end
        end
    end)
end
local function watermark(w,opts)
    local bar=panel(w.stage,16,16,312,28,hex("050509"),.1,8)
    w.watermark=bar bar.Visible=opts.Watermark~=false
    local logo=icon(w,bar,"logo",9,7,14,white,59)
    local columns={}
    local function metric(key,x,width,text)
        local sep=panel(bar,x,6,1,16,white,.9)
        local image=icon(w,bar,key,x+7,8,12)
        local txt=label(bar,text,x+23,0,width-24,28,10,white)
        table.insert(columns,{sep,image,txt})
        w:_paint(function(c) tint(image,c.Accent:Lerp(white,.18)) end)
        return txt
    end
    metric("user",77,74,w.User)
    local fps=metric("gauge",151,55,"— fps")
    local ping=metric("wifi",206,55,"— ms")
    local clock=metric("clock",261,51,os.date("%H:%M"))
    w.metrics=columns w.markLogo=logo
    button(bar,0,0,312,28,function() w:Toggle() end)
    local elapsed,frames,t,last=0,0,0,0
    w:_listen(Run.RenderStepped,function(dt)
        elapsed=elapsed+dt frames=frames+1
        if elapsed>=1 then
            if bar.Visible then
                fps.Text=math.floor(frames/elapsed+.5).." fps"
                local ok,v=pcall(function() return Player:GetNetworkPing() end)
                ping.Text=ok and (math.floor(v*1000+.5).." ms") or "— ms"
                clock.Text=os.date("%H:%M")
            end
            frames=0 elapsed=0
        end
        if w.Paused or not w.frame.Visible then return end
        t=t+dt
        if t-last<1/30 then return end
        last=t
        for _,entry in ipairs(w.motion) do
            local o,kind,n,base=entry[1],entry[2],entry[3],entry[4]
            local phase=.5+.5*math.sin(2*t+n*.6)
            if kind=="dust" then
                o.BackgroundTransparency=.96-.08*phase
                o.Position=base+off(math.sin(t*.23+n)*8,math.sin(t*.39+n)*14)
            elseif kind=="light" then o.BackgroundTransparency=.64*phase
            elseif kind=="halo" then o.ImageTransparency=.22+.65*phase
            else o.Position=base+off(0,math.sin(t*2+n)*3) end
        end
    end)
end
function UI:CreateWindow(opts)
    opts=opts or {}
    assert(Player,"TELAVIV_UNIVERSAL requires a client")
    local name=opts.Theme or "Christmas"
    local w=setmetatable({
        User=opts.User or Player.DisplayName, Theme=name,Colors=palette(name),
        Logo=opts.Logo or asset("logo"),Atlas=opts.Atlas or asset("icons"),
        Shadow=asset("shadow"),ThemeArt=asset("themes"),
        Key=opts.Key or "Insert", Zoom=opts.Scale or 1.25,Compact=false,Paused=false,Blur=0,
        Language=opts.Language or "English",Dictionary=opts.Translations or {},
        onLanguage=opts.OnLanguage,onTheme=opts.OnTheme,Notifications=true,
        links={},tabs={},strings={},painters={},motion={},flags={},keys={},indexed={},
        scale=1,profiles={},persist=opts.Persist==true
    },Window)
    w.Gui=new("ScreenGui",opts.Parent or Player:WaitForChild("PlayerGui"),{
        Name=ROOT,DisplayOrder=opts.DisplayOrder or 100,ResetOnSpawn=false,
        IgnoreGuiInset=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    w.stage=panel(w.Gui,0,0,0,0)
    w.stage.Size=at(1,0,1,0)
    local f=panel(w.stage,0,0,760,520,nil,1,14)
    w.frame=f f.Name="Window" f.Active=true f.ZIndex=4
    w.scaler=new("UIScale",f,{Scale=1})
    local shadow=shade(w,f,0,8,760,520,.72,1.58)
    w.aura=shade(w,f,0,0,760,520,0,1.7)
    local surface=panel(f,0,0,760,520,black,.082,14)
    border(surface,.88)
    local glow=icon(w,f,"glow",-78,-42,371,nil,496)
    glow.ImageTransparency=.82
    local outer=panel(f,0,0,760,520,nil,1,14)
    w.outer=border(outer,1)
    local decor=panel(f,0,0,760,520)
    decor.ClipsDescendants=true
    w.decor=decor
    w:_decorate()
    icon(w,f,"logo",19,14,28,white,118)
    local line=fadeLine(f,156,48,590,2)
    local drag=panel(f,1,0,758,49)
    -- Capture the window's displayed position once per mouse or touch gesture.
    local origin=f.Position
    w:_drag(drag,function(pos,start,begin)
        if begin then origin=f.Position end
        local bounds=w.stage.AbsoluteSize
        local dx,dy=pos.X-start.X,pos.Y-start.Y
        w.px=clamp(origin.X.Offset+dx,0,math.max(0,bounds.X-760*w.scale))
        w.py=clamp(origin.Y.Offset+dy,0,math.max(0,bounds.Y-520*w.scale))
        f.Position=off(w.px,w.py)
    end)
    w.veil=panel(f,155,62,594,448,black,1,9)
    w.veil.ZIndex=10
    w.nav=scroll(f,7,68,144,363)
    panel(f,12,442,132,1,white,.915)
    local user=icon(w,f,"user",22,469,18)
    label(f,w.User,50,459,98,22,12,white,true)
    icon(w,f,"clock",50,485,12,hex("9A98AA"))
    label(f,opts.Subtitle or "Universal",68,480,84,21,10,hex("9A98AA"))
    local search=hover(button(f,680,12,32,32,function() w:Search() end))
    local lang
    lang=hover(button(f,714,12,32,32,function() w:_languages(lang) end))
    local si,li=icon(w,search,"search",8,8,16),icon(w,lang,"languages",8,8,16)
    w:_press(search,6,.05)
    w:_press(lang,6,.05)
    w:_paint(function(c)
        surface.BackgroundColor3=c.Background
        w.aura.ImageColor3=c.Accent
        tint(glow,c.Accent) tint(user,c.Accent:Lerp(white,.22))
        tint(si,c.Inactive) tint(li,c.Inactive)
        line.BackgroundColor3=c.Accent:Lerp(white,.32)
        w.outer.Color=c.Accent
    end)
    w.notices=panel(w.stage,-16,-16,266,0)
    w.notices.AnchorPoint=Vector2.new(1,1) w.notices.Position=at(1,-16,1,-16)
    w.notices.Size=at(0,266,1,-32) w.notices.ZIndex=95
    new("UIListLayout",w.notices,{Padding=UDim.new(0,8),VerticalAlignment=Enum.VerticalAlignment.Bottom})
    watermark(w,opts)
    w:_inputs()
    w:_listen(w.stage:GetPropertyChangedSignal("AbsoluteSize"),function() w:_fit() end)
    w:_listen(w.Gui.Destroying,function() w.Gui=nil w:Destroy() end)
    w:_fit()
    if opts.Blur then w:SetBlur(opts.Blur) end
    return w
end

-- A themed sibling of the main window, with space reserved on small screens.
function Window:AddPreview(opts)
    opts=opts or {}
    assert(not self.dockedPreview,"Only one preview panel per window")
    local w=self
    local width,height=opts.Width or 248,opts.Height or 430
    local f=panel(w.stage,0,0,width,height,w.Colors.Background,.04,14)
    f.Name="ESPPreview" f.ZIndex=5 f.Active=true
    local scale=new("UIScale",f,{Scale=w.scale})
    local rim=border(f,.60,w.Colors.Accent)
    local glow=panel(f,12,12,3,28,w.Colors.Accent,0,2)
    local title=label(f,opts.Title or "ESP Preview",24,10,width-38,22,13,nil,true)
    w:_text(title,opts.Title or "ESP Preview")
    local subtitle=label(f,opts.Subtitle or "",24,32,width-38,18,10,w.Colors.Inactive)
    local divider=panel(f,12,58,width-24,1,w.Colors.Accent,.65)
    local body=panel(f,12,70,width-24,height-112,w.Colors.Background,.35,9)
    body.ClipsDescendants=true
    local viewport=new("ViewportFrame",body,{Name="Avatar",Size=at(1,0,1,0),
        BackgroundTransparency=1,BorderSizePixel=0,ZIndex=1,
        Ambient=Color3.fromRGB(180,180,190),LightColor=white,
        LightDirection=Vector3.new(-1,-.5,-1)})
    -- ViewportFrames cannot contain rendered GuiObjects: use a sibling overlay.
    local overlay=panel(body,0,0,0,0)
    overlay.Name="ESPOverlay" overlay.Size=at(1,0,1,0) overlay.ZIndex=2
    overlay.ClipsDescendants=true
    local status=label(f,opts.Status or "",12,height-32,width-24,22,10,w.Colors.Inactive,false,center)
    local p={Frame=f,Body=body,Viewport=viewport,Overlay=overlay,Width=width,Height=height,
        Enabled=opts.Visible~=false,Gap=12,Side="Right",dead=false}
    w.dockedPreview=p
    local updating=false
    function p:Layout()
        if self.dead or w.dead or updating then return end
        updating=true
        f.Visible=self.Enabled and w.frame.Visible
        if f.Visible then
            local s=w.scale
            scale.Scale=s
            local area=w.stage.AbsoluteSize
            local origin=w.frame.AbsolutePosition-w.stage.AbsolutePosition
            local mainWidth=w.frame.AbsoluteSize.X
            local pw,ph,gap=width*s,height*s,self.Gap*s
            local x,y=origin.X,origin.Y
            local rightSpace=area.X-(x+mainWidth)-gap-4
            local leftSpace=x-gap-4
            if rightSpace>=pw then self.Side="Right"
            elseif leftSpace>=pw then self.Side="Left"
            else
                self.Side=rightSpace>=leftSpace and "Right" or "Left"
                local nextX=self.Side=="Right" and math.max(4,area.X-mainWidth-pw-gap-4) or pw+gap+4
                w.px=nextX w.frame.Position=off(nextX,y) x=nextX
            end
            f.Position=off(self.Side=="Right" and x+mainWidth+gap or x-pw-gap,
                math.max(4,math.min(y,area.Y-ph-4)))
        end
        updating=false
    end
    function p:SetVisible(value)
        value=value==true
        if self.dead or self.Enabled==value then return end
        self.Enabled=value w:_fit() self:Layout()
    end
    function p:SetSubtitle(value) if not self.dead then subtitle.Text=tostring(value) end end
    function p:SetStatus(value) if not self.dead then status.Text=tostring(value) end end
    function p:Destroy()
        if self.dead then return end
        self.dead=true
        if w.dockedPreview==self then w.dockedPreview=nil end
        f:Destroy()
        if not w.dead then w:_fit() end
    end
    w:_paint(function(c)
        if p.dead then return end
        f.BackgroundColor3=c.Background body.BackgroundColor3=c.Background:Lerp(white,.025)
        rim.Color=c.Accent glow.BackgroundColor3=c.Accent divider.BackgroundColor3=c.Accent
        title.TextColor3=c.Active subtitle.TextColor3=c.Inactive status.TextColor3=c.Inactive
    end)
    for _,property in ipairs({"AbsolutePosition","AbsoluteSize","Visible"}) do
        w:_listen(w.frame:GetPropertyChangedSignal(property),function() p:Layout() end)
    end
    w:_listen(w.stage:GetPropertyChangedSignal("AbsoluteSize"),function() p:Layout() end)
    w:_fit() p:Layout()
    return p
end


-- Navigation and manual two-column layout, measured in design pixels.
function Window:AddTab(title,key)
    local t=setmetatable({win=self,name=title,icon=key,pages={},nextX=15},Tab)
    local i=#self.tabs
    self.tabs[i+1]=t
    local b=button(self.nav,1,2+36*i,139,33,function() t:Select() end,8)
    t.button=b
    local edge=border(b,1)
    local indicator=icon(self,b,"glow",-6,6,21,white,16)
    indicator.ImageTransparency=.75
    local mark=fadeLine(b,0,10,3,13)
    mark:FindFirstChild("UIGradient").Rotation=90
    self:_press(b,8)
    local pic=icon(self,b,key or "grid",12,8,16)
    local titleLabel=label(b,title,38,0,97,33,12,white,true)
    self:_text(titleLabel,title)
    t.header=scroll(self.frame,157,9,515,37,true)
    t.header.Visible=false
    self.nav.CanvasSize=off(0,36*(i+1)+4)
    local hot=false
    function t:Paint(c)
        local on=self.win.current==self
        b.BackgroundColor3=on and c.Accent or white
        self.win:_move(b,{BackgroundTransparency=on and .86 or hot and .974 or 1},.12)
        edge.Color=c.Accent edge.Transparency=on and .76 or 1
        mark.Visible=on indicator.Visible=on
        tint(pic,on and c.Accent:Lerp(white,.28) or hot and c.Active or c.Inactive)
        titleLabel.TextColor3=(on or hot) and c.Active or c.Inactive
    end
    b.MouseEnter:Connect(function() hot=true t:Paint(self.Colors) end)
    b.MouseLeave:Connect(function() hot=false t:Paint(self.Colors) end)
    self:_paint(function(c) t:Paint(c) end)
    if self.addHot then self.addHot(t,i+1) end
    if not self.current then t:Select() end
    return t
end
function Tab:Select()
    local w=self.win
    w:_close()
    if w.current~=self and self.page then self.page:_reveal() end
    w.current=self
    for _,tab in ipairs(w.tabs) do
        tab.header.Visible=tab==self
        tab:Paint(w.Colors)
        for _,p in ipairs(tab.pages) do p.body.Visible=tab==self and tab.page==p end
    end
end
function Tab:AddPage(name)
    local win=self.win
    local p=setmetatable({name=name,tab=self,win=win,columns={Left={},Right={}}},Page)
    self.pages[#self.pages+1]=p
    local width=measure(name)+26
    local b=button(self.header,self.nextX,0,width,37,function() p:Select() end)
    self.nextX=self.nextX+width
    self.header.CanvasSize=off(self.nextX,0)
    local txt=label(b,name,0,0,width,37,12,white,true,center)
    win:_text(txt,name)
    local line=fadeLine(b,(width-31)/2,28,31,2)
    win:_press(b,6)
    b.MouseEnter:Connect(function() win:_move(txt,{TextColor3=win.Colors.Active},.12) end)
    b.MouseLeave:Connect(function() p:Paint(win.Colors) end)
    p.body=scroll(win.frame,156,64,593,446)
    p.body.Visible=false
    p.body.Name=name
    function p:Paint(c)
        local on=self.tab.page==self
        txt.TextColor3=on and c.Active or c.Inactive
        line.Visible=on
        if on and not win.Paused then
            line.Size=off(10,2) line.Position=off((width-10)/2,28)
            win:_move(line,{Size=off(31,2),Position=off((width-31)/2,28)},.16)
        end
    end
    win:_paint(function(c) p:Paint(c) end)
    if not self.page then self.page=p p:Paint(win.Colors) p.body.Visible=win.current==self end
    return p
end
function Page:_reveal()
    if self.win.Paused then return end
    local veil=self.win.veil
    veil.BackgroundColor3=self.win.Colors.Background
    veil.BackgroundTransparency=.24
    self.win:_move(veil,{BackgroundTransparency=1},.175)
    self.body.Position=off(156,68)
    self.win:_move(self.body,{Position=off(156,64)},.18)
end
function Page:Select()
    if self.win.current==self.tab and self.tab.page~=self then self:_reveal() end
    self.tab.page=self
    self.tab:Select()
    for _,p in ipairs(self.tab.pages) do p:Paint(self.win.Colors) end
end
function Page:_layout()
    local maxY=0
    for side,list in pairs(self.columns) do
        local y=2
        for _,section in ipairs(list) do
            local h=section.y+8
            section.frame.Position=off(side=="Left" and 2 or 301,y)
            section.frame.Size=off(285,h)
            section.top=y
            y=y+h+14
        end
        maxY=math.max(y,maxY)
    end
    self.body.CanvasSize=off(0,maxY)
end
function Page:AddSection(name,side,key)
    local w=self.win
    local column=assert(self.columns[side or "Left"],"Side must be Left or Right")
    local f=panel(self.body,0,0,285,40,hex("0B0B0F"),.29,10)
    border(f,.908)
    gradient(f,white,hex("44444D"),90)
    local badge=panel(f,15,10,20,20,white,.91,5)
    local rim=border(badge,.79)
    local img=icon(w,badge,key or "grid",3,3,14)
    local title=label(f,string.upper(name),43,0,234,40,12,white,true)
    w:_text(title,string.upper(name))
    panel(f,4,40,277,1,white,.92)
    w:_paint(function(c)
        badge.BackgroundColor3=c.Accent rim.Color=c.Accent
        tint(img,c.Accent:Lerp(white,.28))
        title.TextColor3=c.Active
    end)
    local s=setmetatable({win=w,page=self,name=name,frame=f,y=45},Section)
    column[#column+1]=s self:_layout()
    return s
end
function Section:_row(name,height)
    height=height or 30
    local row=panel(self.frame,5,self.y,275,height,nil,1,5)
    local text=label(row,name,8,0,157,height,12,white)
    self.win:_text(text,name)
    self.win:_paint(function(c) text.TextColor3=c.Active:Lerp(c.Inactive,.28) end)
    if name~="" then
        table.insert(self.win.indexed,{name=name,section=self,row=row,y=self.y})
    end
    self.y=self.y+height
    self.page:_layout()
    return row,text
end
local function control(w,opt,initial,paint,normalize,temporary)
    local c={Value=copy(initial),Default=copy(initial),Flag=opt.Flag}
    function c:Paint() paint(self.Value) end
    function c:Get() return copy(self.Value) end
    function c:Set(value,silent)
        if normalize then value=normalize(value) end
        if value==nil then return false end
        self.Value=copy(value)
        self:Paint()
        if not silent then safe(opt.Callback,self:Get()) if opt.Flag then w:_changed() end end
        return true
    end
    function c:Reset() self:Set(self.Default) end
    if opt.Flag then
        assert(not w.flags[opt.Flag],"Duplicate flag: "..opt.Flag)
        w.flags[opt.Flag]=c
    end
    if temporary then c:Paint() else w:_paint(function() c:Paint() end) end
    return c
end

-- Reusable controls
local function binding(w,row,x,opt,onWidth)
    local c
    local btn=button(row,x,5,64,20,function()
        local prev=w.capture
        w.capture=c
        if prev then prev:Paint() end
        c:Paint()
        c.text.Text="..."
    end,5)
    border(btn,.87)
    local ramp=gradient(btn,white,white,18)
    w:_press(btn,5,.04)
    local pic=icon(w,btn,"keyboard",5,4,12)
    local text=label(btn,"",18,0,44,20,10,white,false,center)
    c=control(w,opt,opt.Default or "",function(v)
        local active=v~=""
        text.Text=active and v or ""
        btn.BackgroundColor3=white
        btn.BackgroundTransparency=active and .05 or .975
        local c=active and w.Colors.Select or white
        ramp.Color=ColorSequence.new(c,active and c:Lerp(white,.30) or white)
        local wide=active or (c and w.capture==c) or not onWidth
        btn.Size=off(wide and 64 or 24,20)
        btn.Position=off(x+(wide and 32 or 52),15)
        if onWidth then onWidth(wide and 64 or 24) end
        pic.Position=off(wide and ((active or w.capture) and 5 or 26) or 6,4)
        local ink=(active and (c.G*.72+c.R*.21+c.B*.07)>.63) and hex("191A29") or white
        text.TextColor3=ink
        tint(pic,active and ink or w.Colors.Inactive)
    end,function(v) if type(v)=="string" then return v end end)
    c.text=text
    return c
end
function Section:Keybind(opt)
    local row=self:_row(opt.Name)
    return binding(self.win,row,203,opt)
end
local function svPicker(w,anchor,c)
    local p=w:_popup(anchor,244,251)
    local h,s,v=hex(c.Value:sub(1,6)):ToHSV()
    local a=tonumber(c.Value:sub(7,8),16)/255
    local sv=panel(p,12,12,178,178,white,0,7)
    local blend=panel(sv,0,0,178,178,white,0,7)
    local g=gradient(blend,white,white)
    g.Transparency=NumberSequence.new(0,1)
    local low=panel(sv,0,0,178,178,black,0,7)
    gradient(low,white,white,90).Transparency=NumberSequence.new(1,0)
    local dot=panel(sv,0,0,7,7,black,.65,6)
    border(dot,0)
    local hue=panel(p,199,12,12,178,white,0,6)
    local stops={}
    for i=0,6 do stops[i+1]=ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,1,1)) end
    new("UIGradient",hue,{Rotation=90,Color=ColorSequence.new(stops)})
    local alpha=panel(p,219,12,12,178,hex("28282F"),0,5)
    for i=0,27 do panel(alpha,i%2*6,i*6+5,6,6,white,.84) end
    local opacity=panel(alpha,0,0,12,178,white,0,5)
    gradient(opacity,white,white,90).Transparency=NumberSequence.new(0,1)
    local hm=panel(hue,-1,0,14,3,white,0,2)
    local am=panel(alpha,-1,0,14,3,white,0,2)
    local box=panel(p,12,202,219,36,white,.952,6)
    border(box,.94)
    local field=label(box,"",10,0,154,36,12,white,false,nil,true)
    local swatch=panel(box,185,6,24,24,white,0,5)
    border(swatch,.82)
    local function draw(commit)
        local rgb=Color3.fromHSV(h,s,v)
        sv.BackgroundColor3=Color3.fromHSV(h,1,1)
        swatch.BackgroundColor3=rgb opacity.BackgroundColor3=rgb
        hm.Position=off(-1,h*175) am.Position=off(-1,(1-a)*175)
        dot.Position=off(s*171,(1-v)*171)
        local str=string.upper(rgb:ToHex()..string.format("%02X",math.floor(a*255+.5)))
        field.Text="#"..str
        if commit then c:Set(str) end
    end
    local function frac(obj,pos)
        local d=pos-Vector3.new(obj.AbsolutePosition.X,obj.AbsolutePosition.Y,0)
        return clamp(d.X/obj.AbsoluteSize.X,0,1),clamp(d.Y/obj.AbsoluteSize.Y,0,1)
    end
    w:_drag(sv,function(pos) local x,y=frac(sv,pos) s=x v=1-y draw(true) end)
    w:_drag(hue,function(pos) local _,y=frac(hue,pos) h=y draw(true) end)
    w:_drag(alpha,function(pos) local _,y=frac(alpha,pos) a=1-y draw(true) end)
    field.FocusLost:Connect(function()
        local str=field.Text:gsub("#","")
        if str:match("^%x+$") and (#str==6 or #str==8) then
            h,s,v=hex(str:sub(1,6)):ToHSV()
            a=(tonumber(str:sub(7,8),16) or 255)/255
            draw(true)
        else draw(false) end
    end)
    draw(false)
end
local function colorControl(w,row,x,opt)
    local c
    local sw
    sw=button(row,x,7,16,16,function() svPicker(w,sw,c) end,9)
    border(sw,.66)
    w:_press(sw,10,.1)
    local function format(value)
        if typeof(value)=="Color3" then return value:ToHex():upper().."FF" end
        if type(value)~="string" then return end
        value=value:gsub("^#",""):upper()
        if #value==6 then value=value.."FF" end
        if #value==8 and value:match("^%x+$") then return value end
    end
    local function emit(v) safe(opt.Callback,hex(v:sub(1,6)),tonumber(v:sub(7,8),16)/255) end
    c=control(w,{Flag=opt.Flag,Callback=emit},format(opt.Default) or "FFFFFFFF",function(v)
        sw.BackgroundColor3=hex(v:sub(1,6))
        sw.BackgroundTransparency=1-tonumber(v:sub(7,8),16)/255
    end,format)
    c.Swatch=sw
    return c
end
function Section:ColorPicker(opt)
    local row=self:_row(opt.Name)
    return colorControl(self.win,row,251,opt)
end
local function slider(w,row,opt,temporary)
    local lo,hi,step=opt.Min or 0,opt.Max or 100,opt.Step or 1
    assert(hi>lo and step>0,"Invalid slider limits")
    local bar=panel(row,116,13,101,4,white,.865,3)
    bar.Name="SliderTrack"
    local bloom=icon(w,bar,"glow",-4,-6,16,nil,10)
    local fill=panel(bar,0,0,0,4,white,0,3)
    local ramp=gradient(fill,white,white)
    local shine=panel(fill,0,0,0,4,white,1,3)
    shine.Size=at(1,0,1,0)
    local pivot=panel(bar,0,2,0,0)
    local shadeDot=icon(w,pivot,"glow",-10,-8,20,black)
    shadeDot.ImageTransparency=.18
    local halo=icon(w,pivot,"glow",0,0,18,white)
    halo.AnchorPoint=Vector2.new(.5,.5)
    local knob=panel(pivot,0,0,8,8,white,0,9)
    knob.AnchorPoint=Vector2.new(.5,.5)
    knob.Name="SliderThumb"
    local box=panel(row,223,6,42,18,black,.58,5)
    local rim=border(box,.91)
    local held,hot=false,false
    local function light()
        if not bar.Parent then return end
        local strength=held and 1 or hot and .57 or 0
        local diameter=held and 11 or hot and 10 or 8
        local aura=held and 34 or hot and 26 or 18
        local time=held and .075 or .16
        w:_move(knob,{Size=off(diameter,diameter)},time)
        w:_move(halo,{Size=off(aura,aura),ImageTransparency=.83-.50*strength},time)
        w:_move(bloom,{ImageTransparency=.87-.39*strength},time)
        w:_move(shine,{BackgroundTransparency=1-.19*strength},time)
        w:_move(rim,{Transparency=.91-.43*strength,Color=white:Lerp(w.Colors.Accent,strength*.78)},time)
        w:_move(row,{BackgroundTransparency=1-.032*strength},time)
    end
    local value=label(box,"",1,0,40,18,10,white,false,center,true)
    local function norm(n)
        if not tonumber(n) or tonumber(n)~=tonumber(n) then return end
        local v=lo+math.floor((tonumber(n)-lo)/step+.5)*step
        return clamp(tonumber(string.format("%.6f",v)),lo,hi)
    end
    local c=control(w,opt,norm(opt.Default or lo) or lo,function(n)
        local pct=(n-lo)/(hi-lo)
        fill.Size=at(pct,0,1,0)
        bloom.Size=at(pct,8,0,16)
        bloom.Visible=pct>0
        local a=w.Colors.Accent
        tint(bloom,a) tint(halo,a:Lerp(white,.38))
        ramp.Color=ColorSequence.new(a,a:Lerp(white,.39))
        pivot.Position=at(pct,0,0,2)
        value.Text=tostring(n)
    end,norm,temporary)
    value.FocusLost:Connect(function() if not c:Set(value.Text) then c:Paint() end end)
    local hit=button(row,112,3,109,24)
    hit.Name="SliderInput"
    hit.MouseEnter:Connect(function() hot=true light() end)
    hit.MouseLeave:Connect(function() hot=false light() end)
    light()
    w:_drag(hit,function(pos,_,first)
        if first then held=true light() end
        if bar.AbsoluteSize.X<1 then return end
        local f=clamp((pos.X-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)
        local nextValue=norm(lo+(hi-lo)*f)
        if nextValue~=c.Value then c:Set(nextValue) end
    end,function() held=false light() end)
    return c
end
function Section:Slider(opt)
    local row,text=self:_row(opt.Name)
    text.Size=off(105,30)
    return slider(self.win,row,opt)
end
function Section:Toggle(opt)
    local w=self.win
    local row,text=self:_row(opt.Name)
    local c
    local hit=button(row,0,0,275,30,function() c:Set(not c.Value) end)
    w:_press(hit,5)
    local ambient=icon(w,hit,"glow",227,-1,32,white,50)
    local rail=panel(hit,237,6.5,30,17,hex("2B2B30"),0,9)
    local active=panel(rail,0,0,30,17,white,1,9)
    local grad=gradient(active,white,white,25)
    local dot=panel(rail,2,1.5,14,14,white,0,8)
    local flash=icon(w,dot,"glow",-8,-8,30,white)
    flash.ImageTransparency=1
    local first,previous=true,nil
    c=control(w,opt,opt.Default==true,function(v)
        local a=w.Colors.Accent
        grad.Color=ColorSequence.new(a,a:Lerp(white,.35))
        tint(ambient,a)
        local dest=off(v and 14 or 2,1.5)
        local color=v and white or hex("D4D4DB")
        if first then
            dot.Position=dest dot.BackgroundColor3=color first=false
            active.BackgroundTransparency=v and 0 or 1
            ambient.ImageTransparency=v and .84 or 1
        elseif v~=previous then
            w:_move(active,{BackgroundTransparency=v and 0 or 1},.15)
            w:_move(dot,{Position=dest,BackgroundColor3=color},.145)
            w:_move(ambient,{ImageTransparency=v and .84 or 1},.23)
            if not w.Paused then
                flash.ImageTransparency=.5
                w:_move(flash,{ImageTransparency=1},.27)
            end
        end
        previous=v
    end,function(v) if type(v)=="boolean" then return v end end)
    local x=230
    if opt.Key~=nil then
        x=x-64
        local keyX=x
        x=x-49
        local mode
        local b=button(row,x,6,44,18,function()
            mode:Set(mode.Value=="Hold" and "Toggle" or "Hold")
        end,5)
        b.BackgroundTransparency=.954 border(b,.91)
        w:_press(b,5,.042)
        local txt=label(b,"",0,0,44,18,10,white,false,center)
        mode=control(w,{Flag=opt.Flag and opt.Flag..".mode"},opt.Mode=="Hold" and "Hold" or "Toggle",
            function(v) txt.Text=v txt.TextColor3=w.Colors.Inactive end,
            function(v) if v=="Hold" or v=="Toggle" then return v end end)
        c.Mode=mode
        c.Key=binding(w,row,keyX,{Default=opt.Key,Flag=opt.Flag and opt.Flag..".key"},function(width)
            b.Position=off(keyX+64-width-27,15)
        end)
        table.insert(w.keys,{key=c.Key,mode=mode,ctrl=c})
        x=x-5
    end
    if opt.Color then
        x=x-16 c.Color=colorControl(w,row,x,opt.Color) x=x-5
    end
    if opt.Gear then
        x=x-20
        local gear
        local sub=opt.Gear
        gear=hover(button(row,x,5,20,20,function()
            local p=w:_popup(gear,304,76)
            label(p,sub.Title or opt.Name,16,6,270,24,11,w.Colors.Inactive,true)
            local r=panel(p,14,35,275,30)
            label(r,sub.Name,8,0,104,30,12,white)
            slider(w,r,{Min=sub.Min,Max=sub.Max,Step=sub.Step,Default=c.Gear.Value,
                Callback=function(v) c.Gear:Set(v) end},true)
        end))
        icon(w,gear,"gear",3,3,14,hex("92929D"))
        w:_press(gear,6,.06)
        c.Gear=control(w,sub,sub.Default or sub.Min or 0,function() end,
            function(n) if type(n)=="number" then return clamp(n,sub.Min or 0,sub.Max or 100) end end)
    end
    text.Size=off(x-9,30)
    return c
end
function Section:Input(opt)
    local row=self:_row("",39)
    local box=panel(row,4,4,267,31,black,.57,6)
    border(box,.91)
    local x=9
    if opt.Icon then icon(self.win,box,opt.Icon,10,8,15,self.win.Colors.Inactive) x=33 end
    local t=label(box,"",x,0,258-x,31,12,white,false,nil,true)
    t.PlaceholderText=opt.Name
    local c=control(self.win,opt,opt.Default or "",function(v) if t.Text~=v then t.Text=v end end,
        function(v) if type(v)=="string" then return v end end,true)
    t.FocusLost:Connect(function() if c.Value~=t.Text then c:Set(t.Text) end end)
    c.Box=t
    return c
end
function Section:Label(str)
    local row,text=self:_row("",30)
    text.Size=off(259,30) text.Text=str text.TextSize=11
    return {Set=function(_,s) text.Text=s end,Label=text}
end
function Section:Buttons(options)
    local row=self:_row("",38)
    local n=#options
    local width=(266-(n-1)*6)/n
    local buttons={}
    for i,opt in ipairs(options) do
        local x=4+(i-1)*(width+6)
        local under=shade(self.win,row,x,5,width,31,.54,.63)
        local aura=shade(self.win,row,x,4,width,31,0,.68)
        local b=button(row,x,3,width,31,function() safe(opt.Callback) end)
        local ramp=gradient(b,white,white,14)
        local line=border(b,.93)
        self.win:_press(b,6,width>180 and .018 or .033)
        local start=math.max(5,(width-measure(opt.Name)- (opt.Icon and 21 or 0))/2)
        local pic
        if opt.Icon then pic=icon(self.win,b,opt.Icon,start,8,15) start=start+21 end
        local t=label(b,opt.Name,start,0,width-start-2,31,12,white,true)
        self.win:_text(t,opt.Name)
        local hot=false
        local function paint(c)
            local active=opt.Selected and opt.Selected()
            local base=active and c.Accent or opt.Primary and c.Select or white
            local finish=opt.Primary and (self.win.Theme=="Christmas" and base:Lerp(black,.32) or base:Lerp(white,.32)) or base
            b.BackgroundColor3=white
            ramp.Color=ColorSequence.new(base,finish)
            aura.ImageColor3=opt.Primary and c.Select or c.Accent
            local strength=opt.Primary and (hot and .4 or .22) or active and .14 or hot and .09 or 0
            self.win:_move(aura,{ImageTransparency=1-strength},.145)
            self.win:_move(under,{ImageTransparency=hot and .32 or .52},.14)
            self.win:_move(b,{BackgroundTransparency=active and .75 or opt.Primary and .035 or hot and .914 or .95},.13)
            line.Color=active and c.Accent:Lerp(white,.3) or white
            self.win:_move(line,{Transparency=active and .34 or hot and .74 or .92},.13)
            local ink=(active or hot or opt.Primary) and c.Active or c.Inactive
            if opt.Primary and base.G*.72+base.R*.21+base.B*.07>.65 then ink=hex("161326") end
            t.TextColor3=ink
            if pic then tint(pic,t.TextColor3) end
        end
        self.win:_paint(paint)
        b.MouseEnter:Connect(function() hot=true paint(self.win.Colors) end)
        b.MouseLeave:Connect(function() hot=false paint(self.win.Colors) end)
        buttons[i]=b
    end
    return buttons
end
function Section:Button(opt) return self:Buttons({opt})[1] end

local function mini(win,parent,theme,x,y)
    if win.ThemeArt then return sprite(win,parent,x,y,(contains(UI.Themes,theme)-1)*38+2,3,34,42) end
    local c=palette(theme)
    local bg=panel(parent,x,y,32,41,hex("020206"),0,5)
    border(bg,.9)
    panel(bg,3,5,4,4,c.Accent,0,1)
    panel(bg,9,3,1,35,white,.93)
    for i=1,5 do
        panel(bg,12,6+(i-1)*6.8,i==3 and 12 or 16,2.4,
            i==1 and c.Accent or i==5 and c.Select or i==2 and hex("A8A6AF") or hex("484752"),0,1)
    end
    if theme=="Christmas" then
        for i,col in ipairs({"D23640","23C879","ECB026"}) do panel(bg,3+9*(i-1),0,4,4,hex(col),0,3) end
    elseif theme=="Easter" or theme=="Halloween" or theme=="Valentines" then
        icon(win,bg,theme=="Easter" and "rabbit" or theme=="Halloween" and "ghost" or "heart",15,19,16,theme=="Valentines" and c.Accent or white)
    end
    return bg
end
function Section:Dropdown(opt)
    local w=self.win
    local themes,multi=opt.Themes,opt.Multi
    local values=opt.Values or {}
    local h=themes and 63 or 30
    local row,title=self:_row(opt.Name,h)
    local width=themes and 192 or opt.Width or 100
    title.Size=off(251-width,h)
    local c,b,arrow
    local function open()
        local step=themes and 50 or 28
        local width2=math.max(width,themes and 230 or 152)
        local height=math.min(themes and 366 or 240,#values*step+16)
        local p=w:_popup(b,width2,height)
        w:_move(arrow,{Rotation=180},.14)
        w.onDismiss=function() if arrow.Parent then w:_move(arrow,{Rotation=0},.14) end end
        local sc=scroll(p,4,6,width2-8,height-12)
        sc.CanvasSize=off(0,#values*step+4)
        local paints={}
        for i,v in ipairs(values) do
            local item=button(sc,3,(i-1)*step+2,width2-16,step-1,function()
                if multi then
                    local arr=c:Get()
                    local found=contains(arr,v)
                    if found then table.remove(arr,found) else table.insert(arr,v) end
                    c:Set(arr)
                    for _,fn in ipairs(paints) do fn() end
                else w:_close() c:Set(v) end
            end)
            local x=10
            w:_press(item,6)
            if themes then mini(w,item,v,7,4) x=50 end
            local text=label(item,v,x,0,width2-x-44,step-1,12,white,true)
            local check=icon(w,item,"check",width2-40,(step-14)/2,14,w.Colors.Accent:Lerp(white,.4))
            local hot=false
            local function paint()
                local on=multi and contains(c.Value,v) or c.Value==v
                item.BackgroundColor3=on and w.Colors.Accent or white
                item.BackgroundTransparency=on and .82 or hot and .96 or 1
                check.Visible=not not on
                text.TextColor3=(hot or on) and w.Colors.Active or w.Colors.Inactive
            end
            paints[i]=paint paint()
            item.MouseEnter:Connect(function() hot=true paint() end)
            item.MouseLeave:Connect(function() hot=false paint() end)
        end
    end
    b=button(row,267-width,(h-(themes and 51 or 21))/2,width,themes and 51 or 21,open,themes and 8 or 5)
    b.BackgroundColor3=themes and hex("121216") or black b.BackgroundTransparency=themes and .24 or .56
    border(b,themes and .69 or .91)
    local offset=themes and 51 or 8
    local txt=label(b,"",offset,0,width-offset-20,themes and 51 or 21,themes and 12 or 10,white,themes)
    arrow=icon(w,b,"chevron",width-22,themes and 19 or 5,12,hex("9999AA"))
    w:_press(b,themes and 8 or 5)
    local thumb,previous
    c=control(w,opt,opt.Default or (multi and {} or values[1]),function(value)
        txt.Text=multi and (#value.." / "..#values) or tostring(value or "—")
        if themes and previous~=value and presets[value] then
            if thumb then thumb:Destroy() end
            thumb=mini(w,b,value,8,5) previous=value
        end
    end,function(v)
        if multi then
            if type(v)~="table" then return end
            local out={}
            for _,s in ipairs(values) do if contains(v,s) then out[#out+1]=s end end
            return out
        elseif contains(values,v) then return v end
    end)
    return c
end

-- Searchable, refreshable selection list
function Section:List(opt)
    local w=self.win
    local h=clamp(opt.Height or 288,74,345)
    local input=self:Input({Name=opt.Name or "Search",Icon="search"})
    local row=self:_row("",h+4)
    local sc=scroll(row,3,2,269,h)
    local values,buttons=copy(opt.Values or {}),{}
    local function paint(value)
        for _,item in ipairs(buttons) do
            local selected=item.name==value
            item.btn.BackgroundTransparency=selected and .82 or item.hot and .955 or 1
            item.btn.BackgroundColor3=selected and w.Colors.Accent or white
            item.label.TextColor3=selected and w.Colors.Active or w.Colors.Inactive
            tint(item.img,selected and w.Colors.Accent:Lerp(white,.42) or w.Colors.Inactive)
        end
    end
    local c=control(w,opt,opt.Default or values[1] or "",paint,function(v)
        if v=="" or contains(values,v) then return v end
    end)
    local function filter()
        sc:ClearAllChildren()
        sc.CanvasPosition=Vector2.new(0,0)
        buttons={}
        local query=input.Box.Text:lower()
        for _,v in ipairs(values) do
            if v:lower():find(query,1,true) then
                local b=button(sc,2,#buttons*37,260,35,function() c:Set(v) end)
                w:_press(b,6)
                local item={name=v,btn=b,img=icon(w,b,opt.Icon or "user",7,10,15),
                    label=label(b,v,34,0,218,35,12,white,true)}
                buttons[#buttons+1]=item
                b.MouseEnter:Connect(function() item.hot=true paint(c.Value) end)
                b.MouseLeave:Connect(function() item.hot=false paint(c.Value) end)
            end
        end
        sc.CanvasSize=off(0,#buttons*37)
        if #buttons==0 then label(sc,w:Translate("No results"),10,0,200,30,12,w.Colors.Inactive) end
        paint(c.Value)
    end
    function c:Refresh(items)
        values=copy(items)
        if not contains(values,self.Value) then self:Set(values[1] or "") end
        filter()
    end
    input.Box:GetPropertyChangedSignal("Text"):Connect(filter)
    filter()
    return c
end

function Window:Search()
    local p=self:_popup(nil,362,288,true)
    icon(self,p,"search",13,12,16,self.Colors.Accent:Lerp(white,.36))
    local box=label(p,"",38,0,281,40,13,white,false,nil,true)
    box.PlaceholderText=self:Translate("Search controls")
    local close=button(p,323,4,32,32,function() self:_close() end)
    icon(self,close,"close",10,10,12,self.Colors.Inactive)
    panel(p,8,39,346,1,white,.93)
    local sc=scroll(p,5,44,352,237)
    local first
    local function filter()
        sc:ClearAllChildren()
        sc.CanvasPosition=Vector2.new(0,0)
        first=nil
        local y=0
        for _,entry in ipairs(self.indexed) do
            local s=entry.section
            local path=s.page.tab.name.."  ·  "..s.page.name.."  ·  "..s.name
            local name=self:Translate(entry.name)
            if string.find((name.." "..path):lower(),box.Text:lower(),1,true) then
                local function focus()
                    self:_close()
                    s.page:Select()
                    s.page.body.CanvasPosition=Vector2.new(0,math.max(0,s.top+entry.y-112))
                    entry.row.BackgroundColor3=self.Colors.Accent
                    entry.row.BackgroundTransparency=.69
                    self:_move(entry.row,{BackgroundTransparency=1},.75)
                end
                local item=button(sc,3,y,342,46,focus)
                if not first then
                    first=focus item.BackgroundColor3=self.Colors.Accent item.BackgroundTransparency=.81
                else hover(item) end
                icon(self,item,"target",9,15,16,self.Colors.Accent:Lerp(white,.28))
                label(item,name,34,4,297,20,12,white,true)
                label(item,path,34,23,297,17,10,self.Colors.Inactive)
                y=y+47
            end
        end
        if not first then label(sc,self:Translate("No results"),10,8,320,30,12,self.Colors.Inactive) end
        sc.CanvasSize=off(0,y)
    end
    box:GetPropertyChangedSignal("Text"):Connect(filter)
    box.FocusLost:Connect(function(enter) if enter and first then first() end end)
    filter()
    box:CaptureFocus()
end
function Window:_languages(anchor)
    local names={"English"}
    for language in pairs(self.Dictionary) do
        if language~="English" then names[#names+1]=language end
    end
    table.sort(names)
    local h=math.min(450,16+#names*32)
    local p=self:_popup(anchor,198,h)
    local sc=scroll(p,6,6,186,h-12)
    sc.CanvasSize=off(0,4+#names*32)
    for i,lang in ipairs(names) do
        local b=button(sc,2,2+(i-1)*32,180,30,function() self:_close() self:SetLanguage(lang) end)
        local on=self.Language==lang
        if on then b.BackgroundColor3=self.Colors.Accent b.BackgroundTransparency=.81 border(b,.66,self.Colors.Accent)
        else hover(b) end
        icon(self,b,"languages",9,8,14,on and self.Colors.Accent:Lerp(white,.31) or self.Colors.Inactive)
        label(b,lang,34,0,139,30,12,on and white or self.Colors.Inactive,true)
    end
end

-- Named profiles are immutable until an explicit Save/Create/Delete action.
function Window:_changed()
    if self._applyingConfig then return end
    if self.ProfileStore then
        self.ProfileStore.Dirty=true
        if self.ProfileStore.RefreshStatus then self.ProfileStore:RefreshStatus() end
    end
end
function Window:GetConfig()
    local result={schema=2,theme=self.Theme,colors={},flags={},zoom=self.Zoom,compact=self.Compact,
        language=self.Language,tab=self.current and self.current.name,
        page=self.current and self.current.page and self.current.page.name}
    for key,value in pairs(self.Colors) do result.colors[key]=value:ToHex() end
    for key,c in pairs(self.flags) do result.flags[key]=c:Get() end
    -- Hold bindings contain temporary input state, which must not become a saved toggle.
    for _,binding in ipairs(self.keys) do
        if binding.before~=nil and binding.ctrl.Flag then result.flags[binding.ctrl.Flag]=binding.before end
    end
    local area=self.stage.AbsoluteSize
    local size=self.frame.AbsoluteSize
    result.position={x=(self.px or 0)/math.max(1,area.X-size.X),y=(self.py or 0)/math.max(1,area.Y-size.Y)}
    return result
end
function Window:ApplyConfig(data)
    assert(type(data)=="table" and type(data.flags)=="table","Invalid profile")
    self._applyingConfig=true
    local ok,err=pcall(function()
        -- Release a held binding before loading, otherwise InputEnded can undo the load.
        for _,b in ipairs(self.keys) do b.before=nil end
        if presets[data.theme] then self:SetTheme(data.theme) end
        if type(data.colors)=="table" then
            for key,value in pairs(data.colors) do
                if self.Colors[key] and type(value)=="string" and value:match("^%x%x%x%x%x%x$") then self.Colors[key]=hex(value) end
            end
        end
        if type(data.language)=="string" then self:SetLanguage(data.language) end
        local names={}
        for key in pairs(data.flags) do if type(key)=="string" then names[#names+1]=key end end
        table.sort(names)
        for _,key in ipairs(names) do if self.flags[key] then self.flags[key]:Set(copy(data.flags[key])) end end
        if type(data.zoom)=="number" then self:SetScale(data.zoom,data.compact==true) end
        local position=data.position
        if type(position)=="table" and type(position.x)=="number" and type(position.y)=="number"
            and position.x==position.x and position.y==position.y then
            local area,size=self.stage.AbsoluteSize,self.frame.AbsoluteSize
            self.px=clamp(position.x,0,1)*math.max(0,area.X-size.X)
            self.py=clamp(position.y,0,1)*math.max(0,area.Y-size.Y)
            self:_fit()
        end
        for _,tab in ipairs(self.tabs) do
            if tab.name==data.tab then
                tab:Select()
                for _,page in ipairs(tab.pages) do if page.name==data.page then page:Select() break end end
                break
            end
        end
        self:_refresh()
    end)
    self._applyingConfig=false
    if not ok then error(err,0) end
end
function Window:InitProfiles()
    if self.ProfileStore then return self.ProfileStore end
    local w=self
    local path=ROOT.."/profiles.json"
    local store={Current=nil,Dirty=false,Autoload=nil,Disk=false,Status="Session storage"}
    self.ProfileStore=store
    self.profiles={}
    local function valid(profile) return type(profile)=="table" and type(profile.flags)=="table" end
    if w.persist and type(writefile)=="function" and type(readfile)=="function" then
        local folderOK=pcall(ensureFolder,ROOT)
        store.Disk=folderOK
        local ok,raw=pcall(readfile,path)
        if ok then
            local parsed,data=pcall(function() return Http:JSONDecode(raw) end)
            if parsed and type(data)=="table" then
                local list=data.schema==2 and data.profiles or data
                if type(list)=="table" then
                    for name,profile in pairs(list) do
                        if type(name)=="string" and valid(profile) then w.profiles[name]=copy(profile) end
                    end
                    if data.schema==2 and type(data.autoload)=="string" and w.profiles[data.autoload] then store.Autoload=data.autoload end
                else store.Disk=false store.Status="Invalid profiles file" end
            else store.Disk=false store.Status="Unreadable profiles file" end
        elseif type(isfile)=="function" and isfile(path) then
            store.Disk=false store.Status="Profiles file cannot be read"
        end
        if store.Disk then store.Status="Disk storage ready" end
    end
    function store:Commit(nextProfiles,nextAutoload)
        if not self.Disk then return false,"File access unavailable; profiles are not saved to disk" end
        local encodedOK,encoded=pcall(function()
            return Http:JSONEncode({schema=2,profiles=nextProfiles,autoload=nextAutoload})
        end)
        if not encodedOK then return false,"Cannot encode settings" end
        local hadOld,old=pcall(readfile,path)
        local ok,err=pcall(function()
            if hadOld then writefile(path..".bak",old) end
            writefile(path..".pending",encoded)
            assert(readfile(path..".pending")==encoded,"Verification of temporary write failed")
            writefile(path,encoded)
            assert(readfile(path)==encoded,"Verification of saved profiles failed")
        end)
        if not ok then
            if hadOld then pcall(writefile,path,old) end
            return false,"Write failed: "..tostring(err)
        end
        if type(delfile)=="function" then pcall(delfile,path..".pending") end
        w.profiles=copy(nextProfiles) self.Autoload=nextAutoload
        return true
    end
    function store:Save(name,create)
        if type(name)~="string" then return false,"Enter a profile name" end
        name=name:match("^%s*(.-)%s*$")
        if #name<1 or #name>48 then return false,"Name: 1 to 48 characters" end
        if create and w.profiles[name] then return false,"This name already exists" end
        if not create and not w.profiles[name] then return false,"Use Create for a new profile" end
        local nextProfiles=copy(w.profiles)
        nextProfiles[name]=w:GetConfig()
        local ok,err=self:Commit(nextProfiles,self.Autoload)
        if ok then self.Current=name self.Dirty=false end
        return ok,err
    end
    function store:Load(name)
        local profile=w.profiles[name]
        if not valid(profile) then return false,"Select a saved profile" end
        local ok,err=pcall(function() w:ApplyConfig(copy(profile)) end)
        if ok then self.Current=name self.Dirty=false end
        return ok,err
    end
    function store:Delete(name)
        if not w.profiles[name] then return false,"Select a saved profile" end
        local nextProfiles=copy(w.profiles) nextProfiles[name]=nil
        local autoload=self.Autoload~=name and self.Autoload or nil
        local ok,err=self:Commit(nextProfiles,autoload)
        if ok and self.Current==name then self.Current=nil self.Dirty=true end
        return ok,err
    end
    function store:SetAutoload(name)
        if name~=nil and not w.profiles[name] then return false,"Select a saved profile" end
        return self:Commit(w.profiles,name)
    end
    function store:Startup()
        if self.Autoload then return self:Load(self.Autoload) end
        return true
    end
    return store
end

function Window:Get(flag) return assert(self.flags[flag],"Unknown flag: "..flag):Get() end
function Window:Set(flag,v,silent) return assert(self.flags[flag],"Unknown flag: "..flag):Set(v,silent) end
function Window:AddSettings()
    local w=self
    local tab=self:AddTab("Settings","settings")
    local general=tab:AddPage("General")
    local menu=tab:AddPage("Menu")
    local basics=general:AddSection("Menu basics","Left","settings")
    basics:Button({Name="Unload",Icon="exit",Callback=function() w:Destroy() end})
    basics:Keybind({Name="Menu Keybind",Flag="ui.key",Default=w.Key,Callback=function(v)
        w.Key=v~="" and v or "Insert"
    end})
    local sys=general:AddSection("System","Left","sliders")
    sys:Toggle({Name="Notifications",Default=true,Flag="ui.notifications",Callback=function(v) w.Notifications=v end})
    sys:Button({Name="Find a control",Icon="search",Callback=function() w:Search() end})
    local display=general:AddSection("Display","Right","monitor")
    display:Button({Name="Center window",Icon="refresh",Primary=true,Callback=function() w:SetScale(w.Zoom,w.Compact) end})
    display:Button({Name="Reset colors",Icon="palette",Callback=function() w:SetTheme(w.Theme) end})
    local design=menu:AddSection("Menu design","Left","grid")
    design:Buttons({
        {Name="Default",Icon="grid",Selected=function() return not w.Compact end,
            Callback=function() w:SetScale(w.Zoom,false) w:_refresh() end},
        {Name="Compact",Icon="compact",Selected=function() return w.Compact end,
            Callback=function() w:SetScale(w.Zoom,true) w:_refresh() end}
    })
    design:Toggle({Name="Pause animations",Flag="ui.pause",Callback=function(v) w.Paused=v end})
    design:Toggle({Name="Menu Glow",Flag="ui.glow",Callback=function(v) w.outer.Transparency=v and .48 or 1 w:_move(w.aura,{ImageTransparency=v and .45 or 1},.22) end})
    design:Slider({Name="BG Blur",Min=0,Max=40,Default=w.Blur,Flag="ui.blur",Callback=function(v) w:SetBlur(v) end})
    local zoom=design:Dropdown({Name="Menu Scale",Values={"75%","85%","90%","100%","110%","125%","150%"},
        Default=math.floor(w.Zoom*100+.5).."%",Callback=function(v) w:SetScale(tonumber(v:sub(1,-2))*.01) end})
    w:_paint(function() zoom.Value=math.floor(w.Zoom*100+.5).."%" zoom:Paint() end)
    local hotbar=menu:AddSection("Hotbar","Left","hotbar")
    local hot=panel(w.stage,0,0,225,32,hex("08080D"),.08,8)
    hot.AnchorPoint=Vector2.new(.5,1) hot.Position=at(.5,0,1,-14)
    border(hot,.87)
    function w.addHot(tabItem,i)
        local b=hover(button(hot,4+36*(i-1),2,34,28,function() w:SetVisible(true) tabItem:Select() end))
        local pic=icon(w,b,tabItem.icon or "grid",9,6,16)
        w:_press(b,6,.05)
        w:_paint(function(c) tint(pic,c.Accent:Lerp(white,.48)) end)
        hot.Size=off(8+36*i,32)
    end
    for i,tabItem in ipairs(w.tabs) do w.addHot(tabItem,i) end
    hot.Visible=false
    hotbar:Toggle({Name="Show Hotbar",Flag="ui.hotbar",Callback=function(v) hot.Visible=v end})
    local watermarkSection=menu:AddSection("Watermark","Left","window")
    watermarkSection:Toggle({Name="Watermark",Flag="ui.mark",Default=w.watermark.Visible,Callback=function(v) w.watermark.Visible=v end})
    watermarkSection:Toggle({Name="Show Logo",Flag="ui.logo",Default=true,Callback=function(v) w.markLogo.Visible=v end})
    for i,name in ipairs({"Show Username","Show FPS","Show Ping","Show Time"}) do
        watermarkSection:Toggle({Name=name,Flag="ui.mark"..i,Default=true,Callback=function(v)
            for _,obj in ipairs(w.metrics[i]) do obj.Visible=v end
        end})
    end
    local themes=menu:AddSection("Theme presets","Right","sparkles")
    local picker=themes:Dropdown({Name="Theme",Values=UI.Themes,Default=w.Theme,Themes=true,Callback=function(v) w:SetTheme(v) end})
    w:_paint(function() picker:Set(w.Theme,true) end)
    local colors=menu:AddSection("Colors","Right","palette")
    for _,pair in ipairs({{"Accent Color","Accent"},{"Buttons & Selectables","Select"},{"Text Active","Active"},
        {"Text Inactive","Inactive"},{"Background","Background"},{"Notification Success","Success"},{"Notification Error","Error"}}) do
        local key=pair[2]
        local cp=colors:ColorPicker({Name=pair[1],Default=w.Colors[key],Callback=function(rgb) w:SetColor(key,rgb) end})
        w:_paint(function() cp:Set(w.Colors[key],true) end)
    end
    colors:Toggle({Name="Test",Callback=function(v) w:Notify("TELAVIV_UNIVERSAL",v and "Success" or "Error",v and "Success" or "Error") end})
    return tab,menu
end
function Window:AddConfigs()
    local w=self
    local store=w:InitProfiles()
    local tab=w:AddTab("Configs","config")
    local page=tab:AddPage("Configs")
    local list=page:AddSection("Your configs","Left","config")
    local manage=page:AddSection("Manage","Right","save")
    local name=manage:Input({Name="Config name"})
    local roster=list:List({Name="Search configs",Values={},Callback=function(value) name:Set(value) end})
    local status=manage:Label(store.Status)
    local current=manage:Label("No profile loaded")
    local auto=manage:Label("Startup profile: none")
    function store:RefreshStatus()
        if w.dead then return end
        current:Set((self.Current or "No profile")..(self.Dirty and " * unsaved" or ""))
        auto:Set("Startup: "..(self.Autoload or "none"))
    end
    local function refresh()
        local names={}
        for key in pairs(w.profiles) do names[#names+1]=key end
        table.sort(names) roster:Refresh(names) store:RefreshStatus()
    end
    local function action(mode)
        local key=name.Box.Text:match("^%s*(.-)%s*$")
        local ok,err
        if mode=="Load" then ok,err=store:Load(key)
        elseif mode=="Save" then ok,err=store:Save(key,false)
        elseif mode=="Create" then ok,err=store:Save(key,true)
        elseif mode=="Delete" then ok,err=store:Delete(key)
        elseif mode=="Startup" then ok,err=store:SetAutoload(key)
        else ok,err=store:SetAutoload(nil) end
        refresh()
        status:Set(ok and (mode.." / "..key) or tostring(err))
        w:Notify("Configs",ok and (mode.." / "..key) or tostring(err),ok and "Success" or "Error",4)
    end
    manage:Buttons({{Name="Load",Icon="play",Primary=true,Callback=function() action("Load") end},
        {Name="Save",Icon="save",Callback=function() action("Save") end}})
    manage:Buttons({{Name="Create",Icon="plus",Callback=function() action("Create") end},
        {Name="Delete",Icon="trash",Callback=function()
            local key=name.Box.Text:match("^%s*(.-)%s*$")
            if not w.profiles[key] then w:Notify("Configs","Select a saved profile","Error") return end
            local p=w:_popup(nil,252,84,true)
            label(p,"Delete "..key.."?",10,6,232,31,12,white,true,center)
            for i,str in ipairs({"Cancel","Delete"}) do
                local b=button(p,10+(i-1)*119,42,112,30,function()
                    w:_close() if i==2 then action("Delete") end
                end)
                b.BackgroundTransparency=.56 b.BackgroundColor3=i==2 and w.Colors.Error or hex("33333E")
                label(b,str,0,0,112,30,12,white,true,center)
            end
        end}})
    manage:Button({Name="Load at startup",Icon="play",Callback=function() action("Startup") end})
    manage:Button({Name="Clear startup profile",Icon="close",Callback=function() action("Clear") end})
    local session=page:AddSection("Session","Left","refresh")
    session:Toggle({Name="Autoexec on teleport",Flag="session.autoexec",Default=true})
    session:Toggle({Name="Keep session settings",Flag="session.carry",Default=true})
    session:Label("Server changes keep unsaved settings.")
    session:Label("Only Save changes a named profile.")
    store.SessionStatus=session:Label("Checking executor support...")
    refresh()
    return tab,store
end

-- Embedded transparent PNGs plus compact fallback masks for Studio
iconKeys={crosshair=0,eye=1,globe=2,list=3,settings=4,folder=5,search=6,languages=7,user=8,clock=9,target=10,sliders=11,users=12,keyboard=13,chevron=14,check=15,grid=16,compact=17,sparkles=18,palette=19,window=20,hotbar=21,save=22,play=23,plus=24,trash=25,wifi=26,gauge=27,close=28,refresh=29,exit=30,monitor=31,heart=32,ghost=33,rabbit=34,snow=35,bell=36,sun=37,camera=38,star=39,config=40,ruler=41,bolt=42,flag=43,adduser=44,gear=45,person=46}
nativeSizes={crosshair=16,eye=16,globe=16,list=16,settings=16,folder=16,search=16,languages=16,user=16,clock=12,target=14,sliders=14,users=14,keyboard=12,chevron=12,check=14,grid=16,compact=16,sparkles=14,palette=14,window=14,hotbar=14,save=16,play=16,plus=16,trash=16,refresh=16,exit=16,monitor=14,wifi=12,gauge=12,config=16,ruler=14,bolt=14,flag=16,adduser=16,gear=14,person=14}
artwork.icons={w=240,h=160,
    png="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",
    mask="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"}
artwork.logo={w=512,h=114,
    png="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ZAK3jI3SV0XL2msquwYWAHziZyfzzyrX6SXuz4hcvO7LxTlXGh//lp3WqS+j9H3lbWv/by+0Q5fDUUXwhrZhv2+4bt2Xwu/xPxZXf0n2+oY3ufrtGsNHVt2Yvzf+heukVymXB61EjPJQxpfmL7RUP1KeMfiVXb7ixIMZT5pPhV7wmhbpVB9rgr8vPJjJyKUtVW68lYrzBsAHunCPknvtYdVCpWSvUi79YhUqfwC4+hqvFQZ3Zz/o00iGm0xMmkt5aa/+sreDht/JSvNUlmG/+rhi/TXed+zrDSsmI9/VQae9rN9QIVJyhxAXrb82/KMdhbL+Wu9++JhPstO+3mKkZJf6Y89hX/0l2QvFGiV9O42CpHxoYkrmtFxX/cofACYNyCZVtmWVsyDxkZqULGwp0JcoDFz9ZW8HiRuyr6UwgdxgYjI/LM+vFMoSCnjjRk7BAO+E4Hqg0P0A2EbFTzKebLruuuoPpfz4AV0hgrvKF260shDsB/CQJ/JjFy/sxge4iOCdEFlgHztlIFtV8OOUL5tvHKW3F1YeelDnesCPRKTAzYqYBLBdDX72pf/j7bCPni5s3MgpTHOtEJ+FYFHh3yCA5Hbx5YaWGwtvHP/oRzojpvgmiNUiuR0H34U+gd00+H4Yn8HG+1nPcdxS2H4H9E++Tz8J47UUysYfcjbIbwJYNva7Qh/ALoX8x5euk9320VONsjQAhvjhD7XBM7JYyE8BaARQS6BOBN3AoEi8ocDuL/8fb799fhj44f2c7cUwWwbLf2pB9kPQRUFnbIK0lWNo7gc/YF3McDEFdR4qs1lLEBTshcEhAIeuvXH0uAenArffzvgHpmIeYryMwDwh4gQaRZAE0DUoeQNkqzdRdpfjHQgzG+/lFH88l3qezAB4DoA6AnUgGkTgg+iCoB/E057I9pYbSu/Bbryf9X6MKwT4Xye/FzMGZxXRK0QXIC+bODd/uchpt2rwo/t1icTwKQBzBaglUQ9BlwBdEHQp8VrcyNZiGkph50f36wzPw1IKzgMw4+QzHPb88IKn8sjpdM0RERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERHFUtbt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",
    mask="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gwAFv/8EACEg/wS/AAzf/wQA/wBAIP8EvwABn/8EgAADv/8EnwABv/8EIAAggP8Eh2BgYGBgYGBgYGBgYDAAI/8E3wABSP8E+zgABL//BAAhIP8EvwAM3/8EAP8AQCD/BL8AARDj/wP7MAABbP8E3wwAAb//BCAAIID/EYAAI/8E3wACj/8E3wwAA7//BAAhIP8EvwAM3/8EALYwq9vf39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f05sYABkg/wS/AAJA/wTPJPP/A/s8AAK//wQgACCA/xGAACP/BN8AAgjP/wSfAAO//wQAISD/BL8ADN//BAAbYMPf39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f38t4BAAqDOv/bscAGSD/BL8AA5P/BO//BIMAA7//BCAAIID/EYAAI/8E3wADKPP/BFQAAr//BAAhIP8EvwAM3/8EABpQ/294ACpA/3AQABgg/wS/AAMM3/8HywQAA7//BCAAIID/BOff39/f39/f39/f399wACP/BN8ABGj/BO8cAAG//wQAISD/BL8ADN//BAAal/9vvwAqHPv/bucAGSD/BL8ABDz7/wXzKAAEv/8EIAAggP8EQAAw/wTfAAWv/wS/AAG//wQAIRj/BMcADN//BAAabP9vlwAraOv/bNtEABkg/wS/AAWL/wVoAAW//wQgACCA/wRAADD/BN8ABRDj/wR0v/8EACL7/wP3CAAKCPf/A+cAGgSj+/9suxgAtCD/BL8ABQjX/wOzAAa//wQgACCA/wRAADD/BN8ABkD7/wP74/8EACLf/wRAAApA/wTLAP8AQCD/BL8ABjj7/wHrFAAGv/8EIAAggP8EQAAw/wTfAAeH/wkAIqP/BLcACQS3/wSPAP8AQCD/BL8AB4D/AUwAB7//BCAAIID/BEAAMP8E3wAHBMf/CAAiUP8FgwAIg/8FPAD/AEAg/wS/AAcEcAAIv/8EIAAggP8En4CAgICAgICAgICAgICAcAAh/wTfAAgg8/8HACIEx/8Fz1AQAAIQUM//BbMA/wBBIP8EvwARv/8EIAAggP8T3wAh/wTfAAlc/wcAIyjz/wfn5/8H7xwA/wBBIP8EvwARv/8EIAAggP8T3wAh/wTfAAqj/wYAJDzz/w7zPAD/AEIg/wS/ABG//wQgACCA/xPfACH/BN8ACgzf/wUAJSyv/wyvLAD/AEMg/wS/ABG//wQgACCA/xPfACH/BN8ACzj7/wQAJzCz/wivMAD/AEUEICAgIBgAERggICAgBAAgECAgICAgICAgICAgICAgICAgICAcACEgICAgHAAMGCAgICAAKQgwVHx4VCwIAP8A/wD/AP8Arg=="}
artwork.shadow={w=64,h=64,
    png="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",
    mask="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Iis2Q1BebXuJl6OuuMHIztPX2tze39/g4N/f3tza19POyMG4rqOXiXttXlBDNisiGRMNCQYEAwIBAgQFCAwQFh0mMDtIVWJwfouXoqy1vMLHy8/R09TV1dXV1NPRz8vHwry1rKKXi35wYlVIOzAmHRYQDAgFBAIBAQIDBQcKDhMZISo0P0tYZXF+iZSep661ur7BxMbHyMnJyMfGxMG+urWup56UiX5xZVhLPzQqIRkTDgoHBQMCAQEBAgQGCAwQFRwkLTdCTVllcHuGj5ifpauvs7W3ubq6urq5t7Wzr6uln5iPhntwZVlNQjctJBwVEAwIBgQCAQEBAQIDBQcKDRIXHiYvOEJNWGJtdn+Ij5Wan6Klp6mqqqqqqaelop+alY+If3ZtYlhNQjgvJh4XEg0KBwUDAgEBAQEBAgQFCAsPExkgJy84QktVXmdwd36EiY2RlJaXmJiYmJeWlJGNiYR+d3BnXlVLQjgvJyAZEw8LCAUEAgEBAQABAQECAwQGCAwPFBogJy83P0hQWGBnbXN3e3+Bg4WGhoaGhYOBf3t3c21nYFhQSD83LycgGhQPDAgGBAMCAQEAAgEBAQIDBQcJDBAUGiAmLTQ7Q0pQV1xhZmptb3Fyc3R0c3Jxb21qZmFcV1BKQzs0LSYgGhQQDAkHBQMCAQEBAAMBAQICBAUHCQwQFBkeJCowNjxCSE1RVVhbXV9gYWFhYWBfXVtYVVFNSEI8NjAqJB4ZFBAMCQcFBAICAQEABQEBAgMEBQcJDA8TFxwhJiswNTo+QkVIS01OT1BQUFBPTk1LSEVCPjo1MCsmIRwXEw8MCQcFBAMCAQEABgEBAQIDBAUHCQwPEhUZHSImKi4xNDc6PD0/QEBAQEBAPz08Ojc0MS4qJiIdGRUSDwwJBwUEAwIBAQEABwEBAQIDBAUHCAsNEBMWGR0gIyYoKy0vMDEyMjMzMjIxMC8tKygmIyAdGRYTEA0LCAcFBAMCAQEBAAkBAQECAwQFBggKDA4QExUYGhwfICIjJCUmJicnJiYlJCMiIB8cGhgVExAODAoIBgUEAwIBAQEACwEBAQICAwQFBwgKDA0PERMVFhgZGhscHBwdHRwcHBsaGRgWFRMRDw0MCggHBQQDAgIBAQEADQEBAQICAwQFBgcICQsMDQ8QERITExQUFBUVFBQUExMSERAPDQwLCQgHBgUEAwICAQEBAA8BAQEBAgIDBAUFBgcICQoLDAwNDg4ODg4ODg4ODg0MDAsKCQgHBgUFBAMCAgEBAQEAEgEBAQECAgMEBAUFBgcHCAgJCQkKCgoKCgoJCQkICAcHBgUFBAQDAgIBAQEBABUBAQEBAQICAwMDBAQFBQUGBgYGBgYGBgYGBgYFBQUEBAMDAwICAQEBAQEAGAEBAQEBAgICAgMDAwMEBAQEBAQEBAQEBAQDAwMDAgICAgEBAQEBAA0="}
artwork.themes={w=336,h=48,png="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"}

return UI
