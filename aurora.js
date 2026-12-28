(() => {
  const reduced = matchMedia('(prefers-reduced-motion: reduce)');
  const small = matchMedia('(max-width: 820px)');
  const canvas = document.getElementById('aurora-canvas');
  const progress = document.getElementById('motionProgress');
  if (!canvas) return;
  const ctx = canvas.getContext('2d',{alpha:false});
  if (!ctx) return;
  const hero = document.querySelector('.hero');
  const about = document.querySelector('.about-image');
  const sections = [...document.querySelectorAll('main section[id], main .clinical[id]')];
  const navLinks = [...document.querySelectorAll('.menu-links a[href^="#"]')];
  let w=1,h=1,dpr=1,scroll=scrollY,smooth=scrollY,px=.5,py=.5,sx=.5,sy=.5,last=0,clock=0,raf=0,active=true;
  const clamp=(x,a=0,b=1)=>Math.min(b,Math.max(a,x));
  const lerp=(a,b,t)=>a+(b-a)*t;
  const ease=t=>t*t*(3-2*t);
  const stops=()=>[0, document.getElementById('especialidades')?.offsetTop ?? h, document.getElementById('modalidades')?.offsetTop ?? 2*h, document.getElementById('primeiro-encontro')?.offsetTop ?? 3*h,document.getElementById('contato')?.offsetTop ?? 4*h];
  let marks=stops();
  function resize(){
    w=innerWidth;h=innerHeight;dpr=Math.min(devicePixelRatio||1,small.matches?1.15:1.5);canvas.width=Math.round(w*dpr);canvas.height=Math.round(h*dpr);ctx.setTransform(dpr,0,0,dpr,0,0);marks=stops();if(reduced.matches)draw(0);
  }
  function scene(s){
    const v=s+h*.35;let i=0;
    while(i<marks.length-2 && v>marks[i+1])i++;
    return [i,ease(clamp((v-marks[i])/Math.max(h*.5,marks[i+1]-marks[i])))];
  }
  function shape(mode,t,l,time){
    const phase=time*.32+l*.88;
    const wave=Math.sin(t*5.8+phase*.42);
    const fade=Math.sin(Math.PI*t);
    if(mode===0){return [1.24-1.31*t, .04+.9*t + .28*Math.sin(t*5.15+1.1)*fade + l*(.095+.24*fade)+.018*Math.sin(t*7+phase)]}
    if(mode===1){return [1.16-1.35*t+.075*Math.sin(t*4+l),.57+.25*Math.sin(t*6.8+phase)+l*(.1+.24*fade)]}
    if(mode===2){let a=-1.1+t*Math.PI*2.2;return [.71+(.32+.075*l)*Math.cos(a),.51+(.42+.08*l)*Math.sin(a+.13*Math.sin(time*.26))+l*.055+wave*.014]}
    if(mode===3){return [-.16+1.37*t,.68-.33*Math.sin(t*3.7+.9)+l*(.065+.22*fade)+wave*.026]}
    return [.5+(.22+.15*t+.04*l)*Math.cos(t*6.283+l*.8+time*.12),.51+(.35+.15*t+.045*l)*Math.sin(t*6.283+l*.65+time*.12)];
  }
  function glow(x,y,rx,ry,color,alpha){
    ctx.save();ctx.translate(x,y);ctx.scale(rx,ry);const g=ctx.createRadialGradient(0,0,0,0,0,1);g.addColorStop(0,color.replace('ALPHA',String(alpha)));g.addColorStop(.45,color.replace('ALPHA',String(alpha*.6)));g.addColorStop(1,color.replace('ALPHA','0'));ctx.fillStyle=g;ctx.fillRect(-1,-1,2,2);ctx.restore();
  }
  function draw(time){
    const [mode,blend]=scene(smooth);const mx=(sx-.5)*.055,my=(sy-.5)*.055;
    ctx.globalCompositeOperation='source-over';ctx.fillStyle='#071b35';ctx.fillRect(0,0,w,h);
    const gx=lerp(w*.83,w*.58,blend*.6)+mx*w,gy=h*(.32+.17*Math.sin(mode*.8)+my);
    glow(gx,gy,w*.78,h*.84,'rgba(30,117,211,ALPHA)',.64);
    glow(w*(.91+.035*Math.sin(time*.22)),h*(.3+.12*Math.cos(time*.24)),w*.45,h*.6,'rgba(91,188,250,ALPHA)',.46);
    glow(w*.3,h*.83,w*.65,h*.4,'rgba(24,84,174,ALPHA)',.24);
    ctx.globalCompositeOperation='screen';
    // Layered atmospheric beams are softly blurred and travel along the same scroll path.
    if(!small.matches){
      for(let layer=0;layer<3;layer++){
        ctx.beginPath();
        for(let j=0;j<=50;j++){
          let t=j/50,l=(layer-1)*.36,a=shape(mode,t,l,time),b=shape(Math.min(4,mode+1),t,l,time);
          let x=(lerp(a[0],b[0],blend)+mx)*w,y=(lerp(a[1],b[1],blend)+my)*h;
          if(j===0)ctx.moveTo(x,y);else ctx.lineTo(x,y);
        }
        let beam=ctx.createLinearGradient(w*.15,h*.85,w*.98,h*.1);
        beam.addColorStop(0,'rgba(24,84,174,0)');beam.addColorStop(.4,'rgba(71,155,238,.08)');beam.addColorStop(.75,'rgba(138,211,255,.18)');beam.addColorStop(1,'rgba(204,236,255,.26)');
        ctx.save();ctx.lineWidth=45+layer*30;ctx.lineCap='round';ctx.shadowBlur=65;ctx.shadowColor='rgba(114,192,255,.4)';ctx.strokeStyle=beam;ctx.stroke();ctx.restore();
      }
    }
    const count=small.matches?47:88,segments=small.matches?36:57;
    const center=(small.matches?.12:0);
    for(let k=0;k<count;k++){
      const l=(k/(count-1)-.5)*2; const opacity=.07+.29*Math.pow(1-Math.abs(l),1.6);
      ctx.beginPath();
      for(let j=0;j<=segments;j++){
        const t=j/segments, a=shape(mode,t,l,time),b=shape(Math.min(4,mode+1),t,l,time);
        const x=(lerp(a[0],b[0],blend)+mx+center)*w,y=(lerp(a[1],b[1],blend)+my)*h;
        if(j===0)ctx.moveTo(x,y);else ctx.lineTo(x,y);
      }
      let g=ctx.createLinearGradient(0,h*.87,w,h*.12);g.addColorStop(0,'rgba(25,82,183,0)');g.addColorStop(.32,'rgba(71,145,238,'+(opacity*.5)+')');g.addColorStop(.67,'rgba(136,209,255,'+opacity+')');g.addColorStop(1,'rgba(210,239,255,'+(opacity*.72)+')');ctx.strokeStyle=g;ctx.lineWidth=k%9===0?1.5:.65;ctx.stroke();
    }
    // A soft moving band behind the precise fibre lines.
    ctx.globalCompositeOperation='screen';
    for(let k=0;k<5;k++){let l=(k-2)*.16;ctx.beginPath();for(let j=0;j<=48;j++){let t=j/48,a=shape(mode,t,l,time),b=shape(Math.min(4,mode+1),t,l,time);let x=(lerp(a[0],b[0],blend)+mx+center)*w,y=(lerp(a[1],b[1],blend)+my)*h;if(j===0)ctx.moveTo(x,y);else ctx.lineTo(x,y)}ctx.lineWidth=14+k*7;ctx.strokeStyle='rgba(106,182,255,0.032)';ctx.stroke()}
    ctx.globalCompositeOperation='source-over';
    // Sparing drifting glints keep the motion organic without competing with text.
    for(let k=0;k<16;k++){const t=(k*.159+time*.013)%1,l=Math.sin(k*7.3)*.82,a=shape(mode,t,l,time),b=shape(Math.min(4,mode+1),t,l,time),x=(lerp(a[0],b[0],blend)+mx+center)*w,y=(lerp(a[1],b[1],blend)+my)*h;let r=1.1+(k%4)*.53;ctx.globalAlpha=.18+.22*Math.sin(t*Math.PI);ctx.fillStyle='#b7dcf5';ctx.beginPath();ctx.arc(x,y,r,0,Math.PI*2);ctx.fill()}
    ctx.globalAlpha=1;
  }
  function motion(){
    if(progress)progress.style.transform='scaleX('+clamp(scroll/Math.max(1,document.documentElement.scrollHeight-h))+')';
    if(hero && !small.matches){hero.style.setProperty('--hero-shift',clamp(smooth/h,0,1)*-30+'px')}
    if(about&&!small.matches){let r=about.getBoundingClientRect();about.style.setProperty('--parallax-shift',clamp((r.top+r.height*.5-h*.5)*.036,-20,20)+'px')}
    let current='';for(const section of sections){if(section.getBoundingClientRect().top<h*.38) current=section.id;}
    for(const link of navLinks)link.classList.toggle('active',link.hash==='#'+current)
  }
  function loop(ts) {
    if(!active)return;
    const dt=Math.min(50,ts-last||16);last=ts;clock+=dt/1000;
    smooth+=(scroll-smooth)*(1-Math.exp(-dt/145));sx+=(px-sx)*.055;sy+=(py-sy)*.055;
    draw(clock);motion();raf=requestAnimationFrame(loop);
  }
  addEventListener('scroll',()=>{scroll=scrollY;if(reduced.matches){smooth=scroll;draw(0);motion()}},{passive:true});
  addEventListener('pointermove',e=>{if(e.pointerType!=='touch'){px=e.clientX/w;py=e.clientY/h}},{passive:true});
  addEventListener('resize',resize,{passive:true});
  document.addEventListener('toggle',()=>{marks=stops()},true);
  document.querySelectorAll('#modalidades .theme-card').forEach(card=>{
    card.addEventListener('pointermove',e=>{if(e.pointerType==='touch'||reduced.matches||small.matches)return;let r=card.getBoundingClientRect();card.style.setProperty('--tilt-y',((e.clientX-r.left)/r.width-.5)*5+'deg');card.style.setProperty('--tilt-x',((e.clientY-r.top)/r.height-.5)*-5+'deg')})
    card.addEventListener('pointerleave',()=>{card.style.setProperty('--tilt-x','0deg');card.style.setProperty('--tilt-y','0deg')});
  });
  function start(){cancelAnimationFrame(raf);active=!document.hidden&&!reduced.matches;if(active){last=performance.now();raf=requestAnimationFrame(loop)}else{smooth=scroll;draw(0);motion()}}
  document.addEventListener('visibilitychange',start);reduced.addEventListener('change',start);resize();start();addEventListener('load',()=>{marks=stops()});
})();
