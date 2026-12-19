"""Reproducible 5-page Power BI Report (PBIR-Legacy 5.66) & Dark Theme generator.

Generates:
- powerbi/Bharat_Digital_Payments.Report/StaticResources/RegisteredResources/BharatDarkTheme.json
- powerbi/Bharat_Digital_Payments.Report/report.json

Validates against model.bim that every referenced Entity.Property exists,
validates all hex colors strictly belong to the approved 10-color palette,
and verifies zero overlapping foreground visual bounding boxes on every page.
"""

from __future__ import annotations

import json
from pathlib import Path
import re
from typing import Any

PROJECT_ROOT = Path(__file__).resolve().parent.parent
REPORT_DIR = PROJECT_ROOT / "powerbi" / "Bharat_Digital_Payments.Report"
THEME_PATH = REPORT_DIR / "StaticResources" / "RegisteredResources" / "BharatDarkTheme.json"
REPORT_JSON_PATH = REPORT_DIR / "report.json"
MODEL_BIM_PATH = PROJECT_ROOT / "powerbi" / "Bharat_Digital_Payments.Dataset" / "model.bim"

APPROVED_COLORS = {
    "#0B1220",
    "#151F32",
    "#1E293B",
    "#38BDF8",
    "#3B82F6",
    "#A78BFA",
    "#34D399",
    "#F8FAFC",
    "#94A3B8",
    "#334155",
}

PAGE_SPECS = [
    ("ReportSectionExecutiveOverview", "Executive Overview"),
    ("ReportSectionPaymentTrends", "Payment Trends"),
    ("ReportSectionUpiAnalytics", "UPI Analytics"),
    ("ReportSectionInfrastructure", "Infrastructure"),
    ("ReportSectionFraudAnalytics", "Fraud Analytics"),
]


def lit(val: str) -> dict[str, Any]:
    return {"expr": {"Literal": {"Value": val}}}


def solid_color(hex_code: str) -> dict[str, Any]:
    assert hex_code.upper() in APPROVED_COLORS, f"Unapproved color: {hex_code}"
    return {"solid": {"color": lit(f"'{hex_code.upper()}'")}}


def col_expr(alias: str, prop: str) -> dict[str, Any]:
    return {"Column": {"Expression": {"SourceRef": {"Source": alias}}, "Property": prop}}


def meas_expr(alias: str, prop: str) -> dict[str, Any]:
    return {"Measure": {"Expression": {"SourceRef": {"Source": alias}}, "Property": prop}}


def make_vc_chrome(
    title: str,
    subtitle: str | None = None,
    title_size: float = 10.5,
    bg_hex: str = "#151F32",
    border_hex: str = "#334155",
    show_border: bool = True,
    padding: tuple[int, int, int, int] = (6, 8, 6, 8),
) -> dict[str, Any]:
    top, right, bottom, left = padding
    vc: dict[str, Any] = {
        "title": [
            {
                "properties": {
                    "show": lit("true"),
                    "text": lit(f"'{title}'"),
                    "fontSize": lit(f"{title_size}D"),
                    "fontFamily": lit("'Segoe UI Semibold'"),
                    "fontColor": solid_color("#F8FAFC"),
                    "alignment": lit("'left'"),
                }
            }
        ],
        "background": [
            {
                "properties": {
                    "show": lit("true"),
                    "color": solid_color(bg_hex),
                    "transparency": lit("0D"),
                }
            }
        ],
        "border": [
            {
                "properties": {
                    "show": lit("true" if show_border else "false"),
                    "color": solid_color(border_hex),
                    "radius": lit("8D"),
                    "width": lit("1D"),
                }
            }
        ],
        "padding": [
            {
                "properties": {
                    "top": lit(f"{top}D"),
                    "right": lit(f"{right}D"),
                    "bottom": lit(f"{bottom}D"),
                    "left": lit(f"{left}D"),
                }
            }
        ],
    }
    if subtitle:
        vc["subTitle"] = [
            {
                "properties": {
                    "show": lit("true"),
                    "text": lit(f"'{subtitle}'"),
                    "fontSize": lit("8.5D"),
                    "fontFamily": lit("'Segoe UI'"),
                    "fontColor": solid_color("#94A3B8"),
                    "alignment": lit("'left'"),
                }
            }
        ]
    return vc


def build_container(
    name: str,
    x: int,
    y: int,
    w: int,
    h: int,
    z: int,
    single_visual: dict[str, Any],
) -> dict[str, Any]:
    cfg = {
        "name": name,
        "layouts": [
            {
                "id": 0,
                "position": {
                    "x": x,
                    "y": y,
                    "width": w,
                    "height": h,
                    "z": z,
                    "tabOrder": z,
                },
            }
        ],
        "singleVisual": single_visual,
    }
    return {
        "x": float(x),
        "y": float(y),
        "z": float(z),
        "width": float(w),
        "height": float(h),
        "config": json.dumps(cfg, separators=(",", ":")),
    }


def make_textbox(
    name: str,
    x: int,
    y: int,
    w: int,
    h: int,
    z: int,
    lines: list[tuple[str, str, str, bool]],
    bg_hex: str = "#151F32",
    border_hex: str = "#334155",
    show_border: bool = True,
    radius: str = "8D",
    width_px: str = "1D",
) -> dict[str, Any]:
    paragraphs = []
    for text, size_pt, hex_col, is_bold in lines:
        assert hex_col.upper() in APPROVED_COLORS
        run: dict[str, Any] = {
            "value": text,
            "textStyle": {
                "fontFamily": "Segoe UI",
                "fontSize": size_pt,
                "color": hex_col.upper(),
            },
        }
        if is_bold:
            run["textStyle"]["fontWeight"] = "bold"
        paragraphs.append({"textRuns": [run]})

    single_visual = {
        "visualType": "textbox",
        "drillFilterOtherVisuals": True,
        "objects": {"general": [{"properties": {"paragraphs": paragraphs}}]},
        "vcObjects": {
            "background": [
                {
                    "properties": {
                        "show": lit("true"),
                        "color": solid_color(bg_hex),
                        "transparency": lit("0D"),
                    }
                }
            ],
            "border": [
                {
                    "properties": {
                        "show": lit("true" if show_border else "false"),
                        "color": solid_color(border_hex),
                        "radius": lit(radius),
                        "width": lit(width_px),
                    }
                }
            ],
        },
    }
    return build_container(name, x, y, w, h, z, single_visual)


def make_sidebar_bg(page_idx: int) -> dict[str, Any]:
    return make_textbox(
        f"p{page_idx}_sidebar_bg",
        0,
        0,
        168,
        720,
        100,
        [("", "8pt", "#1E293B", False)],
        bg_hex="#1E293B",
        border_hex="#334155",
        show_border=True,
        radius="0D",
        width_px="1D",
    )


def make_nav_item(page_idx: int, btn_idx: int, label: str, target_section: str, is_active: bool) -> list[dict[str, Any]]:
    y = 90 + btn_idx * 48
    fill_hex = "#151F32" if is_active else "#1E293B"
    border_hex = "#38BDF8" if is_active else "#334155"
    text_hex = "#F8FAFC" if is_active else "#94A3B8"
    border_w = "2D" if is_active else "1D"

    card_box = make_textbox(
        f"p{page_idx}_nav_lbl_{btn_idx}",
        10,
        y,
        148,
        40,
        1100 + btn_idx,
        [(label, "9pt", text_hex, is_active)],
        bg_hex=fill_hex,
        border_hex=border_hex,
        show_border=True,
        radius="6D",
        width_px=border_w,
    )

    nav_overlay = build_container(
        f"p{page_idx}_nav_btn_{btn_idx}",
        10,
        y,
        148,
        40,
        2100 + btn_idx,
        {
            "visualType": "actionButton",
            "drillFilterOtherVisuals": True,
            "objects": {
                "text": [{"properties": {"show": lit("false")}, "selector": {"id": "default"}}],
                "fill": [{"properties": {"show": lit("false")}, "selector": {"id": "default"}}],
                "outline": [{"properties": {"show": lit("false")}, "selector": {"id": "default"}}],
                "icon": [{"properties": {"show": lit("false")}, "selector": {"id": "default"}}],
            },
            "vcObjects": {
                "background": [{"properties": {"show": lit("false")}}],
                "border": [{"properties": {"show": lit("false")}}],
                "visualLink": [
                    {
                        "properties": {
                            "show": lit("true"),
                            "type": lit("'PageNavigation'"),
                            "navigationSection": lit(f"'{target_section}'"),
                        }
                    }
                ],
            },
        },
    )
    return [card_box, nav_overlay]


def add_common_chrome(page_idx: int, active_section: str, title: str, subtitle: str) -> list[dict[str, Any]]:
    containers = [
        make_sidebar_bg(page_idx),
        make_textbox(
            f"p{page_idx}_brand",
            10,
            10,
            148,
            70,
            1050,
            [
                ("BHARAT DIGITAL", "9.5pt", "#38BDF8", True),
                ("PAYMENTS", "9.5pt", "#F8FAFC", True),
                ("2019–2026 Analytics", "7.5pt", "#94A3B8", False),
            ],
            bg_hex="#151F32",
            show_border=True,
        ),
    ]
    for b_idx, (sec_name, sec_label) in enumerate(PAGE_SPECS):
        containers.extend(make_nav_item(page_idx, b_idx, sec_label, sec_name, sec_name == active_section))

    containers.append(
        make_textbox(
            f"p{page_idx}_gov_note",
            10,
            596,
            148,
            112,
            1060,
            [
                ("Governance", "8pt", "#38BDF8", True),
                ("CSV: Nov 19-Jul 26", "6.8pt", "#94A3B8", False),
                ("RBI: Aug-Oct 26 (Prov)", "6.8pt", "#94A3B8", False),
                ("CCIL outside TOTAL", "6.8pt", "#94A3B8", False),
                ("Stock vs Flow separate", "6.8pt", "#94A3B8", False),
            ],
            bg_hex="#151F32",
            show_border=True,
        )
    )
    containers.append(
        make_textbox(
            f"p{page_idx}_header",
            180,
            10,
            676,
            58,
            1070,
            [
                (title, "12.5pt", "#F8FAFC", True),
                (subtitle, "8pt", "#94A3B8", False),
            ],
            bg_hex="#151F32",
            show_border=True,
        )
    )
    return containers


def make_kpi_card(
    name: str,
    x: int,
    y: int,
    w: int,
    h: int,
    z: int,
    title: str,
    subtitle: str,
    measure_name: str,
    accent_hex: str = "#F8FAFC",
    sub_hex: str = "#94A3B8",
) -> dict[str, Any]:
    vc = make_vc_chrome(title, subtitle, title_size=9.5, padding=(4, 10, 4, 10))
    vc["subTitle"][0]["properties"]["fontColor"] = solid_color(sub_hex)
    single_visual = {
        "visualType": "card",
        "projections": {"Values": [{"queryRef": f"_Measures.{measure_name}"}]},
        "prototypeQuery": {
            "Version": 2,
            "From": [{"Name": "m", "Entity": "_Measures", "Type": 0}],
            "Select": [
                {
                    "Measure": meas_expr("m", measure_name)["Measure"],
                    "Name": f"_Measures.{measure_name}",
                    "NativeReferenceName": measure_name,
                }
            ],
        },
        "drillFilterOtherVisuals": True,
        "objects": {
            "categoryLabels": [{"properties": {"show": lit("false")}}],
            "labels": [
                {
                    "properties": {
                        "fontFamily": lit("'Segoe UI Bold'"),
                        "fontSize": lit("16.5D"),
                        "color": solid_color(accent_hex),
                        "labelDisplayUnits": lit("1D"),
                    }
                }
            ],
        },
        "vcObjects": vc,
    }
    return build_container(name, x, y, w, h, z, single_visual)


def make_slicer(
    name: str,
    x: int,
    y: int,
    w: int,
    h: int,
    z: int,
    header_title: str,
    entity: str,
    prop: str,
    sync_group: str | None = None,
) -> dict[str, Any]:
    single_visual: dict[str, Any] = {
        "visualType": "slicer",
        "projections": {"Values": [{"queryRef": f"{entity}.{prop}", "active": True}]},
        "prototypeQuery": {
            "Version": 2,
            "From": [{"Name": "s", "Entity": entity, "Type": 0}],
            "Select": [
                {
                    "Column": col_expr("s", prop)["Column"],
                    "Name": f"{entity}.{prop}",
                    "NativeReferenceName": prop,
                }
            ],
        },
        "drillFilterOtherVisuals": True,
        "objects": {
            "data": [{"properties": {"mode": lit("'Dropdown'")}}],
            "header": [
                {
                    "properties": {
                        "show": lit("true"),
                        "text": lit(f"'{header_title}'"),
                        "fontColor": solid_color("#94A3B8"),
                        "background": solid_color("#151F32"),
                        "textSize": lit("8.5D"),
                        "fontFamily": lit("'Segoe UI Semibold'"),
                    }
                }
            ],
            "items": [
                {
                    "properties": {
                        "fontColor": solid_color("#F8FAFC"),
                        "background": solid_color("#1E293B"),
                        "textSize": lit("9D"),
                    }
                }
            ],
        },
        "vcObjects": {
            "background": [{"properties": {"show": lit("true"), "color": solid_color("#151F32"), "transparency": lit("0D")}}],
            "border": [{"properties": {"show": lit("true"), "color": solid_color("#334155"), "radius": lit("8D"), "width": lit("1D")}}],
            "padding": [{"properties": {"top": lit("2D"), "bottom": lit("2D"), "left": lit("6D"), "right": lit("6D")}}],
        },
    }
    if sync_group:
        single_visual["syncGroup"] = {
            "groupName": sync_group,
            "syncFilter": True,
            "syncField": True,
        }
    return build_container(name, x, y, w, h, z, single_visual)


def make_combo_chart(
    name: str,
    x: int,
    y: int,
    w: int,
    h: int,
    z: int,
    title: str,
    subtitle: str,
    cat_entity: str,
    cat_col: str,
    col_measures: list[tuple[str, str]],
    line_measures: list[tuple[str, str]],
    sort_asc: bool = True,
) -> dict[str, Any]:
    from_list = [{"Name": "c", "Entity": cat_entity, "Type": 0}, {"Name": "m", "Entity": "_Measures", "Type": 0}]
    selects: list[dict[str, Any]] = [
        {
            "Column": col_expr("c", cat_col)["Column"],
            "Name": f"{cat_entity}.{cat_col}",
            "NativeReferenceName": cat_col,
        }
    ]
    y_proj = []
    y2_proj = []
    dp_objs = []

    for m_name, m_hex in col_measures:
        qref = f"_Measures.{m_name}"
        y_proj.append({"queryRef": qref})
        selects.append({"Measure": meas_expr("m", m_name)["Measure"], "Name": qref, "NativeReferenceName": m_name})
        dp_objs.append({"properties": {"fill": solid_color(m_hex)}, "selector": {"metadata": qref}})

    for m_name, m_hex in line_measures:
        qref = f"_Measures.{m_name}"
        y2_proj.append({"queryRef": qref})
        selects.append({"Measure": meas_expr("m", m_name)["Measure"], "Name": qref, "NativeReferenceName": m_name})
        dp_objs.append({"properties": {"fill": solid_color(m_hex)}, "selector": {"metadata": qref}})

    single_visual = {
        "visualType": "lineClusteredColumnComboChart",
        "projections": {
            "Category": [{"queryRef": f"{cat_entity}.{cat_col}", "active": True}],
            "Y": y_proj,
            "Y2": y2_proj,
        },
        "prototypeQuery": {
            "Version": 2,
            "From": from_list,
            "Select": selects,
            "OrderBy": [{"Direction": 1 if sort_asc else 2, "Expression": col_expr("c", cat_col)}],
        },
        "drillFilterOtherVisuals": True,
        "objects": {
            "legend": [{"properties": {"show": lit("true"), "position": lit("'Top'"), "labelColor": solid_color("#94A3B8"), "fontSize": lit("8.5D")}}],
            "categoryAxis": [{"properties": {"show": lit("true"), "showAxisTitle": lit("false"), "labelColor": solid_color("#94A3B8"), "fontSize": lit("8.5D")}}],
            "valueAxis": [{"properties": {"show": lit("true"), "showAxisTitle": lit("false"), "labelColor": solid_color("#94A3B8"), "fontSize": lit("8.5D"), "gridlineShow": lit("true"), "gridlineColor": solid_color("#334155"), "secLabelColor": solid_color("#94A3B8")}}],
            "dataPoint": dp_objs,
        },
        "vcObjects": make_vc_chrome(title, subtitle, title_size=10.5),
    }
    return build_container(name, x, y, w, h, z, single_visual)


def make_line_or_bar_chart(
    name: str,
    visual_type: str,
    x: int,
    y: int,
    w: int,
    h: int,
    z: int,
    title: str,
    subtitle: str,
    cat_entity: str,
    cat_col: str,
    measures: list[tuple[str, str]],
    series_entity_col: tuple[str, str] | None = None,
    order_by_measure_desc: str | None = None,
) -> dict[str, Any]:
    from_list = [{"Name": "c", "Entity": cat_entity, "Type": 0}, {"Name": "m", "Entity": "_Measures", "Type": 0}]
    selects: list[dict[str, Any]] = [
        {"Column": col_expr("c", cat_col)["Column"], "Name": f"{cat_entity}.{cat_col}", "NativeReferenceName": cat_col}
    ]
    projections: dict[str, Any] = {"Category": [{"queryRef": f"{cat_entity}.{cat_col}", "active": True}]}

    if series_entity_col:
        se, sc = series_entity_col
        s_alias = "s" if se != cat_entity else "c"
        if se != cat_entity:
            from_list.append({"Name": "s", "Entity": se, "Type": 0})
        projections["Series"] = [{"queryRef": f"{se}.{sc}"}]
        selects.append({"Column": col_expr(s_alias, sc)["Column"], "Name": f"{se}.{sc}", "NativeReferenceName": sc})

    y_proj = []
    dp_objs = []
    for m_name, m_hex in measures:
        qref = f"_Measures.{m_name}"
        y_proj.append({"queryRef": qref})
        selects.append({"Measure": meas_expr("m", m_name)["Measure"], "Name": qref, "NativeReferenceName": m_name})
        if not series_entity_col:
            dp_objs.append({"properties": {"fill": solid_color(m_hex)}, "selector": {"metadata": qref}})
    projections["Y"] = y_proj

    order_expr = (
        [{"Direction": 2, "Expression": meas_expr("m", order_by_measure_desc)}]
        if order_by_measure_desc
        else [{"Direction": 1, "Expression": col_expr("c", cat_col)}]
    )

    objs: dict[str, Any] = {
        "legend": [{"properties": {"show": lit("true" if (series_entity_col or len(measures) > 1) else "false"), "position": lit("'Top'"), "labelColor": solid_color("#94A3B8"), "fontSize": lit("8.5D")}}],
        "categoryAxis": [{"properties": {"show": lit("true"), "showAxisTitle": lit("false"), "labelColor": solid_color("#94A3B8"), "fontSize": lit("8.5D")}}],
        "valueAxis": [{"properties": {"show": lit("true"), "showAxisTitle": lit("false"), "labelColor": solid_color("#94A3B8"), "fontSize": lit("8.5D"), "gridlineShow": lit("true"), "gridlineColor": solid_color("#334155")}}],
    }
    if dp_objs:
        objs["dataPoint"] = dp_objs

    single_visual = {
        "visualType": visual_type,
        "projections": projections,
        "prototypeQuery": {"Version": 2, "From": from_list, "Select": selects, "OrderBy": order_expr},
        "drillFilterOtherVisuals": True,
        "objects": objs,
        "vcObjects": make_vc_chrome(title, subtitle, title_size=10.5),
    }
    return build_container(name, x, y, w, h, z, single_visual)


def make_scatter_chart(
    name: str,
    x: int,
    y: int,
    w: int,
    h: int,
    z: int,
    title: str,
    subtitle: str,
    cat_entity: str,
    cat_col: str,
    x_meas: str,
    y_meas: str,
    size_meas: str,
) -> dict[str, Any]:
    single_visual = {
        "visualType": "scatterChart",
        "projections": {
            "Category": [{"queryRef": f"{cat_entity}.{cat_col}", "active": True}],
            "X": [{"queryRef": f"_Measures.{x_meas}"}],
            "Y": [{"queryRef": f"_Measures.{y_meas}"}],
            "Size": [{"queryRef": f"_Measures.{size_meas}"}],
        },
        "prototypeQuery": {
            "Version": 2,
            "From": [{"Name": "c", "Entity": cat_entity, "Type": 0}, {"Name": "m", "Entity": "_Measures", "Type": 0}],
            "Select": [
                {"Column": col_expr("c", cat_col)["Column"], "Name": f"{cat_entity}.{cat_col}", "NativeReferenceName": cat_col},
                {"Measure": meas_expr("m", x_meas)["Measure"], "Name": f"_Measures.{x_meas}", "NativeReferenceName": x_meas},
                {"Measure": meas_expr("m", y_meas)["Measure"], "Name": f"_Measures.{y_meas}", "NativeReferenceName": y_meas},
                {"Measure": meas_expr("m", size_meas)["Measure"], "Name": f"_Measures.{size_meas}", "NativeReferenceName": size_meas},
            ],
        },
        "drillFilterOtherVisuals": True,
        "objects": {
            "categoryAxis": [{"properties": {"show": lit("true"), "showAxisTitle": lit("true"), "labelColor": solid_color("#94A3B8"), "fontSize": lit("8.5D")}}],
            "valueAxis": [{"properties": {"show": lit("true"), "showAxisTitle": lit("true"), "labelColor": solid_color("#94A3B8"), "fontSize": lit("8.5D"), "gridlineShow": lit("true"), "gridlineColor": solid_color("#334155")}}],
            "categoryLabels": [{"properties": {"show": lit("true"), "color": solid_color("#F8FAFC"), "fontSize": lit("8D")}}],
        },
        "vcObjects": make_vc_chrome(title, subtitle, title_size=10.5),
    }
    return build_container(name, x, y, w, h, z, single_visual)


def make_table(
    name: str,
    x: int,
    y: int,
    w: int,
    h: int,
    z: int,
    title: str,
    subtitle: str,
    columns: list[tuple[str, str]],
    measures: list[str] | None = None,
    order_col: tuple[str, str, bool] | None = None,
) -> dict[str, Any]:
    alias_map: dict[str, str] = {}
    from_list = []
    selects = []
    val_proj = []

    for ent, col in columns:
        if ent not in alias_map:
            al = f"t{len(alias_map)}"
            alias_map[ent] = al
            from_list.append({"Name": al, "Entity": ent, "Type": 0})
        qref = f"{ent}.{col}"
        val_proj.append({"queryRef": qref})
        selects.append({"Column": col_expr(alias_map[ent], col)["Column"], "Name": qref, "NativeReferenceName": col})

    if measures:
        alias_map["_Measures"] = "m"
        from_list.append({"Name": "m", "Entity": "_Measures", "Type": 0})
        for mn in measures:
            qref = f"_Measures.{mn}"
            val_proj.append({"queryRef": qref})
            selects.append({"Measure": meas_expr("m", mn)["Measure"], "Name": qref, "NativeReferenceName": mn})

    order_by = []
    if order_col:
        oe, oc, asc = order_col
        order_by.append({"Direction": 1 if asc else 2, "Expression": col_expr(alias_map[oe], oc)})

    single_visual = {
        "visualType": "tableEx",
        "projections": {"Values": val_proj},
        "prototypeQuery": {
            "Version": 2,
            "From": from_list,
            "Select": selects,
            **({"OrderBy": order_by} if order_by else {}),
        },
        "drillFilterOtherVisuals": True,
        "objects": {
            "columnHeaders": [{"properties": {"fontColor": solid_color("#F8FAFC"), "backColor": solid_color("#1E293B"), "fontSize": lit("8.5D"), "fontFamily": lit("'Segoe UI Semibold'")}}],
            "values": [{"properties": {"fontColor": solid_color("#F8FAFC"), "backColorPrimary": solid_color("#151F32"), "backColorSecondary": solid_color("#1E293B"), "fontSize": lit("8.5D"), "fontFamily": lit("'Segoe UI'")}}],
            "total": [{"properties": {"fontColor": solid_color("#38BDF8"), "backColor": solid_color("#1E293B")}}],
            "grid": [{"properties": {"gridVertical": lit("false"), "gridHorizontal": lit("true"), "gridHorizontalColor": solid_color("#334155"), "outlineColor": solid_color("#334155")}}],
        },
        "vcObjects": make_vc_chrome(title, subtitle, title_size=10.5),
    }
    return build_container(name, x, y, w, h, z, single_visual)


def build_theme() -> dict[str, Any]:
    return {
        "name": "BharatDarkTheme",
        "dataColors": ["#38BDF8", "#3B82F6", "#A78BFA", "#34D399", "#94A3B8", "#334155"],
        "background": "#0B1220",
        "foreground": "#F8FAFC",
        "foregroundNeutralSecondary": "#94A3B8",
        "backgroundLight": "#151F32",
        "backgroundNeutral": "#1E293B",
        "tableAccent": "#38BDF8",
        "good": "#34D399",
        "neutral": "#A78BFA",
        "bad": "#94A3B8",
        "maximum": "#38BDF8",
        "center": "#3B82F6",
        "minimum": "#1E293B",
        "null": "#334155",
        "visualStyles": {
            "*": {
                "*": {
                    "background": [{"color": {"solid": {"color": "#151F32"}}, "transparency": 0}],
                    "border": [{"show": True, "color": {"solid": {"color": "#334155"}}, "radius": 8, "width": 1}],
                    "title": [{"fontFamily": "Segoe UI", "fontColor": {"solid": {"color": "#F8FAFC"}}, "fontSize": 11}],
                }
            },
            "page": {
                "*": {
                    "background": [{"color": {"solid": {"color": "#0B1220"}}, "transparency": 0}],
                    "outspace": [{"color": {"solid": {"color": "#0B1220"}}, "transparency": 0}],
                }
            },
        },
    }


def build_page_1() -> dict[str, Any]:
    sec = "ReportSectionExecutiveOverview"
    c = add_common_chrome(
        1,
        sec,
        "Executive Overview — India Digital Payments (2019–2026)",
        "TOTAL_PAYMENTS (B.1..B.6) across 84 months | CCIL (A.1) isolated | Aug–Oct 2026 RBI provisional",
    )
    c.append(make_slicer("p1_sl_fy", 868, 10, 194, 54, 1200, "Fiscal Year", "DimDate", "FiscalYear", sync_group="GlobalFiscalYearSync"))
    c.append(make_slicer("p1_sl_prov", 1072, 10, 196, 54, 1201, "Release Status", "FactMonthlyPayments", "ProvisionalStatus"))

    c.append(make_kpi_card("p1_kpi_vol", 180, 72, 263, 86, 1300, "Latest Payment Volume (Lakh)", "Oct 2026 | RBI Part I (Prov.)", "Latest Month Total Payments Volume (Lakh)", "#38BDF8", "#38BDF8"))
    c.append(make_kpi_card("p1_kpi_val", 455, 72, 263, 86, 1301, "Latest Payment Value (INR Cr)", "Oct 2026 | Excludes CCIL (A.1)", "Latest Month Total Payments Value (Cr)", "#F8FAFC", "#94A3B8"))
    c.append(make_kpi_card("p1_kpi_upi_sh", 730, 72, 263, 86, 1302, "Latest UPI Share of Volume", "Oct 2026 | UPI / TOTAL_PAYMENTS", "Latest Month UPI Share of Total Volume %", "#34D399", "#34D399"))
    c.append(make_kpi_card("p1_kpi_frd", 1005, 72, 263, 86, 1303, "Latest Reported Fraud Value (Cr)", "Oct 2026 | RBI Part V (Prov.)", "Latest Month Fraud Value (Cr)", "#A78BFA", "#A78BFA"))

    c.append(
        make_combo_chart(
            "p1_v1_trajectory",
            180,
            168,
            638,
            260,
            1400,
            "84-Month Total Payments Volume & Value (Nov 2019 – Oct 2026)",
            "Cols: Value (INR Cr) | Line: Volume (Lakh) | CSV Nov 19–Jul 26, RBI Aug–Oct 26",
            "DimDate",
            "MonthStart",
            [("Total Payments Value (Cr)", "#3B82F6")],
            [("Total Payments Volume (Lakh)", "#38BDF8")],
            sort_asc=True,
        )
    )

    c.append(
        make_line_or_bar_chart(
            "p1_v2_pillars",
            "clusteredBarChart",
            830,
            168,
            438,
            260,
            1401,
            "Volume Contribution by Payment Pillar (Lakh)",
            "Strictly 20 Part I B.1..B.6 leaf rails (no CCIL, subsets, aliases or Part II overlap)",
            "DimMetric",
            "category",
            [("Total Payments Leaf Volume (Lakh)", "#38BDF8")],
            order_by_measure_desc="Total Payments Leaf Volume (Lakh)",
        )
    )

    c.append(
        make_combo_chart(
            "p1_v3_fy_yoy",
            180,
            438,
            1088,
            270,
            1402,
            "Fiscal Year Payment Value (INR Cr) & Matched-Month YoY Growth %",
            "Note: FY 2019-20 (5m: Nov-Mar) & FY 2026-27 (7m YTD: Apr-Oct) are partial; YoY compares strictly matched calendar months",
            "DimDate",
            "FiscalYear",
            [("Total Payments Value (Cr)", "#3B82F6")],
            [("Total Payments Value YoY %", "#34D399")],
            sort_asc=True,
        )
    )
    return {
        "name": sec,
        "displayName": "1. Executive Overview",
        "ordinal": 0,
        "displayOption": 1,
        "width": 1280.0,
        "height": 720.0,
        "config": "{}",
        "visualContainers": c,
    }


def build_page_2() -> dict[str, Any]:
    sec = "ReportSectionPaymentTrends"
    c = add_common_chrome(
        2,
        sec,
        "Payment Trends — Retail vs Wholesale, Paper & Legacy Rails",
        "Non-overlapping Part I instruments | CCIL isolated | ECS Credit/Debit end Jul 2026 (NULL Aug–Oct 2026)",
    )
    c.append(make_slicer("p2_sl_fy", 868, 10, 194, 54, 1200, "Fiscal Year", "DimDate", "FiscalYear", sync_group="GlobalFiscalYearSync"))
    c.append(make_slicer("p2_sl_cat", 1072, 10, 196, 54, 1201, "Category", "DimMetric", "category"))

    c.append(make_kpi_card("p2_kpi_ret", 180, 72, 263, 86, 1300, "Total Retail Volume (Lakh)", "TOTAL_RETAIL (B.2..B.6)", "Total Retail Payments Volume (Lakh)", "#38BDF8", "#94A3B8"))
    c.append(make_kpi_card("p2_kpi_ccil", 455, 72, 263, 86, 1301, "CCIL Clearing Value (INR Cr)", "A.1 Isolated Outside TOTAL_PAYMENTS", "CCIL Value (Cr)", "#A78BFA", "#A78BFA"))
    c.append(make_kpi_card("p2_kpi_cts", 730, 72, 263, 86, 1302, "CTS Paper Volume Share", "Cheque Truncation / TOTAL_PAYMENTS", "CTS Paper Share of Total Volume %", "#F8FAFC", "#94A3B8"))
    c.append(make_kpi_card("p2_kpi_tkt", 1005, 72, 263, 86, 1303, "Ticket Size (INR / Txn)", "Safe Leaf Basket (or Selected Mode)", "Ecosystem Ticket Size (INR)", "#34D399", "#34D399"))

    c.append(
        make_line_or_bar_chart(
            "p2_v1_cat_trend",
            "lineChart",
            180,
            168,
            560,
            260,
            1400,
            "Monthly Volume Trend by Payment Category (Lakh)",
            "Non-overlapping Part I B.1..B.6 leaf rails (Sept 2023 PPI observed NULL preserved)",
            "DimDate",
            "MonthStart",
            [("Total Payments Leaf Volume (Lakh)", "#38BDF8")],
            series_entity_col=("DimMetric", "category"),
        )
    )

    c.append(
        make_scatter_chart(
            "p2_v2_scatter",
            752,
            168,
            516,
            260,
            1401,
            "Volume vs. Value Positioning (Part I Leaf Rails incl. CCIL)",
            "X: Volume (Lakh) | Y: Value (Cr) | Bubble: Avg Ticket Size (INR)",
            "DimMetric",
            "instrument_name",
            "Part I Leaf Volume (Lakh)",
            "Part I Leaf Value (Cr)",
            "Part I Leaf Ticket Size (INR)",
        )
    )

    c.append(
        make_combo_chart(
            "p2_v3_paper_ecs",
            180,
            438,
            470,
            270,
            1402,
            "CTS Paper Clearing vs. Legacy ECS (Terminated Jul 2026)",
            "Cols: CTS Cheques (Lakh) | Line: Legacy ECS (Lakh, NULL from Aug 2026)",
            "DimDate",
            "MonthStart",
            [("CTS Paper Volume (Lakh)", "#3B82F6")],
            [("Legacy ECS Volume (Lakh)", "#A78BFA")],
            sort_asc=True,
        )
    )

    c.append(
        make_table(
            "p2_v4_matrix",
            662,
            438,
            606,
            270,
            1403,
            "Payment Instrument Performance & Governance Matrix",
            "Total row sums strictly 20 leaf B.* rails; individual rows show exact rail metrics",
            [
                ("DimMetric", "category"),
                ("DimMetric", "instrument_name"),
                ("DimMetric", "rbi_item_code"),
                ("DimMetric", "is_alias_duplicate"),
            ],
            measures=["Mode Volume (Lakh) Safe", "Mode Value (Cr) Safe", "Mode Volume YoY %", "Average Ticket Size (INR)"],
            order_col=("DimMetric", "category", True),
        )
    )

    return {
        "name": sec,
        "displayName": "2. Payment Trends",
        "ordinal": 1,
        "displayOption": 1,
        "width": 1280.0,
        "height": 720.0,
        "config": "{}",
        "visualContainers": c,
    }


def build_page_3() -> dict[str, Any]:
    sec = "ReportSectionUpiAnalytics"
    c = add_common_chrome(
        3,
        sec,
        "UPI Analytics — Trajectory, Ticket Compression & 3-Way Reconciliation",
        "84-month RBI/CSV UPI growth | NPCI FY 2025-26 live banks (≠ users) & INR crore assumed | Bounded rounding diffs",
    )
    c.append(make_slicer("p3_sl_fy", 868, 10, 194, 54, 1200, "Fiscal Year", "DimDate", "FiscalYear", sync_group="GlobalFiscalYearSync"))
    c.append(make_slicer("p3_sl_mo", 1072, 10, 196, 54, 1201, "Month", "DimDate", "MonthLabel"))

    c.append(make_kpi_card("p3_kpi_vol", 180, 72, 263, 86, 1300, "Latest UPI Volume (Lakh)", "Oct 2026 | RBI B.2.6 (Prov.)", "Latest Month UPI Volume (Lakh)", "#38BDF8", "#38BDF8"))
    c.append(make_kpi_card("p3_kpi_val", 455, 72, 263, 86, 1301, "Latest UPI Value (INR Cr)", "Oct 2026 | RBI B.2.6 (Prov.)", "Latest Month UPI Value (Cr)", "#F8FAFC", "#94A3B8"))
    c.append(make_kpi_card("p3_kpi_tkt", 730, 72, 263, 86, 1302, "Latest UPI Avg Ticket Size", "Oct 2026 | INR per Transaction", "Latest Month UPI Avg Ticket Size (INR)", "#A78BFA", "#A78BFA"))
    c.append(make_kpi_card("p3_kpi_bnk", 1005, 72, 263, 86, 1303, "Peak NPCI Live Banks (FY 25-26)", "Mar 2026 | Participating Banks ≠ Users", "NPCI Live Banks (Peak / Latest)", "#34D399", "#34D399"))

    c.append(
        make_combo_chart(
            "p3_v1_upi_tkt",
            180,
            168,
            600,
            260,
            1400,
            "84-Month UPI Volume (Lakh) & Avg Ticket Size (INR)",
            "Cols: UPI Volume (Lakh) | Line: Avg Ticket Size (INR)",
            "DimDate",
            "MonthStart",
            [("UPI Volume (Lakh)", "#38BDF8")],
            [("UPI Avg Ticket Size (INR)", "#A78BFA")],
            sort_asc=True,
        )
    )

    c.append(
        make_combo_chart(
            "p3_v2_npci_banks",
            792,
            168,
            476,
            260,
            1401,
            "NPCI FY 2025-26 Volume (Mn) & Live Banks",
            "Apr 2025–Mar 2026 | Value INR crore (assumed); non-additive bank count",
            "DimDate",
            "MonthStart",
            [("NPCI UPI Volume (Mn)", "#3B82F6")],
            [("NPCI Live Banks (Peak / Latest)", "#34D399")],
            sort_asc=True,
        )
    )

    c.append(
        make_line_or_bar_chart(
            "p3_v3_upi_qr",
            "clusteredColumnChart",
            180,
            438,
            396,
            270,
            1402,
            "UPI QR Acceptance Stock (Lakh)",
            "6 discrete RBI snapshots (Sep 2025 – Oct 2026)",
            "DimInfraSnapshot",
            "snapshot_axis_label",
            [("UPI QR Stock (Lakh)", "#38BDF8")],
        )
    )

    c.append(
        make_table(
            "p3_v4_recon",
            588,
            438,
            680,
            270,
            1403,
            "Three-Way UPI Reconciliation: NPCI vs. CSV vs. RBI (FY 2025-26)",
            "Value unit: INR crore (assumed for NPCI); negative diffs are tiny rounding bounds, never summed",
            [
                ("FactUpiReconciliation", "report_month"),
                ("FactUpiReconciliation", "original_month_label"),
                ("FactUpiReconciliation", "rbi_report_release"),
                ("FactUpiReconciliation", "npci_volume_lakh"),
                ("FactUpiReconciliation", "csv_volume_lakh"),
                ("FactUpiReconciliation", "rbi_volume_lakh"),
                ("FactUpiReconciliation", "npci_minus_csv_vol_lakh"),
                ("FactUpiReconciliation", "npci_value_crore"),
                ("FactUpiReconciliation", "rbi_value_crore"),
                ("FactUpiReconciliation", "npci_minus_rbi_val_crore"),
            ],
            order_col=("FactUpiReconciliation", "report_month", True),
        )
    )

    return {
        "name": sec,
        "displayName": "3. UPI Analytics",
        "ordinal": 2,
        "displayOption": 1,
        "width": 1280.0,
        "height": 720.0,
        "config": "{}",
        "visualContainers": c,
    }


def build_page_4() -> dict[str, Any]:
    sec = "ReportSectionInfrastructure"
    c = add_common_chrome(
        4,
        sec,
        "Acceptance Infrastructure — Discrete RBI Stock Snapshots (2025–2026)",
        "Point-in-time stocks (Lakh) across 6 discrete snapshots (Mar 2026 = As on Date) | Leaf guard enforced",
    )
    c.append(make_slicer("p4_sl_snap", 868, 10, 194, 54, 1200, "Snapshot", "DimInfraSnapshot", "snapshot_label"))
    c.append(make_slicer("p4_sl_role", 1072, 10, 196, 54, 1201, "Hierarchy Role", "FactInfrastructure", "ItemHierarchyRole"))

    c.append(make_kpi_card("p4_kpi_qr", 180, 72, 263, 86, 1300, "Latest UPI QR Stock (Lakh)", "Oct 2026 Snapshot (Item 7)", "Latest UPI QR Stock (Lakh)", "#38BDF8", "#38BDF8"))
    c.append(make_kpi_card("p4_kpi_pos", 455, 72, 263, 86, 1301, "Latest PoS Terminal Stock (Lakh)", "Oct 2026 Snapshot (Item 5)", "Latest PoS Terminal Stock (Lakh)", "#3B82F6", "#94A3B8"))
    c.append(make_kpi_card("p4_kpi_atm", 730, 72, 263, 86, 1302, "Latest ATM & CRM Stock (Lakh)", "Oct 2026 Subtotal (Item 3)", "Latest ATM & CRM Stock (Lakh)", "#F8FAFC", "#94A3B8"))
    c.append(make_kpi_card("p4_kpi_crd", 1005, 72, 263, 86, 1303, "Credit vs Debit Card Ratio", "Oct 2026 (1.1 Credit / 1.2 Debit)", "Latest Credit vs Debit Card Ratio", "#A78BFA", "#A78BFA"))

    c.append(
        make_line_or_bar_chart(
            "p4_v1_digital_stock",
            "clusteredColumnChart",
            180,
            168,
            560,
            260,
            1400,
            "Digital Cards, PPIs & UPI QR Stock Across 6 Discrete Snapshots",
            "Categorical snapshot axis (no interpolation across missing Nov 25–Jul 26); leaf items only",
            "DimInfraSnapshot",
            "snapshot_axis_label",
            [("Digital Acceptance Leaf Stock (Lakh)", "#38BDF8")],
            series_entity_col=("FactInfrastructure", "display_item_name"),
        )
    )

    c.append(
        make_line_or_bar_chart(
            "p4_v2_phys_stock",
            "clusteredColumnChart",
            752,
            168,
            516,
            260,
            1401,
            "ATM/CRM Breakdown, PoS, Micro-ATM & Bharat QR Stock (Lakh)",
            "Leaf terminal counts only (excludes Parent Item 3 subtotal)",
            "DimInfraSnapshot",
            "snapshot_axis_label",
            [("Physical Acceptance Leaf Stock (Lakh)", "#3B82F6")],
            series_entity_col=("FactInfrastructure", "display_item_name"),
        )
    )

    c.append(
        make_line_or_bar_chart(
            "p4_v3_yoy",
            "clusteredBarChart",
            180,
            438,
            480,
            270,
            1402,
            "Infrastructure YoY Growth % (Oct 2025 vs. Oct 2026)",
            "Evaluated individually per item_code (zero cross-date summing)",
            "FactInfrastructure",
            "display_item_name",
            [("Infra Oct 2025 to Oct 2026 YoY %", "#34D399")],
            order_by_measure_desc="Infra Oct 2025 to Oct 2026 YoY %",
        )
    )

    c.append(
        make_table(
            "p4_v4_stock_flow",
            672,
            438,
            596,
            270,
            1403,
            "Contextual Stock-vs-Flow Reference Table (Not Utilization Rate)",
            "As on Mar 2026 excluded from monthly flow ratio; monthly snapshots aligned cleanly via TREATAS",
            [
                ("DimInfraSnapshot", "snapshot_label"),
                ("DimInfraSnapshot", "period_type"),
            ],
            measures=[
                "UPI QR Stock (Lakh)",
                "Contextual Monthly UPI Txns per UPI QR",
                "PoS Terminal Stock (Lakh)",
                "Contextual Monthly Card PoS Txns per PoS",
            ],
            order_col=("DimInfraSnapshot", "snapshot_date", True),
        )
    )

    return {
        "name": sec,
        "displayName": "4. Infrastructure",
        "ordinal": 3,
        "displayOption": 1,
        "width": 1280.0,
        "height": 720.0,
        "config": "{}",
        "visualContainers": c,
    }


def build_page_5() -> dict[str, Any]:
    sec = "ReportSectionFraudAnalytics"
    c = add_common_chrome(
        5,
        sec,
        "Domestic Fraud Analytics — Volume, Value, One-in-X & FTS Intensity",
        "50 consecutive months (Sep 2022–Oct 2026) | Aug–Oct 2026 provisional | Jauuary 2025 typo audited",
    )
    c.append(make_slicer("p5_sl_fy", 868, 10, 194, 54, 1200, "Fiscal Year", "DimDate", "FiscalYear", sync_group="GlobalFiscalYearSync"))
    c.append(make_slicer("p5_sl_prov", 1072, 10, 196, 54, 1201, "Provisional Status", "FactFrauds", "ProvisionalStatus"))

    c.append(make_kpi_card("p5_kpi_cnt", 180, 72, 263, 86, 1300, "Latest Fraud Cases (Lakh)", "Oct 2026 | RBI Part V (Prov.)", "Latest Month Fraud Cases (Lakh)", "#38BDF8", "#38BDF8"))
    c.append(make_kpi_card("p5_kpi_val", 455, 72, 263, 86, 1301, "Latest Fraud Value (INR Cr)", "Oct 2026 | RBI Part V (Prov.)", "Latest Month Fraud Value (Cr)", "#F8FAFC", "#94A3B8"))
    c.append(make_kpi_card("p5_kpi_1inx", 730, 72, 263, 86, 1302, "Latest One-in-X Fraudulent", "Oct 2026 | 1 Fraud per X Txns", "Latest One-in-X Fraudulent", "#34D399", "#34D399"))
    c.append(make_kpi_card("p5_kpi_fts", 1005, 72, 263, 86, 1303, "Latest FTS Intensity (bps)", "Oct 2026 | Non-Additive Ratio", "Latest FTS (bps)", "#A78BFA", "#A78BFA"))

    c.append(
        make_combo_chart(
            "p5_v1_trend",
            180,
            168,
            560,
            260,
            1400,
            "50-Month Reported Frauds: Count (Lakh) & Amount (Cr)",
            "Cols: Fraud Cases (Lakh) | Line: Fraud Value (Cr) | Aug–Oct 2026 provisional",
            "DimDate",
            "MonthStart",
            [("Fraud Cases (Lakh)", "#3B82F6")],
            [("Fraud Value (Cr)", "#38BDF8")],
            sort_asc=True,
        )
    )

    c.append(
        make_combo_chart(
            "p5_v2_intensity",
            752,
            168,
            516,
            260,
            1401,
            "Fraud Incidence (One-in-X) & Value Intensity (FTS bps)",
            "Cols: One-in-X (higher = lower per-txn incidence) | Line: FTS bps (non-additive)",
            "DimDate",
            "MonthStart",
            [("One-in-X Point Value", "#34D399")],
            [("FTS Point Value (bps)", "#A78BFA")],
            sort_asc=True,
        )
    )

    c.append(
        make_combo_chart(
            "p5_v3_fy",
            180,
            438,
            470,
            270,
            1402,
            "Fiscal Year Fraud Value (Cr) & Matched-Month YoY %",
            "FY 2022-23 (7m) & FY 2026-27 (7m) are partial years",
            "DimDate",
            "FiscalYear",
            [("Fraud Value (Cr)", "#3B82F6")],
            [("Fraud Value YoY %", "#A78BFA")],
            sort_asc=True,
        )
    )

    c.append(
        make_table(
            "p5_v4_log",
            662,
            438,
            606,
            270,
            1403,
            "Monthly Fraud Governance & Provenance Log",
            "Preserves raw 'Jauuary 2025' source label alongside corrected month label",
            [
                ("FactFrauds", "report_month"),
                ("FactFrauds", "fiscal_year"),
                ("FactFrauds", "month_label_corrected"),
                ("FactFrauds", "raw_month_label"),
                ("FactFrauds", "fraud_volume_lakh"),
                ("FactFrauds", "fraud_value_crore"),
                ("FactFrauds", "one_in_x_fraudulent"),
                ("FactFrauds", "fts_raw"),
                ("FactFrauds", "ProvisionalStatus"),
                ("FactFrauds", "label_was_corrected"),
            ],
            order_col=("FactFrauds", "report_month", False),
        )
    )

    return {
        "name": sec,
        "displayName": "5. Fraud Analytics",
        "ordinal": 4,
        "displayOption": 1,
        "width": 1280.0,
        "height": 720.0,
        "config": "{}",
        "visualContainers": c,
    }


def validate_model_bindings(report: dict[str, Any], model_bim_path: Path) -> None:
    model_data = json.loads(model_bim_path.read_text(encoding="utf-8"))
    valid_fields: dict[str, set[str]] = {}
    for tbl in model_data["model"]["tables"]:
        fields = {c["name"] for c in tbl.get("columns", [])} | {m["name"] for m in tbl.get("measures", [])}
        valid_fields[tbl["name"]] = fields

    checked = 0
    for sec in report["sections"]:
        for vc in sec["visualContainers"]:
            cfg = json.loads(vc["config"])
            sv = cfg["singleVisual"]
            pq = sv.get("prototypeQuery")
            if not pq:
                continue
            alias_to_entity = {f["Name"]: f["Entity"] for f in pq.get("From", [])}
            for sel in pq.get("Select", []):
                node = sel.get("Column") or sel.get("Measure")
                if not node:
                    continue
                src = node["Expression"]["SourceRef"]["Source"]
                ent = alias_to_entity[src]
                prop = node["Property"]
                assert ent in valid_fields, f"Unknown entity {ent} in {cfg['name']}"
                assert prop in valid_fields[ent], f"Unknown field {ent}.{prop} in {cfg['name']}"
                checked += 1
    print(f"Verified {checked} visual column/measure bindings against model.bim")


def validate_layouts_and_colors(report: dict[str, Any], theme: dict[str, Any]) -> None:
    for label, obj in [("BharatDarkTheme.json", theme), ("report.json", report)]:
        text = json.dumps(obj)
        found_hexes = {h.upper() for h in re.findall(r"#[0-9A-Fa-f]{6}", text)}
        extra = found_hexes - APPROVED_COLORS
        assert not extra, f"Unapproved hex colors in {label}: {extra}"

    total_visuals = 0
    for sec in report["sections"]:
        fg_boxes = []
        for vc in sec["visualContainers"]:
            total_visuals += 1
            x, y, w, h, z = vc["x"], vc["y"], vc["width"], vc["height"], vc["z"]
            assert x >= 0 and y >= 0 and (x + w) <= 1280.0 and (y + h) <= 720.0, (
                f"Out of bounds on {sec['name']}: ({x},{y},{w},{h})"
            )
            if 1000 <= z < 2000:
                fg_boxes.append((json.loads(vc["config"])["name"], x, y, x + w, y + h))
        for i in range(len(fg_boxes)):
            n1, x1a, y1a, x2a, y2a = fg_boxes[i]
            for j in range(i + 1, len(fg_boxes)):
                n2, x1b, y1b, x2b, y2b = fg_boxes[j]
                overlap_x = min(x2a, x2b) - max(x1a, x1b)
                overlap_y = min(y2a, y2b) - max(y1a, y1b)
                assert not (overlap_x > 0 and overlap_y > 0), (
                    f"Overlap on {sec['name']}: {n1} ({x1a},{y1a})-({x2a},{y2a}) vs {n2} ({x1b},{y1b})-({x2b},{y2b})"
                )
    print(f"Verified {len(report['sections'])} pages, {total_visuals} visuals: 0 overlaps, 100% approved 10-color palette")


def main() -> int:
    theme = build_theme()
    report = {
        "config": json.dumps(
            {
                "version": "5.66",
                "themeCollection": {
                    "baseTheme": {"name": "CY24SU07", "type": 2, "version": {"visual": "1.8.86", "report": "2.0.86", "page": "1.3.86"}},
                    "customTheme": {"name": "BharatDarkTheme.json", "type": 1, "version": {"visual": "1.8.86", "report": "2.0.86", "page": "1.3.86"}},
                },
                "activeSectionIndex": 0,
                "defaultDrillFilterOtherVisuals": True,
                "linguisticSchemaSyncVersion": 2,
                "objects": {"outspacePane": [{"properties": {"expanded": lit("false")}}]},
            },
            separators=(",", ":"),
        ),
        "layoutOptimization": 1,
        "resourcePackages": [
            {
                "resourcePackage": {
                    "disabled": False,
                    "name": "RegisteredResources",
                    "type": 1,
                    "items": [{"name": "BharatDarkTheme.json", "path": "BharatDarkTheme.json", "type": 201}],
                }
            }
        ],
        "sections": [
            build_page_1(),
            build_page_2(),
            build_page_3(),
            build_page_4(),
            build_page_5(),
        ],
    }

    validate_model_bindings(report, MODEL_BIM_PATH)
    validate_layouts_and_colors(report, theme)

    THEME_PATH.parent.mkdir(parents=True, exist_ok=True)
    THEME_PATH.write_text(json.dumps(theme, indent=2), encoding="utf-8")
    REPORT_JSON_PATH.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(f"Wrote {THEME_PATH}")
    print(f"Wrote {REPORT_JSON_PATH} ({REPORT_JSON_PATH.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
