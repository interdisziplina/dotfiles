#!/usr/bin/python3 -I
# Made-up network counters: net.py FILE DEVICE. Speeds come from FILE.speed ("down up" in MB/s).
import sys,time,os
f,d=sys.argv[1:]; rx=tx=1e9; t=time.time()
while True:
    n=time.time()
    try: a,b=map(float,open(f+'.speed').read().split())
    except Exception: a=b=0
    rx+=a*1e6*(n-t); tx+=b*1e6*(n-t); t=n
    open(f+'.new','w').write(f"head\nhead\n  {d}: {int(rx)} 0 0 0 0 0 0 0 {int(tx)} 0 0 0 0 0 0 0\n"); os.rename(f+'.new',f); time.sleep(.05)
