"""Export exam-only files to a fresh workspace."""
import shutil
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parent
target = Path(tempfile.mkdtemp(prefix='agent14-'))
shutil.copytree(root/'exam',target/'exam')
shutil.copyfile(target/'exam/answer.md',target/'answer.md')
print(target)
