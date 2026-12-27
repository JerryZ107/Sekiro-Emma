#include <vector>
static void traceTest(){
 QueryPerformanceFrequency(&freq);QueryPerformanceCounter(&startQ);
 logfile=fopen("sample.csv","w");assert(logfile);
 std::vector<unsigned char> player(0x2100),actor(0x2100),bag(0x100),ta(0x110),data(0x200),table(0x100),rows(72*5),payload(48*5),world(0x100);
 Ptr w=(Ptr)world.data();base=(Ptr)&w-0x3D7A1E0;
 *(Ptr*)(w+0x88)=(Ptr)player.data();
 *(Ptr*)(actor.data()+0x1ff8)=(Ptr)bag.data();
 *(Ptr*)(bag.data()+0x10)=(Ptr)ta.data();
 *(Ptr*)(bag.data()+0x18)=(Ptr)data.data();
 *(Ptr*)(ta.data()+0x10)=(Ptr)table.data();
 *(int*)(data.data()+0x130)=*(int*)(data.data()+0x134)=1000;
 *(int*)(table.data()+0x68)=5;*(Ptr*)(table.data()+0x70)=(Ptr)rows.data();
 int ids[]={3040,3061,3080,5202,5203},sizes[]={29,77,72,31,30};
 for(int i=0;i<5;i++){
  *(int*)(rows.data()+72*i+48)=ids[i];*(Ptr*)(rows.data()+72*i+8)=(Ptr)(payload.data()+48*i);
  *(int*)(payload.data()+48*i+32)=sizes[i];
 }
 number0=[](Ptr,int){return 0.f;};
 tick0=[](int id,float a,float b,float,Ptr){int jt=8;Cursor c={id==5202?0u:1u,0,&jt,a,b,1,0};inspectEvent(&c);};
 set0=[](Ptr d,int v){*(int*)(d+0x130)=v;};
 number(1,740000);number(1,740106);number(1,755202);
 tick(5202,0,.0167f,1.8f,(Ptr)actor.data());tick(3001,.1f,.1167f,1.f,(Ptr)player.data());
 setHP((Ptr)data.data(),900);
 tick(8000,0,.0167f,.7f,(Ptr)actor.data());
 assert(previousHP==900 && !lost && count>=10);
 drain();fclose(logfile);
}
