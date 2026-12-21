import runpy
from pathlib import Path
from tempfile import TemporaryDirectory
import plistlib
import subprocess
import sys

here = Path(__file__).parent
select = runpy.run_path(str(here/"select-device.py"))["select"]
one = dict(identifier="id1",hardwareProperties=dict(deviceType="iPhone",reality="physical",udid="one"))
two = dict(identifier="id2",properties=dict(hardware=dict(deviceType="iPhone",reality="physical",udid="two")))
def devices(*args):
    return {"result":{"devices":list(args)}}
assert select(devices(one))=="one"
assert select(devices(one,two),"id2")=="two"
assert select(devices(one,two),"one")=="one"
for data, label in [(devices(),""),(devices(one,two),""),(devices(two),"id1")]:
    try:
        select(data,label)
    except ValueError:
        continue
    raise AssertionError("ambiguous or absent device accepted")
with TemporaryDirectory() as folder:
    source, output = [Path(folder)/f for f in ["fake.plist","test.plist"]]
    tool = [sys.executable,str(here.parent/"tools"/"convert-pymobiledevice3-pairing.py"),str(source),str(output)]
    for size in [31,32]:
        source.write_bytes(plistlib.dumps(dict(public_key=bytes(size),private_key=bytes(32),host_identifier="synthetic")))
        result=subprocess.run(tool,capture_output=True)
        assert (result.returncode==0)==(size==32)
    assert plistlib.loads(output.read_bytes())["identifier"]=="synthetic"
    assert output.stat().st_mode & 0o777 == 0o600
print("Device selection and synthetic record checks passed")
