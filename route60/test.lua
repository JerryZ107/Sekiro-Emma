function RegisterTableGoal() end
function REGISTER_GOAL_NO_UPDATE(id,disabled) registered=disabled end
Goal={}
dofile("740000_battle.lua")
local old=Goal.Parry
dofile("reaction/common.lua")
dofile("route60/ai.lua")
assert(registered==false)
local new=Goal.Parry
TARGET_SELF=1 TARGET_ENE_0=2 COMMON_SP_EFFECT_PC_ATTACK_RUSH=9
AI_DIR_TYPE_B=1 AI_DIR_TYPE_L=2 AI_DIR_TYPE_R=3
GOAL_COMMON_SpinStep=1 GOAL_COMMON_EndureAttack=2 GOAL_COMMON_ComboFinal=3
local ai={}
local flags={}
function ai:GetStringIndexedNumber(k) return flags[k] or 0 end
function ai:SetStringIndexedNumber(k,v) flags[k]=v end

local chosen,queued,actions
GOAL_COMMON_ComboRepeat=4
function ai:GetNumber(n) if n>=743000 and n<744000 then queued=true end if n>=750000 then chosen=n-750000 end return 0 end
local effects,roll,pick,ok,inside,guard,count,action,clears
function ai:GetDist() return inside and 1 or 3 end
function GetDist_Parry() return 2 end
function ai:GetRandam_Int(a,z) if z==10 then return pick end return roll end
function ai:HasSpecialEffectId(t,id) return effects[id] or false end
function ai:IsFinishTimer() return ok end
function ai:SetTimer() end
function ai:IsInsideTarget() return inside end
function ai:IsInsideTargetEx() return inside end
function ai:IsTargetGuard() return guard end
function ReturnKengekiSpecialEffect() return false end
function Get_ConsecutiveGuardCount() return count end
function ai:ClearSubGoal() clears=clears+1 end
function ai:AddSubGoal(g,time,id,t,a,d) if actions then
 table.insert(actions,{g,time,id,t,a,d})
 if table.getn(actions)>1 then return end
 end
 action=id end
local ids={0,0,0,0,5203,5202,3080,3080,3061,3061}
local totals={[5202]=0,[5203]=0}
local tests=0
for i=1,4000 do
 effects={}
 for _,id in ipairs({9,109970,221000,221001,110450,110501,110500,5026,109980}) do effects[id]=math.random(4)==1 end
 roll=math.random(100) ok=math.random(5)>1 inside=math.random(5)>1 guard=math.random(2)==1 count=math.random(3)-1
 actions=nil action=nil clears=0
 local result=old(ai,ai,50,0)
 local orig=action
 local c=clears
 for x=1,4 do ids[x]=orig end
 for k=1,10 do
  pick=k action=nil clears=0
  chosen=nil actions={} queued=false
  local r=new(ai,ai,50,0)
  local want=orig
  if orig==3100 or orig==3101 or orig==3102 then want=ids[k] end
  assert(chosen==action and r==result and clears==c and action==want)
  if want==5202 or want==5203 or want==3061 or want==3080 then
   local start=actions[1]
   assert(start[1]==GOAL_COMMON_EndureAttack and start[2]==0.3 and start[4]==TARGET_ENE_0 and start[5]==9999 and start[6]==0)
  end
  if want==5202 or want==5203 then
   assert(not queued and table.getn(actions)==1)
   totals[want]=totals[want]+1
  elseif want==5201 then
   assert(not queued and table.getn(actions)==1 and actions[1][1]==GOAL_COMMON_SpinStep)
  else assert(not queued and table.getn(actions)<=1) end
  tests=tests+1
 end
end
assert(totals[5202]>0 and totals[5202]==totals[5203])
print(tests,"passed",totals[5202],totals[5203])


do
 local previous=ai.GetNumber
 local matched
 function ai:GetNumber(n)
  if n>=760000 then matched=n-760000 return 0 end
  return previous(self,n)
 end
 ok=true inside=true guard=false roll=10
 for _,effect in ipairs({109974,110200,110212,110230,110294}) do
  for _,base in ipairs({3100,3101,3102}) do
   effects={[effect]=true,[5026]=base==3101}
   count=base==3102 and 1 or 0
   for k=1,10 do
    pick=k matched=nil actions={} clears=0 queued=false chosen=nil
    assert(new(ai,ai,50,0))
    local want=k<=6 and base or (k<=8 and 3080 or 3061)
    assert(matched==effect and chosen==want and clears==1 and not queued)
    assert(table.getn(actions)==1 and actions[1][1]==2 and actions[1][3]==want)
   end
  end
 end
 ai.GetNumber=previous
 print("150 horizontal attack cases passed: 60/20/20, no side step or follow-up")
end
do
 local saved=ai.GetNumber
 function ai:GetNumber(n) if n==740038 then return 1 end return saved(self,n) end
 effects={} inside=true guard=false count=0 ok=true roll=100
 for k=1,10 do
  pick=k actions={} clears=0
  local r=new(ai,ai,50,0)
  if k==7 or k==8 then assert(not r and clears==0 and table.getn(actions)==0)
  else assert(r and clears==1) end
 end
 ai.GetNumber=saved
end
print("No repeat 3080 during sheath startup, other eight picks preserved")
local stage,sp,hp,distance,ladder
hp=1 distance=1
function ai:GetHpRate() return hp end
function ai:GetDist() return distance end

INTERUPT_ActivateSpecialEffect=1
function ai:IsInterupt(id) return id==1 end
function ai:GetSpecialEffectActivateInterruptType() return 5025 end
function ai:GetNumber(n) if n==740090 then return stage elseif n==740040 then return 10 elseif n>=740041 and n<=740050 then return n-740040 end return 0 end
function ai:GetSpRate(t) assert(t==TARGET_SELF) return sp end
function ai:IsLadderAct() return true end
effects={9} ok=true inside=true count=0 guard=false
for _,dir in ipairs({5,6}) do
 for _,v in ipairs({0,0.3999,0.4,0.4001,1}) do
  local counts={[3061]=0,[3060]=0,[0]=0}
  pick=dir roll=100 actions={} sp=1-v
  assert(new(ai,ai,50,0))
  assert(table.getn(actions)==1)
  stage=actions[1][3]
  assert(stage==(dir==5 and 5203 or 5202))
  sp=v
  for i=1,100 do
   roll=i actions={} clears=0
   local r=Goal.Interrupt(Goal,ai,ai)
   local chosenId=r and actions[1][3] or 0
   assert(clears==(r and 1 or 0) and table.getn(actions)==clears)
   counts[chosenId]=counts[chosenId]+1
  end
  assert(counts[0]==40 and counts[3061]==(v<0.4 and 20 or 40) and counts[3060]==(v<0.4 and 40 or 20))
 end
end
distance=4
for _,s in ipairs({0,3061,-2,3080,5201,5202,5203}) do
 for _,v in ipairs({0,0.499,0.5,0.501,1}) do
  for i=1,100 do
   pick=math.ceil(i/10) roll=i stage=s sp=v actions={} clears=0
   local r=Goal.Interrupt(Goal,ai,ai)
   local target,follow=nil,nil
   if s==3061 then
    if pick==1 then target=3023 follow=3019
    elseif pick==2 then target=3096
    elseif pick==3 then target=3080
    elseif pick==4 then target=nil -- 4 m
    elseif pick==5 or pick==6 then target=3019 end
   end
   -- Stage 3080 never grants a breath.
   if s==5201 and i<=60 then target=i<=30 and 3061 or 3060 end
   if (s==5202 or s==5203) and i<=60 then target=i<=(v<0.4 and 20 or 40) and 3061 or 3060 end
   if follow then assert(table.getn(actions)==2 and actions[1][1]==4 and actions[2][1]==3 and actions[2][3]==follow)
   elseif target then assert(table.getn(actions)==1) end
   if target then assert(r and clears==1 and actions[1][3]==target)
   else assert(not r and clears==0 and table.getn(actions)==0) end
  end
 end
end
function ai:IsLadderAct() return ladder end
COMMON_SP_EFFECT_PC_BREAK=110111
function ai:AddObserveSpecialEffectAttribute(t,x) assert((t==TARGET_SELF and (x==5025 or x==200250 or x==200210 or x==200211)) or (t==TARGET_ENE_0 and x==110111)) end
function Init_Pseudo_Global() end
function Set_ConsecutiveGuardCount_Interrupt() end
function ai:DeleteObserve() error("native-fallback") end
local function checkBreath()
 assert(table.getn(actions)==1 and actions[1][1]==3 and actions[1][3]==3040)
end
GOAL_RESULT_Continue=10
function Update_Default_NoSubGoal() return 11 end
local drawCount
function ai:IsStartAttack() return false end
function ai:GetRandam_Int(a,z)
 assert(a==1 and z==100 and roll<=z)
 drawCount=drawCount+1
 return roll
end
do
 local oldNumber=ai.GetNumber
 ladder=false
 for _,d in ipairs({1,2,2.001,3.999,4,6}) do
  function ai:GetNumber(k)
   assert(k~=740098 and k~=740083)
   if k==740073 then return sp>=0.8 and 1 or 0 end
   if k>=740111 and k<=740113 then
    assert(k==(d<=2 and 740111 or (d<4 and 740112 or 740113)))
    return d<=2 and 0 or (d<4 and 60 or 80)
   end
   return oldNumber(self,k)
  end
  for _,v in ipairs({0,0.499,0.5,0.799,0.8,1}) do
   local chance=(d<=2 or v>=0.8) and 0 or (v<0.5 and 80 or (d<4 and 40 or 30))
   for i=1,100 do
    sp=v distance=d roll=i actions={} clears=0 drawCount=0
    local result=Goal.Update(Goal,ai,ai)
    assert(drawCount==(chance>0 and 1 or 0))
    if i<=chance then assert(result==10) checkBreath()
    else assert(result==11 and clears==0) end
   end
  end
 end
 ai.GetNumber=oldNumber
end
stage=3061 distance=3
local draws=0
do
 local oldNumber=ai.GetNumber
 local expected={30233019,3096,3080,3017,3019,3019,3061,3061,3061,3061}
 for previous=0,10 do
  local size=previous==0 and 10 or 9
  function ai:GetRandam_Int(a,z) assert(a==1 and z==size) draws=draws+1 return roll end
  function ai:GetNumber(n)
   if n==740040 then return size end
   local rank=n-740040
   if rank>=1 and rank<=size then return previous>0 and rank>=previous and rank+1 or rank end
   return oldNumber(self,n)
  end
  local rank=0
  for x=1,10 do if x~=previous then
   rank=rank+1
   roll=rank actions={}
   Goal.Interrupt(Goal,ai,ai)
   local first=actions[1] and actions[1][3] or 3061
   if first==3023 then first=first*10000+actions[2][3] end
   assert(first==expected[x])
   if x==5 or x==6 then
    assert(first==3019 and table.getn(actions)==1 and actions[1][1]==GOAL_COMMON_ComboFinal)
   end
  end end
 end
 ai.GetNumber=oldNumber
end
stage=-2 actions={} clears=0
assert(not Goal.Interrupt(Goal,ai,ai) and draws==100 and clears==0)
print("Dance initial slots, all single exclusions and forced continuation passed")
function ai:GetRandam_Int() draws=draws+1 return roll end
stage=-1 actions={} clears=0
assert(not Goal.Interrupt(Goal,ai,ai) and clears==0 and table.getn(actions)==0)

INTERUPT_UseItem=2 INTERUPT_ParryTiming=3 INTERUPT_ShootImpact=4 INTERUPT_Damaged=5
local event,effect,timers,busy,breathing,replan
function ai:IsInterupt(id) return event==id end
function ai:IsStartAttack() return busy end
function ai:GetSpecialEffectActivateInterruptType() return effect end
function ai:GetRandam_Int(a,z) if z==10 then return 1 end return roll end
function ai:SetTimer(i,d) if i==4 then assert(d==10) timers=timers+1 end end
function ai:Replanning() replan=true end
function ai:GetNumber(n) if n==740070 then return 1 elseif n==740090 then return stage elseif n==740094 then return breathing end return 0 end
effects={[200004]=true} inside=true ladder=false busy=false ok=true breathing=0
for _,kind in ipairs({"break","item","sheath"}) do
 event=kind=="item" and 2 or 1
 effect=kind=="break" and COMMON_SP_EFFECT_PC_BREAK or 5025
 stage=kind=="sheath" and 3080 or 0
 for _,d in ipairs({1.99,2,2.01,3,7}) do
  for _,h in ipairs({0.49,0.5,1}) do
   for _,v in ipairs({0.49,0.5,1}) do
    for i=1,100 do
     hp=h sp=v distance=d roll=i actions={} timers=0 replan=false
     local r=Goal.Interrupt(Goal,ai,ai)
     local want=kind=="break"
     if kind=="item" then want=i<=(v<0.5 and 100 or 50) end
     if kind=="sheath" then want=false end
     if want then assert(r) checkBreath()

     elseif kind=="item" then assert(r and actions[1][3]==3027)
     else assert(not r and table.getn(actions)==0) end
     assert(timers==(kind=="item" and 1 or 0))
    end
   end
  end
 end
end
event=2 hp=0.2 roll=1 ok=false actions={} timers=0
assert(not Goal.Interrupt(Goal,ai,ai) and timers==0 and table.getn(actions)==0)
event=3 breathing=1 ok=true actions={} distance=1
effects={[9]=true}
function GetDist_Parry() return 2 end
assert(Goal.Interrupt(Goal,ai,ai) and actions[1][3]==3100)
inside=false
for _,d in ipairs({1,2,2.01,3,3.01}) do
 distance=d actions={} clears=0
 new(ai,ai,50,100)
 if d<=2 then assert(actions[1][3]==3100)
 elseif d<=3 then assert(actions[1][3]==5201)
 else assert(clears==0) end
end
inside=true distance=1
print("13500 native break/item/sheath checks, cooldown and breath defense passed")
GOAL_COMMON_Wait=8
function ai:GetNumber(n)
 if n==740094 then return breathing end
 return 0
end
distance=9 sp=0.3
for i=1,696 do
 actions={}
 Goal.Activate(Goal,ai,ai)
 assert(table.getn(actions)==1 and actions[1][1]==GOAL_COMMON_Wait)
end
breathing=0
print("696 active breath replans passed")


local ready=0
function ai:GetNumber(n) if n==ready then ready=0 return 1 end return 0 end
distance=1 inside=true busy=true
for _,key in ipairs({740091,740092}) do
 ready=key actions={} clears=0 event=3
 if key==740091 then
  inside=false distance=6.01
  assert(Goal.Update(Goal,ai,ai)==11 and clears==0 and ready==key)
  distance=6
  assert(Goal.Update(Goal,ai,ai)==10)
 else assert(Goal.Interrupt(Goal,ai,ai)) end
 assert(clears==1 and table.getn(actions)==1 and actions[1][3]==3075 and actions[1][1]==3)
 assert(Goal.Update(Goal,ai,ai)==11 and clears==1)
end
print("3075 Update and ParryTiming routes passed")

Logic={}
function RegisterTableLogic() end
dofile("route60/logic.lua")
local reviveRolls,breathResets,reviveRequests=0,0,0
function ai:GetNumber(n)
 if n==740094 or n==740073 then return breathing end
 if n==740086 then breathResets=breathResets+1 end
 if n==760160 then reviveRequests=reviveRequests+1 end
 return 0
end
function ai:GetRandam_Int(a,b)
 assert(effect==110015 and a==1 and b==3)
 reviveRolls=reviveRolls+1
 return roll
end
GOAL_COMMON_Wait=8
event=1 hp=1 sp=1 distance=1 breathing=0
GOAL_COMMON_SidewayMove=15
effect=110060 actions={} clears=0 effects={[110060]=true}
assert(Logic.Interrupt(Logic,ai,ai) and clears==1 and breathResets==1)
assert(Logic.Interrupt(Logic,ai,ai) and clears==1 and breathResets==1)
assert(actions[1][1]==15 and actions[1][3]==TARGET_ENE_0 and actions[1][4]==1)
effect=5028
Goal.Interrupt(Goal,ai,ai)
for i=1,100 do assert(Goal.Update(Goal,ai,ai)==11) end
assert(table.getn(actions)==1 and clears==1)
actions={}
Goal.Activate(Goal,ai,ai)
assert(actions[1][1]==15 and actions[1][4]==1)
actions={} effects={[110010]=true}
assert(Goal.Update(Goal,ai,ai)==10 and flags.EmmaDeathBreath==1)
checkBreath()
flags={} breathResets=0
print("Death circles right across replans, delayed revival standby enables breath")
effect=110015 actions={} clears=0
assert(Logic.Interrupt(Logic,ai,ai) and clears==0 and table.getn(actions)==0)
assert(reviveRolls==0 and breathResets==0 and reviveRequests==0)
for _,result in ipairs({1,2,3,3,2,1}) do
 roll=result
 reviveRolls,breathResets,reviveRequests=0,0,0
 effect=110060 actions={} clears=0 effects={[110010]=true}
 assert(Logic.Interrupt(Logic,ai,ai) and clears==1) checkBreath()
 assert(Logic.Interrupt(Logic,ai,ai) and clears==1)
 effect=5028
 assert(Goal.Interrupt(Goal,ai,ai) and clears==1)
 effect=110015 actions={} clears=0
 assert(Logic.Interrupt(Logic,ai,ai) and flags.EmmaDeathBreath==0)
 assert(flags.targetDeadFlag==0 and flags.TargetDeadFlag==0)
 assert(Logic.Interrupt(Logic,ai,ai) and clears==1)
 assert(reviveRolls==1 and breathResets==1)
 assert(reviveRequests==(result==1 and 1 or 0) and table.getn(actions)==reviveRequests)
 if result==1 then
  assert(actions[1][1]==GOAL_COMMON_EndureAttack and actions[1][2]==0.3 and actions[1][3]==3098 and actions[1][4]==TARGET_ENE_0)
 end
 effect=5028 actions={} clears=0
 assert(Goal.Interrupt(Goal,ai,ai) and clears==1) checkBreath()
 breathing=1
 assert(Goal.Interrupt(Goal,ai,ai) and clears==1)
 breathing=0
end
print("down and grab breath, one roll per revive, only 1 of 1..3 queues 3098 passed")
GOAL_COMMON_AttackTunableSpin=12
function ai:AddObserveSpecialEffectAttribute(t,x) assert(t==TARGET_SELF and (x==5025 or x==5028)) end
local pending=0
function ai:GetNumber(n)
 if n==740084 or n==740085 then return pending end
 if n==740094 then return breathing end
 return 0
end
for _,reason in ipairs({1,2,4,5}) do
 pending=-1 actions={} clears=0
 assert(Goal.Update(Goal,ai,ai)==10 and clears==0)
 pending=reason
 assert(Goal.Update(Goal,ai,ai)==10 and clears==1)
 assert(actions[1][1]==12 and actions[1][3]==3040 and actions[1][4]==(reason==1 and TARGET_SELF or TARGET_ENE_0))
 actions={}
 Goal.Activate(Goal,ai,ai)
 assert(actions[1][1]==12 and actions[1][3]==3040)
 pending=0 breathing=1 actions={}
 Goal.Activate(Goal,ai,ai)
 assert(actions[1][1]==GOAL_COMMON_Wait)
 breathing=0
end
print("pending retry, replan and no duplicate after start passed")

for _,key in ipairs({740087,740088,740090,4,5}) do
 actions={} clears=0 distance=4 inside=false busy=true hp=0.2 sp=0.2
 event=key<10 and key or (key==740088 and 3 or 1) effect=5025
 function ai:GetNumber(n)
  if n==740090 and key==740090 then return 3080 end
  if n==740087 and (key==740087 or key==740090) or n==740088 and (key==740088 or key<10) then return 1 end
  return 0
 end
 if key==740087 then assert(Goal.Update(Goal,ai,ai)==10)
 else assert(Goal.Interrupt(Goal,ai,ai)) end
 assert(clears==1 and table.getn(actions)==1 and actions[1][3]==3019 and actions[1][1]==3)
end
print("3019 on rear attack, damage, projectile, parry and breath window passed")

for _,mark in ipairs({110125,109400}) do
 local seen=0
 effects={[mark]=true}
 function ai:GetNumber(k)
  if k==740071 or k==740072 then seen=k end
  if k==740084 and seen==740071 then return 4 end
  return 0
 end
 actions={} clears=0 distance=1
 assert(Goal.Update(Goal,ai,ai)==10 and seen==740071 and actions[1][3]==3040)
 effects={}
 Goal.Update(Goal,ai,ai)
 assert(seen==740072)
end
print("Wolf collapse polling passed")

for _,src in ipairs({3006,3011,3012,3021,3022,3015,3016,3013,3017,3010}) do
 local upper=src==3015 or src==3016
 local target=src==3006 and 3008 or (upper or src==3013) and 3017 or (src==3017 or src==3010) and 3097 or 3010
 local chance=(upper or src==3013) and 50 or 60
 for r=1,100 do
  local available=src
  local draws=0
  function ai:GetNumber(k)
   if k==740099 then local s=available available=0 return s end
   if k==740090 then return -1 end
   return 0
  end
  function ai:GetRandam_Int(a,b) assert(a==1 and b==100) draws=draws+1 return r end
  effects={} actions={} clears=0 distance=3 inside=false busy=true event=1 effect=5025
  Goal.Update(Goal,ai,ai)
  Goal.Update(Goal,ai,ai)
  if upper then Goal.Interrupt(Goal,ai,ai) end
  assert(draws==1 and clears==(r<=chance and 1 or 0) and table.getn(actions)==clears)
  if r<=chance then assert(actions[1][3]==target) end
  if upper then
   available=src draws=0 actions={} clears=0
   Goal.Interrupt(Goal,ai,ai)
   Goal.Update(Goal,ai,ai)
   assert(draws==1 and clears==(r<=chance and 1 or 0))
   if r<=chance then assert(actions[1][3]==3017) end
  end
  if r==1 then
   for order=1,(upper and 2 or 1) do
    available=src draws=0 actions={} clears=0 distance=3.001
    if order==2 then assert(not Goal.Interrupt(Goal,ai,ai))
    else Goal.Update(Goal,ai,ai) end
    distance=1
    Goal.Update(Goal,ai,ai)
    local expected=src==3006 and 1 or 0
    assert(available==0 and draws==expected and clears==expected and table.getn(actions)==expected)
   end
  end
 end
end
print("Ten routes, 60% 3017/3010 -> 3097 (3010 at 0.5s) and 3015/3016 interrupt/update arbitration passed")

event=INTERUPT_ParryTiming effects={} ladder=false
for _,key in ipairs({0,740088,740092}) do
 actions={} clears=0
 function ai:GetNumber(n) if n==740037 or n==key then return 1 end return 0 end
 function ai:GetRandam_Int() error("no generic parry draw during a committed attack") end
 local r=Goal.Interrupt(Goal,ai,ai)
 if key==0 then
  assert(not r and not new(ai,ai,50,0) and clears==0 and table.getn(actions)==0)
 else
  assert(r and clears==1 and actions[1][3]==(key==740088 and 3019 or 3075))
 end
end
print("3019 and 3075 counters outrank parry, committed attacks are preserved")
-- With 5025 active, the old fallback cleared the current dance/draw and queued 3020.
event=1 effect=5025 effects={[200004]=true} ladder=false busy=false
for _,source in ipairs({0,8704}) do
 function ai:GetNumber(k) if k==740090 then return source end return 0 end
 actions={} clears=0
 local result=Goal.Interrupt(Goal,ai,ai)
 if source==0 then assert(not result and clears==0 and table.getn(actions)==0)
 else assert(result and clears==1 and actions[1][3]==3020) end
end
print("Missing stage preserves action, stock 8704 still routes to 3020")

-- Cooldown must suppress all direct breath requests without stalling combat.
do
 local blocked,spent,fallback=1,0,0
 function ai:GetNumber(k)
  if k==740073 then return blocked end
  if k==740090 then return 3080 end
  assert(k~=740098 and (k<740111 or k>740113))
  assert(k~=743040 and k~=740081 and k~=740082 and k~=740083)
  return 0
 end
 function ai:GetRandam_Int() return 1 end
 function ai:GetTimer() return 0 end
 function ai:SetTimer(k,v) if k==1 then assert(v==30) spent=spent+1 end end
 function ai:SetNumber(k,v) assert(k==5 and v==1) fallback=fallback+1 end
 inside=true ok=true hp=0.25 sp=0.25 distance=5 actions={} clears=0 flags={} busy=false ladder=false
 event=1 effect=5025 effects={[200004]=true}
 Goal.Interrupt(Goal,ai,ai)
 effect=5028
 Goal.Interrupt(Goal,ai,ai)
 effect=110060 effects[110010]=true
 Logic.Interrupt(Logic,ai,ai)
 assert(flags.EmmaDeathBreath==1 and clears==0 and table.getn(actions)==0)
 effect=110015
 Logic.Interrupt(Logic,ai,ai)
 assert(actions[1][3]==3098)
 actions={} event=2
 Goal.Interrupt(Goal,ai,ai)
 assert(actions[1][3]==3027)
 actions={} event=0
 assert(Goal.Update(Goal,ai,ai)==11 and table.getn(actions)==0)
 Goal.Kengeki09(ai,ai,0)
 assert(actions[1][3]==5201 and table.getn(actions)==1 and spent==0 and fallback==1)
 actions={} blocked=0
 Goal.Kengeki09(ai,ai,0)
 assert(actions[1][3]==5201 and actions[2][3]==3040 and spent==1)
end
print("3040 cooldown: draw, throw, down, revive, item, standoff, Kengeki09 passed")

do
 flags={} actions={} clears=0
 function ai:GetNumber(k)
  if k==740074 or k==740075 or k==740073 then return 1 end
  return 0
 end
 Goal.Activate(Goal,ai,ai)
 assert(table.getn(actions)==1 and actions[1][1]==12 and actions[1][3]==3040 and actions[1][4]==TARGET_SELF)
 assert(not Goal.Parry(ai,ai,100,false))
 assert(not Goal.Interrupt(Goal,ai,ai))
 Goal.Update(Goal,ai,ai)
 assert(clears==0 and table.getn(actions)==1)
end
print("Opening 3040 at full posture and interruption guards passed")

do
 local cards,ready,claim=0,false,0
 flags={} actions={} clears=0 busy=true effects={[200004]=true,[110125]=true}
 function ai:GetNumber(k)
  if k==740096 then return 1 end
  if k==740097 then cards=cards+1 end
  if k==740114 then return claim end
  if k==740087 or k==740088 then return ready and 1 or 0 end
  assert(k~=743040 and k~=740070 and k~=740071 and k~=740084 and k~=740085)
  return 0
 end
 function ai:SetTimer() error("sheath spent timer") end
 event=INTERUPT_UseItem
 assert(not Goal.Interrupt(Goal,ai,ai) and cards==1)
 event=INTERUPT_ActivateSpecialEffect effect=COMMON_SP_EFFECT_PC_BREAK
 assert(not Goal.Interrupt(Goal,ai,ai))
 assert(Goal.Update(Goal,ai,ai)==10 and clears==0 and table.getn(actions)==0)
 claim=1
 assert(Goal.Update(Goal,ai,ai)==10 and clears==1 and actions[1][1]==GOAL_COMMON_Wait)
 claim=0 actions={}
 ready=true distance=20
 assert(Goal.Update(Goal,ai,ai)==10 and actions[1][3]==3019)
 actions={} event=INTERUPT_ParryTiming
 assert(Goal.Interrupt(Goal,ai,ai) and actions[1][3]==3019)
end
print("Sheath: item, collapse, timer isolation and distant draw passed")
