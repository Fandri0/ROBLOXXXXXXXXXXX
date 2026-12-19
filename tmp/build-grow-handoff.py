from io import BytesIO
from pathlib import Path

from PIL import Image
from docx import Document
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.opc.constants import RELATIONSHIP_TYPE
from docx.shared import Inches, Pt, RGBColor

root = Path.cwd()
doc = Document()
doc.core_properties.title = 'Grow AI. Передача разработки'
doc.core_properties.subject = 'План продолжения и разбор Throw a Seed'
doc.core_properties.author = 'Grow AI'

section = doc.sections[0]
section.page_width, section.page_height = Inches(8.5), Inches(11)
section.top_margin = section.bottom_margin = Inches(1)
section.left_margin = section.right_margin = Inches(1)
section.footer_distance = Inches(.52)

for name in ['Normal', 'Title', 'Heading 1', 'Heading 2', 'List Bullet', 'Caption', 'Footer']:
    style = doc.styles[name]
    style.font.name = 'Times New Roman'
    style.font.color.rgb = RGBColor.from_string('000000')
    fonts = style.element.get_or_add_rPr().rFonts
    for key in ('asciiTheme', 'hAnsiTheme', 'eastAsiaTheme', 'cstheme'):
        fonts.attrib.pop(qn('w:' + key), None)
    style.paragraph_format.line_spacing = 1.1
    style.paragraph_format.space_after = Pt(6)

normal = doc.styles['Normal']
normal.font.size = Pt(12)
normal.paragraph_format.space_before = Pt(0)
lang = OxmlElement('w:lang')
lang.set(qn('w:val'), 'ru-RU')
normal.element.get_or_add_rPr().append(lang)

title_style = doc.styles['Title']
title_style.font.size = Pt(19)
title_style.font.bold = True
title_style.paragraph_format.keep_with_next = True
for border in title_style.element.xpath('./w:pPr/w:pBdr/w:bottom'):
    border.set(qn('w:val'), 'nil')

for name, size, before in [('Heading 1', 15, 11), ('Heading 2', 12, 7)]:
    style = doc.styles[name]
    style.font.size = Pt(size)
    style.font.bold = True
    style.paragraph_format.space_before = Pt(before)
    style.paragraph_format.keep_with_next = True

for name in ['Caption', 'Footer']:
    doc.styles[name].font.size = Pt(10)
doc.styles['Caption'].font.italic = False
doc.styles['Caption'].paragraph_format.space_before = Pt(4)
doc.styles['Caption'].paragraph_format.keep_with_next = False

footer = section.footer.paragraphs[0]
footer.alignment = WD_ALIGN_PARAGRAPH.CENTER
field = OxmlElement('w:fldSimple')
field.set(qn('w:instr'), 'PAGE')
footer._p.append(field)

def p(text='', style=None):
    return doc.add_paragraph(text, style)

def h(text):
    return doc.add_heading(text, 1)

def sub(text):
    return doc.add_heading(text, 2)

def entry(label, text):
    row = p()
    row.add_run(label + '. ').bold = True
    row.add_run(text)
    return row

def link(row, label, url):
    tag = OxmlElement('w:hyperlink')
    tag.set(qn('r:id'), doc.part.relate_to(url, RELATIONSHIP_TYPE.HYPERLINK, is_external=True))
    run = row.add_run(label)
    run.font.color.rgb = RGBColor.from_string('235784')
    run.underline = True
    tag.append(run._r)
    row._p.append(tag)

def link_line(text, label, url):
    row = p(text)
    link(row, label, url)
    return row

def pair(items):
    table = doc.add_table(rows=1, cols=2)
    table.autofit = False
    for col in table.columns:
        col.width = Inches(3.25)
    props = table._tbl.tblPr
    margins = OxmlElement('w:tblCellMar')
    for side in ['top', 'bottom', 'left', 'right']:
        item = OxmlElement('w:' + side)
        item.set(qn('w:w'), '0' if side in ['top', 'bottom'] else '60')
        item.set(qn('w:type'), 'dxa')
        margins.append(item)
    props.append(margins)
    table.rows[0]._tr.get_or_add_trPr().append(OxmlElement('w:cantSplit'))
    for cell, (relative, alt, caption, url) in zip(table.rows[0].cells, items):
        cell.width = Inches(3.25)
        row = cell.paragraphs[0]
        row.paragraph_format.space_after = Pt(0)
        row.paragraph_format.keep_with_next = True
        row.alignment = WD_ALIGN_PARAGRAPH.CENTER
        with Image.open(root / relative) as im:
            im.thumbnail((1200, 760))
            stream = BytesIO()
            im.convert('RGB').save(stream, format='JPEG', quality=91, optimize=True)
        stream.seek(0)
        pic = row.add_run().add_picture(stream, width=Inches(3.14))
        pic._inline.docPr.set('descr', alt)
        row = cell.add_paragraph(caption, 'Caption')
        if url:
            row.add_run(' ')
            link(row, 'Источник', url)

ref = 'https://www.roblox.com/games/129081220403721/Throw-a-Seed'
guide = 'https://bloxodes.com/articles/throw-a-seed-beginner-guide'
luck = 'https://bloxodes.com/articles/throw-a-seed-luck-guide'

doc.add_heading('Grow AI. Передача разработки', 0)
p('Roblox Studio   /   рабочая сборка v21   /   19 декабря 2026')
p('Задача следующей итерации — сделать первые три зоны полноценной игрой. Игрок бросает видеокарту, получает нейросеть, ставит её в сад, зарабатывает и покупает улучшение, которое меняет следующий бросок. После выхода прогресс сохраняется.')

h('Открой проект и пройди первый цикл')
entry('Рабочая сборка', 'Grow AI, Place ID 75976558391798, Team Create. Открой через доступ к проекту в Roblox Studio. Сверь версию с v21 из журнала. Если доступ ещё не выдан, владельцу нужно добавить твой аккаунт. По журналу публичный выпуск v21 не выполнялся.')
entry('Локальные файлы', 'Папка game/ содержит исходники Luau, скриншоты и журнал «Проверки.md». Файл game/Throw-a-GPU.rbxlx — ранняя заготовка. Актуальная сцена и объекты Studio находятся в командном месте. Перед правками проверь совпадение нужных скриптов в Studio и в game/.')
entry('Проверка в Studio', 'Запусти Play. Нажми Throw или F, затем нажми в зелёной зоне шкалы. После награды выбери Go Back, выбери карточку внизу и поставь модель на траву. Auto подберёт место. Проверь рост монет, сядь за ПК через Use PC и повтори бросок. Клавиши I и G открывают список моделей и возвращают в сад.')

h('Состояние сборки по журналу и исходникам')
entry('Игровой цикл', 'Есть бросок со шкалой, полёт по трём зонам, раскрытие награды, запас, размещение и снятие модели, Auto и Best, пассивный доход, Index и расширение сада. Первый бросок даёт «Импульс». Доступны 15 моделей. Старт — 12 мест, первое расширение стоит 120 монет, предел — 30 мест.')
entry('Ближайшие пробелы', 'Профиль живёт до конца сессии. Стартовый ПК даёт опыт, а покупка и смена ПК или видеокарты ещё не подключены к серверу. Офлайн-доход и продажа есть в расчётных модулях, но игроку пока недоступны.')
entry('Что уже проверяли', 'В журнале game/Проверки.md зафиксированы 9 успешных тестов, ручной проход и касания в эмуляторе iPhone 17 Pro. Остались прогон с несколькими клиентами и проверка на физическом телефоне.')

doc.add_page_break()
h('Throw a Seed и Grow AI')
link_line('Основной референс — игра Fish Time Studios «Брось семечко». У неё три причины для повторного броска. Тренировка повышает дальность, покупка семечка повышает удачу, а место в саду позволяет получать доход с новой находки. На приземлении сразу вырастает растение, поэтому игрок быстро видит эффект каждого улучшения. ', 'Страница игры в Roblox', ref)

pair([
    ('tmp/style-references/game-screen-buttons-31e18f833b3d.webp', 'Персонаж перед линией броска в Throw a Seed', 'Throw a Seed. Линия видна с площадки, маршрут читается в глубину.', guide),
    ('game/Throw-EN.jpg', 'Зелёная зона на шкале броска Grow AI', 'Grow AI v21. Шкала всплывает у линии, за ней видны следующие зоны.', None),
])
pair([
    ('tmp/style-references/meadow-zone-luck-0493d3d2af14.webp', 'Название Meadow и множитель удачи в полёте', 'Throw a Seed. Название зоны и текущая удача находятся над трассой.', guide),
    ('game/Reward-EN.jpg', 'Раскрытие Импульса с названием и действиями в Grow AI', 'Grow AI v21. Раскрытие первой модели с доходом и выбором следующего действия.', None),
])

sub('Как перенести читаемость в наш цикл')
entry('Сила даёт дальность', 'Майнинг на ПК заменяет подтягивания. Рядом с текущей дальностью покажи порог следующей зоны, чтобы игрок понимал, сколько осталось тренироваться.')
entry('Карта даёт удачу', 'В карточке покупки покажи текущий и новый множитель. В полёте обновляй удачу на границе зоны, а в результате показывай, за что игрок получил доход.')
row = entry('Находка даёт доход', 'После раскрытия у новичка должен быть очевидный путь до установки модели. Коллекция показывает следующий повод бросить.')
row.add_run(' ')
link(row, 'Разбор удачи в референсе', luck)

doc.add_page_break()
h('План разработки')
p('Предлагаемый порядок. Переходи к следующему этапу после прохождения проверки предыдущего на тестовой копии Grow AI.')

sub('1. Сохранить прогресс и подключить офлайн-доход')
p('В Profiles подключи загрузку, периодическое сохранение, выход и закрытие сервера. Храни версию схемы, монеты, опыт, экипировку и покупки, лимит сада, запас, размещение и журнал находок. Временный номер участка пересчитывай при входе. Сохраняй время последней фиксации и доход установленных моделей. Обработай ошибки загрузки и записи и повторный вход.')
entry('Готово, когда', 'После выхода и входа восстановились модели, их позиции, монеты и улучшения. Офлайн-начисление за один период выдаётся один раз. Текущая формула Economy.Offline10 использует 10% обычного темпа и предел 8 часов, проверь её на нуле и на пределе. При сбое загрузки новый пустой профиль не затирает прежний.')

sub('2. Сделать первую покупку частью цикла')
p('Возьми по одному следующему ПК и видеокарте из Balance. Добавь серверную покупку и экипировку. ПК меняет скорость опыта, видеокарта — множитель удачи, расширение сада — число мест. В окнах покажи цену, текущую и следующую характеристику, а после покупки обнови состояние экрана. Если стартовая цена требует слишком долгого ожидания, подбери её по пробным прогонам.')
entry('Готово, когда', 'Купленный ПК быстрее доводит игрока до следующей зоны. Купленная карта остаётся в инвентаре, её можно переэкипировать, и множитель виден в следующем броске. Повторная покупка не списывает монеты, а покупка места по-прежнему проходит с 12 до 13.')

sub('3. Довести первую сессию и проверить разные устройства')
p('Свяжи подсказки первого броска, установки, тренировки и покупки. Измерь время до первого броска, установки, первого порога 60 м и покупки. Проверь возврат камеры, HUD и управления после награды, Skip и респавна. Для проверки баланса используй запись нескольких чистых сессий.')
entry('Готово, когда', 'Новый игрок на ПК и телефоне сам находит бросок, ставит модель, понимает источник монет и выбирает улучшение. В игре на двух клиентах участки и доход ведут себя независимо. В интерфейсе и на табличках надписи, значения и цены разделены отступами.')

sub('4. Расширять контент после проверки цикла')
p('Подключай по одной новой зоне с отдельным пулом моделей, настройкой дальности и проверкой наград. Первой возьми «Лазерную шину» из Balance. Продажу дубликатов, остальную линейку ПК и карт, наборы и события добавляй после замеров прогрессии первых трёх зон.')

doc.add_page_break()
h('Код и критерии приёмки')
entry('ServerScriptService', 'Bootstrap.server.luau принимает запросы, рассчитывает бросок, выдаёт награду и отправляет Flight. Profiles.luau хранит состояние, доход, места и инвентарь. Plots.luau назначает участок и обновляет модели в мире.')
entry('ServerStorage', 'Balance.luau содержит каталог, зоны и улучшения. Economy.luau рассчитывает дальность, удачу, выпадение и доход. Coins10 и Rate10 выражены в десятых долях монеты, цены мест — в целых монетах. Сохраняй стабильные ID каталога.')
entry('ReplicatedStorage и клиент', 'Protocol.luau задаёт ограничения и общий формат. Net, FlightCard и сцену сверяй в Studio. GardenHUD.client.luau управляет экранами и вводом, Cine, Discovery и ThrowMotion — полётом и раскрытием. Данные о награде приходят с сервера, клиент проигрывает сцену.')
entry('Границы зон', 'Долина компьютеров — с 0 м и ×1, Водяное охлаждение — с 60 м и ×1,3, Системная ошибка — со 140 м и ×1,7. Перед добавлением четвёртой зоны формируй stages для Flight из Balance. Сейчас первые три ступени зашиты в Bootstrap, а лимит задан в Protocol.MaxZone.')

h('Что прогнать перед передачей следующей версии')
for text in [
    'На тестовой копии запусти UnitTestRunner в Play. Точки входа лежат в game/tests/, а сценарии — в ServerStorage.UnitTest.Cases. Сверь итог в Output. Отдельно прогони CheckEconomy для каталога.',
    'Новый профиль — первый бросок, размещение, рост денег, майнинг, проверка границ 59/60 и 139/140 м, покупка, экипировка и повторный бросок.',
    'Возвращающийся профиль — восстановление монет и расстановки, однократный офлайн-доход, корректная работа после переподключения.',
    'Два клиента — отдельные сады, одинаковые запросы на покупку не дублируют списание, уход игрока освобождает его участок. Телефон — попадание по шкале, установка, возврат и повторный бросок.',
]:
    p(text, 'List Bullet')

h('Где искать проектные решения')
p('game/Проверки.md — журнал v21 и управление. Нейросети.md — модели и мутации первых зон. Видеокарты.md, Компьютеры.md и Коллекция.md — задел для следующих этапов. Throw-a-GPU.md и output/ProjectKit/ — раннее исследование и материалы для сверки. Текущие лимиты и цены бери из исходников v21.')

doc.save(root / 'output' / 'Grow AI — передача разработки.docx')
