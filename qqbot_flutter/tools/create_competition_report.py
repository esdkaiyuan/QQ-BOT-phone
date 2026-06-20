from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "阿里比赛_端侧QQ智能自动回复助手_创意方案文档_优化版.docx"
IMAGE_CANDIDATES = [
    ROOT / "app_screenshot.png",
    ROOT / "screenshot.png",
    ROOT / "assets" / "app_screenshot.png",
]


BLUE = "1F4D78"
LIGHT_BLUE = "E8F1FA"
PALE = "F4F7FB"
GRAY = "666666"
INK = "0B2545"


def set_font(run, size=11, bold=False, color=None):
    run.font.name = "Microsoft YaHei"
    run._element.rPr.rFonts.set(qn("w:eastAsia"), "Microsoft YaHei")
    run.font.size = Pt(size)
    run.bold = bold
    if color:
        run.font.color.rgb = RGBColor.from_string(color)


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def set_cell_border(cell, color="D9E2EC"):
    tc_pr = cell._tc.get_or_add_tcPr()
    borders = tc_pr.first_child_found_in("w:tcBorders")
    if borders is None:
        borders = OxmlElement("w:tcBorders")
        tc_pr.append(borders)
    for edge in ("top", "left", "bottom", "right"):
        tag = "w:" + edge
        element = borders.find(qn(tag))
        if element is None:
            element = OxmlElement(tag)
            borders.append(element)
        element.set(qn("w:val"), "single")
        element.set(qn("w:sz"), "6")
        element.set(qn("w:space"), "0")
        element.set(qn("w:color"), color)


def paragraph(doc, text="", size=11, bold=False, color=None, align=None, after=6, before=0, line=1.2):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(before)
    p.paragraph_format.space_after = Pt(after)
    p.paragraph_format.line_spacing = line
    if align is not None:
        p.alignment = align
    run = p.add_run(text)
    set_font(run, size=size, bold=bold, color=color)
    return p


def heading(doc, text, level=1):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(16 if level == 1 else 9)
    p.paragraph_format.space_after = Pt(7 if level == 1 else 5)
    run = p.add_run(text)
    set_font(run, size=16 if level == 1 else 13, bold=True, color=BLUE)
    return p


def bullet(doc, text):
    p = doc.add_paragraph(style="List Bullet")
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.15
    run = p.add_run(text)
    set_font(run, 10.5)
    return p


def cell_text(cell, text, size=10, bold=False, fill=None, color=None, align=None):
    cell.text = ""
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(0)
    p.paragraph_format.line_spacing = 1.15
    if align:
        p.alignment = align
    r = p.add_run(text)
    set_font(r, size=size, bold=bold, color=color)
    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
    if fill:
        set_cell_shading(cell, fill)
    set_cell_border(cell)


def table(doc, headers, rows, widths=None):
    t = doc.add_table(rows=1, cols=len(headers))
    t.autofit = False
    for i, h in enumerate(headers):
        cell_text(t.rows[0].cells[i], h, bold=True, fill=LIGHT_BLUE, color=BLUE, align=WD_ALIGN_PARAGRAPH.CENTER)
    for row in rows:
        cells = t.add_row().cells
        for i, item in enumerate(row):
            cell_text(cells[i], item)
    if widths:
        for row in t.rows:
            for i, width in enumerate(widths):
                row.cells[i].width = Cm(width)
    paragraph(doc, "", after=2)
    return t


def info_card(doc, rows):
    t = doc.add_table(rows=len(rows), cols=2)
    t.autofit = False
    for i, (k, v) in enumerate(rows):
        cell_text(t.rows[i].cells[0], k, bold=True, fill=PALE, color=BLUE, align=WD_ALIGN_PARAGRAPH.CENTER)
        cell_text(t.rows[i].cells[1], v)
        t.rows[i].cells[0].width = Cm(3.2)
        t.rows[i].cells[1].width = Cm(12.3)
    return t


def callout(doc, title, body):
    t = doc.add_table(rows=1, cols=1)
    cell = t.rows[0].cells[0]
    set_cell_shading(cell, PALE)
    set_cell_border(cell, "BBD2EA")
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(4)
    r = p.add_run(title)
    set_font(r, 11, True, BLUE)
    p2 = cell.add_paragraph()
    p2.paragraph_format.space_after = Pt(0)
    p2.paragraph_format.line_spacing = 1.2
    r2 = p2.add_run(body)
    set_font(r2, 10.5, False, INK)
    paragraph(doc, "", after=2)


def screenshot_path():
    for path in IMAGE_CANDIDATES:
        if path.exists():
            return path
    return None


def add_screenshot_section(doc):
    heading(doc, "六、App 页面展示", 1)
    paragraph(
        doc,
        "下图用于展示应用的真实使用界面，包括首页运行状态、AI 配置、QQ 消息日志与本地模型测试等核心页面。正式提交前可将 App 截图命名为 app_screenshot.png 放在 qqbot_flutter 目录下后重新生成文档。",
        line=1.25,
    )
    img = screenshot_path()
    if img:
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = p.add_run()
        r.add_picture(str(img), width=Cm(8.5))
        paragraph(doc, "图 1  App 核心页面截图", size=9, color=GRAY, align=WD_ALIGN_PARAGRAPH.CENTER, after=8)
    else:
        t = doc.add_table(rows=1, cols=3)
        labels = ["首页状态", "AI/模型配置", "消息日志"]
        for i, label in enumerate(labels):
            c = t.rows[0].cells[i]
            set_cell_shading(c, "F8FAFC")
            set_cell_border(c, "BBD2EA")
            p = c.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p.paragraph_format.space_before = Pt(34)
            p.paragraph_format.space_after = Pt(34)
            r = p.add_run(label + "\n截图占位")
            set_font(r, 11, True, BLUE)
            c.width = Cm(5.0)
        paragraph(doc, "图 1  App 页面截图占位，替换为真实截图后可用于正式提交", size=9, color=GRAY, align=WD_ALIGN_PARAGRAPH.CENTER, after=8)


def build():
    doc = Document()
    section = doc.sections[0]
    section.page_width = Cm(21)
    section.page_height = Cm(29.7)
    section.top_margin = Cm(2.2)
    section.bottom_margin = Cm(2.2)
    section.left_margin = Cm(2.4)
    section.right_margin = Cm(2.4)

    styles = doc.styles
    styles["Normal"].font.name = "Microsoft YaHei"
    styles["Normal"]._element.rPr.rFonts.set(qn("w:eastAsia"), "Microsoft YaHei")
    styles["Normal"].font.size = Pt(11)

    paragraph(doc, "阿里云 / 通义生态 AI 应用创新参赛材料", size=11, color=GRAY, align=WD_ALIGN_PARAGRAPH.CENTER, after=18)
    paragraph(doc, "端侧 QQ 智能自动回复助手", size=24, bold=True, color=INK, align=WD_ALIGN_PARAGRAPH.CENTER, after=8, line=1.1)
    paragraph(doc, "手机端独立运行的即时通讯 AI Agent 方案", size=14, color=BLUE, align=WD_ALIGN_PARAGRAPH.CENTER, after=24)
    info_card(
        doc,
        [
            ("应用方向", "端侧智能体 / 移动端 AI 应用 / 大模型自动化"),
            ("核心能力", "QQ 消息捕捉、AI 回复生成、自动回复执行、本地模型测试、多厂商模型接入"),
            ("技术路线", "Flutter + Android 通知监听/辅助服务 + 多模型 Provider + GGUF 本地推理适配"),
            ("目标用户", "社群管理员、学生社团、兴趣群运营者、移动端 AI 工具爱好者"),
        ],
    )
    callout(
        doc,
        "方案摘要",
        "本项目不是单纯的大模型聊天界面，而是将大模型能力嵌入真实 QQ 消息场景，形成“感知消息、理解内容、生成回复、执行操作、记录日志”的端侧 Agent 闭环。项目重点降低普通用户部署 QQ AI Bot 的门槛，并探索云端强模型与本地轻模型协同的移动端落地路径。",
    )
    doc.add_page_break()

    heading(doc, "一、应用场景", 1)
    paragraph(doc, "本项目面向高频 QQ 群聊、私聊消息处理场景，构建一款可在 Android 手机端运行的 AI 自动回复助手。用户在 QQ 群中被 @、收到特定关键词消息或需要批量处理重复咨询时，应用可以捕捉 QQ 通知消息，调用端侧或云端大模型生成回复，并通过移动端辅助能力完成回复动作。", line=1.28)
    for item in [
        "社群管理员自动回答群成员常见问题，如入群规则、活动时间、资料领取方式等。",
        "学生社团、兴趣群、赛事群中的通知问答与重复咨询处理。",
        "个人 QQ 号的轻量级 AI 助手，在不依赖电脑的情况下辅助回复消息。",
        "无 PC、无服务器条件下的移动端智能机器人实验与展示。",
        "本地模型离线问答、隐私敏感对话和低成本自动化场景。",
    ]:
        bullet(doc, item)

    heading(doc, "二、用户痛点", 1)
    table(
        doc,
        ["痛点", "说明"],
        [
            ("部署门槛高", "传统 QQ Bot 往往依赖 PC、服务器、OneBot 服务端、协议框架或复杂网络配置，普通用户难以独立完成。"),
            ("移动端体验割裂", "多数方案需要电脑常开，手机只是接收端，无法实现“手机即服务端”的使用体验。"),
            ("AI 配置复杂", "不同厂商接口格式、模型名称、API Key 与参数配置差异明显，用户容易填错或无法判断是否可用。"),
            ("本地模型难落地", "用户即使准备了 GGUF 模型，也缺少模型扫描、模型选择、运行检测和对话测试流程。"),
            ("隐私与成本压力", "群聊内容和个人消息全部上传云端会产生隐私顾虑，长期调用云端模型也会带来成本。"),
            ("自动回复链路不稳定", "手机系统对通知、后台和自动化能力限制较多，消息捕捉、AI 生成、自动发送之间容易断链。"),
        ],
        widths=[3.2, 12.2],
    )

    heading(doc, "三、技术方案", 1)
    heading(doc, "3.1 总体架构", 2)
    paragraph(doc, "项目采用 Flutter + Android 原生能力的混合架构。Flutter 负责应用界面、配置管理、模型选择、日志展示和 AI 对话测试；Android 原生层负责 QQ 通知监听、辅助发送与权限状态检测；AI 层提供云端模型和本地模型两种推理路径；OneBot 兼容层用于统一消息事件结构，方便后续插件化扩展。", line=1.28)
    table(
        doc,
        ["1 感知", "2 理解", "3 生成", "4 执行", "5 观测"],
        [[
            "QQ/TIM 通知监听\n提取群名、发送者、消息正文",
            "OneBot 风格事件结构\n统一消息格式",
            "云端模型或本地 GGUF 模型\n生成回复文本",
            "快捷回复或辅助发送\n完成 QQ 回复",
            "日志与状态面板\n定位权限、模型、发送问题",
        ]],
        widths=[3.1, 3.1, 3.1, 3.1, 3.1],
    )

    heading(doc, "3.2 模型选型", 2)
    paragraph(doc, "模型策略采用“云端强模型 + 本地轻模型”的混合路线。云端模型用于获得更强的语义理解、长文本生成和复杂问答能力；本地模型用于离线、低成本和隐私保护场景。", line=1.25)
    table(
        doc,
        ["模型/厂商", "定位", "价值"],
        [
            ("阿里通义千问 / Qwen", "主要推荐云端模型", "中文理解能力强，适合比赛展示与真实问答场景。"),
            ("Step 系列", "云端补充模型", "用于通用对话、长文本和多轮回复能力补充。"),
            ("智谱 GLM 系列", "国产多厂商适配", "验证多模型 Provider 的兼容能力。"),
            ("小米 MiMo", "移动生态扩展", "面向移动端 AI 生态的接入预留。"),
            ("Qwen2.5 小参数 GGUF", "端侧本地模型", "适合 Android 手机离线推理和基础问答测试。"),
        ],
        widths=[4.0, 3.4, 8.0],
    )

    heading(doc, "3.3 推理框架与端侧适配", 2)
    for item in [
        "云端推理：通过统一 Provider Adapter 封装不同厂商接口，用户填写 API Key 后可获取模型列表并选择模型。",
        "本地推理：采用 llama.cpp / GGML / GGUF 生态，通过 Android NDK 编译运行库，并通过 JNI/FFI 与 Flutter 层通信。",
        "模型管理：支持本地模型扫描、模型选择、运行状态检测、对话测试与错误提示。",
        "端侧执行：通过通知监听服务解析 QQ/TIM 消息，优先使用系统快捷回复，不可用时进入辅助发送流程。",
        "可观测性：App 内展示通知捕捉、AI 生成、发送状态和错误原因，降低调试成本。",
    ]:
        bullet(doc, item)

    heading(doc, "四、创新点", 1)
    table(
        doc,
        ["创新点", "说明"],
        [
            ("手机端独立运行", "区别于传统 PC/服务器 Bot，项目尽可能将消息感知、AI 推理和回复执行放在 Android 手机端完成。"),
            ("云端与本地双模型", "既可使用通义千问等云端模型获得强效果，也可使用 GGUF 本地模型探索离线和隐私场景。"),
            ("多厂商统一接入", "将 Qwen、Step、智谱、小米 MiMo 等模型统一为同一种配置体验，降低用户理解成本。"),
            ("OneBot 兼容思路", "内部消息结构向 OneBot 靠拢，为未来插件生态、自动化工作流和跨机器人平台扩展预留空间。"),
            ("端侧 Agent 闭环", "不是单纯聊天界面，而是完成“感知消息、理解内容、生成回复、执行操作、记录日志”的完整链路。"),
        ],
        widths=[4.0, 11.4],
    )

    heading(doc, "五、预期效果", 1)
    paragraph(doc, "项目完成后，用户可以在一台 Android 手机上实现轻量级 QQ AI 助手能力。对于比赛展示，项目可以体现端侧智能体在真实即时通讯场景中的应用价值，并展示国产大模型与移动端自动化能力结合的可行性。", line=1.28)
    table(
        doc,
        ["效果维度", "预期表现"],
        [
            ("消息捕捉", "QQ 群 @ 消息可被捕捉并进入 App 日志。"),
            ("AI 回复", "AI 可根据消息内容生成自然语言回复，支持云端和本地模型路线。"),
            ("低门槛使用", "普通用户无需 PC 和服务器即可尝试 QQ AI Bot。"),
            ("可观测运行", "App 展示完整运行状态，便于排查权限、模型和发送问题。"),
            ("隐私与成本优化", "本地模型路线可减少云端上传和长期 API 调用成本。"),
        ],
        widths=[3.2, 12.2],
    )

    add_screenshot_section(doc)

    heading(doc, "七、总结", 1)
    paragraph(doc, "本项目围绕“手机端可用的 QQ AI 自动回复助手”展开，重点解决普通用户使用 AI Bot 时遇到的部署复杂、模型配置困难、本地模型不可用、消息链路不闭环等问题。方案通过 Flutter 应用、Android 通知监听、辅助发送、多模型 Provider、本地 GGUF 推理框架等技术组合，构建一个面向真实移动场景的端侧 AI 助手原型。", line=1.28)
    paragraph(doc, "从长期价值看，该项目不仅可以作为 QQ 场景下的 AI 自动回复工具，也可以扩展为移动端个人智能体平台：接入更多即时通讯、日程、知识库和本地工具，让大模型真正参与用户手机上的日常任务执行。", line=1.28)

    for section in doc.sections:
        footer = section.footer.paragraphs[0]
        footer.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = footer.add_run("端侧 QQ 智能自动回复助手 · 创意方案文档")
        set_font(r, 9, False, "888888")

    doc.save(OUT)
    return OUT


if __name__ == "__main__":
    print(build())
