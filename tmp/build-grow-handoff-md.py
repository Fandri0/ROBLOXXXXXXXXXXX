from pathlib import Path
import re
from urllib.parse import quote, unquote

from docx import Document
from docx.table import Table
from docx.text.paragraph import Paragraph

root = Path.cwd()
target = root / 'output' / 'Grow AI — передача разработки.md'
doc = Document(target.with_suffix('.docx'))
images = iter([
    '../tmp/style-references/game-screen-buttons-31e18f833b3d.webp',
    '../game/Throw-EN.jpg',
    '../tmp/style-references/meadow-zone-luck-0493d3d2af14.webp',
    '../game/Reward-EN.jpg',
])

def paragraph_text(para):
    result = []
    for part in para.iter_inner_content():
        if hasattr(part, 'url'):
            result.append(f'[{part.text}]({part.url})')
        elif part.text:
            if part.bold:
                result.append(f'**{part.text.strip()}**' + (' ' if part.text.endswith(' ') else ''))
            else:
                result.append(part.text)
    return ''.join(result).strip()

blocks = []
for element in doc.element.body:
    if element.tag.endswith('}p'):
        para = Paragraph(element, doc)
        content = paragraph_text(para)
        if not content:
            continue
        style = para.style.name
        prefix = {'Title': '# ', 'Heading 1': '## ', 'Heading 2': '### ', 'List Bullet': '- '}.get(style, '')
        if style == 'List Bullet' and blocks[-1].startswith('- '):
            blocks[-1] += '\n- ' + content
        else:
            blocks.append(prefix + content)
    elif element.tag.endswith('}tbl'):
        for cell in Table(element, doc).rows[0].cells:
            picture, caption = cell.paragraphs
            alt = picture._p.xpath('.//wp:docPr')[0].get('descr')
            path = next(images)
            blocks.append(f'![{alt}]({path})\n\n{paragraph_text(caption)}')

markdown = '\n\n'.join(blocks) + '\n'
markdown = markdown.replace('Roblox Studio   /   рабочая сборка v21   /   19 декабря 2026', 'Roblox Studio, рабочая сборка v21, 19 декабря 2026')
markdown = markdown.replace('**Готово, когда.**', '**Критерий готовности.**')
paths = {
    'game/Проверки.md': '../game/Проверки.md',
    'game/Throw-a-GPU.rbxlx': '../game/Throw-a-GPU.rbxlx',
    'game/tests/': '../game/tests/',
    'Нейросети.md': '../Нейросети.md',
    'Видеокарты.md': '../Видеокарты.md',
    'Компьютеры.md': '../Компьютеры.md',
    'Коллекция.md': '../Коллекция.md',
    'Throw-a-GPU.md': '../Throw-a-GPU.md',
    'output/ProjectKit/': 'ProjectKit/',
}
pattern = '|'.join(re.escape(label) for label in paths)
markdown = re.sub(pattern, lambda m: f'[{m[0]}]({quote(paths[m[0]])})', markdown)
markdown = markdown.replace('журнал «Проверки.md»', 'журнал [«Проверки.md»](../game/Проверки.md)')
for url in re.findall(r'\]\(([^)]+)\)', markdown):
    if not url.startswith('https://'):
        path = target.parent / unquote(url)
        assert path.exists(), path
assert markdown.count('![') == 4
assert markdown.count('### ') == 5
target.write_text(markdown, encoding='utf-8')
print(f'{target.name}, {target.stat().st_size} bytes')
