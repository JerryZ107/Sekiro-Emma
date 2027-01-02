// Only a live 3040 frame acknowledges a request. Replanning can discard subgoals.
struct PendingBreath {
 int reason=0,tries=0;
 ULONGLONG until=0,next=0;
 void request(int value,ULONGLONG now){
  if(reason && now<=until && reason<=value)return;
  reason=value;tries=1;next=now+180;until=now+3500;
  record("BREATH_REQUEST,reason=%d",value);
 }
 void frame(ULONGLONG now){
  if(reason)record("BREATH_START,reason=%d;tries=%d;time=%llu",reason,tries,now);
  *this={};
 }
 int check(ULONGLONG now,bool planning){
  if(!reason)return 0;
  if(now>until){record("BREATH_EXPIRED,reason=%d",reason);*this={};return 0;}
  if(now<next && !planning)return -1;
  ++tries;next=now+220;
  record("BREATH_RETRY,reason=%d;tries=%d",reason,tries);
  return reason;
 }
};
static PendingBreath pendingBreath;
// Protected by chainLock. Only block new starts, never interrupt live recovery.
static bool postureBlocked=true;
static void updateBreathPosture(int remaining,int cap){
 postureBlocked=cap<=0 || remaining<0 || 5LL*remaining>=4LL*cap;
 if(postureBlocked)pendingBreath={};
}
// Caller holds chainLock. Keep active playback separate from AI eligibility.
static bool breathBlocked(ULONGLONG now){
 return (chain.hold.enabled && now<sheathUntil.load()) || postureBlocked || now<=breathUntil.load() || recovery.cooling(now);
}
// Reasons 4/5: collapse and guarded final dance hit. Merge overlapping requests.
static void forceBreath(int reason,ULONGLONG now,bool immediate){
 if(breathBlocked(now))return;
 if(pendingBreath.reason && now<=pendingBreath.until)return;
 pendingBreath={};
 pendingBreath.request(reason,now);
 if(!immediate){pendingBreath.next=now;pendingBreath.tries=0;}
}
