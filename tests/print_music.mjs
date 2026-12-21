import {writeFileSync} from 'node:fs';

// Run node tests/print_music.mjs from the project root.
// Two settings of the same eight-bar tune in D. Six eighths per bar,
// grouped in two for the railway and three for the lantern projection.
function score(night) {
  const rate = 24000, tick = night ? .3125 : .21875;
  const size = (48*tick+1.5)*rate;
  const left = new Float64Array(size), right = new Float64Array(size);
  const {sin,exp,PI,sqrt,min,max,tanh} = Math;
  const tau = 2*PI;
  function note(start, pitch, hold, amp, pan, voice) {
    const omega = tau*440*2**((pitch-69)/12);
    const at = Math.round(rate*start*tick);
    const length = hold*tick;
    const tail = [.43,.075,1.36,.22][voice];
    const n = min(Math.ceil((length+tail)*rate),size-at);
    const l = amp*sqrt(.5-.5*pan), r = amp*sqrt(.5+.5*pan);
    for (let i=0;i<n;i++) {
      const t = i/rate, p = omega*t;
      const release = exp(-6*max(0,t-length)/tail);
      let wave;
      if (voice===0) {
        // Paired strings, a slightly sharp second course.
        wave = (.52*sin(p)+.48*sin(p*1.0023)+
          exp(-9*t)*(.38*sin(2.001*p)+.24*sin(3.003*p)+.16*sin(5.01*p)))*exp(-3.65*t);
      } else if (voice===1) {
        // Flute with a small upward scoop and delayed vibrato.
        const f = p - .00038*omega*(1-exp(-42*t)) + .00014*omega*min(1,t*3)*sin(32*t);
        wave = (sin(f)+.14*sin(2*f)+.085*sin(3*f))*(1-exp(-50*t))*min(1,(length+.016-t)/.07);
        if(t>length+.016) wave=0;
      } else if (voice===2) {
        // Felt hammers on small steel bars.
        wave = (sin(p)+.19*sin(2.008*p)*exp(-4*t)+.22*sin(4.13*p)*exp(-11*t))*exp(-1.94*t);
      } else {
        wave = (sin(p+.31*(1-exp(-40*t)))+.37*sin(2*p)+.12*sin(3*p))*exp(-2.88*t);
      }
      const v = wave*min(1,t/(voice===3?.008:.002))*release;
      left[at+i]+=v*l;
      right[at+i]+=v*r;
    }
  }
  const chords = [[38,57,62,66],[35,54,59,62],[43,55,59,62],[45,57,61,64],
                  [38,57,62,66],[43,55,59,62],[45,55,61,64],[38,57,62,66]];
  const tune = [
    [[66,2],[69,1],[74,2],[73,1]], [[71,3],[66,2],[64,1]],
    [[62,1],[67,1],[71,1],[74,2],[71,1]], [[69,4],[64,1],[65,1]],
    [[66,2],[69,1],[74,1],[76,1],[78,1]], [[79,3],[76,2],[74,1]],
    [[73,1],[71,1],[69,1],[64,2],[61,1]], [[62,5]]
  ];
  for(let bar=0;bar<8;bar++){
    const at=6*bar, chord=chords[bar];
    note(at,chord[0],bar===7?5:2.5,.39,-.08,3);
    if(bar!==7) note(at+(night?4:3),chord[0]+(bar===1?12:7),1.4,.24,.06,3);
    let pos=0;
    for(const [pitch,duration] of tune[bar]){
      const time=at+pos+.034;
      if(night){
        note(time,pitch+12,duration,.27,.22,2);
        note(time+.028,pitch,duration*.94,.19,-.18,1);
      } else {
        note(time,pitch,duration*.93,.30,.15,1);
        if(duration>1) note(time+.04,pitch+12,1.25,.21,-.32,0);
      }
      pos+=duration;
    }
    const pattern=night?[1,2,3,2,3,2]:[1,3,2,1,2,3];
    for(let i=0;i<(bar===7?4:6);i++){
      note(at+i+.018*(i%2),chord[pattern[i]],night?2.5:1.4,
           (night?.20:.28)*(i%3===0?1:.72),i%2?-.49:.43,0);
    }
    if(bar===7) note(at+3,74,2,.22,.34,2);
  }
  const bytes=new Uint8Array(44+size*4), v=new DataView(bytes.buffer);
  const word=(n,x)=>v.setUint16(n,x,true), dword=(n,x)=>v.setUint32(n,x,true);
  const tag=(n,s)=>[...s].forEach((c,i)=>bytes[n+i]=c.charCodeAt(0));
  tag(0,'RIFF');dword(4,bytes.length-8);tag(8,'WAVEfmt ');dword(16,16);word(20,1);
  word(22,2);dword(24,rate);dword(28,4*rate);word(32,4);word(34,16);
  tag(36,'data');dword(40,size*4);
  for(let i=0;i<size;i++){
    for(const [channel,a,b] of [[0,left,right],[1,right,left]]){
      const delay=channel?2069:1709;
      if(i>=delay)a[i]+=.16*b[i-delay];
      if(i>=3791)a[i]+=.115*a[i-3791];
      const value=tanh(1.12*a[i])*min(1,(size-1-i)/2400);
      v.setInt16(44+i*4+channel*2,Math.round(31600*value),true);
    }
  }
  return bytes;
}

writeFileSync('audio/paper_creek.wav',score(false));
writeFileSync('audio/glass_moon.wav',score(true));
