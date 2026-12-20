import {writeFileSync} from 'node:fs';

// The Last Lamp. Run with Node from the repository root.
// A waltz in B-flat, two measures per reader, then two for the host.
// Six independent stereo phrases with half a beat for the final release.
const rate = 24000, beat = .625, frames = rate * beat * 6;
const tau = Math.PI * 2, {sin, exp, tanh, min, sqrt} = Math;
const chords = {
  Bb: [46,53,58,62,65], Eb: [39,46,55,58,63], F: [41,48,57,60,63],
  Gm: [43,50,55,58,62], Cm: [48,55,58,63,67], BbF: [41,46,53,58,62]
};
// Tick positions count eighth notes, starting with the downbeat.
const parts = [
  ['Bb','F', [[0,65,2],[2,70,2],[4,74,1],[5,72,1],[6,69,3],[9,67,1],[10,65,1]]],
  ['Eb','F', [[0,67,3],[3,70,1],[4,75,2],[6,72,2],[8,69,1],[9,70,1],[10,72,1]]],
  ['Gm','F', [[0,74,3],[3,70,1],[4,67,2],[6,69,1],[7,72,1],[8,75,2],[10,72,1]]],
  ['BbF','Bb', [[0,74,2],[2,72,1],[3,70,1],[4,69,2],[6,70,4]]],
  ['Cm','Bb', [[0,75,2],[2,72,2],[4,69,1],[5,65,1],[6,70,4]]],
  ['F','Bb', [[0,69,1],[1,72,1],[2,77,2],[4,75,1],[5,74,1],[6,70,4]]]
];

// The Traveling Shelf, a six-eight round in G. Every lender has a
// question and every borrower an answer. A phrase is two bars long.
const pairs = [[0,1],[0,2],[1,0],[1,2],[2,0],[2,1]];
const questions = [
  [[0,67,1],[1,71,1],[2,74,1],[3,79,2],[5,78,1]],
  [[0,76,2],[2,74,1],[3,72,1],[4,71,2]],
  [[0,74,3],[3,69,1],[4,71,1],[5,72,1]]
];
const answers = [
  [[0,71,1],[1,69,1],[2,66,1],[3,67,2.5]],
  [[0,72,2],[2,71,1],[3,67,1],[4,64,1.5]],
  [[0,69,1],[1,72,1],[2,76,1],[3,74,2.5]]
];
const tonic = [[43,50,55,59,62],[48,55,60,64,67],[38,45,54,57,62]];
const dominant = [[38,45,54,60,62],[43,50,55,59,65],[45,52,55,61,64]];

function roundNotes(id,note) {
  const [a,b]=pairs[id];
  const chord=(tick,c,level)=>{
    note(3,tick,c[0],2.7,.26,-.04);
    note(1,tick+.08,c[1],2.2,.13,-.41);
    for(let i=2;i<5;i++) note(0,tick+.12+(i-2)*.048,c[i],1.8,level*(1-.12*(i-2)),.31);
  };
  for (const [town,bar,figure] of [[a,0,questions[a]],[b,6,answers[b]]]) {
    for (const [tick,pitch,span] of figure) {
      note(town,bar+tick,pitch,span*.87,[.325,.29,.21][town],[-.24,.24,.12][town]);
      if(span>=2 && town!==2) note(1,bar+tick+.97,pitch-12,.78,.095,.37);
    }
  }
  chord(0,tonic[a],.105);
  chord(3,tonic[a],.053);
  chord(6,dominant[b],.10);
  chord(9,tonic[b],.10);
  note(1,1.96,tonic[a][4]+12,.65,.073,.5);
  note(1,4.92,tonic[a][3]+12,.72,.065,-.36);
  note(0,8.05,dominant[b][2],.68,.093,-.42);
  note(1,9.2,tonic[b][3]+12,1.52,.084,.42);
}

function phrase(id,round) {
  let seed = 1887 + id;
  const random = () => (seed = (Math.imul(seed,1664525)+1013904223)>>>0)/4294967296;
  const left = new Float64Array(frames), right = new Float64Array(frames);
  function note(kind, tick, midi, span, gain, pan) {
    const at = Math.round((tick*beat/2 + .014 + random()*.01)*rate);
    const tone = 440 * 2**((midi-69)/12) * tau, dur = span*beat/2;
    const air = kind===2, bass = kind===3, harp = kind===1;
    const decay = bass ? 2.8 : harp ? 2.15 : 3.4;
    const phase = random()*tau, angle = (pan+1)*tau/8;
    const l = gain*Math.cos(angle), r = gain*sin(angle);
    const count = min(frames-at, Math.ceil((dur+.32)*rate));
    let hiss = 0;
    for (let i=0; i<count; i++) {
      const t=i/rate, tail=exp(-18*Math.max(0,t-dur));
      const v=tone*t, a=1-exp(-(air ? 22 : 390)*t);
      const x = v + (air ? .16*sin(31*t+phase)*min(1,3*t)-.48*(1-exp(-29*t)) : .13*(1-exp(-95*t)));
      hiss = hiss*.68 + (random()-.5)*.32;
      let sample;
      if (air) {
        sample=(sin(x)+.16*sin(2*x+.15)+.075*sin(3*x)+hiss*(.16+.46*exp(-16*t)))*(.81+.052*sin(31*t+phase));
      } else {
        const double = harp ? .34 : bass ? 0 : .22;
        sample=sin(x)+double*sin(x*1.003)+.44*sin(x*2.0005+.1)*exp(-3*t)
          +.23*sin(x*3.002+.33)*exp(-4.4*t)+.14*sin(4.007*x)*exp(-9*t)
          +.075*sin(x*6.018)*exp(-12*t)+.29*hiss*exp(-73*t);
        sample*=exp(-decay*t);
      }
      left[at+i]+=sample*l*a*tail;
      right[at+i]+=sample*r*a*tail;
    }
  }
  if(round) roundNotes(id,note);
  else {
    const entry=parts[id], voice=id%3;
    for (let bar=0;bar<2;bar++) {
      const c=chords[entry[bar]], pos=bar*6, last=bar===1 && id>=3;
      note(3,pos,c[0],last?4:2,.31,-.12);
      note(0,pos+.08,c[1],2,.12,.32);
      for(const tick of last?[0]:[2,4]) {
        for(let j=2;j<5;j++) note(0,pos+tick+.045*(j-2),c[j],last?4:1.5,.105-(j-2)*.014,-.44);
      }
      if(!last) note(1,pos+3.04,c[1]+12,.98,.068,.51);
      else for(let j=0;j<3;j++) note(1,pos+.36*j+1,c[j+2]+12,2,.083,.39);
    }
    for(const [tick,pitch,length] of entry[2]) {
      note(voice,tick,pitch,length*.88,[.33,.28,.215][voice],[-.16,.32,.09][voice]);
      if(voice===0 && length>=2) note(0,tick+1.03,pitch,.85,.16,-.22);
      if(id>=3 && tick===6) note(2,tick,62,3,.103,-.18);
    }
  }
  // Short, asymmetric room reflections. The fade also protects arbitrary splices.
  const pcm = new Int16Array(frames*2);
  for(let i=0;i<frames;i++) {
    if(i>=1061) {
      left[i]+=.17*right[i-809]+.115*left[i-1061];
      right[i]+=.18*left[i-965]+.11*right[i-677];
    }
    const edge = min(1,(frames-i-1)/4250);
    const amp = 30300*edge*edge*(3-2*edge);
    pcm[2*i]=Math.round(amp*tanh(1.48*left[i]));
    pcm[2*i+1]=Math.round(amp*tanh(1.48*right[i]));
  }
  return pcm;
}

function render(order,round=false) {
  const size=order.length*frames*4;
  const bytes = new Uint8Array(44+size), out=new DataView(bytes.buffer);
  const word=(i,n)=>out.setUint16(i,n,true), dword=(i,n)=>out.setUint32(i,n,true);
  const label=(i,s)=>[...s].forEach((c,k)=>bytes[i+k]=c.charCodeAt(0));
  label(0,"RIFF"); dword(4,size+36); label(8,"WAVEfmt "); dword(16,16);
  word(20,1); word(22,2); dword(24,rate); dword(28,rate*4); word(32,4); word(34,16);
  label(36,"data"); dword(40,size);
  let at=44;
  for(const id of order) {
    const block=phrase(id,round);
    let power=0,peak=0;
    for(const n of block) {
      peak=Math.max(peak,Math.abs(n));
      power+=n*n;
      out.setInt16(at,n,true); at+=2;
    }
    if(peak>30000 || sqrt(power/block.length)<1750 || block[0] || block[block.length-1])
      throw Error("Check phrase "+id+" peak "+peak+" power "+sqrt(power/block.length));
  }
  return bytes;
}

writeFileSync('audio/last_lamp.wav',render([0,1,2,3,4,5]));
writeFileSync('docs/last-lamp.wav',render([1,2,0,4]));

writeFileSync('audio/traveling_shelf.wav',render([0,1,2,3,4,5],true));
// Cottonwood to Red Bluff and back, then a lap via Silver Bend.
writeFileSync('docs/traveling-shelf.wav',render([2,0,3,4,1,5],true));
