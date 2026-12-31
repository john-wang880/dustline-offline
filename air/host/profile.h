#ifndef DUSTLINE_PROFILE_H
#define DUSTLINE_PROFILE_H
/*
 * Pre-0.10.0 desktop builds used the extracted movie's path as a scope.
 * Only look under our own Ruffle save root and leave every old SOL intact.
 * Import once, and never replace an existing shared profile.
 */
#include <windows.h>
#include <wchar.h>
#include <string.h>
#include <strsafe.h>

enum { PROFILE_CAP=2048 };
typedef struct LegacyProfile {
    WCHAR path[PROFILE_CAP];
    FILETIME modified;
} LegacyProfile;

static BOOL plainDirectory(const WCHAR *path) {
    DWORD a=GetFileAttributesW(path);
    return a!=INVALID_FILE_ATTRIBUTES && (a&FILE_ATTRIBUTE_DIRECTORY) && !(a&FILE_ATTRIBUTE_REPARSE_POINT);
}

static BOOL dustlineSave(const WCHAR *path) {
    static const BYTE header[]={'T','C','S','O',0,4,0,0,0,0,0,9,
        'D','u','s','t','l','i','n','e','9',0,0,0,3};
    HANDLE f=CreateFileW(path,GENERIC_READ,FILE_SHARE_READ,NULL,OPEN_EXISTING,
                         FILE_FLAG_OPEN_REPARSE_POINT,NULL);
    if (f==INVALID_HANDLE_VALUE) return FALSE;
    BY_HANDLE_FILE_INFORMATION info;
    BYTE data[31];
    DWORD n=0;
    BOOL ok=GetFileInformationByHandle(f,&info) &&
        !(info.dwFileAttributes&(FILE_ATTRIBUTE_REPARSE_POINT|FILE_ATTRIBUTE_DIRECTORY)) &&
        !info.nFileSizeHigh && info.nFileSizeLow>sizeof(data) && info.nFileSizeLow<4*1024*1024 &&
        ReadFile(f,data,sizeof(data),&n,NULL) && n==sizeof(data) &&
        data[0]==0 && data[1]==0xbf && !memcmp(data+6,header,sizeof(header)) &&
        ((DWORD)data[2]<<24 | (DWORD)data[3]<<16 | (DWORD)data[4]<<8 | data[5])==info.nFileSizeLow-6;
    CloseHandle(f);
    return ok;
}

static void latestLegacy(LegacyProfile *best,const WCHAR *directory,unsigned depth) {
    WCHAR path[PROFILE_CAP];
    if (depth>48 || FAILED(StringCchPrintfW(path,PROFILE_CAP,L"%ls\\*",directory))) return;
    WIN32_FIND_DATAW item;
    HANDLE it=FindFirstFileW(path,&item);
    if (it==INVALID_HANDLE_VALUE) return;
    do {
        if (item.dwFileAttributes&FILE_ATTRIBUTE_REPARSE_POINT ||
            !wcscmp(item.cFileName,L".") || !wcscmp(item.cFileName,L"..") ||
            FAILED(StringCchPrintfW(path,PROFILE_CAP,L"%ls\\%ls",directory,item.cFileName))) continue;
        if (item.dwFileAttributes&FILE_ATTRIBUTE_DIRECTORY) {
            latestLegacy(best,path,depth+1);
            continue;
        }
        const WCHAR *leaf=wcsrchr(directory,L'\\');
        if (!leaf || lstrcmpiW(leaf+1,L"Dustline.swf") || lstrcmpiW(item.cFileName,L"Dustline9.sol")) continue;
        if ((!best->path[0] || CompareFileTime(&item.ftLastWriteTime,&best->modified)>0) &&
            dustlineSave(path)) {
            StringCchCopyW(best->path,PROFILE_CAP,path);
            best->modified=item.ftLastWriteTime;
        }
    } while (FindNextFileW(it,&item));
    FindClose(it);
}

static BOOL importProfile(const WCHAR *config) {
    WCHAR directory[PROFILE_CAP],shared[PROFILE_CAP];
    if (FAILED(StringCchPrintfW(directory,PROFILE_CAP,L"%ls\\saves",config)) ||
        !plainDirectory(directory) || FAILED(StringCchCatW(directory,PROFILE_CAP,L"\\localhost")) ||
        !plainDirectory(directory) ||
        FAILED(StringCchPrintfW(shared,PROFILE_CAP,L"%ls\\Dustline9.sol",directory)) ||
        GetFileAttributesW(shared)!=INVALID_FILE_ATTRIBUTES || GetLastError()!=ERROR_FILE_NOT_FOUND) return FALSE;
    LegacyProfile best={0};
    latestLegacy(&best,directory,0);
    return best.path[0] && CopyFileW(best.path,shared,TRUE);
}
#endif
