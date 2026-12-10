#!/usr/bin/env python3
"""
Export all Markdown documentation in docs/*.md into clean, formatted Microsoft Word (.docx) files
inside docs/word/, plus a combined CapGo-Toan-Bo-Tai-Lieu.docx manual.
Uses only Python standard library so no external packages are required.
"""

from __future__ import annotations

import pathlib
import re
import zipfile
from xml.sax.saxutils import escape

ROOT = pathlib.Path(__file__).resolve().parent.parent
DOCS_DIR = ROOT / "docs"
WORD_DIR = DOCS_DIR / "word"

CONTENT_TYPES_XML = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>
"""

RELS_XML = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>
"""

DOC_RELS_XML = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>
"""

STYLES_XML = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:docDefaults>
    <w:rPrDefault>
      <w:rPr>
        <w:rFonts w:ascii="Segoe UI" w:hAnsi="Segoe UI" w:cs="Segoe UI"/>
        <w:color w:val="302A24"/>
        <w:sz w:val="22"/>
        <w:szCs w:val="22"/>
      </w:rPr>
    </w:rPrDefault>
    <w:pPrDefault>
      <w:pPr>
        <w:spacing w:after="100" w:line="276" w:lineRule="auto"/>
      </w:pPr>
    </w:pPrDefault>
  </w:docDefaults>
  <w:style w:type="paragraph" w:default="1" w:styleId="Normal">
    <w:name w:val="Normal"/>
  </w:style>
</w:styles>
"""


def strip_md_links(text: str) -> str:
    return re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r"\1", text)


def parse_inline_runs(text: str, base_color: str = "302A24", base_size: int = 22, base_bold: bool = False) -> str:
    text = strip_md_links(text)
    pattern = re.compile(r"(`[^`]+`|\*\*[^*]+\*\*|\*[^*]+\*)")
    parts = pattern.split(text)
    xml_runs: list[str] = []
    for part in parts:
        if not part:
            continue
        bold = base_bold
        italic = False
        color = base_color
        font = "Segoe UI"
        sz = base_size
        content = part
        shading = ""
        if part.startswith("`") and part.endswith("`") and len(part) >= 2:
            content = part[1:-1]
            font = "Consolas"
            color = "7A4E2D"
            sz = max(18, base_size - 2)
            shading = '<w:shd w:val="clear" w:color="auto" w:fill="F3ECE1"/>'
        elif part.startswith("**") and part.endswith("**") and len(part) >= 4:
            content = part[2:-2]
            bold = True
        elif part.startswith("*") and part.endswith("*") and len(part) >= 2:
            content = part[1:-1]
            italic = True

        rpr = [f'<w:rFonts w:ascii="{font}" w:hAnsi="{font}" w:cs="{font}"/>']
        if bold:
            rpr.append("<w:b/>")
        if italic:
            rpr.append("<w:i/>")
        rpr.append(f'<w:color w:val="{color}"/>')
        rpr.append(f'<w:sz w:val="{sz}"/><w:szCs w:val="{sz}"/>')
        if shading:
            rpr.append(shading)

        xml_runs.append(
            f'<w:r><w:rPr>{"".join(rpr)}</w:rPr><w:t xml:space="preserve">{escape(content)}</w:t></w:r>'
        )
    return "".join(xml_runs) if xml_runs else '<w:r><w:t></w:t></w:r>'


def make_paragraph(text: str, *, space_before: int = 0, space_after: int = 100,
                   color: str = "302A24", size: int = 22, bold: bool = False,
                   left_indent: int = 0, shd_fill: str | None = None,
                   left_border: str | None = None, bottom_border: str | None = None,
                   page_break_before: bool = False) -> str:
    ppr = []
    if page_break_before:
        ppr.append("<w:pageBreakBefore/>")
    ppr.append(f'<w:spacing w:before="{space_before}" w:after="{space_after}" w:line="276" w:lineRule="auto"/>')
    if left_indent > 0:
        ppr.append(f'<w:ind w:left="{left_indent}"/>')
    if shd_fill:
        ppr.append(f'<w:shd w:val="clear" w:color="auto" w:fill="{shd_fill}"/>')
    borders = []
    if left_border:
        borders.append(f'<w:left w:val="single" w:sz="18" w:space="8" w:color="{left_border}"/>')
    if bottom_border:
        borders.append(f'<w:bottom w:val="single" w:sz="6" w:space="4" w:color="{bottom_border}"/>')
    if borders:
        ppr.append(f'<w:pBdr>{"".join(borders)}</w:pBdr>')
    runs = parse_inline_runs(text, base_color=color, base_size=size, base_bold=bold)
    return f'<w:p><w:pPr>{"".join(ppr)}</w:pPr>{runs}</w:p>'


def make_code_block(lines: list[str]) -> str:
    paras = []
    for idx, line in enumerate(lines):
        sb = 80 if idx == 0 else 0
        sa = 80 if idx == len(lines) - 1 else 20
        paras.append(
            f'<w:p><w:pPr>'
            f'<w:spacing w:before="{sb}" w:after="{sa}" w:line="240" w:lineRule="auto"/>'
            f'<w:ind w:left="220" w:right="220"/>'
            f'<w:shd w:val="clear" w:color="auto" w:fill="F3ECE1"/>'
            f'<w:pBdr><w:left w:val="single" w:sz="12" w:space="8" w:color="A77751"/></w:pBdr>'
            f'</w:pPr>'
            f'<w:r><w:rPr><w:rFonts w:ascii="Consolas" w:hAnsi="Consolas" w:cs="Consolas"/>'
            f'<w:color w:val="302A24"/><w:sz w:val="18"/><w:szCs w:val="18"/></w:rPr>'
            f'<w:t xml:space="preserve">{escape(line)}</w:t></w:r></w:p>'
        )
    return "".join(paras)


def make_table(rows: list[list[str]]) -> str:
    if not rows:
        return ""
    num_cols = max(len(r) for r in rows)
    col_w = max(1200, int(9200 / max(1, num_cols)))
    grid = "".join(f'<w:gridCol w:w="{col_w}"/>' for _ in range(num_cols))
    tbl_borders = (
        '<w:tblBorders>'
        '<w:top w:val="single" w:sz="6" w:space="0" w:color="D8C9B8"/>'
        '<w:left w:val="single" w:sz="6" w:space="0" w:color="D8C9B8"/>'
        '<w:bottom w:val="single" w:sz="6" w:space="0" w:color="D8C9B8"/>'
        '<w:right w:val="single" w:sz="6" w:space="0" w:color="D8C9B8"/>'
        '<w:insideH w:val="single" w:sz="4" w:space="0" w:color="E9DFD3"/>'
        '<w:insideV w:val="single" w:sz="4" w:space="0" w:color="E9DFD3"/>'
        '</w:tblBorders>'
    )
    tr_xml: list[str] = []
    for r_idx, row in enumerate(rows):
        is_header = r_idx == 0
        cells_xml: list[str] = []
        for c_idx in range(num_cols):
            val = row[c_idx] if c_idx < len(row) else ""
            fill = "F4E8DB" if is_header else ("FFFDFA" if r_idx % 2 == 1 else "FFFFFF")
            p = make_paragraph(
                val,
                space_before=40,
                space_after=40,
                color="302A24",
                size=20,
                bold=is_header,
            )
            cells_xml.append(
                f'<w:tc><w:tcPr>'
                f'<w:tcW w:w="{col_w}" w:type="dxa"/>'
                f'<w:shd w:val="clear" w:color="auto" w:fill="{fill}"/>'
                f'<w:tcMar><w:top w:w="70" w:type="dxa"/><w:bottom w:w="70" w:type="dxa"/>'
                f'<w:left w:w="100" w:type="dxa"/><w:right w:w="100" w:type="dxa"/></w:tcMar>'
                f'</w:tcPr>{p}</w:tc>'
            )
        tr_hdr = "<w:trPr><w:tblHeader/></w:trPr>" if is_header else ""
        tr_xml.append(f'<w:tr>{tr_hdr}{"".join(cells_xml)}</w:tr>')

    return (
        f'<w:tbl><w:tblPr><w:tblW w:w="9200" w:type="dxa"/>{tbl_borders}</w:tblPr>'
        f'<w:tblGrid>{grid}</w:tblGrid>{"".join(tr_xml)}</w:tbl>'
        f'<w:p><w:pPr><w:spacing w:after="80"/></w:pPr></w:p>'
    )


def split_table_row(line: str) -> list[str]:
    stripped = line.strip().strip("|")
    return [c.strip() for c in stripped.split("|")]


def is_table_separator(line: str) -> bool:
    s = line.strip()
    return bool(re.match(r"^\|?[\s:\-|]+\|?$", s)) and "-" in s


def markdown_to_body_xml(md_text: str, *, start_on_new_page: bool = False) -> str:
    lines = md_text.splitlines()
    blocks: list[str] = []
    i = 0
    first_heading_used = False

    while i < len(lines):
        raw = lines[i]
        stripped = raw.strip()

        if not stripped:
            i += 1
            continue

        if stripped == "---":
            blocks.append(make_paragraph("", space_before=40, space_after=80, bottom_border="E9DFD3"))
            i += 1
            continue

        # Code block
        if stripped.startswith("```"):
            i += 1
            code_lines = []
            while i < len(lines) and not lines[i].strip().startswith("```"):
                code_lines.append(lines[i])
                i += 1
            i += 1
            blocks.append(make_code_block(code_lines if code_lines else [""]))
            continue

        # Markdown Table
        if "|" in stripped and i + 1 < len(lines) and is_table_separator(lines[i + 1]):
            table_rows = [split_table_row(lines[i])]
            i += 2
            while i < len(lines) and "|" in lines[i] and lines[i].strip():
                if not is_table_separator(lines[i]):
                    table_rows.append(split_table_row(lines[i]))
                i += 1
            blocks.append(make_table(table_rows))
            continue

        # Headings
        if stripped.startswith("# "):
            pb = start_on_new_page and not first_heading_used
            first_heading_used = True
            blocks.append(
                make_paragraph(
                    stripped[2:].strip(),
                    space_before=160,
                    space_after=120,
                    color="302A24",
                    size=34,
                    bold=True,
                    bottom_border="A77751",
                    page_break_before=pb,
                )
            )
            i += 1
            continue
        if stripped.startswith("## "):
            blocks.append(
                make_paragraph(
                    stripped[3:].strip(),
                    space_before=200,
                    space_after=80,
                    color="A77751",
                    size=28,
                    bold=True,
                )
            )
            i += 1
            continue
        if stripped.startswith("### "):
            blocks.append(
                make_paragraph(
                    stripped[4:].strip(),
                    space_before=140,
                    space_after=60,
                    color="302A24",
                    size=24,
                    bold=True,
                )
            )
            i += 1
            continue

        # Blockquote / Alert
        if stripped.startswith(">"):
            quote_lines = []
            while i < len(lines) and lines[i].strip().startswith(">"):
                q = lines[i].strip().lstrip(">").strip()
                if q.startswith("[!") and "]" in q:
                    q = q.split("]", 1)[1].strip()
                if q:
                    quote_lines.append(q)
                i += 1
            for qline in quote_lines:
                blocks.append(
                    make_paragraph(
                        qline,
                        space_before=40,
                        space_after=60,
                        color="302A24",
                        size=21,
                        left_indent=240,
                        shd_fill="F4E8DB",
                        left_border="A77751",
                    )
                )
            continue

        # Bullets or numbered lists
        bullet_match = re.match(r"^(\s*)([-*]|\d+\.)\s+(.*)$", raw)
        if bullet_match:
            indent_spaces = len(bullet_match.group(1))
            marker = bullet_match.group(2)
            content = bullet_match.group(3).strip()
            prefix = "• " if marker in ("-", "*") else f"{marker} "
            indent_twips = 280 + min(3, indent_spaces // 2) * 240
            blocks.append(
                make_paragraph(
                    prefix + content,
                    space_before=20,
                    space_after=50,
                    left_indent=indent_twips,
                    size=21,
                )
            )
            i += 1
            continue

        # Normal paragraph
        blocks.append(make_paragraph(stripped, space_before=20, space_after=80, size=22))
        i += 1

    return "".join(blocks)


def write_docx(out_path: pathlib.Path, body_xml: str) -> None:
    document_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
        f'<w:body>{body_xml}'
        '<w:sectPr>'
        '<w:pgSz w:w="11906" w:h="16838"/>'
        '<w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134" w:header="708" w:footer="708" w:gutter="0"/>'
        '</w:sectPr>'
        '</w:body></w:document>'
    )
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(out_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("[Content_Types].xml", CONTENT_TYPES_XML)
        zf.writestr("_rels/.rels", RELS_XML)
        zf.writestr("word/_rels/document.xml.rels", DOC_RELS_XML)
        zf.writestr("word/styles.xml", STYLES_XML)
        zf.writestr("word/document.xml", document_xml)


def main() -> None:
    WORD_DIR.mkdir(parents=True, exist_ok=True)
    md_files = sorted(DOCS_DIR.glob("*.md"))
    if not md_files:
        print("No markdown files found in docs/")
        return

    combined_parts: list[str] = []
    for idx, md_path in enumerate(md_files):
        md_text = md_path.read_text(encoding="utf-8")
        out_file = WORD_DIR / f"{md_path.stem}.docx"
        body_single = markdown_to_body_xml(md_text, start_on_new_page=False)
        write_docx(out_file, body_single)
        print(f"Exported: {out_file} ({out_file.stat().st_size} bytes)")

        combined_parts.append(markdown_to_body_xml(md_text, start_on_new_page=(idx > 0)))

    combined_out = WORD_DIR / "CapGo-Toan-Bo-Tai-Lieu.docx"
    write_docx(combined_out, "".join(combined_parts))
    print(f"Exported combined: {combined_out} ({combined_out.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
