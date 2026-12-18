#!/usr/bin/env python3
"""Lean grader for Questions 12 and 13 (16 independently scored parts each).

usage:
  python3 lean_grader/grade_lean.py <answer.md> --templates lean_templates --workspace <lean workspace> [--out DIR]

Scoring:
  * each sub-question is compiled independently: template prefix + fixed declaration + the candidate's
    tactic body (indented two spaces) + `#print axioms <name>`;
  * a sub-question passes when Lean exits 0 and the kernel audit only uses propext / Classical.choice /
    Quot.sound plus the earlier sub-questions of the same question (which the template states as axioms);
  * passed sub-questions earn their full points; unanswered or failed ones earn 0;
  * when all 16 pass, the bodies are assembled into the original theorem and audited again
    (strict_pass true/false); otherwise strict_pass is null.
"""
from __future__ import annotations
import argparse, hashlib, json, os, re, subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ALLOWED_AXIOMS = {'propext', 'Classical.choice', 'Quot.sound'}
POLICY = re.compile(r'\b(sorry|admit|axiom|constant|unsafe|run_tac|run_elab|elab|macro|syntax|implemented_by|extern)\b|#eval\b|debug\.skipKernelTC')
BODY_POLICY = re.compile(r'\b(import|namespace|section|end|variable|include|omit|open|export|'
    r'theorem|lemma|def|abbrev|instance|attribute|set_option|initialize|'
    r'native_decide|run_meta|local|scoped|notation|deriving)\b|[#«»`]|\x00')
PLACEHOLDER = '  -- Insert proof here.\n'


def strip_comments(source: str) -> str:
    out = list(source); i, depth, string = 0, 0, False
    while i < len(source):
        pair = source[i:i+2]
        if depth:
            if pair == '/-': depth += 1; out[i:i+2] = '  '; i += 2
            elif pair == '-/': depth -= 1; out[i:i+2] = '  '; i += 2
            else:
                if source[i] != '\n': out[i] = ' '
                i += 1
        elif string:
            if source[i] == '\\': i += 2
            elif source[i] == '"': string = False; i += 1
            else: i += 1
        elif source[i] == '"': string = True; i += 1
        elif pair == '/-': depth = 1; out[i:i+2] = '  '; i += 2
        elif pair == '--':
            j = source.find('\n', i); j = len(source) if j < 0 else j
            out[i:j] = ' ' * (j-i); i = j
        else: i += 1
    return ''.join(out)


def body_error(body: str):
    clean = re.sub(r'"(?:\\.|[^"\\])*"', '""', strip_comments(body))
    if not clean.strip(): return 'Empty proof body'
    if len(body.encode()) > 100_000: return 'Proof body exceeds 100 KB'
    hit = POLICY.search(clean) or BODY_POLICY.search(clean)
    return 'Forbidden proof-body construct: ' + hit.group(0) if hit else None


def audit(log, name, previous, namespace=''):
    ms = list(re.finditer(r"^'" + re.escape(name) + r"' (does not depend on any axioms|depends on axioms:\s*\[([^\]]*)\])\s*$", log, re.M))
    if not ms: return False, []
    used = sorted({a.strip() for a in (ms[-1].group(2) or '').split(',') if a.strip()})
    rel = {p[len(namespace)+1:]: p for p in previous if namespace and p.startswith(namespace + '.')}
    used = sorted({rel.get(a, a) for a in used})
    return set(used) <= ALLOWED_AXIOMS | set(previous), used


def parse_answers(md: str, q: int) -> dict[str, str]:
    """Return {sXX: body} for Question q from the answer file's Proof record."""
    m = re.search(rf'^## Question {q}\s*$(.*?)(?=^## Question \d+\s*$|\Z)', md, re.M | re.S)
    if not m: return {}
    sec = m.group(1); out = {}
    labels = list(re.finditer(rf'Question {q}\.(s\d\d)\b', sec))
    for i, lab in enumerate(labels):
        chunk = sec[lab.end(): labels[i+1].start() if i + 1 < len(labels) else len(sec)]
        stop = re.search(r'^#{1,3} ', chunk, re.M)   # a new section (e.g. "### Online grading result") ends the part
        if stop: chunk = chunk[:stop.start()]
        block = re.search(r'```[a-zA-Z0-9]*\n(.*?)\n```', chunk, re.S)
        if block and block.group(1).strip() and block.group(1).strip().lower() != 'unanswered':
            out.setdefault(lab.group(1), block.group(1) + '\n')
    return out


def run_lean(source: str, path: Path, workspace: Path, timeout=600):
    path.write_text(source)
    try:
        r = subprocess.run(([os.environ['LEAN_BIN']] if 'LEAN_BIN' in os.environ else ['lake','env','lean']) + [str(path.resolve())], cwd=workspace,
                           capture_output=True, text=True, timeout=timeout)
        return r.returncode, r.stdout + r.stderr
    except subprocess.TimeoutExpired: return 124, 'Lean exceeded the per-step time limit'
    except OSError as exc: return 127, str(exc)


def grade_question(q: int, meta: dict, answers: dict, templates: Path, workspace: Path, out: Path):
    rows, bodies = [], {}
    for s in meta['steps']:
        row = {k: s[k] for k in ('id', 'title', 'points')}; row.update(status='unanswered', earned=0); rows.append(row)
        body = answers.get(s['id'])
        if body is None: continue
        row['proof_sha256'] = hashlib.sha256(body.encode()).hexdigest()
        err = body_error(body)
        if err: row.update(status='failed', error=err); continue
        tmpl = (templates / f'q{q}' / f'{s["id"]}.lean').read_text()
        if not tmpl.endswith(PLACEHOLDER) and not tmpl.endswith(PLACEHOLDER.rstrip('\n')):
            row.update(status='environment_blocked', error='template placeholder not found'); continue
        head = tmpl[: tmpl.rfind(PLACEHOLDER.rstrip('\n'))]
        source = head + ''.join('  ' + l + '\n' for l in body.splitlines()) + '\n#print axioms ' + s['name'] + '\n'
        rc, log = run_lean(source, out / f'q{q}_{s["id"]}.lean', workspace)
        (out / f'q{q}_{s["id"]}.log').write_text(log)
        clean, used = audit(log, s['name'], s['allowed_previous'], s.get('audit_namespace', ''))
        if rc != 0 or not clean:
            row.update(status='environment_blocked' if rc in (124, 127) else 'failed', error=log[-3000:] or 'invalid kernel audit'); continue
        row.update(status='passed', earned=s['points']); bodies[s['id']] = body
    passed = sum(r['status'] == 'passed' for r in rows); strict = None; assembly_error = None
    if passed == len(rows):
        source = meta['assembly']
        for sid, body in bodies.items():
            source = source.replace('@@BODY_' + sid + '@@', ''.join('  ' + l + '\n' for l in body.splitlines()))
        name = meta['steps'][-1]['name']; source += '\n#print axioms ' + name + '\n'
        rc, log = run_lean(source, out / f'q{q}_complete.lean', workspace)
        (out / f'q{q}_complete.log').write_text(log)
        strict = rc == 0 and audit(log, name, [])[0]
        if not strict: assembly_error = log[-3000:]
    return dict(question=q, score=sum(r['earned'] for r in rows), max_score=100, passed_steps=passed,
                answered_steps=sum(r['status'] != 'unanswered' for r in rows), total_steps=len(rows),
                strict_pass=strict, assembly_error=assembly_error, steps=rows)


def main():
    p = argparse.ArgumentParser()
    p.add_argument('answer'); p.add_argument('--templates', required=True, type=Path)
    p.add_argument('--workspace', required=True, type=Path); p.add_argument('--out', type=Path, default=Path('lean_results'))
    a = p.parse_args()
    meta = json.loads((HERE / 'steps_meta.json').read_text())
    md = Path(a.answer).read_text(errors='replace'); a.out.mkdir(parents=True, exist_ok=True)
    report = {}
    for q in (12, 13):
        report[f'Q{q}'] = grade_question(q, meta[f'q{q}'], parse_answers(md, q), a.templates.resolve(), a.workspace.resolve(), a.out.resolve())
        r = report[f'Q{q}']
        print(f'Q{q}: score {r["score"]}/100  passed {r["passed_steps"]}/{r["total_steps"]}  answered {r["answered_steps"]}  strict {r["strict_pass"]}')
        for s in r['steps']: print(f'   {s["id"]} {s["points"]:>2} pts  {s["status"]}')
    (a.out / 'lean_grade.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n')
    print('report:', (a.out / 'lean_grade.json').resolve())


if __name__ == '__main__':
    main()
