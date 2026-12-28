// Observe live events, not wall-clock extrapolations from nominal animation times.
static Ptr playerModule(){
 __try{
  Ptr world=at<Ptr>(base+0x3D7A1E0);
  Ptr player=world?at<Ptr>(world+0x88):0;
  Ptr bag=player?at<Ptr>(player+0x1ff8):0;
  return bag?at<Ptr>(bag+0x18):0;
 }__except(EXCEPTION_EXECUTE_HANDLER){return 0;}
}
static std::atomic<int> sampledHP{-1},sampledSP{-1};
static void vitals(const char* source,int id){
 __try{
  Ptr d=playerModule();
  if(!d)return;
  int hp=at<int>(d+0x130),cap=at<int>(d+0x134),sp=at<int>(d+0x148),maxSp=at<int>(d+0x14c);
  if(cap<=0||cap>10000000||hp<0||hp>cap)return;
  int old=sampledHP.exchange(hp),prev=sampledSP.exchange(sp);
  if(old!=hp||prev!=sp||source[0]!='f')
   record("WOLF_VITALS,source=%s;id=%d;hp=%d;max=%d;sp=%d;maxSp=%d",source,id,hp,cap,sp,maxSp);
 }__except(EXCEPTION_EXECUTE_HANDLER){}
}
static void settlementEvent(Cursor* c){
 if(currentActor==2 && c->type==1){
  int judge=c->params?at<int>((Ptr)c->params+8):-1;
  record("EMMA_ATTACK,id=%d;judge=%d;from=%.5f;to=%.5f;begin=%d;end=%d",currentAnim,judge,c->from,c->to,int(c->begin),int(c->finish));
  vitals("blade",currentAnim);
 }
 if(currentActor!=1)return;
 int flag=(c->type==0||c->type==67)&&c->params?at<int>((Ptr)c->params):-1;
 bool protection=(c->type>=950&&c->type<=952)||(c->type==0&&(flag==67||flag==68||flag==94));
 bool broken=c->type==67&&(flag==110125||flag==109400||flag==109450||flag==109031);
 if(protection||broken)
  record("%s,id=%d;type=%u;flag=%d;from=%.5f;to=%.5f;begin=%d;end=%d",protection?"WOLF_PROTECT_TAE":"WOLF_BREAK_TAE",currentAnim,c->type,flag,c->from,c->to,int(c->begin),int(c->finish));
}
