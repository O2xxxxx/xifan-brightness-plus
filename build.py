from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
root=Path(__file__).parent/'module'
files=['module.prop','customize.sh','post-fs-data.sh','status.sh','webroot/index.html']
with ZipFile('brightnessplus-v3.2.1.zip','w',ZIP_DEFLATED) as out:
    for name in files:
        data=(root/name).read_bytes().replace(b'\r\n',b'\n')
        assert not data.startswith(b'\xef\xbb\xbf')
        out.writestr(name,data)
