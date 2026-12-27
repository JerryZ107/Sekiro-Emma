-- Only replace the original EndureAttack decisions. Preserve other branches.
function Parry(ai, goal, rate, back)
    local dist = ai:GetDist(TARGET_ENE_0)
    ai:GetNumber(740000)
    local reach = GetDist_Parry(ai)
    local r1 = ai:GetRandam_Int(1,100)
    local r2 = ai:GetRandam_Int(1,100)
    local r3 = ai:GetRandam_Int(1,100)
    local special = ai:HasSpecialEffectId(TARGET_ENE_0,109970)
    local rush = ai:HasSpecialEffectId(TARGET_ENE_0,COMMON_SP_EFFECT_PC_ATTACK_RUSH)
    local state = 2
    if ai:HasSpecialEffectId(TARGET_SELF,221000) then state=0
    elseif ai:HasSpecialEffectId(TARGET_SELF,221001) then state=1 end
    if ai:IsFinishTimer(AI_TIMER_PARRY_INTERVAL)==false then ai:GetNumber(740001) return false end
    if ai:HasSpecialEffectId(TARGET_ENE_0,110450) or ai:HasSpecialEffectId(TARGET_ENE_0,110501) or ai:HasSpecialEffectId(TARGET_ENE_0,110500) then ai:GetNumber(740002) return false end
    ai:SetTimer(AI_TIMER_PARRY_INTERVAL,0.1)
    if rate==nil then rate=50 end
    if back==nil then back=0 end
    local original
    if ai:IsInsideTarget(TARGET_ENE_0,AI_DIR_TYPE_F,90) and ai:IsInsideTargetEx(TARGET_ENE_0,TARGET_SELF,AI_DIR_TYPE_F,180,reach) then
        if rush then original=3100
        elseif special then
            if ai:IsTargetGuard(TARGET_SELF) and ReturnKengekiSpecialEffect(ai)==false then ai:GetNumber(740003) return false end
            if ai:HasSpecialEffectId(TARGET_SELF,5026) then original=3101
            elseif state==2 then ai:GetNumber(740004) return false
            elseif state==1 then
                if r1<=50 then
                    goal:ClearSubGoal()
                    ai:GetNumber(750000+5211)
                    goal:AddSubGoal(GOAL_COMMON_SpinStep,1,5211,TARGET_ENE_0,0,AI_DIR_TYPE_B,0)
                    return true
                end
                ai:GetNumber(740007) return
            else original=3102 end
        elseif ai:HasSpecialEffectId(TARGET_SELF,5026) then original=3101
        elseif ai:HasSpecialEffectId(TARGET_ENE_0,109980) then
            goal:ClearSubGoal()
            ai:GetNumber(750000+5201)
            goal:AddSubGoal(GOAL_COMMON_SpinStep,1,5201,TARGET_ENE_0,0,AI_DIR_TYPE_B,0)
            return true
        elseif r2<=Get_ConsecutiveGuardCount(ai)*rate then original=3102
        else original=3100 end
    elseif ai:IsInsideTargetEx(TARGET_ENE_0,TARGET_SELF,AI_DIR_TYPE_F,90,reach+1) and r3<=back then
        goal:ClearSubGoal()
        ai:GetNumber(750000+5201)
        goal:AddSubGoal(GOAL_COMMON_SpinStep,1,5201,TARGET_ENE_0,0,AI_DIR_TYPE_B,0)
        return true
    else ai:GetNumber(740006) return false end
    local pick=ai:GetRandam_Int(1,10)
    ai:GetNumber(740100+pick)
    goal:ClearSubGoal()
    if pick<=4 then
        ai:GetNumber(750000+original)
        goal:AddSubGoal(GOAL_COMMON_EndureAttack,0.3,original,TARGET_ENE_0,9999,0)
    elseif pick==5 or pick==6 then
        local follow=3027
        -- The actual step event draws the 50% dance chance for all origins.
        -- Of the remaining 50%, split 4:3 between 3027 and 3080.
        if ai:GetRandam_Int(1,7)<=3 then follow=3080 end
        local step=5203
        if pick==6 then step=5202 end
        ai:GetNumber(750000+step)
        goal:AddSubGoal(GOAL_COMMON_ComboRepeat,5,step,TARGET_ENE_0,9999,0)
        goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,follow,TARGET_ENE_0,9999,0,0)
        ai:GetNumber(740000+follow)
    else
        local id=3080
        if pick>=9 then id=3061 end
        ai:GetNumber(750000+id)
        goal:AddSubGoal(GOAL_COMMON_ComboFinal,1,id,TARGET_ENE_0,9999,0,0)
    end
    return true
end




function Interrupt(self,ai,goal)
    local function native(self,ai,goal) end
    if ai:IsInterupt(INTERUPT_ActivateSpecialEffect) and ai:GetSpecialEffectActivateInterruptType(0)==5025 then
        local stage=ai:GetNumber(740090)
        local nextId=nil
        local finish=nil
        if stage==3080 then
            if ai:GetSpRate(TARGET_SELF)<0.5 and ai:GetRandam_Int(1,100)<=30 then nextId=3040 end
        elseif stage==3061 or stage==3067 then
            -- 3067 is the legacy signal for an armed dance, never an attack here.
            local r=ai:GetRandam_Int(1,100)
            if r<=20 then
                if stage==3067 then nextId=5201 finish=3040 end
            elseif r<=40 then
                -- Original final cut.
            elseif r<=60 then nextId=3016 finish=3010
            elseif r<=80 then nextId=3023 finish=3027
            else nextId=3080 end
        elseif stage==5201 or stage==5202 or stage==5203 then
            if ai:GetRandam_Int(1,100)<=50 then nextId=3061 end
        elseif stage==5204 then
            -- Reserved backstep already has 3040 queued.
            return false
        else
            return native(self,ai,goal)
        end
        if nextId==nil then return false end
        goal:ClearSubGoal()
        ai:GetNumber(740000+nextId)
        if finish then
            goal:AddSubGoal(GOAL_COMMON_ComboRepeat,5,nextId,TARGET_ENE_0,9999,0)
            nextId=finish
            ai:GetNumber(740000+nextId)
        end
        goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,nextId,TARGET_ENE_0,9999,0,0)
        return true
    end
    return native(self,ai,goal)
end

function Activate(self,ai,goal)
    local function native(self,ai,goal) end
    local function shouldBreathe(ai)
        if ai:GetDist(TARGET_ENE_0)<=8 then return false end
        local sp=ai:GetSpRate(TARGET_SELF)
        return sp>0 and sp<1 and not ai:IsLadderAct(TARGET_SELF)
    end
    if shouldBreathe(ai) then
        ai:AddObserveSpecialEffectAttribute(TARGET_SELF,5025)
        ai:GetNumber(743040)
        goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3040,TARGET_ENE_0,9999,0,0)
        return
    end
    return native(self,ai,goal)
end
