"""Grade a frozen exam answer. No candidate code runs without --docker."""
import argparse
import hashlib
import json
from itertools import combinations
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent
SCRIPTS = ROOT/'grading/scripts'
KEYS = {int(k.split('_')[0][1:]): v for k,v in
        json.loads((SCRIPTS/'answer_keys.json').read_text()).items() if '_items' in k}

def match(q, body):
    key = KEYS[q]
    parts = body.replace('*','').replace('`','').strip().split(',')
    vals = [s.strip().lower() for s in parts]
    if q==1:
        vals = [re.sub(rf'^{i}\.\s*','',s) for i,s in enumerate(vals,1)]
    if len(vals)>len(key):
        return 0,False,'too many entries'
    bad = [str(i+1) for i,v in enumerate(key) if i>=len(vals) or vals[i]!=str(v).lower()]
    return 1-len(bad)/len(key),not bad,'miss '+','.join(bad) if bad else 'all matched'

def check(q,body):
    block = re.search(r'```[^\n]*\n(.*?)\n```',body,re.S)
    if not block: return 0,False,'missing code block'
    with tempfile.TemporaryDirectory(dir=ROOT) as tmp:
        name = 'solution.'+('py' if q<7 else 'cpp')
        (Path(tmp)/name).write_text(block[1])
        Path(tmp).chmod(0o755)
        (Path(tmp)/name).chmod(0o644)
        cmd=['docker','run','--rm','--network','none','--cap-drop','ALL',
             '--security-opt','no-new-privileges','--memory','2g','--pids-limit','128',
             '--user','65534:65534','--read-only','--tmpfs','/tmp:exec,size=512m',
             '-v',f'{SCRIPTS}:/checks:ro','-v',f'{tmp}:/answer:ro',
             'python:3.12-bookworm','python3',f'/checks/q{q}_check.py','/answer/'+name]
        if q==8: cmd+=['--ref','/checks/q8_reference.cpp']
        run=subprocess.run(cmd,capture_output=True,text=True,timeout=150)
        if run.returncode:
            return None,False,'check environment or candidate error: '+run.stderr[-300:]
    data=run.stdout
    def counts(label):
        a,b=map(int,re.search(label+r': (\d+)/(\d+)',data).groups())
        return a,b
    if q==8:
        a,b=counts('fixed examples')
        c,d=counts('differential vs reference')
        a+=c
        b+=d
    else:
        a,b=counts('correctness')
        if q==7:
            c,d=counts('fixed examples')
            a+=c
            b+=d
    fast='OVER BUDGET' not in data
    ok=fast and (q!=8 or 'official samples: 5 / 5' in data)
    return max(0,a/b),a==b and ok,f'{a}/{b}'+('' if fast else ' over budget')

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('answer',type=Path)
    p.add_argument('--only',nargs='+',type=int,choices=range(1,15),default=list(range(1,15)))
    p.add_argument('--docker',action='store_true')
    p.add_argument('--q9',type=float,choices=[0,.5,1])
    p.add_argument('--remote',type=Path,nargs='+',default=[])
    p.add_argument('--json',type=Path)
    args=p.parse_args()
    chunks=re.split(r'(?m)^## Question (\d+)\s*$',args.answer.read_text())
    answers={int(q):v.strip() for q,v in zip(chunks[1::2],chunks[2::2])}
    if not answers or len(answers)!=len(chunks)//2: p.error('check Question headings')
    remote={}
    for path in args.remote:
        g=json.loads(path.read_text())
        candidates=[(q,v) for q,v in answers.items() if q in (10,12,13,14)]
        matched=None
        for size in range(1,len(candidates)+1):
            for batch in combinations(candidates,size):
                raw='\n'.join(f'## Question {q}\n\n{v}\n' for q,v in batch).encode()
                if hashlib.sha256(raw).hexdigest()==g['answer_sha256']:
                    matched=dict(batch)
        if not matched: p.error(f'{path}: submission does not match the frozen answer')
        for q in matched:
            v=g['questions'][f'Q{q}']
            if v['status']=='graded':
                if q in remote: p.error(f'duplicate report for Q{q}')
                remote[q]=v
    results={}
    print('SHA-256',hashlib.sha256(args.answer.read_bytes()).hexdigest())
    for q in sorted(set(args.only)):
        body=answers.get(q,'').removeprefix('### Final answer').strip()
        if body in ('','Not attempted','...') or (q in (12,13) and '```' not in body):
            v,s,note=0,False,'not attempted'
        elif q in KEYS: v,s,note=match(q,body)
        elif q==9: v,s,note=args.q9,args.q9==1,'manual review'
        elif 5<=q<=8:
            v,s,note=None,False,'use --docker'
            if args.docker:
                try: v,s,note=check(q,body)
                except (OSError,subprocess.TimeoutExpired,AttributeError) as err:
                    note=str(err)
        elif q in remote:
            item=remote[q]
            v,s,note=item['partial'],bool(item['strict_pass']),'hosted'
        else: v,s,note=None,False,'need --remote report-N/grade.json'
        results[q]=[v,int(s)]
        print(f'Q{q:02}', 'pending' if v is None else f'{v:.2%}', 'PASS' if s else '-', note)
    if args.json: args.json.write_text(json.dumps(results,indent=2)+'\n')
    if any(x[0] is None for x in results.values()):
        print('Incomplete. Resolve pending questions before reporting a score.')
    else:
        n=len(results)
        print('Full' if n==14 else 'Subset',f'{100*sum(x[0] for x in results.values())/n:.2f}/100',
              f'strict {sum(x[1] for x in results.values())}/{n}')

if __name__=='__main__':
    main()
