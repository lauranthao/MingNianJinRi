#!/usr/bin/env python3
"""把 Payload/*.app 打成 IPA，Info.plist 放在包头，方便自签工具扫描。"""
import os, sys, zipfile

def main():
    payload_dir, out_path = sys.argv[1], sys.argv[2]
    apps = [d for d in sorted(os.listdir(payload_dir)) if d.endswith('.app')]
    assert len(apps) == 1, f'expected one .app, found {apps}'
    app = apps[0]
    app_root = os.path.join(payload_dir, app)
    entries = [('Payload/', None, True), (f'Payload/{app}/', None, True)]
    for root, dirs, files in os.walk(app_root):
        dirs.sort()
        for d in dirs:
            p = os.path.join(root, d)
            entries.append(('Payload/' + os.path.relpath(p, payload_dir) + '/', p, True))
        for f in sorted(files):
            p = os.path.join(root, f)
            entries.append(('Payload/' + os.path.relpath(p, payload_dir), p, False))
    def rank(e):
        if e[0] == 'Payload/': return (0, '')
        if e[0] == f'Payload/{app}/': return (1, '')
        if e[0] == f'Payload/{app}/Info.plist': return (2, '')
        if e[0] == f'Payload/{app}/PkgInfo': return (3, '')
        return (4, e[0])
    ordered = sorted(entries, key=rank)
    with zipfile.ZipFile(out_path, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for arcname, fs_path, is_dir in ordered:
            info = zipfile.ZipInfo(arcname)
            info.create_system = 3  # Unix，保留可执行位，自签工具扫描更稳
            if is_dir:
                info.external_attr = 0o40755 << 16
            elif fs_path and os.access(fs_path, os.X_OK):
                info.external_attr = 0o100755 << 16
            else:
                info.external_attr = 0o100644 << 16
            info.extra = b''
            if is_dir:
                info.compress_type = zipfile.ZIP_STORED
                z.writestr(info, b'')
            else:
                info.compress_type = zipfile.ZIP_DEFLATED
                with open(fs_path, 'rb') as f:
                    z.writestr(info, f.read())
    print(f'wrote {out_path}: {len(ordered)} entries')

if __name__ == '__main__':
    main()
