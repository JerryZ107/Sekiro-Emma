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
   assert(queued and table.getn(actions)==2)
   local step=actions[1]
   local attack=actions[2]
   assert(step[1]==2 and step[2]==0.3 and step[3]==want and step[4]==TARGET_ENE_0 and step[5]==9999)
   assert(attack[1]==3 and attack[2]==5 and attack[3]==(roll<=3 and 3080 or 3027) and attack[4]==TARGET_ENE_0 and attack[5]==9999)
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
local stage,sp,hp,distance,ladder
hp=1 distance=1
function ai:GetHpRate() return hp end
function ai:GetDist() return distance end

INTERUPT_ActivateSpecialEffect=1
function ai:IsInterupt(id) return id==1 end
function ai:GetSpecialEffectActivateInterruptType() return 5025 end
function ai:GetNumber(n) if n==740090 then return stage end return 0 end
function ai:GetSpRate(t) assert(t==TARGET_SELF) return sp end
function ai:IsLadderAct() return true end
effects={9} ok=true inside=true count=0 guard=false
for _,dir in ipairs({5,6}) do
 local counts={[3061]=0,[3080]=0,[3027]=0}
 for j=1,7 do
  pick=dir roll=j actions={}
  assert(new(ai,ai,50,0))
  local id=actions[2][3]
  stage=actions[1][3]
  for i=1,100 do
   roll=i actions={}
   local r=Goal.Interrupt(Goal,ai,ai)
   local chosenId=id
   if r then chosenId=actions[1][3] end
   counts[chosenId]=counts[chosenId]+1
  end
 end
 assert(counts[3061]==350 and counts[3080]==150 and counts[3027]==200)
end
distance=4
for _,s in ipairs({0,3061,3067,3080,5201,5202,5203,5204}) do
 for _,v in ipairs({0,0.499,0.5,0.501,1}) do
  for i=1,100 do
   roll=i stage=s sp=v actions={} clears=0
   local r=Goal.Interrupt(Goal,ai,ai)
   local target,follow=nil,nil
   if s==3067 or s==3061 then
    if i>80 then target=3080
    elseif i>60 then target=3023 follow=3027
    elseif i>40 then target=3019
    elseif i>20 then target=3023 follow=3019 end
   end
   if s==3080 and v<1 and i<=(v<0.5 and 60 or 30) then target=3040 end
   if s==5201 and i<=50 then target=i<=30 and 3061 or 3040 end
   if (s==5202 or s==5203) and i<=50 then target=3061 end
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
local moving,attacking
function ai:IsStartAttack() return attacking end
function ai:GetNumber(n) if n==740098 then return moving elseif n==740090 then return stage end return 0 end
local sides,drawCount,checks
checks=0
function ai:GetRandam_Int(a,z)
 assert(a==1 and z==sides and roll<=z)
 drawCount=drawCount+1
 return roll
end
for _,d in ipairs({0.99,1,1.01,4.49,4.5,6,30}) do
 for _,h in ipairs({0,0.499,0.5,0.9,0.9001,0.999,1}) do
  for _,v in ipairs({0,0.499,0.5,0.9,0.9001,0.999,1}) do
   sides=math.min(h,v)<0.5 and 5 or 4
   for l=0,3 do
    for i=1,sides do
     actions={} clears=0 distance=d hp=h sp=v ladder=l==1 roll=i moving=l==2 and 0 or 1 attacking=l==3
     drawCount=0
     local result=Goal.Update(Goal,ai,ai)
     local eligible=d>1 and l==0
     local random=eligible and math.min(h,v)<=0.9
     assert(drawCount==(random and 1 or 0))
     if random and i>1 then
      assert(result==10 and clears==1) checkBreath()
     else assert(result==11 and clears==0 and table.getn(actions)==0) end
     checks=checks+1
    end
   end
  end
 end
end
print("1400 step combinations, 4000 branches and retreat cases passed",checks)
stage=3067
local totals6={}
local draws=0
function ai:GetRandam_Int() draws=draws+1 return roll end
for x=1,100 do
 roll=x actions={}
 Goal.Interrupt(Goal,ai,ai)
 local first=actions[1] and actions[1][3] or 3061
 if first==3023 then first=first*10000+actions[2][3] end
 totals6[first]=(totals6[first] or 0)+1
end
assert(draws==100)
for _,id in ipairs({30233019,3019,3061,30233027,3080}) do assert(totals6[id]==20) end
assert(not totals6[5201])
for _,id in ipairs({3015,3016,-1}) do
 stage=id actions={} clears=0
 Goal.Interrupt(Goal,ai,ai)
 if id==-1 then assert(clears==0 and table.getn(actions)==0)
 elseif id==3015 then assert(actions[1][3]==3016 and actions[2][3]==3019)
 else assert(table.getn(actions)==1 and actions[1][3]==3019) end
end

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
     if kind~="break" then want=math.min(h,v)<1 and i<=(math.min(h,v)<0.5 and 60 or 30) and (kind~="sheath" or d>2) end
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
print("five equal branches, 13500 native break/item/sheath checks, cooldown and breath defense passed")
GOAL_COMMON_Wait=8
local active=0
function ai:GetNumber(n)
 if n==740094 then return breathing elseif n==740097 then return active end
 return 0
end
distance=9 sp=0.3
for i=1,696 do
 actions={}
 Goal.Activate(Goal,ai,ai)
 assert(table.getn(actions)==1 and actions[1][1]==GOAL_COMMON_Wait)
end
breathing=0
for _,id in ipairs({3015,3016}) do
 active=id actions={}
 Goal.Activate(Goal,ai,ai)
 if id==3015 then assert(actions[1][3]==3016 and actions[2][3]==3019)
 elseif id==3016 then assert(table.getn(actions)==1 and actions[1][3]==3019)
 end
end
print("696 active breath replans and uppercut continuations passed")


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
local flags={}
function ai:GetStringIndexedNumber(k) return flags[k] or 0 end
function ai:SetStringIndexedNumber(k,v) flags[k]=v end
function ai:GetNumber(n) if n==740094 then return breathing end return 0 end
function ai:GetRandam_Int() error("forced breath must not roll") end
GOAL_COMMON_Wait=8
event=1 hp=1 sp=1 distance=1 breathing=0
for j=1,5 do
 effect=110060 actions={} clears=0
 assert(Logic.Interrupt(Logic,ai,ai) and clears==1) checkBreath()
 assert(Logic.Interrupt(Logic,ai,ai) and clears==1)
 effect=5028
 assert(Goal.Interrupt(Goal,ai,ai) and clears==1)
 effect=110015 actions={}
 assert(Logic.Interrupt(Logic,ai,ai) and flags.EmmaDeathBreath==0 and actions[1][1]==8)
 effect=5028 actions={} clears=0
 assert(Goal.Interrupt(Goal,ai,ai) and clears==1) checkBreath()
 breathing=1
 assert(Goal.Interrupt(Goal,ai,ai) and clears==1)
 breathing=0
end
print("death, resurrection, grab-only and no random roll passed")
GOAL_COMMON_AttackTunableSpin=12
function ai:AddObserveSpecialEffectAttribute(t,x) assert(t==TARGET_SELF and (x==5025 or x==5028)) end
local pending=0
function ai:GetNumber(n)
 if n==740084 or n==740085 then return pending end
 if n==740094 then return breathing end
 return 0
end
for reason=1,5 do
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

for _,src in ipairs({3006,3011,3012,3021,3022,3015}) do
 for r=1,100 do
  local available=src
  local draws=0
  function ai:GetNumber(k)
   if k==740099 then local s=available available=0 return s end
   if k==740090 then return -1 end
   return 0
  end
  function ai:GetRandam_Int(a,b) assert(a==1 and b==100) draws=draws+1 return r end
  effects={} actions={} clears=0 distance=1 inside=false busy=true event=1 effect=5025
  Goal.Update(Goal,ai,ai)
  Goal.Update(Goal,ai,ai)
  assert(draws==1 and clears==(r<=60 and 1 or 0) and table.getn(actions)==clears)
  if r<=60 then assert(actions[1][3]==(src==3006 and 3008 or src==3015 and 3017 or 3010)) end
  if src==3015 then
   available=src draws=0 actions={} clears=0
   Goal.Interrupt(Goal,ai,ai)
   Goal.Update(Goal,ai,ai)
   assert(draws==1 and clears==(r<=60 and 1 or 0))
   if r<=60 then assert(actions[1][3]==3017) end
  end
 end
end
print("Six 60/40 routes and 3015 interrupt/update arbitration passed")
