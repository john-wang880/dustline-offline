/*
 * Small Win32 host for the local Stage3D build. All gameplay is AS3.
 * Never attaches to another instance or reads input outside the foreground
 * window it started. Menus and alt-tab restore the normal desktop cursor.
 */
#define _WIN32_WINNT 0x0a00
#define WIN32_LEAN_AND_MEAN
#ifndef UNICODE
#define UNICODE 1
#endif
#ifndef _UNICODE
#define _UNICODE 1
#endif
#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>
#include <wchar.h>
#include <stdio.h>
#include <strsafe.h>
#include "profile.h"

#define TITLE L"赤砂防线  /  DUSTLINE    ·    Stage3D"
#define PATH_CAP 2048
#define COUNT_OF(a) (sizeof(a)/sizeof((a)[0]))
#ifdef HOST_DIAGNOSTICS
#define LOG(...) do {fwprintf(stderr,__VA_ARGS__); fflush(stderr);} while (0)
#else
#define LOG(...) ((void)0)
#endif

typedef struct Session {
    DWORD pid;
    HWND hwnd;
    BOOL wide, framed, clipped, f11, ownsToggle, requestedToggle;
    LONG_PTR style;
    RECT normal, lastClip;
    WCHAR ini[PATH_CAP];
} Session;

static int fail(const WCHAR *message) {
    MessageBoxW(NULL,message,TITLE,MB_OK|MB_ICONWARNING);
    return 1;
}
static BOOL exists(const WCHAR *path) {
    DWORD attr=GetFileAttributesW(path);
    return attr!=INVALID_FILE_ATTRIBUTES && !(attr&FILE_ATTRIBUTE_DIRECTORY);
}

static BOOL CALLBACK findMovie(HWND w, LPARAM data) {
    Session *s=(Session*)data;
    DWORD pid=0;
    GetWindowThreadProcessId(w,&pid);
    if (pid!=s->pid || GetWindow(w,GW_OWNER) || !IsWindowVisible(w)) return TRUE;
    RECT r;
    if (!GetClientRect(w,&r) || r.right<400 || r.bottom<220) return TRUE;
    WCHAR title[300];
    if (!GetWindowTextW(w,title,COUNT_OF(title)) || !wcsstr(title,L"Dustline.swf")) return TRUE;
    LOG(L"Found window %ls  %ld x %ld\n",title,r.right,r.bottom);
    s->hwnd=w;
    return FALSE;
}
static void releaseMouse(Session *s) {
    if (!s->clipped) return;
    RECT r;
    // Another application may already have installed its own restriction.
    if (GetClipCursor(&r) && EqualRect(&r,&s->lastClip)) ClipCursor(NULL);
    s->clipped=FALSE;
    LOG(L"Cursor released\n");
}
// Some projectors clamp the client to the desktop before creating
// the caption and frame. Use the real non-client insets at this DPI.
static void fitWindow(HWND w) {
    RECT r,c;
    MONITORINFO m={0};
    m.cbSize=sizeof(m);
    if (IsZoomed(w) || !GetWindowRect(w,&r) || !GetClientRect(w,&c) ||
        !GetMonitorInfoW(MonitorFromWindow(w,MONITOR_DEFAULTTONEAREST),&m)) return;
    RECT a=m.rcWork;
    LONG dw=r.right-r.left, dh=r.bottom-r.top;
    LONG mx=dw-c.right, my=dh-c.bottom;
    LONG width=a.right-a.left, height=a.bottom-a.top;
    if (width<480+mx || height<270+my) return;
    if (dw>width || dh>height) {
        LONG scale=min(min(width-mx,c.right)/16,min(height-my,c.bottom)/9);
        dw=scale*16+mx;
        dh=scale*9+my;
        r.left=a.left+(width-dw)/2;
        r.top=a.top+(height-dh)/2;
    } else if (r.left>=a.left && r.top>=a.top && r.right<=a.right && r.bottom<=a.bottom) {
        return;
    }
    LONG x=max(a.left,min(r.left,a.right-dw));
    LONG y=max(a.top,min(r.top,a.bottom-dh));
    SetWindowPos(w,0,x,y,dw,dh,SWP_NOZORDER|SWP_NOACTIVATE);
    LOG(L"Fitted window %ld,%ld  %ld x %ld\n",x,y,dw,dh);
}
static void frame(Session *s,BOOL wide) {
    HWND w=s->hwnd;
    releaseMouse(s);
    if (wide) {
        MONITORINFO m={0};
        m.cbSize=sizeof(m);
        if (!GetMonitorInfoW(MonitorFromWindow(w,MONITOR_DEFAULTTONEAREST),&m)) return;
        if (!GetWindowRect(w,&s->normal)) return;
        s->style=GetWindowLongPtrW(w,GWL_STYLE);
        SetWindowLongPtrW(w,GWL_STYLE,(s->style & ~((LONG_PTR)WS_OVERLAPPEDWINDOW))|WS_POPUP);
        RECT r=m.rcMonitor;
        SetWindowPos(w,0,r.left,r.top,r.right-r.left,r.bottom-r.top,
                     SWP_FRAMECHANGED|SWP_NOZORDER|SWP_NOACTIVATE);
        LOG(L"Borderless %ld x %ld\n",r.right-r.left,r.bottom-r.top);
    } else if (s->framed && s->wide) {
        RECT r=s->normal;
        SetWindowLongPtrW(w,GWL_STYLE,s->style);
        SetWindowPos(w,0,r.left,r.top,r.right-r.left,r.bottom-r.top,
                     SWP_FRAMECHANGED|SWP_NOZORDER|SWP_NOACTIVATE);
        LOG(L"Windowed %ld x %ld\n",r.right-r.left,r.bottom-r.top);
    }
    if (!wide) fitWindow(w);
    s->wide=wide;
    s->framed=TRUE;
}
static void mouse(Session *s) {
    CURSORINFO info={0};
    info.cbSize=sizeof(info);
    RECT r;
    HWND w=s->hwnd;
    if (!GetCursorInfo(&info) || info.flags!=0 || !GetClientRect(w,&r) ||
        r.right<320 || r.bottom<180 || GetForegroundWindow()!=w || IsIconic(w)) {
        releaseMouse(s);
        return;
    }
    // SHOW_ALL leaves letterbox bars. Wrap in stage pixels, not the bars.
    int width=r.right, height=r.bottom;
    if (width*9>height*16) width=MulDiv(height,16,9);
    else height=MulDiv(width,9,16);
    r.left=(r.right-width)/2;
    r.top=(r.bottom-height)/2;
    r.right=r.left+width;
    r.bottom=r.top+height;
    MapWindowPoints(w,HWND_DESKTOP,(LPPOINT)&r,2);
    if (!s->clipped || !EqualRect(&s->lastClip,&r)) {
        if (GetForegroundWindow()!=w || !ClipCursor(&r)) return;
        s->lastClip=r;
        s->clipped=TRUE;
        LOG(L"Cursor captured  %ld,%ld  %d x %d\n",r.left,r.top,width,height);
    }
    POINT p=info.ptScreenPos;
    int x=p.x,y=p.y;
    if (x<r.left || x>=r.right || y<r.top || y>=r.bottom) return;
    // Shared with Controls.as. Moving the cursor by 7/8 of the active
    // viewport retains the distance travelled in a coalesced mouse event.
    int hx=width/20,hy=height/20;
    int sx=MulDiv(width,7,8),sy=MulDiv(height,7,8);
    if (x<r.left+hx) x+=sx;
    else if (x>=r.right-hx) x-=sx;
    if (y<r.top+hy) y+=sy;
    else if (y>=r.bottom-hy) y-=sy;
    if ((p.x!=x || p.y!=y) && GetForegroundWindow()==w) {
        if (!SetCursorPos(x,y)) {LOG(L"Wrap failed: %lu\n",GetLastError());return;}
        LOG(L"Wrap %ld,%ld -> %d,%d\n",p.x,p.y,x,y);
    }
}
// Ruffle also uses F11 for its own fullscreen, which ESC exits even on the
// equipment screen. Claim this single shortcut only while the game has
// focus. No input hook is installed. Lost focus releases it with the mouse.
enum { DISPLAY_TOGGLE=0x4453 };
static void releaseToggle(Session *s) {
    if (s->ownsToggle) {
        UnregisterHotKey(NULL,DISPLAY_TOGGLE);
        MSG pending;
        while (PeekMessageW(&pending,NULL,WM_HOTKEY,WM_HOTKEY,PM_REMOVE)) {}
        LOG(L"F11 released\n");
    }
    s->ownsToggle=s->requestedToggle=s->f11=FALSE;
}
static BOOL togglePressed(Session *s) {
    MSG message;
    BOOL pressed=FALSE;
    if (!s->requestedToggle) {
        s->requestedToggle=TRUE;
        s->ownsToggle=RegisterHotKey(NULL,DISPLAY_TOGGLE,MOD_NOREPEAT,VK_F11);
        LOG(L"F11 ownership %d\n",s->ownsToggle);
    }
    while (PeekMessageW(&message,NULL,WM_HOTKEY,WM_HOTKEY,PM_REMOVE)) {
        if (message.wParam==DISPLAY_TOGGLE && s->ownsToggle) pressed=TRUE;
    }
    if (!s->ownsToggle) {
        BOOL down=(GetAsyncKeyState(VK_F11)&0x8000)!=0;
        pressed=down && !s->f11;
        s->f11=down;
    }
    return pressed;
}
static DWORD watch(Session *s, HANDLE process) {
    DWORD delay=35;
    ULONGLONG started=GetTickCount64();
    while (WaitForSingleObject(process,delay)==WAIT_TIMEOUT) {
        if (!s->hwnd || !IsWindow(s->hwnd)) {
            releaseMouse(s);releaseToggle(s);
            s->hwnd=NULL;s->framed=FALSE;
            EnumWindows(findMovie,(LPARAM)s);
            if (!s->hwnd) continue;
        }
        HWND w=s->hwnd;
        if (GetForegroundWindow()!=w || IsIconic(w)) {
            releaseMouse(s);releaseToggle(s);delay=30;continue;
        }
        if (!s->framed) {
            if (GetTickCount64()-started<500) continue;
            SetWindowTextW(w,TITLE);
            frame(s,s->wide);
        }
        if (togglePressed(s) && GetForegroundWindow()==w) {
            frame(s,!s->wide);
            WritePrivateProfileStringW(L"Display",L"Borderless",s->wide?L"1":L"0",s->ini);
        }
        mouse(s);
        delay=s->clipped?7:14;
    }
    releaseMouse(s);releaseToggle(s);
    DWORD result=1;
    GetExitCodeProcess(process,&result);
    return result;
}

int WINAPI wWinMain(HINSTANCE self,HINSTANCE prev,LPWSTR arg,int show) {
    (void)self;(void)prev;(void)show;(void)arg;
    SetProcessDPIAware();
    WCHAR root[PATH_CAP],player[PATH_CAP],config[PATH_CAP],command[8192];
    Session s={0};
    DWORD n=GetModuleFileNameW(NULL,root,COUNT_OF(root));
    if (!n || n>=COUNT_OF(root) || !wcsrchr(root,L'\\')) return fail(L"请将游戏解压到较短的路径再运行。");
    *wcsrchr(root,L'\\')=0;
    if (!SetCurrentDirectoryW(root) ||
        FAILED(StringCchPrintfW(player,COUNT_OF(player),L"%ls\\runtime\\ruffle.exe",root)) ||
        !exists(player) || !exists(L"Dustline.swf") || !exists(L"data\\kit.json"))
        return fail(L"文件不完整。请解压整个压缩包，保留 runtime 与 data 文件夹后再运行。");
    if (FAILED(SHGetFolderPathW(NULL,CSIDL_LOCAL_APPDATA|CSIDL_FLAG_CREATE,NULL,0,config)) ||
        FAILED(StringCchCatW(config,COUNT_OF(config),L"\\Dustline\\Stage3D")) ||
        FAILED(StringCchPrintfW(s.ini,COUNT_OF(s.ini),L"%ls\\display.ini",config)))
        return fail(L"无法打开本地设置目录。");
    int create=SHCreateDirectoryExW(NULL,config,NULL);
    if (create!=ERROR_SUCCESS && create!=ERROR_ALREADY_EXISTS && create!=ERROR_FILE_EXISTS)
        return fail(L"请检查用户目录的写入权限。");
    importProfile(config);
#if defined(COMPATIBLE_GL) || defined(HOST_GL_TEST)
    const WCHAR *backend=L"gl";
#else
    const WCHAR *backend=L"default";
#endif
#ifdef COMPATIBLE_GL
    s.wide=FALSE;
#else
    s.wide=GetPrivateProfileIntW(L"Display",L"Borderless",1,s.ini)!=0;
#endif
    const WCHAR *debug=L"";
#ifdef HOST_DIAGNOSTICS
    debug=L"-Plog=1";
#endif
    if (FAILED(StringCchPrintfW(command,COUNT_OF(command),
        L"\"%ls\" --no-gui --graphics %ls --letterbox on --open-url-mode deny --tcp-connections deny "
        L"--config \"%ls\\preferences\" --save-directory \"%ls\\saves\" --cache-directory \"%ls\\cache\" "
        L"-Pwrap=1 -Pstable=1 %ls Dustline.swf",player,backend,config,config,config,debug)))
        return fail(L"解压路径过长，请使用较短的路径。");
    STARTUPINFOW start={0};
    PROCESS_INFORMATION process={0};
    start.cb=sizeof(start);
    if (!CreateProcessW(player,command,NULL,NULL,FALSE,0,NULL,root,&start,&process))
        return fail(L"无法打开本地运行时。请检查压缩包是否已完整解压。");
    CloseHandle(process.hThread);
    s.pid=process.dwProcessId;
    DWORD status=watch(&s,process.hProcess);
    CloseHandle(process.hProcess);
    if (status!=0) {
#ifdef COMPATIBLE_GL
        return fail(L"兼容启动未能正常结束。请更新显卡驱动，确认支持 OpenGL 3.3 或更高版本。");
#else
        return fail(L"游戏未能正常结束。可尝试运行同目录下的 Dustline-GL.exe，或更新显卡驱动。");
#endif
    }
    return 0;
}
