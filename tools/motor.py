"""Original hub-motor and tyre noise. Run at repo root with NumPy."""
import numpy as np, wave
from pathlib import Path
out=Path('scripts/viceglide_audio');out.mkdir(exist_ok=True)
sr=48000;n=19200;t=np.arange(n)/sr;freq=np.fft.rfftfreq(n,1/sr)
rng=np.random.default_rng(108079)
def noise(center,width):
    z=np.fft.rfft(rng.standard_normal(n))*np.exp(-.5*((freq-center)/width)**2)
    z[freq<55]=0
    x=np.fft.irfft(z);return x/x.std()
def wav(path,x):
    assert np.abs(x).max()<.98
    with wave.open(str(path),'wb') as w:
        w.setparams((1,2,sr,0,'NONE','NONE'));w.writeframes(np.rint(x*32767).astype('<i2').tobytes())
for i in range(37):
    v=i*3;f=83+3.45*v
    for a in 'ab':
        phase=2*np.pi*f*t+.22*np.sin(2*np.pi*(6+v*.08)*t)+rng.uniform(0,6.28)
        body=noise(f,9+.09*v)+.45*np.sin(phase)
        coils=.44*noise(2*f,17)+.18*noise(4*f+34,25)+.09*noise(990+6*v,43)
        tyre=.61*noise(235+2*v,122)+(.15+.003*v)*noise(1030+5*v,580)
        x=body+coils+tyre
        x=x*.125/x.std()*np.sin(np.pi*np.arange(n)/(n-1))
        wav(out/f'm{i:02}{a}.wav',x)
