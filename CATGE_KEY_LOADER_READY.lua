-- CATGE V20.18.1 KEY LOADER V1.1 — visible startup UI / clear failure states
-- Separate from the game's source; only the Luraph-protected MAIN is stored in
-- private Cloudflare Workers KV. This loader never invents server trade data.
-- REQUIRED: set your deployed Cloudflare Worker URL below.
local WORKER_URL = "https://catge-key-hub.leducho1900.workers.dev"

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
if not game:IsLoaded() then game.Loaded:Wait() end
local player = Players.LocalPlayer
if not player then return warn("[CATGE KEY] LocalPlayer not found") end
local pg = player:WaitForChild("PlayerGui", 15)
if not pg then return warn("[CATGE KEY] PlayerGui not found") end

local env = _G
if type(getgenv)=="function" then
    local ok, value = pcall(getgenv)
    if ok and type(value)=="table" then env=value end
end
if type(env.CATGE_KEY_GATE_CLOSE)=="function" then pcall(env.CATGE_KEY_GATE_CLOSE) end
local previous=pg:FindFirstChild("CATGE_KeyGate_V1")
if previous then previous:Destroy() end
local alive,busy=true,false
local connections={}
local gui
local KEY_FILE="CATGE_LICENSE_KEY_CACHE_V1.txt"
local DEVICE_FILE="CATGE_LICENSE_DEVICE_ID_V1.txt"
local canStore=(type(isfile)=="function" and type(readfile)=="function" and type(writefile)=="function")

local function readLocal(path)
    if not canStore then return nil end
    local exists=false
    pcall(function() exists=isfile(path) end)
    if not exists then return nil end
    local ok,result=pcall(readfile,path)
    if ok and type(result)=="string" then return result end
    return nil
end
local function saveLocal(path,contents)
    if not canStore then return false end
    local ok=pcall(writefile,path,contents)
    return ok
end
local function clearKey()
    if type(delfile)=="function" then pcall(delfile,KEY_FILE)
    elseif type(writefile)=="function" then pcall(writefile,KEY_FILE,"") end
end
local function getCachedKey()
    local s=readLocal(KEY_FILE)
    if type(s)~="string" then return nil end
    s=s:upper():gsub("%s+","")
    if not s:match("^CATGE%-") or #s<25 or #s>100 then return nil end
    return s
end
local function deviceId()
    -- Optional client environment HWID. This is not a trustworthy attestation
    -- of physical hardware; the Worker only persists a keyed hash of this ID.
    local providers={
        type(gethwid)=="function" and gethwid or false,
        type(syn)=="table" and type(syn.gethwid)=="function" and syn.gethwid or false,
    }
    for _,fn in ipairs(providers) do
        if type(fn)=="function" then
            local ok,v=pcall(fn)
            if ok and type(v)=="string" and #v>=8 and #v<=240 then return "hw:"..v end
        end
    end
    local ok,id=pcall(function()return game:GetService("RbxAnalyticsService"):GetClientId()end)
    if ok and type(id)=="string" and #id>=8 and #id<=240 then return "rb:"..id end
    local saved=readLocal(DEVICE_FILE)
    if type(saved)=="string" and saved:match("^catge%-install%-[%w%-]+$") and #saved>=24 and #saved<=120 then return saved end
    if canStore then
        local generated="catge-install-"..HttpService:GenerateGUID(false)
        if saveLocal(DEVICE_FILE,generated) then return generated end
    end
    return nil
end
local function requestFunction()
    if type(syn)=="table" and type(syn.request)=="function" then return syn.request end
    if type(http)=="table" and type(http.request)=="function" then return http.request end
    if type(http_request)=="function" then return http_request end
    if type(request)=="function" then return request end
    return nil
end
local function post(path,data)
    local fn=requestFunction()
    if type(fn)~="function" then return nil,"HTTPS_REQUEST_UNAVAILABLE" end
    local ok,r=pcall(fn,{
        Url=WORKER_URL..path,Method="POST",
        Headers={["Content-Type"]="application/json",["Accept"]="application/json, text/plain"},
        Body=HttpService:JSONEncode(data)
    })
    if not ok or type(r)~="table" then return nil,"HTTP_NETWORK_ERROR" end
    return r
end
local function json(r)
    if not r or type(r.Body)~="string" then return nil end
    local ok,v=pcall(function()return HttpService:JSONDecode(r.Body)end)
    if ok and type(v)=="table" then return v end
    return nil
end
local function responseStatus(r)
    return tonumber(r and (r.StatusCode or r.Status or r.status_code)) or 0
end
local function close()
    alive=false
    for _,c in ipairs(connections) do pcall(function()c:Disconnect()end) end
    if gui then pcall(function()gui:Destroy()end)end
    if env.CATGE_KEY_GATE_CLOSE==close then env.CATGE_KEY_GATE_CLOSE=nil end
end
env.CATGE_KEY_GATE_CLOSE=close
local function connect(signal,fn)
    local c=signal:Connect(fn)
    table.insert(connections,c)
    return c
end

local function create(class,parent,p)
    local o=Instance.new(class)
    for k,v in pairs(p or {}) do o[k]=v end
    o.Parent=parent
    return o
end
local function corner(node,r)
    create("UICorner",node,{CornerRadius=UDim.new(0,r or 10)})
end
local function text(parent,value,y,height,size,color)
    return create("TextLabel",parent,{
        BackgroundTransparency=1,BorderSizePixel=0,
        Text=tostring(value),TextColor3=color or Color3.fromRGB(240,246,255),
        Font=Enum.Font.GothamBold,TextScaled=false,TextWrapped=true,TextSize=size or 16,
        Position=UDim2.new(0,18,0,y),Size=UDim2.new(1,-36,0,height),
        TextXAlignment=Enum.TextXAlignment.Center,ZIndex=52,
    })
end
local function button(parent,label,y,bg)
    local b=create("TextButton",parent,{
        Text=label,Font=Enum.Font.GothamBold,TextSize=17,TextColor3=Color3.new(1,1,1),
        AutoButtonColor=true,BackgroundColor3=bg,
        BorderSizePixel=0,Position=UDim2.new(0,29,0,y),Size=UDim2.new(1,-58,0,49),ZIndex=52,
    })
    corner(b,9)
    return b
end

gui=create("ScreenGui",pg,{
    Name="CATGE_KeyGate_V1",ResetOnSpawn=false,IgnoreGuiInset=true,
    DisplayOrder=999990,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,Enabled=true,
})
local shade=create("Frame",gui,{
    Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(10,12,16),
    BackgroundTransparency=0.38,BorderSizePixel=0,Active=true,ZIndex=40,
})
local panel=create("Frame",shade,{
    Size=UDim2.fromOffset(474,296),Position=UDim2.fromScale(.5,.5),
    AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=Color3.fromRGB(52,54,64),
    BorderSizePixel=0,Active=true,ZIndex=50,
})
corner(panel,12)
create("UIStroke",panel,{Color=Color3.fromRGB(20,20,26),Thickness=4,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
local header=create("Frame",panel,{
    Size=UDim2.new(1,0,0,66),BackgroundColor3=Color3.fromRGB(150,245,70),
    BorderSizePixel=0,ZIndex=51,
})
corner(header,12)
create("UIGradient",header,{
    Rotation=90,Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(150,245,70)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(70,200,35))
    })
})
local headerTexture=create("ImageLabel",header,{
    Image="rbxassetid://6372755229",ScaleType=Enum.ScaleType.Tile,
    TileSize=UDim2.fromOffset(30,30),ImageTransparency=0.80,
    Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=51,
})
corner(headerTexture,12)
local headText=text(header,"CATGE  |  KEY ACCESS",16,32,23,Color3.fromRGB(255,255,255))
headText.Font=Enum.Font.FredokaOne
create("UIStroke",headText,{Color=Color3.fromRGB(20,20,26),Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual})
local msg=text(panel,"ENTER ACCESS KEY",79,25,16,Color3.fromRGB(239,242,246))
msg.Font=Enum.Font.FredokaOne
local input=create("TextBox",panel,{
    Name="KeyInput",Text="",PlaceholderText="CATGE-XXXXXX-XXXXXX-XXXXXX-XXXXXX",
    ClearTextOnFocus=false,TextSize=15,Font=Enum.Font.GothamBold,
    TextColor3=Color3.fromRGB(248,248,248),PlaceholderColor3=Color3.fromRGB(149,157,164),
    TextXAlignment=Enum.TextXAlignment.Center,
    Position=UDim2.new(0,25,0,116),Size=UDim2.new(1,-50,0,46),
    BackgroundColor3=Color3.fromRGB(28,31,38),BorderSizePixel=0,ZIndex=52,
})
corner(input,9)
create("UIStroke",input,{Color=Color3.fromRGB(87,98,106),Thickness=2})
local status=text(panel,"NHẬP KEY ĐỂ TIẾP TỤC",172,25,12,Color3.fromRGB(196,213,197))
status.Font=Enum.Font.GothamMedium
local submit=button(panel,"UNLOCK SCRIPT",211,Color3.fromRGB(68,179,52))
submit.Font=Enum.Font.FredokaOne
submit.TextSize=20
submit.TextColor3=Color3.new(1,1,1)
create("UIStroke",submit,{Color=Color3.fromRGB(25,44,22),Thickness=2})
create("UIGradient",submit,{Rotation=90,Color=ColorSequence.new({
    ColorSequenceKeypoint.new(0,Color3.fromRGB(117,215,66)),
    ColorSequenceKeypoint.new(1,Color3.fromRGB(54,154,38)),
})})
local scale=create("UIScale",panel,{Scale=1})
local function scalePanel()
    if not alive then return end
    local camera=workspace.CurrentCamera
    if camera then
        scale.Scale=math.clamp(math.min(camera.ViewportSize.X/520,camera.ViewportSize.Y/350),0.47,1)
    end
end
scalePanel()
connect(workspace:GetPropertyChangedSignal("CurrentCamera"),scalePanel)
local camera=workspace.CurrentCamera
if camera then connect(camera:GetPropertyChangedSignal("ViewportSize"),scalePanel)end
local good=Color3.fromRGB(140,245,126)
local bad=Color3.fromRGB(255,139,145)
local warm=Color3.fromRGB(255,213,126)
local codeMessages={
    INVALID_KEY="KEY KHÔNG ĐÚNG HOẶC ĐÃ BỊ XÓA",BLOCKED="KEY ĐÃ BỊ KHÓA",
    EXPIRED="KEY ĐÃ HẾT HẠN",LOCKED_OTHER_DEVICE="KEY ĐÃ GẮN MÁY KHÁC",
    REENTER_KEY="ADMIN RESET THIẾT BỊ: NHẬP KEY LẠI",NO_DEVICE_ID="KHÔNG LẤY ĐƯỢC MÃ THIẾT BỊ",
    SCRIPT_NOT_READY="ADMIN CHƯA TẢI SCRIPT HOẶC KV CHƯA ĐỒNG BỘ",
    TICKET_INVALID="PHIÊN XÁC MINH HẾT HẠN",SCRIPT_VERSION_CHANGED="ADMIN VỪA CẬP NHẬT: CHẠY LẠI",
    RATE_LIMIT="THỬ QUÁ NHIỀU LẦN",SERVER_ERROR="LỖI CLOUDFLARE",
}
local function display(msg,color)
    if not alive then return end
    gui.Enabled=true
    status.Text=tostring(msg or "NHẬP KEY")
    status.TextColor3=color or warm
end
local function setBusy(flag)
    busy=flag
    submit.Active=not flag
    submit.BackgroundColor3=flag and Color3.fromRGB(90,104,115) or Color3.fromRGB(68,179,52)
end
local function handleAutoFailure(key,code,other)
    -- Server-declared revocation requires a new key or manual re-entry.
    if code=="REENTER_KEY" or code=="INVALID_KEY" or code=="BLOCKED"
      or code=="EXPIRED" or code=="LOCKED_OTHER_DEVICE" then
        clearKey()
        input.Text=""
        display(codeMessages[code] or "NHẬP KEY LẠI",bad)
    else
        -- Keep previous key on transient HTTP errors; do NOT grant offline access.
        input.Text=key
        display(codeMessages[code] or other or "MẤT KẾT NỐI - THỬ LẠI",bad)
    end
end
local function applyKey(key,automatic)
    if not alive or busy then return end
    key=tostring(key or ""):upper():gsub("%s+","")
    if WORKER_URL:find("REPLACE_WITH_YOUR_WORKER",1,true) then
        display("CHƯA CÀI WORKER URL",bad);return
    end
    if not key:match("^CATGE%-") or #key<25 or #key>100 then
        if automatic then clearKey() end
        display("KEY SAI ĐỊNH DẠNG",bad);return
    end
    local device=deviceId()
    if not device then display("MÃ THIẾT BỊ KHÔNG ỔN ĐỊNH; CẦN READFILE/WRITEFILE",bad);return end
    if type(requestFunction())~="function" then display("MÔI TRƯỜNG KHÔNG HỖ TRỢ HTTPS POST",bad);return end
    setBusy(true)
    gui.Enabled=true
    status.Text=automatic and "ĐANG KHÔI PHỤC KEY..." or "ĐANG XÁC MINH KEY..."
    status.TextColor3=warm
    task.spawn(function()
        local response,err=post("/api/validate",{
            key=key,device=device,robloxUserId=tostring(player.UserId),auto=automatic==true
        })
        if not alive then return end
        if not response then
            setBusy(false)
            if automatic then handleAutoFailure(key,nil,err) else display(err or "LỖI MẠNG",bad) end
            return
        end
        local data=json(response)
        if not data or data.ok~=true then
            setBusy(false)
            local reason=(data and (codeMessages[data.code] or data.error or data.message))
                or ("HTTP "..tostring(responseStatus(response)).." KHÔNG TRẢ JSON")
            if automatic then handleAutoFailure(key,data and data.code,reason)
            else display(reason,bad) end
            return
        end
        local meta=data.script
        if type(meta)~="table" or type(meta.version)~="string"
          or type(meta.parts)~="number" or meta.parts<1 or meta.parts>40
          or type(meta.size)~="number" or type(data.ticket)~="string" then
            setBusy(false);display("PHẢN HỒI SERVER THIẾU DỮ LIỆU",bad);return
        end
        local content={}
        local total=0
        for i=0,meta.parts-1 do
            if not alive then return end
            status.Text=string.format("ĐANG TẢI SCRIPT: %d / %d",i+1,meta.parts)
            local got=false
            for attempt=1,3 do
                local partResponse=post("/api/script",{
                    ticket=data.ticket,device=device,version=meta.version,part=i
                })
                local n=partResponse and type(partResponse.Body)=="string" and #partResponse.Body or 0
                if responseStatus(partResponse)==200 and n>0 then
                    content[i+1]=partResponse.Body
                    total+=n;got=true;break
                end
                local partError=json(partResponse)
                if partError and (partError.code=="TICKET_INVALID" or partError.code=="SCRIPT_VERSION_CHANGED") then
                    setBusy(false);display(codeMessages[partError.code],bad);return
                end
                if attempt<3 then task.wait(.25*attempt) end
            end
            if not got then
                setBusy(false);display("KHÔNG TẢI ĐƯỢC PART "..tostring(i+1).." / "..tostring(meta.parts),bad);return
            end
        end
        if total~=meta.size then
            setBusy(false);display("KÍCH THƯỚC SCRIPT SAI: "..total.." / "..meta.size,bad);return
        end
        local source=table.concat(content)
        content=nil
        if type(loadstring)~="function" then
            setBusy(false);display("LOADSTRING KHÔNG CÓ TRONG MÔI TRƯỜNG",bad);return
        end
        local chunk,compileErr=loadstring(source,"@CATGE_MAIN_PROTECTED")
        source=nil
        if type(chunk)~="function" then
            setBusy(false);display("LỖI BIÊN DỊCH LURAPH - XEM OUTPUT",bad)
            warn("[CATGE KEY] COMPILE FAILED:",compileErr);return
        end
        -- Key is persisted only after online approval + all private parts +
        -- size/compilation checks. Each later game launch still validates online.
        if not saveLocal(KEY_FILE,key) then
            warn("[CATGE KEY] Cannot store key locally. Next session will require re-entry.")
        end
        status.Text="KEY HỢP LỆ - ĐANG CHẠY CATGE"
        status.TextColor3=good
        close()
        task.spawn(function()
            local ok,executeErr=pcall(chunk)
            if not ok then warn("[CATGE KEY] MAIN EXECUTION FAILED:",executeErr) end
        end)
    end)
end
connect(submit.Activated,function()applyKey(input.Text,false)end)
connect(input.FocusLost,function(enter)if enter then applyKey(input.Text,false)end end)
local cached=getCachedKey()
if cached then
    input.Text=cached
    display("ĐANG XÁC MINH KEY ĐÃ LƯU...",warm)
    task.defer(function()if alive then applyKey(cached,true)end end)
else
    display(canStore and "NHẬP KEY ĐỂ MỞ KHÓA" or "KHÔNG THỂ TỰ LƯU KEY TRÊN MÁY NÀY",warm)
end
print("[CATGE KEY V1.1] GUI initialized, Worker: "..WORKER_URL)
