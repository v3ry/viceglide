// Run in a separate process, never inside GTA. No synthesized desktop input.
#include "mr01-look.cpp"
#include <cassert>
#include <string>
static vise_event_fn onPoll{};
static vise_tick_fn onTick{};
static void* user{};
static int sends{};
static vise_status_t VISE_CALL capability(void*,vise_str_view_t key,int32_t* out) {
    *out=vise::view(key)=="events";return VISE_OK;
}
static vise_status_t VISE_CALL subscribe(void*,vise_str_view_t name,vise_event_fn fn,void*,vise_handle_t* h) {
    assert(vise::view(name)=="mr01.look.poll");onPoll=fn;h->id=1;return VISE_OK;
}
static vise_status_t VISE_CALL reg(void*,vise_tick_fn fn,void* data,vise_handle_t* h) {
    onTick=fn;user=data;h->id=2;return VISE_OK;
}
static vise_status_t VISE_CALL emit(void*,vise_str_view_t name,vise_str_view_t data,uint32_t flags) {
    assert(vise::view(name)=="mr01.look.axes" && flags==VISE_EVENT_EMIT_EXCLUDE_SELF);
    assert(vise::view(data).starts_with("{\"x\":") && vise::view(data).ends_with("}"));++sends;return VISE_OK;
}
int main() {
    setvbuf(stdout,nullptr,_IONBF,0);
    assert(mr01::stick(-32768)==-1000 && mr01::stick(0)==0 && mr01::stick(32767)==1000);
    mr01::Input in;assert(in.start());
    HWND w=CreateWindowExW(WS_EX_TOOLWINDOW,L"STATIC",L"MR01 - Test souris",WS_CAPTION,
            12,12,245,58,nullptr,nullptr,GetModuleHandleW(nullptr),nullptr);
    assert(w);
    // Real DirectInput creation and non-exclusive data format; no input synthesis.
    (void)in.prepare(w);assert(in.mouse && in.window==w);
    in.pause();assert(!in.active);
    puts("PASS system mouse setup, nonexclusive foreground, stick range");
    vise_host_api_v1 h{};h.size=sizeof(h);h.abi_major=VISE_ABI_MAJOR;h.abi_minor=VISE_ABI_MINOR;
    h.query_capability=capability;h.subscribe_event=subscribe;h.register_tick=reg;h.emit_event=emit;
    vise_plugin_info_v1 info{};info.size=sizeof(info);
    HMODULE dll=LoadLibraryW(L".\\mr01-look.asi");assert(dll);
    auto init=reinterpret_cast<vise_plugin_entry_fn>(GetProcAddress(dll,"vise_plugin_init"));
    auto stop=reinterpret_cast<vise_plugin_shutdown_fn>(GetProcAddress(dll,"vise_plugin_shutdown"));
    assert(init && stop && init(&h,&info)==VISE_OK && vise::view(info.version)=="0.9.3");
    assert(onTick && onPoll && user==&h);
    onTick(user,.016);assert(!sends);
    onPoll(nullptr,{},{});onTick(user,.016);assert(sends<=1);
    onTick(user,.016);assert(sends<=1);
    puts("PASS actual ASI load, ABI, event subscription, idle");
    if(GetEnvironmentVariableW(L"MR01_FOREGROUND_TEST",nullptr,0)) {
        ShowWindow(w,SW_SHOW);
        int front=0,devices=0;
        for(int i=0;i<80;i++) {
            MSG m{};while(PeekMessageW(&m,nullptr,0,0,PM_REMOVE)){TranslateMessage(&m);DispatchMessageW(&m);}
            if(GetForegroundWindow()==w){
                ++front;int x,y,rx,ry;devices|=in.read(w,GetTickCount64(),x,y,rx,ry);
                onPoll(nullptr,{},{});onTick(user,.016);
            }
            Sleep(16);
        }
        printf("Foreground ticks=%d mouse=%d pad=%d real packets=%d\n",front,devices&1,devices>>1,sends);
        if (front>0) assert(sends>0);
    }
    DestroyWindow(w);
    in.stop();stop(&h);FreeLibrary(dll);puts("PASS unload");return 0;
}
