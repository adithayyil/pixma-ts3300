/* Send one IVEC command via Canon's libcnbpnet30. argv[1]: CNCL_MakeCommand_* symbol. */
#include <stdio.h>
#include <string.h>
#include <dlfcn.h>
#include "libcnnet3.h"
#include "libcnnet3_url.h"
int main(int argc,char**argv){
  void *cl=dlopen("libcnbpcnclapicom2.so",RTLD_LAZY); if(!cl){fprintf(stderr,"dlopen: %s\n",dlerror());return 1;}
  int (*mk)(char*,unsigned,unsigned*)=dlsym(cl,argc>1?argv[1]:"CNCL_MakeCommand_GetStatusPrint");
  if(!mk){fprintf(stderr,"no sym\n");return 1;}
  char cmd[8192]; unsigned w=0; memset(cmd,0,sizeof cmd);
  int e=mk(cmd,sizeof cmd,&w); fprintf(stderr,"make=%d len=%u strlen=%zu\n",e,w,strlen(cmd));
  HCNNET3 h=CNNET3_Open();
  fprintf(stderr,"SetIF=%d ",CNNET3_SetIF(h,CNNET3_IFTYPE_HTTP));
  fprintf(stderr,"SetURL=%d ",CNNET3_SetURL(h,CNNET3_URL_CONTROL));
  fprintf(stderr,"SetIP=%d\n",CNNET3_SetIP(h,"127.0.0.1"));
  fprintf(stderr,"Write=%d\n",CNNET3_Write(h,(unsigned char*)cmd,strlen(cmd),CNNET3_FALSE));
  unsigned char buf[65536]; int flag=1, n=0;
  while(flag && n++<5){ unsigned long sz=sizeof buf; int r=CNNET3_Read(h,buf,&sz,&flag);
    fprintf(stderr,"Read=%d size=%lu flag=%d: %.*s\n",r,sz,flag,(int)(sz>200?200:sz),buf); if(r) break; }
  CNNET3_Close(h); return 0; }
