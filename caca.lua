-- TELAVIV_UNIVERSAL • 1.0.1 • client UI library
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
UI.Name, UI.Version = ROOT, "1.0.1"
UI.Themes = {"Default", "Christmas", "New Years", "Easter", "Halloween", "Valentines", "TELAVIV"}
local presets = {
    Default = {"1118B4","161DB5"}, Christmas = {"B5292A","21BB7A"},
    ["New Years"] = {"BD8D10","E4AD27"}, Easter = {"9069C8","956EC8"},
    Halloween = {"DC6000","E16A00"}, Valentines = {"AA1E33","B6243D"},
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
        Inactive = hex(lavender and "A19DB6" or "92919F"),
        Background = hex(lavender and "0A0913" or "030306"),
        Success = hex("008052"), Error = hex("BA171B")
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
local artwork, iconKeys, cached = {}, {}, {}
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
    local path=ROOT.."/"..key..".png"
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
    if not ok or not v then ok,v=pcall(memoryAsset,key,artwork[key]) end
    cached[key]=ok and v or false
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
            o.ImageRectOffset=Vector2.new(k%10*48,math.floor(k/10)*48)
            o.ImageRectSize=Vector2.new(48,48)
        elseif key=="glow" then
            o.ImageRectOffset=Vector2.new(2,194)
            o.ImageRectSize=Vector2.new(124,124)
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
    safe(self.onLanguage,lang)
end
function Window:_close()
    if self.popup then
        local old=self.popup
        self.popup=nil
        self.drag=nil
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
    local p=button(cover,x*s,y*s,w,h,nil,10)
    p.BackgroundColor3=hex("0B0B10") p.BackgroundTransparency=.01
    p.Active=true
    new("UIScale",p,{Scale=s})
    border(p,.89)
    return p
end
function Window:_drag(obj,fn)
    obj.Active=true
    obj.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            local bounds=self.stage.AbsoluteSize
            if self.dead or bounds.X<1 or bounds.Y<1 then self.drag=nil return end
            local start=i.Position
            self.drag={input=i,update=function(pos) fn(pos,start,false) end}
            fn(start,start,true)
        end
    end)
end
function Window:_fit()
    self.drag=nil
    self:_close()
    local area=self.stage.AbsoluteSize
    if area.X<1 or area.Y<1 then return end
    self.scale=math.min(self.Zoom*(self.Compact and .86 or 1),(area.X-8)/760,(area.Y-8)/520)
    self.scale=math.max(.02,self.scale)
    self.scaler.Scale=self.scale
    local w,h=760*self.scale,520*self.scale
    self.px=clamp(self.px or (area.X-w)/2,0,area.X-w)
    self.py=clamp(self.py or (area.Y-h)/2,0,area.Y-h)
    self.frame.Position=off(self.px,self.py)
end
function Window:SetScale(n,compact)
    self.Zoom=clamp(tonumber(n) or 1,.5,2)
    if compact~=nil then self.Compact=compact end
    self.px,self.py=nil,nil
    self:_fit()
end
function Window:SetVisible(v)
    self:_close()
    if self.capture then self.capture:Paint() self.capture=nil end
    self.frame.Visible=v
    self.drag=nil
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
        label(holder,tostring(os.date("*t").year+1),436,9,92,32,15,hex("F2BA34"),true,center)
    elseif theme=="Easter" then
        animate(icon(self,holder,"rabbit",139,6,37,hex("FFF8F3")),"bob",1)
        panel(holder,160,32,4,9,hex("FF9749"),0,2).Rotation=22
    elseif theme=="Halloween" then
        animate(icon(self,holder,"ghost",462,0,47,hex("ECE8E0")),"bob",1)
    elseif theme=="Valentines" then
        for i=1,11 do
            local heart=icon(self,holder,"heart",i%2==0 and 111+i*4 or 710-i*6,7+i*13%36,5+i%5,hex("D63250"))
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
    safe(self.onTheme,name)
end
function Window:SetColor(key,c)
    assert(self.Colors[key] and typeof(c)=="Color3","Invalid color or palette key")
    self.Colors[key]=c
    self:_refresh()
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
            and self.drag.input.UserInputType==i.UserInputType)) then self.drag=nil end
        local k=keyName(i)
        for _,b in ipairs(self.keys) do
            if b.key.Value==k and b.before~=nil then b.ctrl:Set(b.before) b.before=nil end
        end
    end)
    self:_listen(Input.WindowFocusReleased,function()
        self.drag=nil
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
    local name=opts.Theme or "TELAVIV"
    local w=setmetatable({
        User=opts.User or Player.DisplayName, Theme=name,Colors=palette(name),
        Logo=opts.Logo or asset("logo"),Atlas=opts.Atlas or asset("icons"),
        Key=opts.Key or "Insert", Zoom=opts.Scale or 1,Compact=false,Paused=false,Blur=0,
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
    local f=panel(w.stage,0,0,760,520,black,.084,14)
    w.frame=f f.Name="Window" f.Active=true f.ZIndex=4
    w.scaler=new("UIScale",f,{Scale=1})
    border(f,.89)
    local glow=icon(w,f,"glow",-48,-36,382,nil,495)
    glow.ImageTransparency=.85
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
    w:_paint(function(c)
        f.BackgroundColor3=c.Background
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

-- Navigation and manual two-column layout, measured in design pixels.
function Window:AddTab(title,key)
    local t=setmetatable({win=self,name=title,icon=key,pages={},nextX=15},Tab)
    local i=#self.tabs
    self.tabs[i+1]=t
    local b=button(self.nav,1,2+36*i,139,33,function() t:Select() end,8)
    t.button=b
    local edge=border(b,1)
    local mark=panel(b,0,12,3,9,white,.2,2)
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
        b.BackgroundTransparency=on and .862 or hot and .956 or 1
        edge.Color=c.Accent edge.Transparency=on and .76 or 1
        mark.Visible=on
        tint(pic,on and c.Accent:Lerp(white,.28) or c.Inactive)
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
    p.body=scroll(win.frame,156,64,593,446)
    p.body.Visible=false
    p.body.Name=name
    function p:Paint(c)
        local on=self.tab.page==self
        txt.TextColor3=on and c.Active or c.Inactive
        line.Visible=on
    end
    win:_paint(function(c) p:Paint(c) end)
    if not self.page then self.page=p p:Paint(win.Colors) p.body.Visible=win.current==self end
    return p
end
function Page:Select()
    self.tab.page=self
    self.tab:Select()
    for _,p in ipairs(self.tab.pages) do p:Paint(self.win.Colors) end
    if not self.win.Paused then
        self.body.Position=off(156,69)
        self.win:_move(self.body,{Position=off(156,64)})
    end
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
    local f=panel(self.body,0,0,285,40,hex("08080C"),.31,10)
    border(f,.905)
    gradient(f,white,hex("777783"),90)
    local badge=panel(f,15,10,20,20,white,.86,5)
    local img=icon(w,badge,key or "grid",3,3,14)
    local title=label(f,string.upper(name),43,0,234,40,12,white,true)
    w:_text(title,string.upper(name))
    panel(f,4,40,277,1,white,.92)
    w:_paint(function(c)
        badge.BackgroundColor3=c.Accent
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
        if not silent then safe(opt.Callback,self:Get()) end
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
local function binding(w,row,x,opt)
    local c
    local btn=button(row,x,5,64,20,function()
        if w.capture then w.capture:Paint() end
        w.capture=c
        c.text.Text="..."
    end,5)
    border(btn,.89)
    local pic=icon(w,btn,"keyboard",5,4,12)
    local text=label(btn,"",18,0,44,20,10,white,false,center)
    c=control(w,opt,opt.Default or "",function(v)
        text.Text=v~="" and v or "—"
        btn.BackgroundTransparency=v~="" and .29 or .96
        btn.BackgroundColor3=v~="" and w.Colors.Select or white
        tint(pic,v~="" and white or w.Colors.Inactive)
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
    local fill=panel(bar,0,0,0,4)
    round(fill,3)
    local ramp=gradient(fill,white,white)
    local knob=panel(bar,0,-2,8,8,white,0,5)
    local box=panel(row,223,6,42,18,black,.61,5)
    border(box,.91)
    local value=label(box,"",1,0,40,18,10,white,false,center,true)
    local function norm(n)
        if not tonumber(n) or tonumber(n)~=tonumber(n) then return end
        local v=lo+math.floor((tonumber(n)-lo)/step+.5)*step
        return clamp(tonumber(string.format("%.6f",v)),lo,hi)
    end
    local c=control(w,opt,norm(opt.Default or lo) or lo,function(n)
        local pct=(n-lo)/(hi-lo)
        fill.Size=at(pct,0,1,0)
        fill.BackgroundTransparency=0
        ramp.Color=ColorSequence.new(w.Colors.Accent,w.Colors.Accent:Lerp(white,.42))
        knob.Position=at(pct,-4,0,-2)
        value.Text=tostring(n)
    end,norm,temporary)
    value.FocusLost:Connect(function() if not c:Set(value.Text) then c:Paint() end end)
    local hit=button(row,112,3,109,24)
    w:_drag(hit,function(pos)
        local f=clamp((pos.X-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)
        local nextValue=norm(lo+(hi-lo)*f)
        if nextValue~=c.Value then c:Set(nextValue) end
    end)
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
    local hit=hover(button(row,0,0,275,30,function() c:Set(not c.Value) end))
    local rail=panel(hit,237,6.5,30,17,white,0,9)
    local grad=gradient(rail,white,white)
    local dot=panel(rail,2,1.5,14,14,white,0,8)
    local first,previous=true,nil
    c=control(w,opt,opt.Default==true,function(v)
        local a=w.Colors.Accent
        grad.Color=ColorSequence.new(v and a or hex("25252B"),v and a:Lerp(white,.35) or hex("303035"))
        dot.BackgroundColor3=v and white or hex("D4D4DB")
        local dest=off(v and 14 or 2,1.5)
        if first then dot.Position=dest first=false elseif v~=previous then w:_move(dot,{Position=dest},.13) end
        previous=v
    end,function(v) if type(v)=="boolean" then return v end end)
    local x=230
    if opt.Key~=nil then
        x=x-64
        c.Key=binding(w,row,x,{Default=opt.Key,Flag=opt.Flag and opt.Flag..".key"})
        x=x-49
        local mode
        local b=button(row,x,6,44,18,function()
            mode:Set(mode.Value=="Hold" and "Toggle" or "Hold")
        end,5)
        b.BackgroundTransparency=.954 border(b,.91)
        local txt=label(b,"",0,0,44,18,10,white,false,center)
        mode=control(w,{Flag=opt.Flag and opt.Flag..".mode"},opt.Mode=="Hold" and "Hold" or "Toggle",
            function(v) txt.Text=v txt.TextColor3=w.Colors.Inactive end,
            function(v) if v=="Hold" or v=="Toggle" then return v end end)
        c.Mode=mode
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
        icon(w,gear,"settings",3,3,14,hex("9999A5"))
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
        local b=button(row,4+(i-1)*(width+6),3,width,31,function() safe(opt.Callback) end)
        local line=border(b,.93)
        local start=math.max(5,(width-measure(opt.Name)- (opt.Icon and 21 or 0))/2)
        local pic
        if opt.Icon then pic=icon(self.win,b,opt.Icon,start,8,15) start=start+21 end
        local t=label(b,opt.Name,start,0,width-start-2,31,12,white,true)
        self.win:_text(t,opt.Name)
        local hot=false
        local function paint(c)
            local active=opt.Selected and opt.Selected()
            b.BackgroundColor3=(active and c.Accent) or (opt.Primary and c.Select) or white
            b.BackgroundTransparency=active and .74 or opt.Primary and (hot and .02 or .19) or hot and .89 or .95
            line.Color=active and c.Accent:Lerp(white,.3) or white
            line.Transparency=active and .34 or .92
            t.TextColor3=(active or hot or opt.Primary) and c.Active or c.Inactive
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
    local c,b
    local function open()
        local step=themes and 50 or 28
        local width2=math.max(width,themes and 230 or 152)
        local height=math.min(themes and 366 or 240,#values*step+16)
        local p=w:_popup(b,width2,height)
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
            if themes then mini(w,item,v,6,4) x=48 end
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
    icon(w,b,"chevron",width-22,themes and 19 or 5,12,hex("9999AA"))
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

-- Profiles contain only preferences: no file paths supplied by the end user.
function Window:GetConfig()
    local t={theme=self.Theme,colors={},flags={},zoom=self.Zoom,compact=self.Compact,language=self.Language}
    for key,v in pairs(self.Colors) do t.colors[key]=v:ToHex() end
    for key,c in pairs(self.flags) do t.flags[key]=c:Get() end
    return t
end
function Window:ApplyConfig(t)
    assert(type(t)=="table" and type(t.flags)=="table","Invalid profile")
    if presets[t.theme] then self:SetTheme(t.theme) end
    if type(t.colors)=="table" then
        for k,v in pairs(t.colors) do
            if self.Colors[k] and type(v)=="string" and v:match("^%x%x%x%x%x%x$") then self.Colors[k]=hex(v) end
        end
    end
    if type(t.zoom)=="number" then self:SetScale(t.zoom,t.compact==true) end
    if type(t.language)=="string" then self:SetLanguage(t.language) end
    for k,v in pairs(t.flags) do if self.flags[k] then self.flags[k]:Set(v) end end
    self:_refresh()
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
    design:Toggle({Name="Menu Glow",Flag="ui.glow",Callback=function(v) w.outer.Transparency=v and .24 or .99 end})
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
    local path=ROOT.."/profiles.json"
    local disk=w.persist and type(writefile)=="function" and type(readfile)=="function"
    if disk then
        ensureFolder(ROOT)
        local ok,raw=pcall(readfile,path)
        if ok then
            local valid,data=pcall(function() return Http:JSONDecode(raw) end)
            if valid and type(data)=="table" then
                for k,v in pairs(data) do if type(k)=="string" and type(v)=="table" then w.profiles[k]=v end end
            else
                disk=false w:Notify("Configs","Unreadable file. Session only.","Error")
            end
        end
    end
    local tab=w:AddTab("Configs","folder")
    local page=tab:AddPage("Configs")
    local list=page:AddSection("Your configs","Left","folder")
    local manage=page:AddSection("Manage","Right","save")
    local query=list:Input({Name="Search configs",Icon="search"})
    local name=manage:Input({Name="Config name"})
    local row=list:_row("",299)
    local sc=scroll(row,3,0,269,294)
    local function rebuild()
        sc:ClearAllChildren()
        local names={}
        for k in pairs(w.profiles) do
            if string.find(k:lower(),query.Box.Text:lower(),1,true) then names[#names+1]=k end
        end
        table.sort(names)
        for i,k in ipairs(names) do
            local item=hover(button(sc,2,(i-1)*37,260,35,function() name:Set(k) end))
            icon(w,item,"folder",7,10,15,w.Colors.Inactive)
            label(item,k,34,0,218,35,12,w.Colors.Inactive,true)
        end
        if #names==0 then label(sc,"No profiles",10,0,200,30,12,w.Colors.Inactive) end
        sc.CanvasSize=off(0,#names*37)
    end
    query.Box:GetPropertyChangedSignal("Text"):Connect(rebuild)
    local function action(mode)
        local key=name.Box.Text:match("^%s*(.-)%s*$")
        if #key==0 or #key>48 then w:Notify("Configs","Enter a name (1–48).","Error") return end
        local old=w.profiles[key]
        if mode=="Create" and old then w:Notify("Configs","Name in use.","Error") return end
        if mode=="Load" or mode=="Delete" then
            if not old then w:Notify("Configs","Select a profile.","Error") return end
            if mode=="Load" then
                local ok=pcall(function() w:ApplyConfig(old) end)
                w:Notify("Configs",ok and key or "Invalid profile",ok and "Success" or "Error") return
            end
            w.profiles[key]=nil
        else w.profiles[key]=w:GetConfig() end
        if disk then
            local ok=pcall(function() writefile(path,Http:JSONEncode(w.profiles)) end)
            if not ok then
                w.profiles[key]=old w:Notify("Configs","Write failed.","Error") return
            end
        end
        rebuild() w:Notify("Configs",mode.." · "..key,"Success")
    end
    manage:Buttons({{Name="Load",Icon="play",Primary=true,Callback=function() action("Load") end},
        {Name="Save",Icon="save",Callback=function() action("Save") end}})
    manage:Buttons({{Name="Create",Icon="plus",Callback=function() action("Create") end},
        {Name="Delete",Icon="trash",Callback=function()
            local p=w:_popup(nil,252,84,true)
            label(p,"Delete "..name.Box.Text.."?",10,6,232,31,12,white,true,center)
            for i,str in ipairs({"Cancel","Delete"}) do
                local b=button(p,10+(i-1)*119,42,112,30,function()
                    w:_close() if i==2 then action("Delete") end
                end)
                b.BackgroundTransparency=.56 b.BackgroundColor3=i==2 and w.Colors.Error or hex("33333E")
                label(b,str,0,0,112,30,12,white,true,center)
            end
        end}})
    manage:Label(disk and "Local storage  ·  profiles.json" or "Session storage")
    rebuild()
    return tab
end

-- Embedded transparent PNGs plus compact fallback masks for Studio
iconKeys={crosshair=0,eye=1,globe=2,list=3,settings=4,folder=5,search=6,languages=7,user=8,clock=9,target=10,sliders=11,users=12,keyboard=13,chevron=14,check=15,grid=16,compact=17,sparkles=18,palette=19,window=20,hotbar=21,save=22,play=23,plus=24,trash=25,wifi=26,gauge=27,close=28,refresh=29,exit=30,monitor=31,heart=32,ghost=33,rabbit=34,snow=35,bell=36,sun=37,camera=38,star=39}
artwork.icons={w=480,h=320,
    png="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",
    mask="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"}
artwork.logo={w=512,h=114,
    png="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ZAK3jI3SV0XL2msquwYWAHziZyfzzyrX6SXuz4hcvO7LxTlXGh//lp3WqS+j9H3lbWv/by+0Q5fDUUXwhrZhv2+4bt2Xwu/xPxZXf0n2+oY3ufrtGsNHVt2Yvzf+heukVymXB61EjPJQxpfmL7RUP1KeMfiVXb7ixIMZT5pPhV7wmhbpVB9rgr8vPJjJyKUtVW68lYrzBsAHunCPknvtYdVCpWSvUi79YhUqfwC4+hqvFQZ3Zz/o00iGm0xMmkt5aa/+sreDht/JSvNUlmG/+rhi/TXed+zrDSsmI9/VQae9rN9QIVJyhxAXrb82/KMdhbL+Wu9++JhPstO+3mKkZJf6Y89hX/0l2QvFGiV9O42CpHxoYkrmtFxX/cofACYNyCZVtmWVsyDxkZqULGwp0JcoDFz9ZW8HiRuyr6UwgdxgYjI/LM+vFMoSCnjjRk7BAO+E4Hqg0P0A2EbFTzKebLruuuoPpfz4AV0hgrvKF260shDsB/CQJ/JjFy/sxge4iOCdEFlgHztlIFtV8OOUL5tvHKW3F1YeelDnesCPRKTAzYqYBLBdDX72pf/j7bCPni5s3MgpTHOtEJ+FYFHh3yCA5Hbx5YaWGwtvHP/oRzojpvgmiNUiuR0H34U+gd00+H4Yn8HG+1nPcdxS2H4H9E++Tz8J47UUysYfcjbIbwJYNva7Qh/ALoX8x5euk9320VONsjQAhvjhD7XBM7JYyE8BaARQS6BOBN3AoEi8ocDuL/8fb799fhj44f2c7cUwWwbLf2pB9kPQRUFnbIK0lWNo7gc/YF3McDEFdR4qs1lLEBTshcEhAIeuvXH0uAenArffzvgHpmIeYryMwDwh4gQaRZAE0DUoeQNkqzdRdpfjHQgzG+/lFH88l3qezAB4DoA6AnUgGkTgg+iCoB/E057I9pYbSu/Bbryf9X6MKwT4Xye/FzMGZxXRK0QXIC+bODd/uchpt2rwo/t1icTwKQBzBaglUQ9BlwBdEHQp8VrcyNZiGkph50f36wzPw1IKzgMw4+QzHPb88IKn8sjpdM0RERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERHFUtbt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",
    mask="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gwAFv/8EACEg/wS/AAzf/wQA/wBAIP8EvwABn/8EgAADv/8EnwABv/8EIAAggP8Eh2BgYGBgYGBgYGBgYDAAI/8E3wABSP8E+zgABL//BAAhIP8EvwAM3/8EAP8AQCD/BL8AARDj/wP7MAABbP8E3wwAAb//BCAAIID/EYAAI/8E3wACj/8E3wwAA7//BAAhIP8EvwAM3/8EALYwq9vf39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f05sYABkg/wS/AAJA/wTPJPP/A/s8AAK//wQgACCA/xGAACP/BN8AAgjP/wSfAAO//wQAISD/BL8ADN//BAAbYMPf39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f38t4BAAqDOv/bscAGSD/BL8AA5P/BO//BIMAA7//BCAAIID/EYAAI/8E3wADKPP/BFQAAr//BAAhIP8EvwAM3/8EABpQ/294ACpA/3AQABgg/wS/AAMM3/8HywQAA7//BCAAIID/BOff39/f39/f39/f399wACP/BN8ABGj/BO8cAAG//wQAISD/BL8ADN//BAAal/9vvwAqHPv/bucAGSD/BL8ABDz7/wXzKAAEv/8EIAAggP8EQAAw/wTfAAWv/wS/AAG//wQAIRj/BMcADN//BAAabP9vlwAraOv/bNtEABkg/wS/AAWL/wVoAAW//wQgACCA/wRAADD/BN8ABRDj/wR0v/8EACL7/wP3CAAKCPf/A+cAGgSj+/9suxgAtCD/BL8ABQjX/wOzAAa//wQgACCA/wRAADD/BN8ABkD7/wP74/8EACLf/wRAAApA/wTLAP8AQCD/BL8ABjj7/wHrFAAGv/8EIAAggP8EQAAw/wTfAAeH/wkAIqP/BLcACQS3/wSPAP8AQCD/BL8AB4D/AUwAB7//BCAAIID/BEAAMP8E3wAHBMf/CAAiUP8FgwAIg/8FPAD/AEAg/wS/AAcEcAAIv/8EIAAggP8En4CAgICAgICAgICAgICAcAAh/wTfAAgg8/8HACIEx/8Fz1AQAAIQUM//BbMA/wBBIP8EvwARv/8EIAAggP8T3wAh/wTfAAlc/wcAIyjz/wfn5/8H7xwA/wBBIP8EvwARv/8EIAAggP8T3wAh/wTfAAqj/wYAJDzz/w7zPAD/AEIg/wS/ABG//wQgACCA/xPfACH/BN8ACgzf/wUAJSyv/wyvLAD/AEMg/wS/ABG//wQgACCA/xPfACH/BN8ACzj7/wQAJzCz/wivMAD/AEUEICAgIBgAERggICAgBAAgECAgICAgICAgICAgICAgICAgICAcACEgICAgHAAMGCAgICAAKQgwVHx4VCwIAP8A/wD/AP8Arg=="}

return UI
