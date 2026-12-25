-- LuaJIT smoke test with the GAMMA 0.9.5.1 CUSTOM packages. Run from
-- project root, passing the GAMMA directory that contains mods/.
-- Uses local scripts in memory. All objects, config writes, time and UI
-- controls in this process are fake. No third-party source is packaged.
local root = assert(arg[1], "pass the GAMMA directory") .. "/mods/"
local function read(path)
    local f = assert(io.open(path, "rb"))
    local src = f:read("*a"):gsub("\r","")
    f:close()
    return src
end
local function upstream(mod, name)
    return read(root .. mod .. "/gamedata/" .. name)
end
local function noop() end
local function execute(src, env, name)
    local fn = assert(loadstring(src, name))
    setfenv(fn, env)()
end
local function method(src, name)
    local start = "function " .. name:gsub("%.", "%%.") .. "%b()"
    return assert(src:match(start .. ".-\nend\n"), "method missing " .. name)
end
local E={assert=assert,error=error,ipairs=ipairs,pairs=pairs,math=math,table=table,type=type,
    unpack=unpack,tostring=tostring,tonumber=tonumber,string=string,pcall=pcall,select=select,
    rawget=rawget,print=print,DIK_keys={},sound_object=noop,GetARGB=function(...) return {...} end,
    GetFontLetterica16Russian=noop,device=function() return {time_delta=16} end,
    CreateTimeEvent=noop,RemoveTimeEvent=noop,time_continual=function() return 100 end,
    empty_table=function(t) for k in pairs(t) do t[k]=nil end end,
    is_empty=function(t) return next(t)==nil end,
    size_table=function(t) local i=0 for _ in pairs(t) do i=i+1 end return i end,
    clamp=function(v,a,b) return math.max(a,math.min(b,v)) end,
    str_explode=function(s) local t={} for v in s:gmatch("[^,]+") do t[#t+1]=v end return t end,
    rax_dynamic_custom_functor={add_functor=noop},rax_persistent_highlight={register=noop},
    rax_icon_layers={register=noop},ui_inventory={UIInventory={}}}
E._G=E
E.next=next
E.is_not_empty=function(t) return next(t)~=nil end
E.get_time=function() return 100 end
E.DIK_keys={MOUSE_1=1,MOUSE_2=2,DIK_K=3,DIK_J=4,DIK_F=5,DIK_LCONTROL=8,DIK_LSHIFT=9}
E.ui_events={WINDOW_KEY_PRESSED=1,WINDOW_KEY_RELEASED=2}
local hovered, active_bag, mouse_y
E.GetCursorPosition=function() return {x=60,y=mouse_y or 0} end
local tick = 0
E.time_global=function() return tick end
local function module(name)
    local m=setmetatable({},{__index=E})
    E[name]=m
    return m
end
local function addon(name)
    local m=module(name)
    execute(read("gamedata/scripts/"..name..".script"),m,name)
    return m
end
local messages, callbacks={},{}
function E.printf(fmt,...) messages[#messages+1]=fmt:format(...) end
function E.RegisterScriptCallback(name,fn)
    if type(fn)=="function" then assert(not callbacks[name]); callbacks[name]=fn end
end
function E.spairs(t,cmp)
    local idx={}
    for i in pairs(t) do idx[#idx+1]=i end
    table.sort(idx,function(a,b) return cmp(t,a,b) end)
    local i=0
    return function() i=i+1 local k=idx[i] if k then return k,t[k] end end
end

local ini,section={}
for s in upstream("110- SortingPlus - RavenAscendant","configs/sortingplus.ltx"):gmatch("[^\n]+") do
    local h=s:match("^%[(.-)%]")
    if h then section=h ini[h]={} end
    local k,v=s:match("^%s*([%w_]+)%s*=%s*([^;%s]+)")
    if k and section then table.insert(ini[section],{k,v}) end
end
E.ini_file=function() return {line_count=function(self,k) return #ini[k] end,
    r_line_ex=function(self,k,i) return true,unpack(ini[k][i+1]) end} end
local config={}
local function options(node,path)
    path=(path or "")..node.id
    if node.def~=nil then config[path]=node.def end
    for _,sub in ipairs(node.gr or {}) do options(sub,path.."/") end
end
E.ui_mcm={get=function(k) assert(config[k]~=nil,"bad setting "..k); return config[k] end,
          set=function() error("foreign settings write") end}

local W={}
W.__index=W
local function window(w,h) return setmetatable({w=w or 40,h=h or 40,shown=true,x=0,y=0,pos=0},W) end
E.vector2=function() return {set=function(_,x,y) return {x=x,y=y} end} end
function W:SetWndPos(p)
    if self.fault then self.fault=false; error("injected move failure") end
    self.x,self.y=p.x,p.y
end
function W:GetWndPos() return {x=self.x,y=self.y} end
function W:GetWidth() return self.w end
function W:GetHeight() return self.h end
function W:SetWndSize(p) self.w,self.h=p.x,p.y end
function W:IsShown() return self.shown end
function W:IsCursorOverWindow() return self==hovered end
function W:Show(v) self.shown=v end
function W:TextControl() return self end
function W:SetText(t) self.text=t end
function W:SetTextureColor(c) self.rgb=c end
W.SetTextColor,W.SetFont,W.SetVTextAlignment,W.SetAutoDelete=noop,noop,noop,noop
function W:Clear() self.content=nil end
function W:AddWindow(w) assert(not self.content); self.content=w end
function W:GetMinScrollPos() return 0 end
function W:GetMaxScrollPos() return self.content and self.content.h or 0 end
function W:GetCurrentScrollPos() return self.pos end
function W:SetScrollPos(p) self.pos=p end
E.CScriptXmlInit=function() return {
    ParseFile=function(self,path) self.path=path end,
    InitStatic=function(self,k,parent)
        if self.path~="ui_inventory_antifreeze.xml" then
            assert(read("gamedata/configs/ui/"..self.path):find("<"..k.." "))
        end
        return window()
    end} end
local ratio=0.75
E.utils_xml={screen_ratio=function() return ratio end,
    sync_element=function(a,b) a.x,a.y,a.w,a.h=b.x,b.y,b.w,b.h end}
local objs,carried={},{}
local kinds={rifle="w_rifle",tool="i_tool",bandage="i_medical",medkit="i_medical",part="i_part",
    quest="i_quest",note="i_letter",ammo="w_ammo",powder="w_ammo",mag="w_ammo",unknown="custom"}
function E.SYS_GetParam(_,sec,k,def)
    if k=="kind" then return kinds[sec] or def end
    if k=="is_mag" then return sec=="mag" end
    if k=="is_component" then return sec=="powder" end
    if k=="inv_grid_width" then return sec=="rifle" and 10 or 1 end
    if k=="inv_grid_height" then return sec=="rifle" and 4 or 1 end
    if k=="inv_grid_scale" then return sec=="rifle" and 2 or 1 end
    if k=="inv_grid_x" or k=="inv_grid_y" then return 0 end
    return def
end
E.magazine_binder={is_magazine=function(sec) return sec=="mag" end,
    is_carried_mag=function(id) return carried[id] end}
E.level={object_by_id=function(id) return objs[id] end}
E.IsAmmo=function(o) return o:section()=="ammo" end
local function obj(id,sec,kg)
    objs[id]={id=function() return id end,section=function() return sec end,clsid=noop,name=noop,
        condition=function() return 1 end,weight=function() return kg or 0.25 end,
        ammo_get_count=function() return 30 end}
    return objs[id]
end

local U=module("utils_ui")
local C={Print=noop, On_Select=noop, Update=function() return "base" end, GetSortMethod=noop}
local Cell={Print=noop,GetXML=noop,Add_Icon=noop,Add_Shadow=noop,Add_Layers=noop,
    Update=function() return true end,UseMeatSortingLogic=function() return false end,Highlight=noop}
U.UICellContainer,U.UICellItem=C,Cell
setmetatable(Cell,{__call=function(_,cc,st,i)
    return setmetatable({cell=window(),hl=window(),container=cc,indx=i,showcase=0,grid_size=41,
        grid_line=2,flags={}},{__index=Cell})
end})
local raw=upstream("Obriens_GAMMA_Overhaul_v1.6.2_FOMOD","scripts/utils_ui.script")
U.UICellProperties={}
execute(method(raw,"UICellProperties:OnListItemDbClicked"),U,"properties click")
local inv=upstream("G.A.M.M.A. Accurate Defense Values","scripts/ui_inventory.script")
local UI=E.ui_inventory.UIInventory
local I=module("test_interface")
I.UIInventory=UI
I.CUIScriptWnd={OnKeyboard=function() return false end}
I.dik_to_bind=function() return 1 end
I.key_bindings={}
I.K_M1,I.K_M2,I.E_PRESS,I.E_RELEASE=1,2,1,2
I.K_CTRL,I.K_SHFT=8,9
I._GUIs={}
I.update_gui=noop
execute(method(inv,"func_index"),I,"sort index")
execute(method(inv,"UIInventory:InitProperties"),I,"properties")
execute(method(inv,"UIInventory:OnKeyboard"),I,"keyboard")
local forwarded=0
function C:OnKeyboard() forwarded=forwarded+1 end
function C:IsCursorOverWindow() return self==active_bag end
for key,methods in pairs({
    UICellContainer={"AddItem","AddItemInCell","GetID","GetCell_ID","GetCell_SEC","Callback","AddIndex",
        "RemoveIndex","RemoveItem_byID","Reset","IsFreeRoom","TakeRoom","Grow","Scroll_SetPos",
        "Scroll_GetHeight","Scroll_Reinit","IsShown","IsCellVisible"},
    UICellItem={"AddChild","HasChild","PopChild","ResetToChild","Reset","Show","IsShown"}}) do
    for _,name in ipairs(methods) do execute(method(raw,key..":"..name),U,name) end
end
execute(raw:match("local function is_row_used%b().-\nend\n")..method(raw,"UICellContainer:FreeRoom"),U,"FreeRoom")
function Cell:FindChildIdByBestCondition() return next(self.childs) end
function C:FindSimilar(o,sec) if self.stack then return self:GetCell_SEC(sec) end end
local hd="HD_Inventory_Icons_Framework"
local icon=module("icon")
icon.icon_override={section_exist=function() return false end}
icon.sync_element=E.utils_xml.sync_element
execute(method(upstream(hd,"scripts/aaa_rax_icon_override_mcm.script"),"utils_ui.UICellItem:Set"),icon,"HD")
local sp=module("zzz_rax_sortingplus_mcm")
local src=upstream(hd,"scripts/zzz_rax_sortingplus_mcm.script")
-- Apply the three engine unlocalizers shipped with #464.
local reducer="464- Inventory Open Lag Reducer - sea-ex"
for name in upstream(reducer,"configs/unlocalizers/unlocalizers.ltx"):gmatch("\n([%w_]+)") do
    src=src:gsub("local "..name.." = ",name.." = ")
end
execute(src,sp,"SortingPlus")
options(sp.on_mcm_load())
execute(upstream("Kos' GRIP v1.6 (GAMMA Remastered Icon Pack)","scripts/seax_sortingplus_opt_sort_by_kind.script"),
    module("seax_sortingplus_opt_sort_by_kind"),"GRIP")
execute(upstream(reducer,"scripts/zzz_ray_sortingplus_mcm.script"),module("lag"),"Lag reducer")
local af=module("antifreeze")
execute(upstream("468- Inventory Antifreeze - Demonized","scripts/demonized_utils_ui_uicellcontainer_optimize_mcm.script"),af,"Antifreeze")
options(af.on_mcm_load())
af.patch()
for s in upstream("G.A.M.M.A. MCM values - Rename to keep your personal changes","configs/axr_options.ltx"):gmatch("[^\n]+") do
    local k,v=s:match("^%s*([%w_/]+)%s*=%s*(%S+)")
    if k and config[k]~=nil then
        if v=="false" then config[k]=false elseif v=="true" then config[k]=true else config[k]=tonumber(v) end
    end
end
sp.loadsettings()
addon("inventory_sections_layout")
addon("inventory_sections_rules")
addon("inventory_sections_controls")
options(addon("inventory_sections_mcm").on_mcm_load())
local addon_main=addon("inventory_sections")
addon_main.on_game_start()
addon_main.on_game_start()
local gui={mode="inventory",CC={},IsShown=function() return true end,Show=noop,UpdateItems=noop}
setmetatable(gui,{__index=UI})
gui.properties={example={index=1,name="other_mod",action={"OtherAction"}}}
gui.PlaySND,gui.Print,gui.OtherAction=noop,noop,noop
gui.Picker_IsFocused=function() return false end
gui.Picker_Toggle,gui.sort_btn,gui.tg_m1,gui.hover=noop,{},0,{}
local menu={owner=gui,shown=false}
gui.item_props=menu
function menu:IsShown() return self.shown end
function menu:OnHide() self.shown=false end
function menu:Reset(pos,act,names,params)
    assert(not self.shown,"attempt to replace a menu before it closes")
    self.shown=true
    self.entries={}
    for i,k in ipairs(names) do
        self.entries[k]={func=act[i],params=params[i]}
    end
end
menu.list_box={GetSize=function() return 1 end,GetSelectedItem=function() return menu.clicked end}
local function choose(k)
    assert(menu.shown,"no menu for "..k)
    menu.clicked=assert(menu.entries[k],"no choice "..k)
    U.UICellProperties.OnListItemDbClicked(menu)
    assert(not menu.shown)
end
E.ui_inventory.GUI=gui
local function bag(id,w,h)
    local cc=setmetatable({owner=gui,ID=id,cell={},grid={},indx_id={},indx_sec={},line={},row_end=0,
        grid_size=41,grid_line=2,cols=math.floor(w/(43*ratio)),st=window(w,h),scroll=window(w,h),
        prof=window(w,h),pad=window(),sort_method="kind",rKind={},hold={},hover={},pd={power=1},
        db={},disable_callback={},cell_vis_offset=20},{__index=C})
    cc.pad:Show(false)
    gui.CC[id]=cc
    return cc
end
local function show() callbacks.GUI_on_show("UIInventory") end
local function hide() callbacks.GUI_on_hide("UIInventory") end
local function verify(cc)
    local s=assert(cc.inv_sections,messages[#messages])
    assert(s.live and s.height,messages[#messages])
    local count=0
    for ci,item in pairs(s.placed) do
        assert(item.id==ci.ID and ci.cell.x==ci.hl.x and ci.cell.y==ci.hl.y)
        assert(ci.cell.y==item.y and ci.cell.x==item.x)
        assert(ci.cell.y+ci.cell.h <= s.height and ci.cell.x+ci.cell.w <= cc.scroll.w+0.001)
        count=count+1
    end
    return count
end
local a=bag("actor_bag",606,430)
local items={"rifle","medkit","tool","powder","ammo","note","quest","part","bandage","unknown","mag"}
local function batch(n)
    local list={}
    for i=1,n do list[i]=obj(i,items[(i-1)%#items+1]) end
    return list
end
carried[11]=true
carried[2]=true -- stale non-magazine ID must never become a carried mag
for _,n in ipairs({0,1,199,200,500,1000}) do
    a:Reinit(batch(n))
    show()
    local frames=0
    assert(a.deferred==(n>=200))
    while a.sorter do
        assert(not a.inv_sections.height, "premature layout")
        assert(a:Update()=="base")
        frames=frames+1
        assert(frames<200)
    end
    assert(verify(a)==n)
    if n>=199 then
        local p=a.inv_sections.placed
        local function key(i) return p[a:GetCell_ID(i)].spec.key end
        assert(key(11)=="loadout" and key(22)=="magazines" and key(2)=="medical")
        assert(key(4)=="components" and key(5)=="ammo" and key(6)~=key(7))
        assert(key(10)=="other")
        local rifle=a:GetCell_ID(1)
        assert(rifle.cell.w==41*5*ratio and rifle.area.w==5)
        local before=a.row_end
        a:Scroll_SetPos(100000,true)
        local bottom
        for ci,entry in pairs(p) do
            if not bottom or ci.cell.y+ci.cell.h>bottom.cell.y+bottom.cell.h then bottom=ci end
        end
        assert(a:IsCellVisible(bottom) and a.row_end==before)
    end
    hide()
    for _,ci in ipairs(a.cell) do
        if ci.ID then
            assert(ci.cell.y==43*(ci.area.y-1)+2)
            assert(ci.cell.x==41*ratio*(ci.area.x-1)+ci.area.x*2)
        end
    end
    print(("PASS  %d objects, %d deferred frames, scroll + restore"):format(n,frames))
end

a.stack=true
a:Reinit({obj(1,"tool"),obj(2,"medkit"),obj(3,"part"),obj(4,"ammo"),obj(5,"ammo")})
show()
assert(verify(a)==4)
local function entry(i) return a.inv_sections.placed[a:GetCell_ID(i)] end
assert(entry(4).count==2 and entry(4).kg==0.5)
local function label(cc,name)
    for _,header in ipairs(cc.inv_sections.pool) do
        if header.bg.shown and header.caption.text:find(name,1,true) then return header end
    end
end
assert(label(a,"Ammunition  (2)").total.text=="0.50 kg")
local function take(id,sec)
    -- UIInventory:UpdateInventories temporarily clears the sort mode.
    a.sort_method=nil
    a.rKind.row=1
    E.utils_xml.get_item_axis=function() return {w=1,h=1} end
    a:AddItem(obj(id,sec))
    a.sort_method="kind"
    a:Update()
end
take(6,"bandage")
assert(entry(6).spec.key=="medical" and label(a,"Medical  (2)"))
take(7,"bandage")
assert(entry(6).count==2 and label(a,"Medical  (3)").total.text=="0.75 kg")
a:RemoveItem_byID(6)
a:Update()
assert(entry(7).count==1 and label(a,"Medical  (2)").total.text=="0.50 kg")
a:RemoveItem_byID(5)
a:Update()
assert(entry(4).count==1)
a:RemoveItem_byID(4)
a:Update()
assert(not label(a,"Ammunition"))
sp.set_favorite("bandage",true)
gui:UpdateItems()
a:Update()
assert(entry(7).spec.key=="favorites")
sp.set_junk("bandage",true)
gui:UpdateItems()
a:Update()
assert(entry(7).spec.key=="junk")
sp.set_junk("bandage",false)
a:GetCell_ID(7).area=nil
gui:UpdateItems()
a:Update()
assert(entry(7).spec.key=="medical")
local cc=a:GetCell_ID(7)
objs[7].weight=function() return 1.5 end
gui:UpdateItems()
a:Update()
assert(label(a,"Medical").total.text=="1.75 kg")
a.hold.idx=1
gui:UpdateItems()
a:Update()
assert(a.inv_sections.dirty)
a.hold.idx=false
a:Update()
assert(not a.inv_sections.dirty)
local pool=#a.inv_sections.pool
a:Reinit({obj(45,"rifle")})
a:Update()
assert(verify(a)==1 and #a.inv_sections.pool==pool and not label(a,"Medical"))
local gun = a:GetCell_ID(45)
gun:Set(objs[45],gun.area)
assert(gun.cell.y ~= entry(45).y)
tick = tick + 201
a:Update()
assert(verify(a)==1)
print("PASS  delayed HD icon reset after weapon attachment")
a:Reinit({})
a:Update()
assert(verify(a)==0 and not label(a,"Weapons"))
print("PASS  stacks, round counts, partial transfer, late bandage, tags, weights, drag and filter tabs")

local function opt(key,value)
    config["inventory_sections/"..key]=value
    callbacks.on_option_change()
end
a.stack=false
a:Reinit(batch(7))
a:Update()
opt("weights",false)
opt("counts",false)
opt("colors",false)
assert(not label(a,"Medical").total.shown and label(a,"Medical").caption.text=="[-]  Medical")
opt("enabled",false)
assert(not a.inv_sections.height and not label(a,"Medical"))
opt("enabled",true)
assert(verify(a)==7)
opt("weights",true)
opt("counts",true)
opt("colors",true)
-- Native bag fits before headers. Confirm short-bag guard and restoration.
assert(a.row_end*43<430 and a.inv_sections.height>430)
local rows=a.row_end
a:Scroll_SetPos(36)
assert(a.scroll_pos==36 and a.row_end==rows)
a.scroll.w=342
a:Update()
assert(verify(a)==7 and a.inv_sections.width==342)
a.scroll.w=606
a:Update()
hide()
local prev_mcm,prev_sp=E.ui_mcm,E.zzz_rax_sortingplus_mcm
E.ui_mcm,E.zzz_rax_sortingplus_mcm=nil,nil
show()
assert(verify(a)==7 and entry(2).spec.key=="medical")
hide()
E.ui_mcm,E.zzz_rax_sortingplus_mcm=prev_mcm,prev_sp
print("PASS  MCM, resize, native short-bag scroll guard, no SortingPlus or MCM during display")

gui.mode="loot"
local b=bag("npc_bag",342,600)
b:Reinit(batch(6))
show()
assert(not b.inv_sections,"corpse must be untouched")
hide()
gui.npc_is_box=true
E.zzzz_loot_searching_mcm={get_config=function() return true end}
show()
assert(not b.inv_sections,"searched box must be untouched")
hide()
E.zzzz_loot_searching_mcm.get_config=function() return false end
show()
assert(verify(b)==6)
hide()
gui.npc_is_box=false
show()
assert(not b.inv_sections.live and not label(b,"Medical"))
hide()
gui.mode="trade"
local seller=bag("npc_trade_bag",342,390)
local buyer=bag("actor_trade_bag",370,430)
local offer=bag("actor_trade",200,320)
seller:Reinit(batch(15))
buyer:Reinit(batch(8))
show()
assert(verify(seller)==15 and verify(buyer)==8 and not offer.inv_sections)
hide()
print("PASS  loot secrecy, stash and trade scope")

gui.mode="inventory"
a:Reinit(batch(7))
a.RebuildCategoryHeaders=noop
show()
assert(not a.inv_sections.live)
a.RebuildCategoryHeaders=nil
show()
assert(verify(a)==7)
a.cell[3].cell.w=9999
gui:UpdateItems()
a:Update()
assert(not a.inv_sections.live and not a.inv_sections.height)
for i=1,7 do
    local ci=a.cell[i]
    assert(ci.cell.y==43*(ci.area.y-1)+2)
end
a:Reinit(batch(7))
show()
assert(verify(a)==7)
a.cell[3].hl.fault=true
opt("height",26)
assert(not a.inv_sections.live and not a.inv_sections.height)
for i=1,7 do
    local ci=a.cell[i]
    assert(ci.cell.y==43*(ci.area.y-1)+2 and ci.hl.y==ci.cell.y)
end
show()
assert(verify(a)==7)
hide()
for _,line in ipairs(messages) do print(line) end
assert(#messages==4)
print("PASS  competing headers, invalid geometry, mid-render rollback, reopen")

-- Stage 2 runs native UIInventory:InitProperties and the installed
-- UICellProperties command dispatcher. Windows and picking are simulated.
local function aim(name)
    local h=assert(label(a,name), name)
    hovered,active_bag,mouse_y=h.bg,a,h.bg.y-a.scroll_pos+2
end
local function gesture(name,button,dest)
    local calls=forwarded
    aim(name)
    assert(gui:OnKeyboard(button,1))
    if dest then aim(dest); a:Update() end
    assert(gui:OnKeyboard(button,2))
    hovered,active_bag=nil,nil
    a:Update()
    assert(calls==forwarded,"header click reached native inventory")
end
local function act(name,k)
    gesture(name,2)
    choose(k)
    a:Update()
end
local function item(id,k)
    gui:InitProperties(objs[id],"actor_bag")
    assert(menu.entries.other_mod)
    choose(k)
    a:Update()
end
local function number(key)
    for i,group in ipairs(a.inv_sections.groups) do
        if key==group.spec.key then return i end
    end
end
local rules=E.inventory_sections_rules
local save={foreign=42}
callbacks.save_state(save)
assert(not save.inventory_sections)
a.stack=true
a:Reinit({obj(51,"tool"),obj(52,"medkit"),obj(53,"bandage"),obj(54,"ammo"),obj(55,"part")})
show()
local oldheight=a.inv_sections.height
gesture("Medical",1)
assert(a.inv_sections.height<oldheight and label(a,"[+]  Medical  (2)"))
assert(entry(52).folded and not a:IsCellVisible(a:GetCell_ID(52)))
assert(a:GetCell_ID(52).cell:IsShown() and a:GetCell_ID(52).hl.y<0)
take(56,"bandage")
assert(label(a,"[+]  Medical  (3)").total.text=="0.75 kg")
a:RemoveItem_byID(56)
a:Update()
assert(label(a,"[+]  Medical  (2)"))
gesture("Medical",1)
assert(a.inv_sections.height==oldheight and a:IsCellVisible(a:GetCell_ID(52)))
act("Medical","st_invsec_collapse")
for _,e in pairs(a.inv_sections.placed) do assert(e.folded) end
act("Ammunition","st_invsec_expand")
assert(not rules.folds("actor_bag") and verify(a)==5)
local calls=forwarded
gui:OnKeyboard(1,1)
aim("Medical")
gui.item_in_hold="actor_bag"
gui:OnKeyboard(1,2)
gui.item_in_hold=false
assert(forwarded>calls and not entry(52).folded)
hovered,active_bag=nil,nil
print("PASS  fold, hidden stack changes, expand all, native item gesture routing")

calls=forwarded
aim("Medical")
assert(gui:OnKeyboard(1,1))
aim("Tools")
a:Update()
assert(label(a,"Place before  Tools"))
assert(gui:OnKeyboard(2,1) and gui:OnKeyboard(2,2))
a:Reinit({objs[51],objs[52],objs[53],objs[54],objs[55]})
a:Update()
assert(gui:OnKeyboard(1,2))
hovered,active_bag=nil,nil
assert(forwarded==calls and not menu:IsShown() and not entry(52).folded and #rules.order()==0)
print("PASS  cancel header drag on tab change, swallow paired mouse releases")

gesture("Medical",1,"Parts")
assert(number("medical")==4)
gesture("Medical",1,"Tools")
assert(number("medical")==1)
act("Medical","st_invsec_down")
assert(number("medical")==2)
act("Medical","st_invsec_up")
assert(number("medical")==1)
act("Medical","st_invsec_last")
assert(number("medical")==4)
act("Medical","st_invsec_first")
assert(number("medical")==1)
opt("drag",false)
aim("Medical")
assert(gui:OnKeyboard(1,1))
aim("Parts")
a:Update()
assert(not label(a,"Place after"))
assert(gui:OnKeyboard(1,2))
gesture("Medical",1,"Parts")
assert(number("medical")==1)
opt("drag",true)
act("Medical","st_invsec_auto_order")
assert(number("medical")==2 and #rules.order()==0)
a:Reinit({objs[52],objs[55]})
a:Update()
act("Parts","st_invsec_first")
assert(number("parts")==1 and #rules.order()>2)
a:Reinit({objs[51],objs[52],objs[53],objs[54],objs[55]})
a:Update()
assert(number("parts")==1 and number("medical")>number("tools"))
print("PASS  header drag, disabled drag, right-click order, automatic order, filter stability")

item(52,"st_invsec_pin")
assert(rules.pin("medkit")==1 and entry(52).x<entry(53).x)
assert(a:GetCell_ID(52).inv_sections_pin:IsShown())
item(53,"st_invsec_pin")
assert(rules.pin("bandage")==1 and entry(53).x<entry(52).x)
item(53,"st_invsec_unpin")
assert(not rules.pin("bandage") and not a:GetCell_ID(53).inv_sections_pin:IsShown())
item(52,"st_invsec_assign")
assert(menu.entries["* Automatic (Medical)"])
choose("st_invsec_next")
a:Update()
choose("st_invsec_previous")
a:Update()
choose("Devices")
a:Update()
assert(entry(52).spec.key=="devices" and rules.pin("medkit")==1)
assert(label(a,"Devices  (1)") and label(a,"Medical  (1)"))
sp.set_favorite("medkit",true)
gui:UpdateItems()
a:Update()
assert(entry(52).spec.key=="favorites")
gui:InitProperties(objs[52],"actor_bag")
assert(not menu.entries.st_invsec_assign and menu.entries.st_invsec_unpin)
menu:OnHide()
sp.set_favorite("medkit",false)
gui:UpdateItems()
a:Update()
assert(entry(52).spec.key=="devices")
item(52,"st_invsec_assign")
choose("Automatic (Medical)")
a:Update()
assert(entry(52).spec.key=="medical" and not rules.assignment("medkit"))
item(52,"st_invsec_assign")
choose("Devices")
a:Update()
gesture("Devices",1)
assert(entry(52).folded and not a:GetCell_ID(52).inv_sections_pin.shown)
assert(not sp.is_favorite("medkit") and not sp.is_junk("medkit"))
print("PASS  item properties, native submenu, pins, reassignment, explicit tag precedence")

callbacks.save_state(save)
assert(save.foreign==42 and save.inventory_sections.version==1)
hide()
assert(not a:GetCell_ID(52).inv_sections_pin.shown and a:GetCell_ID(52).cell.y>=0)
callbacks.load_state({})
a:Reinit({obj(70,"medkit"),obj(71,"part"),obj(72,"bandage")})
show()
assert(entry(70).spec.key=="medical" and not entry(70).pin and number("medical")==1)
hide()
callbacks.load_state(save)
a:Reinit({objs[70],objs[71],objs[72]})
show()
assert(entry(70).spec.key=="devices" and entry(70).folded and entry(70).pin)
assert(number("parts")==1)
act("Devices","st_invsec_reset")
choose("st_invsec_cancel")
a:Update()
assert(rules.pin("medkit"))
act("Devices","st_invsec_reset")
choose("st_invsec_confirm")
a:Update()
assert(not rules.pin("medkit") and not entry(70).folded and entry(70).spec.key=="medical")
assert(save.inventory_sections.pinned[1]=="medkit","mutated previous save")
local blank={inventory_sections=save.inventory_sections, foreign=true}
callbacks.save_state(blank)
assert(blank.foreign and blank.inventory_sections==nil)
take(74,"medkit")
assert(entry(74).count==2)
gesture("Parts",1)
item(70,"st_invsec_pin")
item(70,"st_invsec_assign")
while not menu.entries.Parts do
    choose("st_invsec_next")
    a:Update()
end
choose("Parts")
a:Update()
assert(label(a,"[-]  Parts  (3)") and entry(74).pin and entry(74).spec.key=="parts")
a:RemoveItem_byID(70)
a:Update()
assert(entry(74).pin and entry(74).count==1 and entry(74).spec.key=="parts")
sp.set_junk("medkit",true)
gui:UpdateItems()
a:Update()
assert(entry(74).spec.key=="junk" and entry(74).pin)
sp.set_junk("medkit",false)
gui:UpdateItems()
a:Update()
assert(entry(74).spec.key=="parts")
act("Parts","st_invsec_reset")
choose("st_invsec_confirm")
a:Update()
assert(entry(74).spec.key=="medical" and not entry(74).pin)
print("PASS  save cleanup, stacked pin, reassignment to a folded group, junk, removal of stack head")
gui:InitProperties(objs[72],"actor_bag")
obj(72,"part")
choose("st_invsec_pin")
assert(not rules.pin("bandage") and not rules.pin("part"))
callbacks.load_state({inventory_sections={version=1,order={"medical","medical","garbage"},
    assigned={part="favorites",note="fake"},pinned={false,12,"tool","tool"},folded={actor_bag={oops=true}}}})
assert(#rules.order()==1 and rules.pin("tool")==1 and not rules.folds("actor_bag") and not rules.assignment("part"))
hide()
callbacks.load_state(save)
gui.mode,gui.npc_is_box="loot",true
b:Reinit({obj(73,"medkit")})
show()
local e=b.inv_sections.placed[b:GetCell_ID(73)]
assert(e.spec.key=="devices" and e.pin and not e.folded)
gui:InitProperties(objs[73],"npc_bag")
assert(menu.entries.other_mod and not menu.entries.st_invsec_pin and not menu.entries.st_invsec_assign)
menu:OnHide()
hide()
gui.mode="inventory"
a.stack=false
a:Reinit(batch(500))
show()
while a.sorter do a:Update() end
assert(verify(a)==500 and entry(2).folded)
opt("enabled",false)
assert(a:GetCell_ID(2).cell.y>=0 and not a.inv_sections.height)
opt("enabled",true)
assert(entry(2).folded)
hide()
assert(#messages==4,messages[#messages])
print("PASS  save isolation, old saves, reset, invalid data, ID reuse, stash and Antifreeze")

-- Pairing through the native inventory menu, including tab changes.
do
    callbacks.load_state({})
    a.stack=true
    local fixture={obj(81,"tool"),obj(82,"medkit"),obj(83,"bandage"),obj(84,"ammo"),
                   obj(85,"part"),obj(86,"bandage"),obj(87,"note")}
    a:Reinit(fixture)
    show()
    local s=a.inv_sections
    local function group(key) return assert(s.groups[number(key)]) end
    local function link(name, dest)
        act(name,"st_invsec_pair")
        choose(dest)
        a:Update()
    end
    link("Medical","Parts")
    assert(rules.partners().medical=="parts" and rules.partners().parts=="medical")
    assert(group("parts").y==group("medical").y and group("medical").x==0)
    assert(group("parts").x>group("medical").width and entry(85).x>=group("parts").x)
    gesture("Medical",1)
    assert(entry(82).folded and not entry(85).folded)
    act("Parts","st_invsec_swap")
    assert(group("parts").x==0 and group("medical").x>0)
    gesture("Medical",1,"Parts")
    assert(group("medical").x==0 and entry(82).folded)
    act("Medical","st_invsec_last")
    assert(number("parts")==#s.groups and number("medical")==number("parts")-1)
    act("Parts","st_invsec_up")
    assert(number("parts")==#s.groups-1 and number("parts")==number("medical")+1)
    act("Parts","st_invsec_first")
    assert(number("medical")==1 and number("parts")==2)
    link("Tools","Documents")
    assert(rules.partners().tools=="notes" and rules.partners().medical=="parts")
    local saved={}
    callbacks.save_state(saved)
    act("Tools","st_invsec_unpair")
    assert(not rules.partners().notes and rules.partners().medical=="parts")
    hide()
    callbacks.load_state(saved)
    a:Reinit(fixture)
    show()
    assert(rules.partners().tools=="notes" and entry(82).folded)
    a.scroll.w=342
    a:Update()
    assert(group("medical").compact and label(a,"Medical").total.text:find("(3)",1,true))
    a.scroll.w=290
    a:Update()
    assert(group("medical").width==290 and group("medical").y<group("parts").y)
    a.scroll.w=606
    a:Update()
    assert(group("medical").width==300 and group("medical").y==group("parts").y)
    print("PASS  two pairs, independent folds, swap, move together, unpair, reload, narrow columns")

    -- The first header starts at the top and keyboard input stays native.
    assert(s.groups[1].y==0 and s.pool[1].bg.y==1)
    assert(not config["inventory_sections/search_bar"])
    gesture("Medical",2)
    assert(menu.entries.st_invsec_swap and not menu.entries.st_invsec_search_edit)
    menu:OnHide()
    local function native_keys()
        local before=forwarded
        gui:OnKeyboard(E.DIK_keys.DIK_LCONTROL,1)
        assert(gui.holding_ctrl and gui:OnKeyboard(E.DIK_keys.DIK_F,1)==false)
        gui:OnKeyboard(E.DIK_keys.DIK_F,2)
        gui:OnKeyboard(E.DIK_keys.DIK_LCONTROL,2)
        assert(not gui.holding_ctrl and not s.pending and forwarded>=before+4)
    end
    native_keys()
    a:Reinit({objs[81],objs[83]})
    a:Update()
    assert(group("medical").width==606 and entry(83).folded)
    a:Reinit(fixture)
    a:Update()
    assert(group("medical").width==300 and entry(82).folded)
    gesture("Medical",1)
    item(82,"st_invsec_pin")
    assert(entry(82).pin and label(a,"Medical  (3)").total.text=="0.75 kg")
    print("PASS  first header position, native Ctrl+F, paired tab changes and pins")
    hide()

    gui.mode,gui.npc_is_box="loot",true
    a:Reinit(fixture)
    b:Reinit({obj(91,"tool"),obj(92,"part")})
    show()
    assert(verify(b)==2 and b.inv_sections.groups[1].y==0)
    assert(group("medical").width==300 and b.inv_sections.groups[1].width==342)
    hide()
    assert(a:GetCell_ID(85).cell.y>=0 and b:GetCell_ID(92).hl.y>=0)
    gui.mode="inventory"
    a.stack=false
    a:Reinit(batch(1000))
    show()
    assert(a.sorter)
    native_keys()
    while a.sorter do a:Update() end
    assert(verify(a)==1000 and s.groups[1].y==0)
    a:Scroll_SetPos(225)
    take(1200,"bandage")
    assert(verify(a)==1001 and entry(1200).spec.key=="medical")
    opt("enabled",false)
    assert(not s.height and a:GetCell_ID(1200).cell.y>=0)
    opt("enabled",true)
    assert(verify(a)==1001)
    act("Medical","st_invsec_reset")
    choose("st_invsec_confirm")
    a:Update()
    assert(not next(rules.partners()) and not rules.pin("medkit") and not rules.folds("actor_bag"))
    -- Reach the second partner page and ensure a saved partner cannot
    -- be claimed again by a different section.
    act("Medical","st_invsec_pair")
    choose("st_invsec_next")
    a:Update()
    assert(menu.entries.st_invsec_previous)
    choose("st_invsec_previous")
    a:Update()
    choose("Ammunition")
    a:Update()
    act("Tools","st_invsec_pair")
    assert(not menu.entries.Medical and not menu.entries.Ammunition)
    menu:OnHide()
    assert(rules.partners().medical=="ammo")
    hide()
    callbacks.load_state({inventory_sections={version=1,pairs={{"tools","parts"},{"weapons","parts"},
        {"gear","gear"},5,{"medical","unknown"},false,{"ammo","notes"}}}})
    assert(rules.partners().tools=="parts" and not rules.partners().weapons and not rules.partners().gear)
    assert(rules.partners().notes=="ammo" and not rules.partners().medical)
    assert(#messages==4,messages[#messages])
    print("PASS  paired panes, 1000 items, native input during Antifreeze, cleanup, reset and damaged pair records")
end

-- GAMMA Fast Transfer polls both keys every hover. Drive the real handler
-- at a fixed screen point, with only the final game transfer simulated.
do
    callbacks.load_state({})
    E.DIK_keys.DIK_RSHIFT=10
    E.rawequal=rawequal
    local left,right=E.DIK_keys.DIK_LSHIFT,E.DIK_keys.DIK_RSHIFT
    local pressed,moved,jobs={},{},{}
    E.key_state=function(key) return pressed[key] and 1 or 0 end
    E.CreateTimeEvent=function(name,id,delay,run)
        assert(name=="ish_fast_transfer" and not jobs[id])
        jobs[id]=run
    end
    for _,name in ipairs({"GetObj","On_Hover","RemoveItem","TransferItem"}) do
        execute(method(raw,"UICellContainer:"..name),U,name)
    end
    U.dup_table=function(t) local copy={} for k,v in pairs(t) do copy[k]=v end return copy end
    local fast=module("ish_fast_transfer")
    execute(upstream("G.A.M.M.A. Fast Transfer fix","scripts/ish_fast_transfer.script"),fast,"Fast Transfer")
    fast.on_game_start()
    function gui:Picker_Ownership(name,index) return name,index end
    function gui:Cond_Move(item,name) return self.CC[name]:GetCell_ID(item:id())~=nil end
    function gui:Cond_Childs(item,name) return next(self.CC[name]:GetCell_ID(item:id()).childs or {})~=nil end
    function gui:Action_Move(item,name)
        moved[#moved+1]=item:id()
        if self.mode=="trade" then
            local to=name=="actor_trade_bag" and "actor_trade" or "npc_trade"
            assert(self.CC[name]:TransferItem(self.CC[to],item))
            assert(self.CC[to]:GetCell_ID(item:id()))
        else
            self.CC[name]:RemoveItem_byID(item:id())
        end
    end
    local function step(cc, x, y)
        cc:Update()
        active_bag=cc
        local index=false
        for i,ci in ipairs(cc.cell) do
            local w=ci.cell
            if ci.ID and ci:IsShown() and cc:IsCellVisible(ci) and
                x>=w.x and x<w.x+w.w and y>=w.y-cc.scroll_pos and y<w.y+w.h-cc.scroll_pos then
                assert(not index,"overlapping hover regions")
                index=i
            end
        end
        cc:On_Hover(index)
        active_bag=nil
    end
    local function ordered(cc)
        local list={}
        for ci,e in pairs(cc.inv_sections.placed) do
            if not e.folded then list[#list+1]=e end
        end
        table.sort(list,function(x,y) return x.y<y.y or (x.y==y.y and x.x<y.x) end)
        return list
    end
    local function sweep(cc,key)
        moved={}
        local list=ordered(cc)
        local first,second,third=list[1],list[2],list[3]
        local x,y=first.x+4,first.y+4
        step(cc,x,y)
        pressed[key]=true
        for _=1,5 do step(cc,x,y) end
        assert(#moved==1 and moved[1]==first.id,
            cc.ID.." transferred "..#moved.." items without moving the cursor")
        assert(second.ci.cell.x==second.x and second.ci.hl.x==second.x)
        for _=1,3 do step(cc,second.x+4,second.y+4) end
        assert(#moved==2 and moved[2]==second.id and third.ci.cell.x==third.x)
        pressed[left],pressed[right]=true,true
        pressed[key]=nil
        step(cc,x,y)
        assert(third.ci.cell.x==third.x,"released one of two held Shift keys")
        pressed={}
        step(cc,x,y)
        assert(#moved==2 and third.ci.cell.x==first.x and third.ci.cell.y==first.y,
            "release did not compact "..cc.ID)
        assert(verify(cc)==#list-2)
    end
    local function supplies(cc,start)
        cc.stack=false
        cc:Reinit({obj(start,"bandage"),obj(start+1,"bandage"),obj(start+2,"bandage"),obj(start+3,"bandage")})
    end
    gui.mode,gui.npc_is_box="loot",true
    supplies(a,2001)
    supplies(b,2011)
    show()
    sweep(b,left)
    sweep(a,right)
    hide()
    gui.mode="trade"
    local npc_offer=bag("npc_trade",200,320)
    offer:Reinit({})
    npc_offer:Reinit({})
    supplies(seller,2021)
    supplies(buyer,2031)
    show()
    sweep(seller,right)
    sweep(buyer,left)
    assert(not npc_offer.inv_sections and not offer.inv_sections)
    assert(npc_offer.idxer==2 and offer.idxer==2)
    hide()
    print("PASS  actual GAMMA Fast Transfer, stationary cursor, deliberate sweep, both Shift keys, stash, backpack and both trade stocks")

    -- Removing the last stack on the left must not expand the right
    -- into its place until both modifier keys are up.
    gui.mode,gui.npc_is_box="loot",true
    rules.pair("medical","parts")
    b.stack=true
    local stack={obj(2100,"part")}
    for i=1,23 do stack[#stack+1]=obj(2100+i,"bandage") end
    b:Reinit(stack)
    show()
    local list=ordered(b)
    local bandages,part=list[1],list[2]
    assert(bandages.count==23 and bandages.section=="bandage" and part.x>160)
    local x,y=bandages.x+4,bandages.y+4
    step(b,x,y)
    moved,pressed[left]={},true
    step(b,x,y)
    assert(next(jobs) and #moved==0)
    for _,remaining in ipairs({13,3,0}) do
        local id,fn=next(jobs)
        if fn() then jobs[id]=nil end
        gui:UpdateItems()
        step(b,x,y)
        assert(#moved==23-remaining and part.ci.cell.x==part.x)
        if remaining>0 then
            assert(label(b,"Medical") and b.inv_sections.groups[1].count==remaining)
            assert(b.inv_sections.groups[1].kg==remaining/4)
        end
    end
    assert(not next(jobs) and not label(b,"Medical") and label(b,"Parts"))
    assert(b.inv_sections.groups[1].width<342 and not bandages.ci:IsShown())
    step(b,x,y)
    pressed[left]=nil
    step(b,x,y)
    assert(#moved==23 and b.inv_sections.groups[1].width==342 and part.ci.cell.x<part.x)
    hide()
    callbacks.load_state({})
    print("PASS  23-item batched stack, current totals and empty paired half")

    -- A shrinking scroll extent can move a different row under the
    -- pointer even when each local item position stays the same.
    b.stack=false
    local items={}
    for i=1,151 do items[i]=obj(2200+i,"bandage") end
    b:Reinit(items)
    show()
    b:Scroll_SetPos(10000,true)
    local pos,height=b.scroll_pos,b.inv_sections.height
    list=ordered(b)
    local last=list[#list]
    x,y=last.x+4,last.y+4-pos
    assert(pos>0 and b:IsCellVisible(last.ci))
    step(b,x,y)
    moved,pressed[right]={},true
    for _=1,5 do step(b,x,y) end
    assert(#moved==1 and b.scroll_pos==pos and b.inv_sections.height==height)
    -- Release by polling even if the inventory has a stale modifier flag.
    gui.holding_shift,pressed[right]=true,nil
    b:Update()
    assert(b.inv_sections.height<height and b.scroll_pos<pos)
    gui.holding_shift=false
    hide()
    print("PASS  no scroll jump on last row, stale GUI flag and physical release")

    -- A native reset or a menu close discards holes, even mid-sweep.
    supplies(b,2400)
    show()
    local function leave_gap()
        local first=ordered(b)[1]
        pressed[left]=true
        b:RemoveItem_byID(first.id)
        b:Update()
        assert(ordered(b)[1].x>first.x)
        return first.x
    end
    local start=leave_gap()
    supplies(b,2410)
    b:Update()
    assert(ordered(b)[1].x==start)
    leave_gap()
    hide()
    pressed[left]=nil
    supplies(b,2420)
    show()
    b:RemoveItem_byID(ordered(b)[1].id)
    b:Update()
    assert(ordered(b)[1].x==start)
    hide()
    print("PASS  reset while held, close and reopen, immediate ordinary transfers")

    -- A receiving bag still lays out additions right away. Removing
    -- a stack head on the sending side must preserve a previous gap.
    b.stack=true
    b:Reinit({obj(2461,"bandage"),obj(2462,"medkit"),obj(2463,"medkit")})
    a:Reinit({obj(2464,"tool")})
    show()
    pressed[left]=true
    local stack_slot=b.inv_sections.placed[b:GetCell_ID(2462)]
    local head=stack_slot.id
    b:RemoveItem_byID(2461)
    take(2461,"bandage")
    b:Update()
    assert(entry(2461) and not entry(2461).folded and stack_slot.ci.cell.x==stack_slot.x)
    b:RemoveItem_byID(head)
    gui:UpdateItems()
    b:Update()
    assert(stack_slot.ci.ID~=head and stack_slot.ci.cell.x==stack_slot.x and stack_slot.ci.hl.x==stack_slot.x)
    pressed[left]=nil
    b:Update()
    assert(stack_slot.ci.cell.x<stack_slot.x)
    hide()
    print("PASS  receiving bag refresh and promoted stack head")

    -- Inventory Tetris and its predecessor Pack Grid provide the same
    -- optional bridge for revealed loot, with different state names.
    if arg[2] then
        local tetris,src=pcall(upstream,arg[2],"scripts/inventory_tetris_sections.script")
        local name=tetris and "inventory_tetris_sections" or "pack_grid_sections"
        local state=tetris and "it_loot" or "pg_loot"
        local bridge=module(name)
        execute(tetris and src or upstream(arg[2],"scripts/pack_grid_sections.script"),bridge,name)
        local masked=true
        E.zzzz_loot_searching={is_item_hidden=function() return masked end}
        gui.npc_id,gui.npc_is_box=27,false
        local corpse=bag("npc_bag",342,600)
        supplies(corpse,2501)
        show()
        bridge.show(gui)
        corpse:Update()
        assert(not corpse.inv_sections,"grouped unrevealed loot")
        masked=false
        corpse:Update()
        assert(corpse.inv_sections==corpse[state] and corpse.inv_sections.live)
        sweep(corpse,right)
        bridge.hide()
        hide()
        gui.CC.npc_bag=b
        supplies(b,2511)
        bridge.show(gui)
        show()
        b:Update()
        assert(b.inv_sections~=b[state] and b.inv_sections.live)
        sweep(b,left)
        hide()
        bridge.hide()
        print("PASS  "..name.." revealed corpse bridge, grouped stash and masked loot")
    end
    assert(#messages==4,messages[#messages])
end
