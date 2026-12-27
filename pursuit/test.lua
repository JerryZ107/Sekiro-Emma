function RegisterTableGoal() end
function REGISTER_GOAL_NO_UPDATE() end
Goal={}
dofile("740000_battle.lua")
local old=Goal.Parry
dofile("pursuit/ai.lua")
local new=Goal.Parry
TARGET_SELF=1 TARGET_ENE_0=2 COMMON_SP_EFFECT_PC_ATTACK_RUSH=9
AI_DIR_TYPE_B=1 AI_DIR_TYPE_L=2 AI_DIR_TYPE_R=3
GOAL_COMMON_SpinStep=1 GOAL_COMMON_EndureAttack=2 GOAL_COMMON_ComboFinal=3
local ai={}
local chosen,queued,actions
GOAL_COMMON_ComboRepeat=4
function ai:GetNumber(n) if n==740027 then queued=true end if n>=750000 then chosen=n-750000 end return 0 end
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
   assert(attack[1]==3 and attack[2]==5 and attack[3]==3027 and attack[4]==TARGET_ENE_0 and attack[5]==9999)
   totals[want]=totals[want]+1
  else assert(not queued and table.getn(actions)<=1) end
  tests=tests+1
 end
end
assert(totals[5202]>0 and totals[5202]==totals[5203])
print(tests,"passed",totals[5202],totals[5203])


