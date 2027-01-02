-- Only replace the original EndureAttack decisions. Preserve other branches.
function Parry(ai, goal, rate, back)
    if ai:GetNumber(740075)>0 or ai:GetNumber(740096)==1 then return false end
    if ai:GetNumber(740037)==1 then return false end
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
    if dist<=reach then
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
    elseif dist<=reach+1 and r3<=back then
        goal:ClearSubGoal()
        ai:GetNumber(750000+5201)
        goal:AddSubGoal(GOAL_COMMON_SpinStep,1,5201,TARGET_ENE_0,0,AI_DIR_TYPE_B,0)
        return true
    else ai:GetNumber(740006) return false end
    local pick=ai:GetRandam_Int(1,10)
    ai:GetNumber(740100+pick)
    -- Until the first cut, never replace a sheath with a fresh 3080.
    if (pick==7 or pick==8) and ai:GetNumber(740038)==1 then return false end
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
        -- Decide at the step event. Leave the fallback to normal AI planning.
        local step=5203
        if pick==6 then step=5202 end
        ai:GetNumber(750000+step)
        goal:AddSubGoal(GOAL_COMMON_EndureAttack,0.3,step,TARGET_ENE_0,9999,0)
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
    if ai:GetNumber(740075)>0 then return false end
    -- During a draw neither native item punishment nor pending breath may
    -- take the action. Attack interrupts share the one-shot with Update.
    if ai:GetNumber(740096)==1 then
        if (ai:IsInterupt(INTERUPT_ParryTiming) or ai:IsInterupt(INTERUPT_Damaged) or ai:IsInterupt(INTERUPT_ShootImpact))
           and ai:GetNumber(740088)==1 then
            goal:ClearSubGoal()
            ai:GetNumber(743019)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3019,TARGET_ENE_0,9999,0,0)
            return true
        end
        if ai:IsInterupt(INTERUPT_UseItem) then ai:GetNumber(740097) end
        return false
    end
    if ai:GetStringIndexedNumber("EmmaDeathBreath")==2 then return false end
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
        if ai:GetNumber(740073)~=1 and ai:GetStringIndexedNumber("EmmaDeathBreath")~=1 then
            ai:GetNumber(740082)
            goal:ClearSubGoal()
            ai:GetNumber(743040)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3040,TARGET_ENE_0,9999,0,0)
        end
        return true
    end
    local parry=ai:IsInterupt(INTERUPT_ParryTiming)
    if parry and ai:GetNumber(740093)==1 then return false end
    if (parry or ai:IsInterupt(INTERUPT_Damaged) or ai:IsInterupt(INTERUPT_ShootImpact))
       and ai:GetNumber(740088)==1 then
        goal:ClearSubGoal()
        ai:GetNumber(743019)
        goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3019,TARGET_ENE_0,9999,0,0)
        return true
    end
    if parry then
        if ai:GetNumber(740092)==1 then
            ai:AddObserveSpecialEffectAttribute(TARGET_SELF,5025)
            goal:ClearSubGoal()
            ai:GetNumber(743075)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3075,TARGET_ENE_0,9999,0,0)
            return true
        end
        -- Give both dedicated counters first refusal, then keep a committed attack.
        if ai:GetNumber(740037)==1 then return false end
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
        local source=0
        if stage==-1 then source=ai:GetNumber(740099) end
        local ichimonjiLimit=3 -- 100% of the vanilla 3 m approach distance
        if (source==3015 or source==3016) and ai:GetDist(TARGET_ENE_0)<=ichimonjiLimit and ai:GetRandam_Int(1,100)<=50 then
            ai:GetNumber(740079)
            goal:ClearSubGoal()
            ai:GetNumber(743017)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3017,TARGET_ENE_0,9999,0,0)
            return true
        end
        -- Only the vanilla 8704 event owns the native 5025 -> 3020 follow-up.
        -- Missing, expired or not-yet-initialized bridge data must not restart a draw.
        if stage==-1 or stage==0 then return false end
        if stage==3080 then
            -- Old DLLs may still emit stage 3080. Only permit the quick cut.
            if ai:GetDist(TARGET_ENE_0)<=6 and ai:GetNumber(740087)==1 then
                goal:ClearSubGoal()
                ai:GetNumber(743019)
                goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3019,TARGET_ENE_0,9999,0,0)
                return true
            end
            return false
        elseif stage==-2 then return false
        elseif stage==3061 then
            local rank=ai:GetRandam_Int(1,ai:GetNumber(740040))
            local r=ai:GetNumber(740040+rank)
            if r==1 then nextId=3023 finish=3019
            elseif r==2 then nextId=3096 -- 3062 at 0.5 s, dance branch only
            elseif r==3 then nextId=3080
            elseif r==4 then
                if ai:GetDist(TARGET_ENE_0)>ichimonjiLimit then return false end
                nextId=3017
            elseif r==5 or r==6 then nextId=3019
            else return false end
        elseif stage==5201 then
            local r=ai:GetRandam_Int(1,100)
            if r<=30 then nextId=3061
            elseif r<=60 then nextId=3060 end
        elseif stage==5202 or stage==5203 then
            local danceChance=ai:GetSpRate(TARGET_SELF)<0.4 and 20 or 40
            local r=ai:GetRandam_Int(1,100)
            if r<=danceChance then nextId=3061
            elseif r<=60 then nextId=3060 end
        elseif stage==8704 then
            return native(self,ai,goal)
        else
            return false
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
       and ai:GetNumber(740073)~=1 and ai:GetNumber(740095)~=1 then
        if Interupt_Use_Item(ai) and ai:IsFinishTimer(4) then
            local chance=ai:GetSpRate(TARGET_SELF)<0.5 and 100 or 50
            if ai:GetRandam_Int(1,100)<=chance then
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
    -- Hold ownership precedes all ordinary replans, including a queued walk.
    if ai:GetNumber(740096)==1 then
        goal:ClearSubGoal()
        goal:AddSubGoal(GOAL_COMMON_Wait,0.1,TARGET_SELF,0,0,0)
        return
    end
    -- Act28 right walk (405003). Replan without approaching or rolling direction.
    if ai:GetStringIndexedNumber("EmmaDeathBreath")==2 then
        goal:AddSubGoal(GOAL_COMMON_SidewayMove,1.5,TARGET_ENE_0,1,40,true,true,-1)
        return
    end
    -- Replanning must not restart 3040.
    if ai:GetNumber(740094)==1 then
        goal:AddSubGoal(GOAL_COMMON_Wait,0.1,TARGET_SELF,0,0,0)
        return
    end
    -- Only the battle goal can arm the opener. Replan until the first live frame.
    if ai:GetNumber(740074)==1 then
        ai:GetNumber(743040)
        goal:AddSubGoal(GOAL_COMMON_AttackTunableSpin,5,3040,TARGET_SELF,9999,0,0,0,0)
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
    return native(self,ai,goal)
end

function Update(self,ai,goal)
    if ai:GetNumber(740075)>0 then return Update_Default_NoSubGoal(self,ai,goal) end
    if ai:GetNumber(740096)==1 then
        if ai:GetNumber(740087)==1 then
            goal:ClearSubGoal()
            ai:GetNumber(743019)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3019,TARGET_ENE_0,9999,0,0)
        elseif ai:GetNumber(740114)==1 then
            -- Discard queued follow-ups once. Let the current clip play.
            goal:ClearSubGoal()
            goal:AddSubGoal(GOAL_COMMON_Wait,3,TARGET_SELF,0,0,0)
        end
        return GOAL_RESULT_Continue
    end
    -- Death (110060) can precede revival standby (110010).
    if ai:GetStringIndexedNumber("EmmaDeathBreath")==2 then
        if ai:HasSpecialEffectId(TARGET_ENE_0,110010) then
            ai:SetStringIndexedNumber("EmmaDeathBreath",1)
            if ai:GetNumber(740073)~=1 then
                ai:GetNumber(740081)
                goal:ClearSubGoal()
                ai:GetNumber(743040)
                goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3040,TARGET_ENE_0,9999,0,0)
                return GOAL_RESULT_Continue
            end
        end
        return Update_Default_NoSubGoal(self,ai,goal)
    end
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
    local source,follow=ai:GetNumber(740099),nil
    if source==3006 then follow=3008
    elseif source==3011 or source==3012 or source==3021 or source==3022 then follow=3010
    elseif source==3017 or source==3010 then follow=3097
    elseif source==3015 or source==3016 or source==3013 then follow=3017 end
    if follow then
        -- 3097 starts 3010 at 0.5 s. Consume the decision even out of range.
        if (follow==3010 or follow==3017 or follow==3097) and ai:GetDist(TARGET_ENE_0)>3 then
            return Update_Default_NoSubGoal(self,ai,goal)
        end
        local chance=follow==3017 and 50 or 60
        if ai:GetRandam_Int(1,100)<=chance then
            if source==3015 or source==3016 then ai:GetNumber(740079) end
            goal:ClearSubGoal()
            ai:GetNumber(740000+follow)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,follow,TARGET_ENE_0,9999,0,0)
            return GOAL_RESULT_Continue
        end
        return Update_Default_NoSubGoal(self,ai,goal)
    end
    if ai:GetDist(TARGET_ENE_0)<=6 then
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
    if not ai:IsLadderAct(TARGET_SELF)
       and not ai:IsStartAttack() and ai:GetNumber(740073)~=1
       and ai:GetNumber(740095)~=1 then
        local d=ai:GetDist(TARGET_ENE_0)
        -- Native polling controls timing. Only Lua selects the posture-based odds.
        local due=ai:GetNumber(d<=2 and 740111 or (d<4 and 740112 or 740113))>0
        local low=ai:GetSpRate(TARGET_SELF)<0.5
        local chance=low and 80 or (d<4 and 40 or 30)
        if due and ai:GetRandam_Int(1,100)<=chance then
            goal:ClearSubGoal()
            ai:GetNumber(743040)
            goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3040,TARGET_ENE_0,9999,0,0)
            return GOAL_RESULT_Continue
        end
    end
    return Update_Default_NoSubGoal(self,ai,goal)
end

-- 740073 covers posture, live playback and cooldown. 740094 only means live playback.
function LogicInterrupt(self,ai,goal)
    local function native(self,ai,goal) end
    if ai:IsInterupt(INTERUPT_ActivateSpecialEffect) then
        local effect=ai:GetSpecialEffectActivateInterruptType(0)
        if effect==110060 then
            if ai:GetStringIndexedNumber("EmmaDeathBreath")==0 then
                local standby=ai:HasSpecialEffectId(TARGET_ENE_0,110010)
                ai:SetStringIndexedNumber("EmmaDeathBreath",standby and 1 or 2)
                ai:SetStringIndexedNumber("targetDeadFlag",1)
                if not standby then
                    ai:GetNumber(740086)
                    goal:ClearSubGoal()
                    goal:AddSubGoal(GOAL_COMMON_SidewayMove,1.5,TARGET_ENE_0,1,40,true,true,-1)
                elseif ai:GetNumber(740073)~=1 then
                    ai:GetNumber(740081)
                    goal:ClearSubGoal()
                    ai:GetNumber(743040)
                    goal:AddSubGoal(GOAL_COMMON_ComboFinal,5,3040,TARGET_ENE_0,9999,0,0)
                end
            end
            return true
        elseif effect==110015 then
            -- Consume the down flag before rolling so duplicate notifications cannot reroll.
            if ai:GetStringIndexedNumber("EmmaDeathBreath")==0 then return true end
            ai:GetNumber(740086)
            ai:SetStringIndexedNumber("EmmaDeathBreath",0)
            ai:SetStringIndexedNumber("targetDeadFlag",0)
            ai:SetStringIndexedNumber("TargetDeadFlag",0)
            goal:ClearSubGoal()
            if ai:GetRandam_Int(1,3)==1 then
                -- Emma's local Attack3098 state fires the native reaction on entry.
                goal:AddSubGoal(GOAL_COMMON_EndureAttack,0.3,3098,TARGET_ENE_0,9999,0)
                ai:GetNumber(760160)
            end
            return true
        end
    end
    return native(self,ai,goal)
end

-- Stock Kengeki09 can queue 3040 directly behind 5201. While blocked,
-- keep the stock no-breath branch without spending its 30-second timer.
function Kengeki09(ai,goal,unused)
    local function native(ai,goal,unused) end
    if ai:GetNumber(740073)~=1 then return native(ai,goal,unused) end
    goal:ClearSubGoal()
    goal:AddSubGoal(GOAL_COMMON_ComboRepeat,1,5201,TARGET_ENE_0,9999,0,0)
    ai:SetNumber(5,1)
end
