# FF2PSystemInfo bridge DLL

`FF2PSystemInfo.dll` is a small C++ bridge used by FF2P's **Tools → System information** page.
It collects a compact one-page hardware/OS summary and returns it as UTF-8 JSON through one
exported function:

```c
const char* __stdcall ff2p_system_info_json(void);
```

The returned pointer is owned by the DLL and stays valid until the next call. FF2P loads the DLL
dynamically at runtime (`LoadLibraryW` / `GetProcAddress` in `FF2P.Windows.SystemInfo.pas`) and
searches for it in the executable directory and `lib\FF2PSystemInfo.dll`.

## Data sources

- **[lfreist/hwinfo](https://github.com/lfreist/hwinfo)** — MIT License, Copyright (c) 2022 Leon Freist.
  Pinned revision: `a5f557b600270893df6e18373bea66b82ee37f1e` (2026-12-05).
  Used for computer, OS, CPU, memory modules, mainboard/BIOS, GPUs, disks, network adapters and
  batteries. The GPU backend loader is disabled (`HWINFO_GPU_BACKENDS=OFF`): only OS-provided GPU
  data is read, so no vendor libraries are loaded and no sleeping GPU is woken up.
- **Windows WMI** (`Win32_SoundDevice`) — sound devices, which hwinfo does not report.
- **Win32 `EnumDisplayMonitors` / `EnumDisplayDevicesW`** — active monitors and their resolutions.

The full hwinfo license text is in [LICENSE-hwinfo.txt](LICENSE-hwinfo.txt). The project-level
attribution is in [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md).

## Build

Requirements: Visual Studio with the **Desktop development with C++** workload (MSVC C++23 and
the CMake component bundled with Visual Studio), Git, PowerShell 7.

```powershell
powershell -ExecutionPolicy Bypass -File tools\SystemInfoBridge\build.ps1
```

The script clones the pinned hwinfo revision into `%TEMP%\FF2PSystemInfoBridge-hwinfo`, builds
hwinfo statically with the static MSVC runtime, builds the bridge, and copies the result to
`lib\FF2PSystemInfo.dll` (x64). For a 32-bit FF2P.exe build the x86 bridge is stored separately
as `lib\x86\FF2PSystemInfo.dll`:

```powershell
powershell -ExecutionPolicy Bypass -File tools\SystemInfoBridge\build.ps1 -Architecture x86
```

FF2P picks the DLL matching its own bitness; both files are kept in the repository so Win32 and
Win64 builds work without extra steps.

Useful parameters:

- `-HwinfoSource <dir>` — use an existing hwinfo checkout instead of cloning;
- `-Architecture x64|x86` — target DLL bitness (default `x64`);
- `-BuildDir <dir>` — override the temporary CMake build directory;
- `-OutputDir <dir>` — copy the DLL somewhere other than `lib`;
- `-Generator "<name>"` — override the CMake Visual Studio generator.

The script prints the resulting size and SHA-256. The bridge has no dependency on the Visual C++
redistributable because both hwinfo and the bridge use the static runtime (`/MT`).

## JSON contract

Top-level object: `ok`, `computerName`, `computer`, `os`, `cpus`, `memory`, `mainboard`, `gpus`,
`disks`, `network`, `sound`, `monitors`, `batteries`. Missing values are empty strings, zeroes, or
empty arrays. FF2P localizes labels and formats units in `FF2P.Presentation.SystemInfo`; the DLL
returns raw values (bytes, hertz, counts, strings).

Changes to the JSON keys must be reflected in `FF2P.Presentation.SystemInfo.pas` and covered by
`tests/smoke/FF2P.Smoke.SystemInfoCases.pas`.
