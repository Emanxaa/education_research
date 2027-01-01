"""
Clean `docs/manuscript_v2.qmd` (remove body horizontal rules `---` and inline
backtick boxes), build `docs/reference_academic.docx` matching formal
Times New Roman A4 1.5-spaced academic style, and post-polish rendered DOCX
tables to crisp APA 7th 3-line borders.
"""

from __future__ import annotations

import re
import subprocess
import sys
import zipfile
import xml.etree.ElementTree as ET
from pathlib import Path

DOCS = Path(r"D:\JURNAL\RESED\education_research\docs")
PANDOC = r"C:\Program Files\RStudio\resources\app\bin\quarto\bin\tools\pandoc.exe"
W_NS = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
ET.register_namespace("w", W_NS)


def wtag(t: str) -> str:
    return f"{{{W_NS}}}{t}"


def clean_qmd() -> None:
    qmd_p = DOCS / "manuscript_v2.qmd"
    text = qmd_p.read_text(encoding="utf-8")
    parts = text.split("---", 2)
    assert len(parts) == 3, "YAML frontmatter not found cleanly"
    yaml_hdr = "---" + parts[1] + "---"
    body = parts[2]

    # Remove all horizontal rules in body
    body = re.sub(r"(?m)^\s*---\s*$\r?\n?", "", body)

    # Remove all inline backtick boxes cleanly
    bt = chr(96)
    pat = re.compile(bt + "([^" + bt + "]+)" + bt)

    def clean_tick(m: re.Match) -> str:
        s = m.group(1)
        if re.fullmatch(r"(OR|p|N|n|r|I|SE|ICC|MOR|PCV|DEFF|AME)\b.*", s):
            s = re.sub(r"\b(OR|p|N|n|r|I|SE)\b", r"*\1*", s)
        return s

    body = pat.sub(clean_tick, body)
    body = re.sub(r"\n{3,}", "\n\n", body)
    qmd_p.write_text(yaml_hdr + body, encoding="utf-8")
    print(f"Cleaned manuscript_v2.qmd | backticks={body.count(bt)} | body_hr={len(re.findall(r'(?m)^\\s*---\\s*$', body))}")


def build_reference_docx() -> None:
    ref_p = DOCS / "reference_academic.docx"
    raw_ref = subprocess.check_output([PANDOC, "--print-default-data-file", "reference.docx"])
    ref_p.write_bytes(raw_ref)

    with zipfile.ZipFile(ref_p, "r") as zin:
        items = {n: zin.read(n) for n in zin.namelist()}

    styles_root = ET.fromstring(items["word/styles.xml"])

    def set_style(st, font_name="Times New Roman", sz_pt=None, bold=None, italic=None, color="000000", jc=None, line_240=None, before=None, after=None):
        rpr = st.find(wtag("rPr"))
        if rpr is None:
            rpr = ET.SubElement(st, wtag("rPr"))
        rf = rpr.find(wtag("rFonts"))
        if rf is None:
            rf = ET.SubElement(rpr, wtag("rFonts"))
        for k in ("ascii", "hAnsi", "cs", "eastAsia"):
            rf.set(wtag(k), font_name)
        for k in ("asciiTheme", "hAnsiTheme", "cstheme", "eastAsiaTheme"):
            if wtag(k) in rf.attrib:
                del rf.attrib[wtag(k)]
        if sz_pt is not None:
            for tag in ("sz", "szCs"):
                el = rpr.find(wtag(tag))
                if el is None:
                    el = ET.SubElement(rpr, wtag(tag))
                el.set(wtag("val"), str(int(sz_pt * 2)))
        if color is not None:
            rc = rpr.find(wtag("color"))
            if rc is None:
                rc = ET.SubElement(rpr, wtag("color"))
            rc.set(wtag("val"), color)
            if wtag("themeColor") in rc.attrib:
                del rc.attrib[wtag("themeColor")]
        if bold is not None:
            b_el = rpr.find(wtag("b"))
            if bold and b_el is None:
                ET.SubElement(rpr, wtag("b"))
            elif not bold and b_el is not None:
                rpr.remove(b_el)
        if italic is not None:
            i_el = rpr.find(wtag("i"))
            if italic and i_el is None:
                ET.SubElement(rpr, wtag("i"))
            elif not italic and i_el is not None:
                rpr.remove(i_el)
        ppr = st.find(wtag("pPr"))
        if ppr is None:
            ppr = ET.SubElement(st, wtag("pPr"))
        if jc is not None:
            je = ppr.find(wtag("jc"))
            if je is None:
                je = ET.SubElement(ppr, wtag("jc"))
            je.set(wtag("val"), jc)
        if any(x is not None for x in (line_240, before, after)):
            sp = ppr.find(wtag("spacing"))
            if sp is None:
                sp = ET.SubElement(ppr, wtag("spacing"))
            if line_240 is not None:
                sp.set(wtag("line"), str(line_240))
                sp.set(wtag("lineRule"), "auto")
            if before is not None:
                sp.set(wtag("before"), str(before))
            if after is not None:
                sp.set(wtag("after"), str(after))

    for st in styles_root.findall(wtag("style")):
        sid = st.attrib.get(wtag("styleId"), "")
        if sid in ("Normal", "BodyText", "FirstParagraph", "Compact"):
            set_style(st, sz_pt=12, color="000000", jc="both", line_240=360, after=120)
        elif sid == "Title":
            set_style(st, sz_pt=14, bold=True, color="000000", jc="center", line_240=280, before=0, after=120)
        elif sid == "Subtitle":
            set_style(st, sz_pt=12, italic=True, color="222222", jc="center", line_240=280, before=0, after=160)
        elif sid == "Heading1":
            set_style(st, sz_pt=13, bold=True, italic=False, color="000000", jc="left", before=260, after=120)
        elif sid == "Heading2":
            set_style(st, sz_pt=12, bold=True, italic=False, color="000000", jc="left", before=220, after=100)
        elif sid == "Heading3":
            set_style(st, sz_pt=12, bold=True, italic=True, color="000000", jc="left", before=160, after=80)
        elif sid in ("Caption", "ImageCaption", "TableCaption"):
            set_style(st, sz_pt=10.5, italic=False, color="111111", jc="left", line_240=260, before=80, after=100)
        elif sid == "Date":
            set_style(st, sz_pt=11, color="333333", jc="center", after=180)

    items["word/styles.xml"] = ET.tostring(styles_root, encoding="utf-8", xml_declaration=True)

    doc_root = ET.fromstring(items["word/document.xml"])
    sectPr = doc_root.find(f".//{wtag('sectPr')}")
    if sectPr is not None:
        pgSz = sectPr.find(wtag("pgSz"))
        if pgSz is None:
            pgSz = ET.SubElement(sectPr, wtag("pgSz"))
        pgSz.set(wtag("w"), "11906")
        pgSz.set(wtag("h"), "16838")
        pgMar = sectPr.find(wtag("pgMar"))
        if pgMar is None:
            pgMar = ET.SubElement(sectPr, wtag("pgMar"))
        for m in ("top", "right", "bottom", "left"):
            pgMar.set(wtag(m), "1440")
    items["word/document.xml"] = ET.tostring(doc_root, encoding="utf-8", xml_declaration=True)

    with zipfile.ZipFile(ref_p, "w", zipfile.ZIP_DEFLATED) as zout:
        for n, data in items.items():
            zout.writestr(n, data)
    print(f"Built {ref_p.name} cleanly.")


def polish_docx_tables() -> None:
    docx_p = DOCS / "manuscript_v2.docx"
    with zipfile.ZipFile(docx_p, "r") as zin:
        items = {n: zin.read(n) for n in zin.namelist()}

    root = ET.fromstring(items["word/document.xml"])
    tbl_count = 0
    for tbl in root.findall(f".//{wtag('tbl')}"):
        tbl_count += 1
        tblPr = tbl.find(wtag("tblPr"))
        if tblPr is None:
            tblPr = ET.SubElement(tbl, wtag("tblPr"))
        bdr = tblPr.find(wtag("tblBorders"))
        if bdr is not None:
            tblPr.remove(bdr)
        bdr = ET.SubElement(tblPr, wtag("tblBorders"))
        for side, val, sz in [
            ("top", "single", "8"),
            ("bottom", "single", "8"),
            ("left", "none", "0"),
            ("right", "none", "0"),
            ("insideH", "none", "0"),
            ("insideV", "none", "0"),
        ]:
            el = ET.SubElement(bdr, wtag(side))
            el.set(wtag("val"), val)
            if sz != "0":
                el.set(wtag("sz"), sz)
                el.set(wtag("space"), "0")
                el.set(wtag("color"), "000000")

        trs = tbl.findall(wtag("tr"))
        for r_idx, tr in enumerate(trs):
            for tc in tr.findall(wtag("tc")):
                tcPr = tc.find(wtag("tcPr"))
                if tcPr is None:
                    tcPr = ET.SubElement(tc, wtag("tcPr"))
                tcB = tcPr.find(wtag("tcBorders"))
                if tcB is not None:
                    tcPr.remove(tcB)
                if r_idx == 0:
                    tcB = ET.SubElement(tcPr, wtag("tcBorders"))
                    bot = ET.SubElement(tcB, wtag("bottom"))
                    bot.set(wtag("val"), "single")
                    bot.set(wtag("sz"), "6")
                    bot.set(wtag("space"), "0")
                    bot.set(wtag("color"), "000000")
                # Set 9.5pt Times New Roman inside table cells
                for r in tc.findall(f".//{wtag('r')}"):
                    rPr = r.find(wtag("rPr"))
                    if rPr is None:
                        rPr = ET.SubElement(r, wtag("rPr"))
                    rf = rPr.find(wtag("rFonts"))
                    if rf is None:
                        rf = ET.SubElement(rPr, wtag("rFonts"))
                    for k in ("ascii", "hAnsi", "cs"):
                        rf.set(wtag(k), "Times New Roman")
                    for tag in ("sz", "szCs"):
                        sz_el = rPr.find(wtag(tag))
                        if sz_el is None:
                            sz_el = ET.SubElement(rPr, wtag(tag))
                        sz_el.set(wtag("val"), "19")  # 9.5pt

    items["word/document.xml"] = ET.tostring(root, encoding="utf-8", xml_declaration=True)
    with zipfile.ZipFile(docx_p, "w", zipfile.ZIP_DEFLATED) as zout:
        for n, data in items.items():
            zout.writestr(n, data)
    print(f"Polished {tbl_count} APA 3-line tables in {docx_p.name}.")


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "prep"
    if mode == "prep":
        clean_qmd()
        build_reference_docx()
    elif mode == "polish_docx":
        polish_docx_tables()
