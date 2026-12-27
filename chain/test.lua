function RegisterTableGoal() end
function REGISTER_GOAL_NO_UPDATE() end
Goal={}
dofile("740000_battle.lua")
local old=Goal.Parry
dofile("chain/ai.lua")
local new=Goal.Parry
TARGET_SELF=1 TARGET_ENE_0=2 COMMON_SP_EFFECT_PC_ATTACK_RUSH=9
AI_DIR_TYPE_B=1 AI_DIR_TYPE_L=2 AI_DIR_TYPE_R=3
GOAL_COMMON_SpinStep=1 GOAL_COMMON_EndureAttack=2 GOAL_COMMON_ComboFinal=3
local ai={}
local chosen,queued,actions
GOAL_COMMON_ComboRepeat=4
function ai:GetNumber(n) if n>=743000 and n<744000 then queued=true end if n>=750000 then chosen=n-750000 end return 0 end
local effects,roll,pick,ok,inside,guard,count,action,clears
function ai:GetDist() return 1 end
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
  if want==5202 or want==5203 then
   assert(queued and table.getn(actions)==2)
   local step=actions[1]
   local attack=actions[2]
   assert(step[1]==4 and step[2]==5 and step[3]==want and step[4]==TARGET_ENE_0 and step[5]==9999)
   assert(attack[1]==3 and attack[2]==5 and attack[3]==(roll<=30 and 3061 or roll<=60 and 3080 or 3027) and attack[4]==TARGET_ENE_0 and attack[5]==9999)
   totals[want]=totals[want]+1
  else assert(not queued and table.getn(actions)<=1) end
  tests=tests+1
 end
end
assert(totals[5202]>0 and totals[5202]==totals[5203])
print(tests,"passed",totals[5202],totals[5203])


local stage,sp
INTERUPT_ActivateSpecialEffect=1
function ai:IsInterupt(id) return id==1 end
function ai:GetSpecialEffectActivateInterruptType() return 5025 end
function ai:GetNumber(n) if n==740090 then return stage end return 0 end
function ai:GetSpRate(t) assert(t==TARGET_SELF) return sp end
function ai:IsLadderAct() return true end
effects={9} ok=true inside=true count=0 guard=false
for _,dir in ipairs({5,6}) do
 local counts={[3061]=0,[3080]=0,[3027]=0}
 for i=1,100 do
  pick=dir roll=i actions={}
  assert(new(ai,ai,50,0))
  local id=actions[2][3]
  counts[id]=counts[id]+1
 end
 assert(counts[3061]==30 and counts[3080]==30 and counts[3027]==40)
end
for _,s in ipairs({0,3061,3067,3080}) do
 for _,v in ipairs({0,0.499,0.5,0.501,1}) do
  for i=1,100 do
   roll=i stage=s sp=v actions={} clears=0
   local r=Goal.Interrupt(Goal,ai,ai)
   local target=nil
   if s==3067 and i<=50 then target=3067 end
   if s==3080 and v<0.5 and i<=30 then target=3040 end
   if target==3067 then
    assert(table.getn(actions)==2 and actions[1][1]==4 and actions[2][1]==1 and actions[2][3]==5201 and actions[2][6]==AI_DIR_TYPE_B)
   elseif target then assert(table.getn(actions)==1) end
   if target then assert(r and clears==1 and actions[1][3]==target)
   else assert(not r and clears==0 and table.getn(actions)==0) end
  end
 end
end
print("Both directions, 2000 interrupt cases passed")
