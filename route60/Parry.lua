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
    -- Horizontal cut, shuriken/firecracker chase, axe sweep, spear chase.
    local sweep=nil
    if ai:HasSpecialEffectId(TARGET_ENE_0,109974) then sweep=109974
    elseif ai:HasSpecialEffectId(TARGET_ENE_0,110200) then sweep=110200
    elseif ai:HasSpecialEffectId(TARGET_ENE_0,110212) then sweep=110212
    elseif ai:HasSpecialEffectId(TARGET_ENE_0,110230) then sweep=110230
    elseif ai:HasSpecialEffectId(TARGET_ENE_0,110294) then sweep=110294 end
    if sweep then ai:GetNumber(760000+sweep) end
    if pick<=4 or (sweep and pick<=6) then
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
        goal:AddSubGoal(GOAL_COMMON_EndureAttack,0.3,step,TARGET_ENE_0,9999,0)
        goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,follow,TARGET_ENE_0,9999,0,0)
        ai:GetNumber(740000+follow)
    else
        local id=3080
        if pick>=9 then id=3061 end
        ai:GetNumber(750000+id)
        goal:AddSubGoal(GOAL_COMMON_EndureAttack,0.3,id,TARGET_ENE_0,9999,0)
    end
    return true
end




function Interrupt(self,ai,goal)
    local function native(self,ai,goal) end
    if ai:IsInterupt(INTERUPT_ActivateSpecialEffect) and Interupt_PC_Break(ai) then
        if ai:GetNumber(740070)==1 then
            goal:ClearSubGoal()
            ai:GetNumber(743040)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3040,TARGET_ENE_0,9999,0,0)
        end
        return true
    end
    -- Only ThrowAtk4100 raises 5028. Replace its native 3026 follow-up.
    if ai:IsInterupt(INTERUPT_ActivateSpecialEffect) and ai:GetSpecialEffectActivateInterruptType(0)==5028 then
        if ai:GetNumber(740094)~=1 and ai:GetStringIndexedNumber("EmmaDeathBreath")~=1 then
            ai:GetNumber(740082)
            goal:ClearSubGoal()
            ai:GetNumber(743040)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3040,TARGET_ENE_0,9999,0,0)
        end
        return true
    end
    if ai:IsInterupt(INTERUPT_ParryTiming) then
        ai:GetNumber(740093)
        if ai:GetNumber(740088)==1 then
            goal:ClearSubGoal()
            ai:GetNumber(743019)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3019,TARGET_ENE_0,9999,0,0)
            return true
        end
        if ai:GetNumber(740092)==1 then
            ai:AddObserveSpecialEffectAttribute(TARGET_SELF,5025)
            goal:ClearSubGoal()
            ai:GetNumber(743075)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3075,TARGET_ENE_0,9999,0,0)
            return true
        end
        if ai:GetNumber(740094)==1 and not ai:IsLadderAct(TARGET_SELF) then
            return self.Parry(ai,goal,50,0)
        end
        return native(self,ai,goal)
    end
    if ai:IsInterupt(INTERUPT_ActivateSpecialEffect) and ai:GetSpecialEffectActivateInterruptType(0)==5025 then
        local stage=ai:GetNumber(740090)
        local nextId=nil
        local finish=nil
        -- The interrupt and Update share a single consumable decision.
        if (stage==-1 or stage==3015) and ai:GetNumber(740099)==3015 and ai:GetRandam_Int(1,100)<=60 then
            ai:GetNumber(740079)
            goal:ClearSubGoal()
            ai:GetNumber(743017)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3017,TARGET_ENE_0,9999,0,0)
            return true
        end
        if stage==-1 then return false end
        if stage==3080 then
            -- A fresh attack at the breath decision takes priority.
            if ai:IsInsideTargetEx(TARGET_ENE_0,TARGET_SELF,AI_DIR_TYPE_F,180,6) and ai:GetNumber(740087)==1 then
                goal:ClearSubGoal()
                ai:GetNumber(743019)
                goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3019,TARGET_ENE_0,9999,0,0)
                return true
            end
            if ai:GetDist(TARGET_ENE_0)>2 then
                local remain=ai:GetHpRate(TARGET_SELF)
                local sp=ai:GetSpRate(TARGET_SELF)
                if sp<remain then remain=sp end
                if remain<1 and ai:GetRandam_Int(1,100)<=(remain<0.5 and 60 or 30) then ai:GetNumber(740089) nextId=3040 end
            end
        elseif stage==3061 or stage==3067 then
            local r=ai:GetRandam_Int(1,100)
            if r<=20 then return false
            elseif r<=40 then nextId=3023 finish=3019
            elseif r<=60 then nextId=3019
            elseif r<=80 then nextId=3023 finish=3027
            else nextId=3080 end
        elseif stage==3015 then nextId=3016 finish=3019
        elseif stage==3016 then nextId=3019
        elseif stage==5201 then
            local r=ai:GetRandam_Int(1,100)
            if r<=30 then nextId=3061
            elseif r<=50 then nextId=3040 end
        elseif stage==5202 or stage==5203 then
            if ai:GetRandam_Int(1,100)<=50 then nextId=3061 end
        elseif stage==5204 then
            -- Legacy reserved step.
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
    -- Probe without consuming timer 4. On a miss the vanilla handler owns it.
    if not ai:IsLadderAct(TARGET_SELF) and ai:HasSpecialEffectId(TARGET_SELF,200004)
       and not ai:IsInterupt(INTERUPT_ShootImpact) and not ai:IsInterupt(INTERUPT_Damaged)
       and ai:GetNumber(740094)~=1 and ai:GetNumber(740095)~=1 then
        if Interupt_Use_Item(ai) and ai:IsFinishTimer(4) then
            local hp,sp=ai:GetHpRate(TARGET_SELF),ai:GetSpRate(TARGET_SELF)
            local chance=0
            if hp<0.5 or sp<0.5 then chance=60
            elseif hp<1 or sp<1 then chance=30 end
            if chance>0 and ai:GetRandam_Int(1,100)<=chance then
                ai:SetTimer(4,10)
                goal:ClearSubGoal()
                ai:GetNumber(743040)
                goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3040,TARGET_ENE_0,9999,0,0)
                return true
            end
        end
    end
    return native(self,ai,goal)
end

function Activate(self,ai,goal)
    local function native(self,ai,goal) end
    -- Replanning must not restart 3040 or replace a committed uppercut.
    if ai:GetNumber(740094)==1 then
        goal:AddSubGoal(GOAL_COMMON_Wait,0.1,TARGET_SELF,0,0,0)
        return
    end
    local pending=ai:GetNumber(740085)
    if pending>0 then
        ai:AddObserveSpecialEffectAttribute(TARGET_SELF,5025)
        ai:AddObserveSpecialEffectAttribute(TARGET_SELF,5028)
        ai:GetNumber(743040)
        goal:AddSubGoal(GOAL_COMMON_AttackTunableSpin,5,3040,pending==1 and TARGET_SELF or TARGET_ENE_0,9999,0,0,0,0)
        return
    end
    local upper=ai:GetNumber(740097)
    if upper==3015 or upper==3016 then
        ai:AddObserveSpecialEffectAttribute(TARGET_SELF,5025)
        if upper==3015 then
            ai:GetNumber(743016)
            goal:AddSubGoal(GOAL_COMMON_ComboRepeat,5,3016,TARGET_ENE_0,9999,0)
        end
        ai:GetNumber(743019)
        goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3019,TARGET_ENE_0,9999,0,0)
        return
    end
    return native(self,ai,goal)
end

function Update(self,ai,goal)
    -- Poll also covers collapse variants without a native AI interrupt.
    if ai:HasSpecialEffectId(TARGET_ENE_0,110125) or ai:HasSpecialEffectId(TARGET_ENE_0,109400) then
        ai:GetNumber(740071)
    else
        ai:GetNumber(740072)
    end
    local pending=ai:GetNumber(740084)
    if pending>0 then
        goal:ClearSubGoal()
        ai:GetNumber(743040)
        goal:AddSubGoal(GOAL_COMMON_AttackTunableSpin,5,3040,pending==1 and TARGET_SELF or TARGET_ENE_0,9999,0,0,0,0)
        return GOAL_RESULT_Continue
    elseif pending<0 then
        return GOAL_RESULT_Continue
    end
    local source=ai:GetNumber(740099)
    local follow=nil
    if source==3006 then follow=3008
    elseif source==3011 or source==3012 or source==3021 or source==3022 then follow=3010
    elseif source==3015 then follow=3017 end
    if follow then
        if ai:GetRandam_Int(1,100)<=60 then
            if source==3015 then ai:GetNumber(740079) end
            goal:ClearSubGoal()
            ai:GetNumber(740000+follow)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,follow,TARGET_ENE_0,9999,0,0)
            return GOAL_RESULT_Continue
        end
        return Update_Default_NoSubGoal(self,ai,goal)
    end
    if ai:IsInsideTargetEx(TARGET_ENE_0,TARGET_SELF,AI_DIR_TYPE_F,180,6) then
        if ai:GetNumber(740087)==1 then
            goal:ClearSubGoal()
            ai:GetNumber(743019)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3019,TARGET_ENE_0,9999,0,0)
            return GOAL_RESULT_Continue
        end
        if ai:GetNumber(740091)==1 then
            ai:AddObserveSpecialEffectAttribute(TARGET_SELF,5025)
            goal:ClearSubGoal()
            ai:GetNumber(743075)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3075,TARGET_ENE_0,9999,0,0)
            return GOAL_RESULT_Continue
        end
    end
    if ai:GetDist(TARGET_ENE_0)>1 and not ai:IsLadderAct(TARGET_SELF)
       and not ai:IsStartAttack() and ai:GetNumber(740094)~=1
       and ai:GetNumber(740095)~=1 and ai:GetNumber(740097)==0
       and ai:GetNumber(740098)==1 then
        local hp,sp=ai:GetHpRate(TARGET_SELF),ai:GetSpRate(TARGET_SELF)
        local sides=(hp<0.5 or sp<0.5) and 5 or 4
        if ai:GetRandam_Int(1,sides)~=1 then
            ai:GetNumber(740083)
            goal:ClearSubGoal()
            ai:GetNumber(743040)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3040,TARGET_ENE_0,9999,0,0)
            return GOAL_RESULT_Continue
        end
    end
    return Update_Default_NoSubGoal(self,ai,goal)
end

function LogicInterrupt(self,ai,goal)
    local function native(self,ai,goal) end
    if ai:IsInterupt(INTERUPT_ActivateSpecialEffect) then
        local effect=ai:GetSpecialEffectActivateInterruptType(0)
        if effect==110060 then
            if ai:GetStringIndexedNumber("EmmaDeathBreath")~=1 then
                ai:SetStringIndexedNumber("EmmaDeathBreath",1)
                ai:SetStringIndexedNumber("targetDeadFlag",1)
                if ai:GetNumber(740094)~=1 then
                    ai:GetNumber(740081)
                    goal:ClearSubGoal()
                    ai:GetNumber(743040)
                    goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3040,TARGET_ENE_0,9999,0,0)
                end
            end
            return true
        elseif effect==110015 then
            ai:GetNumber(740086)
            ai:SetStringIndexedNumber("EmmaDeathBreath",0)
            ai:SetStringIndexedNumber("targetDeadFlag",0)
        end
    end
    return native(self,ai,goal)
end
