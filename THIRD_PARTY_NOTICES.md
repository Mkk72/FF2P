# Third-party notices

FF2P includes the following third-party components.

## hwinfo

- Project: **lfreist/hwinfo** — <https://github.com/lfreist/hwinfo>
- Revision used for `lib\FF2PSystemInfo.dll`: `a5f557b600270893df6e18373bea66b82ee37f1e` (2026-12-05)
- License: **MIT License**, Copyright (c) 2022 Leon Freist
- Usage: the `FF2PSystemInfo.dll` bridge links hwinfo statically to read CPU, memory, mainboard,
  BIOS, GPU, disk, network and battery information. The bridge source is in
  `tools/SystemInfoBridge/`; the full license text is in
  [tools/SystemInfoBridge/LICENSE-hwinfo.txt](tools/SystemInfoBridge/LICENSE-hwinfo.txt).

```
MIT License

Copyright (c) 2022 Leon Freist

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Icons8

- Source: **Icons8** — <https://icons8.com>
- License: free use with attribution to **Icons by Icons8** and a link to
  <https://icons8.com>; terms are described at <https://icons8.com/license>.
- Usage: the 48x48 transparent color PNGs in `assets/driveicons/` are unmodified Icons8
  icons: `hdd` (HDD), `save` (floppy disk / FDD), `cd` (CD), `usb-memory-stick` (flash),
  `network` (network drives and the network root), `ftp` (FTP/SFTP connections),
  `my-computer` (My Computer entry) and `opened-folder` (My Documents entry).
  The mapping and source URLs are listed in `tools/driveicons/README.md`.
