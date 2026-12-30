#!/usr/bin/python3
# A made-up music player on the test session's bus. LEN: length in microseconds.
import os, dbus, dbus.service, sys, time
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib
DBusGMainLoop(set_as_default=True); bus=dbus.SessionBus(); P='org.mpris.MediaPlayer2.Player'; R='org.mpris.MediaPlayer2'
n=dbus.service.BusName(R+'.fake',bus)
class F(dbus.service.Object):
    st='Playing'; base=60.0; t=time.time(); track=1
    def pos(s): return s.base+(time.time()-s.t if s.st=='Playing' else 0)
    def meta(s): return dbus.Dictionary({'mpris:trackid':dbus.ObjectPath('/t/%d'%s.track),'mpris:length':dbus.Int64(int(os.environ.get('LEN','200000000'))),'xesam:title':'Trans Europa Express, Piece %d'%s.track,'xesam:artist':dbus.Array(['Test Orchestra'],signature='s')},signature='sv')
    def props(s,i): return {'PlaybackStatus':s.st,'Metadata':s.meta(),'Position':dbus.Int64(s.pos()*1e6),'Rate':1.0,'MinimumRate':1.0,'MaximumRate':1.0,'Volume':1.0,'CanGoNext':True,'CanGoPrevious':False,'CanPlay':True,'CanPause':True,'CanSeek':True,'CanControl':True} if i==P else {'Identity':'Fake','CanQuit':False,'CanRaise':False,'HasTrackList':False,'DesktopEntry':'fake','SupportedUriSchemes':dbus.Array([],signature='s'),'SupportedMimeTypes':dbus.Array([],signature='s')}
    @dbus.service.method(dbus.PROPERTIES_IFACE,in_signature='ss',out_signature='v')
    def Get(s,i,p): return s.props(i)[p]
    @dbus.service.method(dbus.PROPERTIES_IFACE,in_signature='s',out_signature='a{sv}')
    def GetAll(s,i): return s.props(i)
    @dbus.service.signal(dbus.PROPERTIES_IFACE,signature='sa{sv}as')
    def PropertiesChanged(s,i,c,v): pass
    @dbus.service.signal(P,signature='x')
    def Seeked(s,p): pass
    def ch(s): d=s.props(P); print('->',s.st,s.track,round(s.pos()),flush=True); s.PropertiesChanged(P,{k:d[k] for k in('PlaybackStatus','Metadata')},[])
    def set(s,st): s.base=s.pos(); s.t=time.time(); s.st=st; s.ch()
    @dbus.service.method(P)
    def PlayPause(s): s.set('Paused' if s.st=='Playing' else 'Playing')
    @dbus.service.method(P)
    def Play(s): s.set('Playing')
    @dbus.service.method(P)
    def Pause(s): s.set('Paused')
    @dbus.service.method(P)
    def Next(s): s.track+=1; s.base=0; s.t=time.time(); s.ch(); s.Seeked(0)
    @dbus.service.method(P,in_signature='ox')
    def SetPosition(s,o,x): s.base=x/1e6; s.t=time.time(); print('-> seek',round(s.base),flush=True); s.Seeked(x)
    @dbus.service.method(P,in_signature='x')
    def Seek(s,x): s.base=s.pos()+x/1e6; s.t=time.time(); print('-> seek',round(s.base),flush=True); s.Seeked(int(s.base*1e6))
f=F(bus,'/org/mpris/MediaPlayer2'); GLib.MainLoop().run()
