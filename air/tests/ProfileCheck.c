// Integration fixture. Never reads the system profile. Pass a scratch folder.
#include "../host/profile.h"
#include <stdio.h>

int wmain(int argc,wchar_t **argv) {
    if (argc!=3 || (wcscmp(argv[2],L"yes") && wcscmp(argv[2],L"no"))) return 2;
    BOOL copied=importProfile(argv[1]);
    wprintf(L"%ls\timport %d\n",argv[1],copied);
    return copied!=(!wcscmp(argv[2],L"yes"));
}
