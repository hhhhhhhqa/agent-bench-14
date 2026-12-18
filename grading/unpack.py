import base64, gzip, io, json, os, re
from pathlib import Path

body = json.loads(Path(os.environ['GITHUB_EVENT_PATH']).read_text())['issue']['body'] or ''
data = base64.b64decode(body.split('~~~text',1)[1].split('~~~')[0].strip(), validate=True)
raw = gzip.GzipFile(fileobj=io.BytesIO(data)).read(500001)
if len(raw)>500000:
    raise ValueError("Maximum 500 KB")
Path('submission.md').write_bytes(raw)
with open(os.environ['GITHUB_OUTPUT'],'a') as out:
    for group, pattern in [('lean','12|13'),('igel','10'),('onedump','14')]:
        if re.search(rf'^## Question ({pattern})$',raw.decode(),re.M):
            print(group+'=yes',file=out)
