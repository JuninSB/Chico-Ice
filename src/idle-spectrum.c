#include <pulse/simple.h>
#include <fftw3.h>
#include <stdio.h>
#include <math.h>
#define N 2048
int main(void){
 pa_sample_spec spec={PA_SAMPLE_FLOAT32NE,48000,1};
 pa_buffer_attr attr={-1,-1,-1,-1,N*4};
 pa_simple *s=pa_simple_new(NULL,"Ice Idle",PA_STREAM_RECORD,"@DEFAULT_MONITOR@","Spectrum",&spec,NULL,&attr,NULL);
 if(!s)return 1;
 float samples[N]; double x[N],window[N],level[48]={0};
 fftw_complex y[N/2+1];
 fftw_plan plan=fftw_plan_dft_r2c_1d(N,x,y,FFTW_ESTIMATE);
 for(int i=0;i<N;i++)window[i]=0.5-0.5*cos(2*M_PI*i/N);
 while(pa_simple_read(s,samples,sizeof samples,NULL)==0){
  for(int i=0;i<N;i++)x[i]=samples[i]*window[i];
  fftw_execute(plan);
  for(int j=0;j<48;j++){
   double peak=0;
   for(int i=pow(800,j/48.);i<pow(800,(j+1)/48.);i++)peak=fmax(peak,hypot(y[i][0],y[i][1]));
   level[j]=fmax(level[j]*.78,fmin(255,255*log1p(peak*3)/6));
   printf("%d%c",(int)level[j],j==47?'\n':',');
  }
  fflush(stdout);
 }
}
