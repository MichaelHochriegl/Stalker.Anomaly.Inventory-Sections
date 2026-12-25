-- Run from the project root using LuaJIT. No game installation needed.
local layout = {}
setfenv(assert(loadfile("gamedata/scripts/inventory_sections_layout.script")),
        setmetatable(layout, {__index=_G}))()
local cat = layout.category
assert(cat("i_medical").key == "medical")
assert(cat("w_ammo", false, true).key == "components")
assert(cat("w_ammo", true, false, false, false, true).key == "loadout")
assert(cat("w_ammo", true).key == "magazines")
assert(cat("i_medical", false, false, false, false, true).key == "medical")
assert(cat("i_medical", false, false, true).key == "favorites")
assert(cat("i_medical", false, false, false, true).key == "junk")
assert(cat("unknown").key == "other")
assert(cat("i_quest") ~= cat("i_letter"))
local types = {"w_rifle","i_medical","i_tool","w_ammo","i_letter","i_quest","i_mutant_raw","zzz"}
math.randomseed(5896)
local n = 0
for _, width in ipairs({260, 342, 370, 606}) do
    for _, ratio in ipairs({0.56, 0.75, 0.8, 1}) do
        for _, count in ipairs({0,1,25,199,200,500,1000}) do
            local entries = {}
            local total = 0
            for i = 1, count do
                local kind = types[math.random(#types)]
                local items = math.random(4)
                total = total + items
                entries[i] = {width=math.random(1,5)*41*ratio, height=math.random(1,3)*41,
                    spec=cat(kind), count=items, kg=items/2, section=kind}
            end
            local groups, height = layout.plan(entries, width, 41, 2, ratio, 22,
                {i_medical=2, w_rifle=2, i_quest=8, i_letter=8})
            local seen, before, footprints = {}, -1, {}
            local all, kg, cells = 0, 0, 0
            for i, group in ipairs(groups) do
                assert(not seen[group.spec.key] and group.y>before)
                seen[group.spec.key] = true
                before = group.y
                all, kg = all+group.count, kg+group.kg
                local bottom = groups[i+1] and groups[i+1].y or height
                for j, entry in ipairs(group.items) do
                    assert(entry.x >= 0 and entry.x+entry.width <= width+0.001)
                    assert(entry.y >= group.y+22 and entry.y+entry.height <= bottom)
                    assert(entry.spec == group.spec)
                    for k = 1, j-1 do
                        local prev = group.items[k]
                        assert(entry.x+entry.width <= prev.x+0.001 or prev.x+prev.width <= entry.x+0.001
                            or entry.y+entry.height <= prev.y or prev.y+prev.height <= entry.y, "overlap")
                    end
                    cells = cells+1
                    footprints[entry] = {entry.x,entry.y}
                end
            end
            assert(all == total and kg == total/2 and cells == count)
            local _, again = layout.plan(entries,width,41,2,ratio,22,
                {i_medical=2, w_rifle=2, i_quest=8, i_letter=8})
            assert(again == height)
            for _, item in ipairs(entries) do
                assert(item.x == footprints[item][1] and item.y == footprints[item][2])
            end
            n=n+1
        end
    end
end
print(("PASS  %d deterministic layout cases, category flags, totals, bounds and overlap"):format(n))

-- Two big pins force a gap at the end of row one. A small unpinned
-- item must never fill that gap ahead of the second pin.
local function icon(w, h, pin)
    return {width=w*40,height=h*40,spec=cat("w_rifle"),count=2,kg=1.5,pin=pin,section="rifle"}
end
local small, older, recent, other = icon(1,1), icon(3,1,2), icon(3,2,1), icon(1,1)
other.spec=cat("i_medical")
local items = {small,older,recent,other}
local order = {"medical","missing","weapons","medical"}
local function plan(folded)
    return layout.plan(items, 200, 40, 0, 1, 22, {w_rifle=0}, order, folded)
end
local both, full = plan()
assert(#both==2 and both[1].spec.key=="medical" and both[2].items[1]==recent)
assert(recent.y<older.y and older.y==small.y and older.x<small.x)
local partial, shorter = plan({weapons=true})
assert(shorter<full and partial[2].folded and partial[2].kg==4.5 and partial[2].count==6)
assert(recent.x<0 and older.x<0 and small.y<0 and other.y>0)
local closed, h = plan({weapons=true,medical=true})
assert(h==2*(22+4) and closed[2].y==26 and closed[1].count+closed[2].count==8)
local _, restored = plan()
assert(full==restored and not recent.folded and recent.x>=0 and other.y>=0)
print("PASS  mixed icon pins, custom order, partial and full collapse, expansion")

-- Check both axes of paired headers and hit boxes together. Exercise
-- non-adjacent ranks, fractional UI scales, uneven widths and empty sides.
do
    local links = {weapons="medical", medical="weapons", quest="notes", notes="quest"}
    local order3 = {"medical","ammo","quest","tools","weapons","notes"}
    local cases = 0
    local function separate(a,b)
        return a.x+a.width <= b.x+0.001 or b.x+b.width <= a.x+0.001
            or a.y+a.height <= b.y or b.y+b.height <= a.y
    end
    for _, width in ipairs({260,325,326,342,360,371,430,480,606,701}) do
        for _, ratio in ipairs({0.56,0.6666,0.75,0.8,1}) do
            for pass=1,5 do
                local list = {}
                for j=1,100 do
                    local spec=layout.lookup(order3[j%#order3+1])
                    local limit = spec.key=="weapons" and 6 or 2
                    local item = {width=41*ratio*math.random(1,limit),height=41*math.random(1,3),
                        section=spec.key, spec=spec, pin=j%7==0 and 1 or nil, kg=0.25, count=1}
                    if pass~=4 and not (pass==3 and spec.key=="weapons") then
                        list[#list+1]=item
                    end
                end
                local fold={medical=pass==1,quest=pass==2,weapons=pass==5}
                local groups,height = layout.plan(list,width,41,2,ratio,22,nil,order3,fold,links,true)
                local total, rects = 0, {}
                for _,group in ipairs(groups) do
                    total=total+group.count
                    assert(group.y>=0 and group.x>=0 and group.x+group.width<=width+0.001)
                    assert(group.count==#group.items and group.kg==group.count/4)
                    rects[#rects+1]={x=group.x,y=group.y,width=group.width,height=group.bar}
                    for _,item in ipairs(group.items) do
                        if not group.folded then
                            assert(item.x>=group.x and item.x+item.width<=group.x+group.width+0.001)
                            assert(item.y>=group.y+group.bar and item.y+item.height<=height)
                            rects[#rects+1]=item
                        end
                    end
                end
                assert(total==#list)
                if #groups>0 then assert(groups[1].y==0) end
                if pass==3 then assert(groups[1].width==width) end
                if pass==4 then assert(height==0 and #groups==0) end
                for _,item in ipairs(list) do
                    if item.folded then assert(item.x<0 and item.y<0) end
                end
                for i,rect in ipairs(rects) do
                    for j=1,i-1 do assert(separate(rect,rects[j]),"paired rectangle overlap") end
                end
                cases=cases+1
            end
        end
    end
    print(("PASS  %d paired layout cases, totals, bounds, header and cell overlap"):format(cases))
end

-- Keep a slot vacant through multiple refreshes, including a change
-- from a full pair to a half-empty one. No engine methods are required.
do
    local previous={live=true,width=606}
    local held=false
    local container={inv_sections=previous,inv_sections_hold=function() return held end}
    local cells={}
    for i=1,5 do cells[i]={container=container} end
    local function refresh(ids)
        local entries={}
        for _,id in ipairs(ids) do
            local spec=layout.lookup(id<3 and "medical" or id<5 and "parts" or "ammo")
            entries[#entries+1]={id=id,ci=cells[id],section=spec.key,spec=spec,
                width=30,height=41,count=1,kg=1,pin=id==2 and 1 or nil}
        end
        local groups,height=layout.plan(entries,606,41,2,0.75,22,nil,
            {"medical","parts","ammo"},nil,{medical="parts",parts="medical"},true)
        previous.groups,previous.height,previous.placed=groups,height,{}
        for _,entry in ipairs(entries) do previous.placed[entry.ci]=entry end
        return entries,groups,height
    end
    local before,original,full=refresh({1,2,3,4,5})
    assert(before[2].x<before[1].x)
    held=true
    local one,groups=refresh({1,3,4,5})
    assert(one[1].x==before[1].x and groups[1].count==1 and groups[1].kg==1)
    local half,remaining,h=refresh({3,4,5})
    assert(h==full and half[1].x==before[3].x and remaining[1].x==original[2].x)
    assert(half[3].y==before[5].y)
    local last,_,same=refresh({5})
    assert(last[1].y==before[5].y and same==full)
    held=false
    local packed,_,shorter=refresh({5})
    assert(packed[1].y<last[1].y and shorter<full and not previous.gaps)
    print("PASS  Shift gaps, pin removal, empty pair, preserved scroll extent and release")
end
