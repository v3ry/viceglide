// Optional MR01 camera adapter. DirectInput 8 + XInput, Windows 11, VISE 1.2.
// Only the two relative motion axes and the right stick leave this module.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#define DIRECTINPUT_VERSION 0x0800
#include <dinput.h>
#include <Xinput.h>
#include <vise.hpp>
#include <atomic>
#include <algorithm>
#include <cmath>
#include <cstdio>

namespace mr01 {
static int stick(SHORT v) noexcept {return std::clamp(int(v)*1000/32767,-1000,1000);}
struct Input {
    IDirectInput8W* api{};
    IDirectInputDevice8W* mouse{};
    HWND window{};
    bool active{};
    ULONGLONG retry{},scan{};
    DWORD slot=XUSER_MAX_COUNT;
    bool start() noexcept {
        return SUCCEEDED(DirectInput8Create(GetModuleHandleW(nullptr),DIRECTINPUT_VERSION,
                   IID_IDirectInput8W,reinterpret_cast<void**>(&api),nullptr)) && api;
    }
    void pause() noexcept {
        if (mouse && active) mouse->Unacquire();
        active=false;
    }
    void stop() noexcept {
        pause();
        if (mouse) mouse->Release();
        if (api) api->Release();
        mouse=nullptr;window=nullptr;api=nullptr;retry=scan=0;slot=XUSER_MAX_COUNT;
    }
    bool prepare(HWND w) noexcept {
        if (!api || !w) return false;
        if (!mouse && FAILED(api->CreateDevice(GUID_SysMouse,&mouse,nullptr))) return false;
        if (!mouse) return false;
        if (w!=window) {
            pause();window=nullptr;
            if (FAILED(mouse->SetDataFormat(&c_dfDIMouse2)) ||
                FAILED(mouse->SetCooperativeLevel(w,DISCL_FOREGROUND|DISCL_NONEXCLUSIVE))) return false;
            window=w;
        }
        if (active) return true;
        if (FAILED(mouse->Acquire())) return false;
        active=true;
        // Flush the first frame after mounting, a pause, or a focus change.
        DIMOUSESTATE2 discard{};
        mouse->GetDeviceState(sizeof(discard),&discard);
        return true;
    }
    int read(HWND w,ULONGLONG now,int& dx,int& dy,int& rx,int& ry) noexcept {
        dx=dy=rx=ry=0;int mask=0;
        if (now>=retry) {
            DIMOUSESTATE2 m{};
            if (prepare(w) && SUCCEEDED(mouse->GetDeviceState(sizeof(m),&m))) {
                mask|=1;
                if (m.lX>=-2048 && m.lX<=2048 && m.lY>=-2048 && m.lY<=2048) {dx=int(m.lX);dy=int(m.lY);}
            } else {pause();retry=now+250;}
        }
        XINPUT_STATE pad{};
        if (slot<XUSER_MAX_COUNT && XInputGetState(slot,&pad)!=ERROR_SUCCESS) slot=XUSER_MAX_COUNT;
        if (slot==XUSER_MAX_COUNT && now>=scan) {
            scan=now+1200;
            for (DWORD i=0;i<XUSER_MAX_COUNT;i++) if (XInputGetState(i,&pad)==ERROR_SUCCESS) {slot=i;break;}
        }
        if (slot<XUSER_MAX_COUNT) {
            rx=stick(pad.Gamepad.sThumbRX);ry=stick(pad.Gamepad.sThumbRY);mask|=2;
        }
        return mask;
    }
};
static Input input;
static std::atomic<bool> requested{};
static ULONGLONG last{},heartbeat{};
static vise_handle_t sub{},timer{};
static void VISE_CALL poll(void*,vise_str_view_t,vise_str_view_t) noexcept {requested.store(true);}
static void VISE_CALL tick(void* ctx,double) noexcept {
    if (!requested.exchange(false)) {input.pause(); return;}
    DWORD pid=0;
    const HWND w=GetForegroundWindow();
    GetWindowThreadProcessId(w,&pid);
    if (!w || pid!=GetCurrentProcessId()) { input.pause(); return; }
    const auto now=GetTickCount64();
    if (now-last>125) input.pause();
    last=now;
    int x,y,rx,ry;
    const int devices=input.read(w,now,x,y,rx,ry);
    if (x==0 && y==0 && rx*rx+ry*ry<40000 && now<heartbeat) return;
    heartbeat=now+1000;
    char payload[128]{};
    int len=std::snprintf(payload,sizeof(payload),R"({"x":%d,"y":%d,"rx":%d,"ry":%d,"devices":%d})",x,y,rx,ry,devices);
    if (len>0 && len<int(sizeof(payload))) {
        vise::Host api(static_cast<const vise_host_api_v1*>(ctx));
        (void)api.emit_event("mr01.look.axes",std::string_view(payload,size_t(len)),VISE_EVENT_EMIT_EXCLUDE_SELF);
    }
}
} // namespace mr01

VISE_PLUGIN_ENTRY(const vise_host_api_v1* host,vise_plugin_info_v1* info) {
    vise::Host api(host);
    if (auto rc=api.check();rc!=VISE_OK) return rc;
    if (auto rc=vise::fill_info(info,"mr01-look","0.9.3","v3ry");rc!=VISE_OK) return rc;
    if (!api.has_events()) return VISE_ERR_NOT_SUPPORTED;
    if (!mr01::input.start()) {
        mr01::input.stop(); api.log(VISE_LOG_WARN,"MR01 look: DirectInput unavailable; XInput / script only");
    }
    auto rc=api.subscribe_event("mr01.look.poll",mr01::poll,nullptr,&mr01::sub);
    if (rc==VISE_OK) rc=api.register_tick(mr01::tick,const_cast<vise_host_api_v1*>(host),&mr01::timer);
    if (rc!=VISE_OK) {
        if (mr01::sub.id) (void)api.unsubscribe_event(mr01::sub);
        mr01::sub={}; mr01::input.stop();return rc;
    }
    api.log(VISE_LOG_INFO,"MR01 look 0.9.3: DirectInput / XInput adapter ready");
    return VISE_OK;
}
VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* host) {
    // VISE removes all plugin-owned callbacks before shutdown.
    (void)host; mr01::requested=false; mr01::input.stop();
    mr01::sub={};mr01::timer={};mr01::last=mr01::heartbeat=0;
}
