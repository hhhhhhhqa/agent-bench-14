"""Preview a public submission, submit it, or retrieve a previous report."""
import argparse, base64, gzip, hashlib, json, re, subprocess, time
from pathlib import Path

REPO = 'hhhhhhhqa/agent-bench-14'

def gh(*args, body=None):
    return subprocess.check_output(['gh',*args,'--repo',REPO],text=True,input=body).strip()

def fetch(issue):
    for _ in range(300):
        runs=json.loads(gh('run','list','--workflow','grade.yml','--limit','100',
                           '--json','displayTitle,databaseId,status,url'))
        run=next((r for r in runs if r['displayTitle']==f'Grade issue #{issue}'),None)
        if run and run['status']=='completed':
            print(run['url'])
            folder=Path(f'report-{issue}')
            gh('run','download',str(run['databaseId']),'-n','grade','-D',str(folder))
            print((folder/'grade.md').read_text())
            return folder
        time.sleep(15)
    raise SystemExit(f'Retry with python3 submit.py --issue {issue}')

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('answer',type=Path,nargs='?')
    p.add_argument('--issue',type=int)
    p.add_argument('--publish',action='store_true',help='post selected answers in a PUBLIC GitHub issue')
    p.add_argument('--only',type=int,nargs='+',choices=[10,12,13,14],default=[10,12,13,14])
    a=p.parse_args()
    if a.issue:
        fetch(a.issue)
        raise SystemExit()
    if not a.answer:
        p.error('provide answer.md or --issue NUMBER')
    sections=re.split(r'(?m)^## Question (\d+)\s*$',a.answer.read_text())
    selected=[]
    for q,body in zip(sections[1::2],sections[2::2]):
        if int(q) not in a.only: continue
        if 'MODEL_PATCH_BEGIN' not in body and '```' not in body: continue
        selected.append(f'## Question {q}\n\n{body.strip()}\n')
    if not selected: p.error('No patches or proof blocks found')
    raw='\n'.join(selected).encode()
    digest=hashlib.sha256(raw).hexdigest()
    encoded=base64.b64encode(gzip.compress(raw,mtime=0)).decode()
    if len(encoded)>64000 or len(raw)>500000: p.error('Submit separately with --only 10 etc.')
    print('PUBLIC ·',REPO,'· SHA-256',digest)
    if not a.publish:
        print(raw.decode())
        print("Preview only. To post publicly add --publish.")
        raise SystemExit(0)
    url=gh('issue','create','--title','[Agent Bench 14] Grade','--body-file','-',
           body=f'Public submission • gzip + base64 • SHA-256 `{digest}`\n\n~~~text\n{encoded}\n~~~')
    print(url,flush=True)
    folder=fetch(int(url.split('/')[-1]))
    if json.loads((folder/'grade.json').read_text())['answer_sha256']!=digest:
        raise SystemExit('Submission digest mismatch')
