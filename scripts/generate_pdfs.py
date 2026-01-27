from reportlab.lib.pagesizes import letter
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import inch
from reportlab.lib.colors import HexColor, black, white
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak, Image
from reportlab.lib.enums import TA_CENTER, TA_LEFT, TA_RIGHT, TA_JUSTIFY
from reportlab.pdfgen import canvas
import os

OUTPUT_DIR = "/Users/fday/Cortex Code Projects/Tower Peaks Demo/data/documents"

DARK_BLUE = HexColor("#1a365d")
LIGHT_BLUE = HexColor("#4a90d9")
LIGHT_GRAY = HexColor("#f7f7f7")
MEDIUM_GRAY = HexColor("#666666")

styles = getSampleStyleSheet()

title_style = ParagraphStyle(
    'CustomTitle',
    parent=styles['Heading1'],
    fontSize=24,
    textColor=DARK_BLUE,
    spaceAfter=30,
    alignment=TA_CENTER,
    fontName='Helvetica-Bold'
)

heading_style = ParagraphStyle(
    'CustomHeading',
    parent=styles['Heading2'],
    fontSize=14,
    textColor=DARK_BLUE,
    spaceBefore=20,
    spaceAfter=10,
    fontName='Helvetica-Bold'
)

body_style = ParagraphStyle(
    'CustomBody',
    parent=styles['Normal'],
    fontSize=10,
    textColor=black,
    spaceAfter=8,
    alignment=TA_JUSTIFY,
    leading=14
)

table_header_style = ParagraphStyle(
    'TableHeader',
    parent=styles['Normal'],
    fontSize=9,
    textColor=white,
    fontName='Helvetica-Bold'
)

table_cell_style = ParagraphStyle(
    'TableCell',
    parent=styles['Normal'],
    fontSize=9,
    textColor=black
)


def create_fund_performance_report():
    filename = os.path.join(OUTPUT_DIR, "fund_performance_report_q4_2025.pdf")
    doc = SimpleDocTemplate(filename, pagesize=letter, 
                           rightMargin=0.75*inch, leftMargin=0.75*inch,
                           topMargin=0.75*inch, bottomMargin=0.75*inch)
    
    story = []
    
    story.append(Paragraph("TOWER PEAKS CAPITAL", ParagraphStyle(
        'FundName', parent=styles['Normal'], fontSize=12, textColor=MEDIUM_GRAY, 
        alignment=TA_CENTER, spaceAfter=5
    )))
    story.append(Paragraph("Sustainable Infrastructure Fund I", title_style))
    story.append(Paragraph("Quarterly Performance Report - Q4 2025", ParagraphStyle(
        'Subtitle', parent=styles['Normal'], fontSize=14, textColor=MEDIUM_GRAY, 
        alignment=TA_CENTER, spaceAfter=40
    )))
    
    story.append(Paragraph("Fund Overview", heading_style))
    
    overview_data = [
        ["Fund Name:", "Tower Peaks Sustainable Infrastructure Fund I"],
        ["Fund Type:", "Closed-End Private Equity Fund"],
        ["Vintage Year:", "2022"],
        ["Investment Period:", "2022-2027"],
        ["Fund Term:", "10 years (with two 1-year extensions)"],
        ["Committed Capital:", "EUR 335,000,000"],
        ["Called Capital:", "EUR 315,500,000 (94.2%)"],
        ["Management Fee:", "1.75% on committed capital during investment period"],
        ["Carried Interest:", "20% over 8% preferred return"],
        ["General Partner:", "Tower Peaks Capital Management Limited"],
    ]
    
    overview_table = Table(overview_data, colWidths=[2.2*inch, 4.5*inch])
    overview_table.setStyle(TableStyle([
        ('FONTNAME', (0, 0), (0, -1), 'Helvetica-Bold'),
        ('FONTNAME', (1, 0), (1, -1), 'Helvetica'),
        ('FONTSIZE', (0, 0), (-1, -1), 10),
        ('TEXTCOLOR', (0, 0), (0, -1), DARK_BLUE),
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('TOPPADDING', (0, 0), (-1, -1), 4),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 4),
    ]))
    story.append(overview_table)
    story.append(Spacer(1, 20))
    
    story.append(Paragraph("Portfolio Performance Summary", heading_style))
    
    perf_headers = ["Metric", "Current Quarter", "Since Inception"]
    perf_data = [
        perf_headers,
        ["Net Asset Value (NAV)", "EUR 412,500,000", "N/A"],
        ["Total Value to Paid-In (TVPI)", "1.31x", "1.31x"],
        ["Distributions to Paid-In (DPI)", "0.28x", "0.28x"],
        ["Residual Value to Paid-In (RVPI)", "1.03x", "1.03x"],
        ["Net Internal Rate of Return (IRR)", "19.4%", "19.4%"],
        ["Gross IRR", "24.2%", "24.2%"],
        ["Public Market Equivalent (PME)", "1.18x", "1.18x"],
    ]
    
    perf_table = Table(perf_data, colWidths=[3*inch, 1.8*inch, 1.8*inch])
    perf_table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), DARK_BLUE),
        ('TEXTCOLOR', (0, 0), (-1, 0), white),
        ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
        ('FONTNAME', (0, 1), (-1, -1), 'Helvetica'),
        ('FONTSIZE', (0, 0), (-1, -1), 9),
        ('ALIGN', (1, 0), (-1, -1), 'RIGHT'),
        ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
        ('GRID', (0, 0), (-1, -1), 0.5, MEDIUM_GRAY),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [white, LIGHT_GRAY]),
        ('TOPPADDING', (0, 0), (-1, -1), 6),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
    ]))
    story.append(perf_table)
    story.append(Spacer(1, 20))
    
    story.append(Paragraph("Portfolio Composition by Sector", heading_style))
    
    sector_headers = ["Sector", "# Investments", "Invested", "Fair Value", "% of NAV"]
    sector_data = [
        sector_headers,
        ["Renewable Energy", "3", "EUR 105.0M", "EUR 158.2M", "38.4%"],
        ["Sustainable Infrastructure", "2", "EUR 95.0M", "EUR 134.0M", "32.5%"],
        ["Circular Economy", "1", "EUR 28.0M", "EUR 31.5M", "7.6%"],
        ["Clean Transportation", "1", "EUR 25.0M", "EUR 27.5M", "6.7%"],
        ["Forestry & Carbon", "1", "EUR 60.0M", "EUR 80.0M", "19.4%"],
        ["Cash & Equivalents", "-", "-", "EUR 12.3M", "3.0%"],
    ]
    
    sector_table = Table(sector_data, colWidths=[2.2*inch, 1.2*inch, 1.2*inch, 1.2*inch, 1*inch])
    sector_table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), DARK_BLUE),
        ('TEXTCOLOR', (0, 0), (-1, 0), white),
        ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
        ('FONTNAME', (0, 1), (-1, -1), 'Helvetica'),
        ('FONTSIZE', (0, 0), (-1, -1), 9),
        ('ALIGN', (1, 0), (-1, -1), 'RIGHT'),
        ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
        ('GRID', (0, 0), (-1, -1), 0.5, MEDIUM_GRAY),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [white, LIGHT_GRAY]),
        ('TOPPADDING', (0, 0), (-1, -1), 6),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
    ]))
    story.append(sector_table)
    
    story.append(PageBreak())
    
    story.append(Paragraph("Capital Activity", heading_style))
    
    cap_headers = ["Period", "Contributions", "Distributions", "Net Cash Flow"]
    cap_data = [
        cap_headers,
        ["Q1 2025", "EUR 15,000,000", "EUR 8,000,000", "EUR -7,000,000"],
        ["Q2 2025", "EUR 12,500,000", "EUR 22,000,000", "EUR 9,500,000"],
        ["Q3 2025", "EUR 8,000,000", "EUR 15,000,000", "EUR 7,000,000"],
        ["Q4 2025", "EUR 5,000,000", "EUR 42,000,000", "EUR 37,000,000"],
        ["Total 2025", "EUR 40,500,000", "EUR 87,000,000", "EUR 46,500,000"],
        ["Since Inception", "EUR 315,500,000", "EUR 87,000,000", "EUR -228,500,000"],
    ]
    
    cap_table = Table(cap_data, colWidths=[1.8*inch, 1.8*inch, 1.8*inch, 1.8*inch])
    cap_table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), DARK_BLUE),
        ('TEXTCOLOR', (0, 0), (-1, 0), white),
        ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
        ('FONTNAME', (0, 1), (-1, -1), 'Helvetica'),
        ('FONTSIZE', (0, 0), (-1, -1), 9),
        ('ALIGN', (1, 0), (-1, -1), 'RIGHT'),
        ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
        ('GRID', (0, 0), (-1, -1), 0.5, MEDIUM_GRAY),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [white, LIGHT_GRAY]),
        ('TOPPADDING', (0, 0), (-1, -1), 6),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
        ('FONTNAME', (0, -2), (-1, -1), 'Helvetica-Bold'),
        ('BACKGROUND', (0, -2), (-1, -1), HexColor("#e8e8e8")),
    ]))
    story.append(cap_table)
    story.append(Spacer(1, 20))
    
    story.append(Paragraph("ESG & SFDR Disclosure", heading_style))
    
    story.append(Paragraph(
        "This Fund is classified as an Article 9 product under the EU Sustainable Finance Disclosure "
        "Regulation (SFDR). The Fund has sustainable investment as its objective and invests exclusively "
        "in economic activities that contribute substantially to climate change mitigation.",
        body_style
    ))
    story.append(Spacer(1, 10))
    
    story.append(Paragraph("Principal Adverse Impact (PAI) Indicators - Q4 2025:", ParagraphStyle(
        'PAIHeader', parent=body_style, fontName='Helvetica-Bold', spaceAfter=10
    )))
    
    pai_headers = ["PAI Indicator", "Portfolio Value", "Benchmark"]
    pai_data = [
        pai_headers,
        ["GHG Emissions (Scope 1+2)", "12,450 tCO2e", "N/A"],
        ["Carbon Footprint", "89.2 tCO2e/EUR M invested", "< 100"],
        ["GHG Intensity", "124.5 tCO2e/EUR M revenue", "< 150"],
        ["Renewable Energy Production", "2.4 TWh annually", "N/A"],
        ["Energy from Non-Renewable Sources", "0%", "< 5%"],
        ["Board Gender Diversity", "38% female", "> 30%"],
    ]
    
    pai_table = Table(pai_data, colWidths=[3*inch, 2*inch, 1.5*inch])
    pai_table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), HexColor("#2d6a4f")),
        ('TEXTCOLOR', (0, 0), (-1, 0), white),
        ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
        ('FONTNAME', (0, 1), (-1, -1), 'Helvetica'),
        ('FONTSIZE', (0, 0), (-1, -1), 9),
        ('ALIGN', (1, 0), (-1, -1), 'RIGHT'),
        ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
        ('GRID', (0, 0), (-1, -1), 0.5, MEDIUM_GRAY),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [white, HexColor("#e8f5e9")]),
        ('TOPPADDING', (0, 0), (-1, -1), 6),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
    ]))
    story.append(pai_table)
    story.append(Spacer(1, 20))
    
    story.append(Paragraph("ESG Exclusion Compliance:", ParagraphStyle(
        'ESGHeader', parent=body_style, fontName='Helvetica-Bold', spaceAfter=10
    )))
    
    exclusions = [
        "Fossil fuel extraction, processing, or distribution - COMPLIANT",
        "Weapons manufacturing or distribution - COMPLIANT", 
        "Tobacco production or distribution - COMPLIANT",
        "Gambling operations - COMPLIANT",
        "Activities in violation of UN Global Compact principles - COMPLIANT",
        "OECD Guidelines non-compliance - COMPLIANT",
    ]
    
    for exc in exclusions:
        story.append(Paragraph(f"- {exc}", body_style))
    
    story.append(Spacer(1, 30))
    story.append(Paragraph(
        "Report prepared by Tower Peaks Capital Management Limited. "
        "For Limited Partner use only. Confidential.",
        ParagraphStyle('Footer', parent=body_style, fontSize=8, textColor=MEDIUM_GRAY, alignment=TA_CENTER)
    ))
    
    doc.build(story)
    print(f"Created: {filename}")
    return filename


def create_lpa_document():
    filename = os.path.join(OUTPUT_DIR, "sample_lpa_excerpt.pdf")
    doc = SimpleDocTemplate(filename, pagesize=letter,
                           rightMargin=0.75*inch, leftMargin=0.75*inch,
                           topMargin=0.75*inch, bottomMargin=0.75*inch)
    
    story = []
    
    story.append(Paragraph("LIMITED PARTNERSHIP AGREEMENT", title_style))
    story.append(Paragraph("Tower Peaks Sustainable Infrastructure Fund I, L.P.", ParagraphStyle(
        'Subtitle', parent=styles['Normal'], fontSize=14, textColor=MEDIUM_GRAY,
        alignment=TA_CENTER, spaceAfter=10
    )))
    story.append(Paragraph("EXCERPT - KEY COMMERCIAL TERMS", ParagraphStyle(
        'Excerpt', parent=styles['Normal'], fontSize=11, textColor=HexColor("#cc0000"),
        alignment=TA_CENTER, spaceAfter=40, fontName='Helvetica-Bold'
    )))
    
    story.append(Paragraph("ARTICLE 4 - MANAGEMENT FEE", heading_style))
    
    story.append(Paragraph(
        "<b>Section 4.1 Management Fee During Investment Period.</b> During the Investment Period, "
        "the Limited Partners shall pay to the General Partner a management fee (the \"Management Fee\") "
        "equal to <b>one and three-quarters percent (1.75%)</b> per annum of the aggregate Committed Capital "
        "of all Limited Partners. The Management Fee shall be calculated and payable quarterly in advance "
        "on the first Business Day of each calendar quarter.",
        body_style
    ))
    story.append(Spacer(1, 10))
    
    story.append(Paragraph(
        "<b>Section 4.2 Management Fee After Investment Period.</b> Following the termination of the "
        "Investment Period, the Management Fee shall be reduced to <b>one and one-half percent (1.50%)</b> "
        "per annum, calculated on the basis of the aggregate cost basis of unrealized investments "
        "held by the Partnership as of the end of each calendar quarter, net of any write-downs.",
        body_style
    ))
    story.append(Spacer(1, 10))
    
    story.append(Paragraph(
        "<b>Section 4.3 Fee Offset.</b> Any transaction fees, monitoring fees, directors' fees, "
        "or other similar fees received by the General Partner or its Affiliates from Portfolio "
        "Companies shall be applied to reduce the Management Fee payable by the Limited Partners "
        "by one hundred percent (100%) of such amounts.",
        body_style
    ))
    story.append(Spacer(1, 20))
    
    story.append(Paragraph("ARTICLE 5 - CARRIED INTEREST", heading_style))
    
    story.append(Paragraph(
        "<b>Section 5.1 Carried Interest Allocation.</b> Subject to Section 5.2, the General Partner "
        "shall be entitled to receive <b>twenty percent (20%)</b> of the Net Profits of the Partnership "
        "(the \"Carried Interest\"), provided that the Limited Partners have first received distributions "
        "equal to their aggregate Capital Contributions plus a <b>preferred return of eight percent (8%)</b> "
        "per annum, compounded annually (the \"Preferred Return\").",
        body_style
    ))
    story.append(Spacer(1, 10))
    
    story.append(Paragraph(
        "<b>Section 5.2 Catch-Up Provision.</b> After the Limited Partners have received distributions "
        "equal to their Capital Contributions plus the Preferred Return, the General Partner shall receive "
        "one hundred percent (100%) of subsequent distributions until the General Partner has received "
        "an amount equal to twenty percent (20%) of the cumulative Net Profits distributed to date.",
        body_style
    ))
    story.append(Spacer(1, 10))
    
    story.append(Paragraph(
        "<b>Section 5.3 Clawback.</b> Upon final liquidation of the Partnership, if the General Partner "
        "has received cumulative Carried Interest distributions in excess of twenty percent (20%) of the "
        "cumulative Net Profits of the Partnership, the General Partner shall return such excess amount "
        "to the Partnership for distribution to the Limited Partners.",
        body_style
    ))
    story.append(Spacer(1, 20))
    
    story.append(Paragraph("ARTICLE 8 - ESG AND EXCLUSION POLICY", heading_style))
    
    story.append(Paragraph(
        "<b>Section 8.1 Sustainable Investment Objective.</b> The Partnership shall pursue a sustainable "
        "investment objective within the meaning of Article 9 of Regulation (EU) 2019/2088 (the \"SFDR\"). "
        "All investments shall be made in accordance with the EU Taxonomy Regulation and shall contribute "
        "substantially to climate change mitigation.",
        body_style
    ))
    story.append(Spacer(1, 10))
    
    story.append(Paragraph(
        "<b>Section 8.2 Exclusion List.</b> The General Partner shall not cause the Partnership to make "
        "any investment in any company or asset that derives more than five percent (5%) of its revenues "
        "from any of the following activities (the \"Excluded Activities\"):",
        body_style
    ))
    story.append(Spacer(1, 8))
    
    exclusions = [
        "(a) Exploration, extraction, refining, or distribution of fossil fuels, including coal, oil, and natural gas;",
        "(b) Production or distribution of controversial weapons, including cluster munitions, anti-personnel mines, nuclear weapons, biological weapons, or chemical weapons;",
        "(c) Production or distribution of conventional weapons or military equipment;",
        "(d) Production or wholesale distribution of tobacco products;",
        "(e) Gambling or gaming operations;",
        "(f) Production or distribution of adult entertainment;",
        "(g) Activities involving forced labor, child labor, or violation of indigenous peoples' rights;",
        "(h) Production of palm oil without RSPO certification;",
        "(i) Deforestation of primary forests or high conservation value areas.",
    ]
    
    for exc in exclusions:
        story.append(Paragraph(exc, ParagraphStyle(
            'ExclusionItem', parent=body_style, leftIndent=20, spaceAfter=4
        )))
    
    story.append(Spacer(1, 10))
    
    story.append(Paragraph(
        "<b>Section 8.3 Do No Significant Harm.</b> In addition to the Excluded Activities, the General "
        "Partner shall ensure that no investment causes significant harm to any environmental or social "
        "objective as defined in the EU Taxonomy Regulation, with particular attention to:",
        body_style
    ))
    story.append(Spacer(1, 8))
    
    dnsh = [
        "(i) Climate change adaptation and resilience",
        "(ii) Sustainable use and protection of water and marine resources",
        "(iii) Transition to a circular economy",
        "(iv) Pollution prevention and control",
        "(v) Protection and restoration of biodiversity and ecosystems",
    ]
    
    for item in dnsh:
        story.append(Paragraph(item, ParagraphStyle(
            'DNSHItem', parent=body_style, leftIndent=20, spaceAfter=4
        )))
    
    story.append(PageBreak())
    
    story.append(Paragraph("ARTICLE 12 - KEY PERSON PROVISIONS", heading_style))
    
    story.append(Paragraph(
        "<b>Section 12.1 Key Persons.</b> The following individuals are designated as Key Persons of the "
        "Partnership: (i) Magnus Eriksson, Managing Partner; (ii) Sofia Lindberg, Chief Investment Officer; "
        "and (iii) Henrik Johansson, Head of Sustainable Infrastructure.",
        body_style
    ))
    story.append(Spacer(1, 10))
    
    story.append(Paragraph(
        "<b>Section 12.2 Key Person Event.</b> A \"Key Person Event\" shall be deemed to have occurred if "
        "at least two (2) of the Key Persons cease to devote substantially all of their business time and "
        "attention to the affairs of the Partnership. Upon occurrence of a Key Person Event, the Investment "
        "Period shall be automatically suspended until either (i) the Advisory Committee consents to the "
        "continuation of the Investment Period, or (ii) replacement Key Persons acceptable to the Advisory "
        "Committee are appointed within one hundred eighty (180) days.",
        body_style
    ))
    story.append(Spacer(1, 20))
    
    story.append(Paragraph("SCHEDULE A - INVESTOR INFORMATION", heading_style))
    
    inv_headers = ["Investor Name", "Investor Type", "Commitment (EUR)", "SFDR Classification"]
    inv_data = [
        inv_headers,
        ["Nordic Pension Fund AB", "Pension Fund", "75,000,000", "Professional"],
        ["Dutch Infrastructure Fund", "Sovereign Fund", "50,000,000", "Professional"],
        ["Swiss Re Insurance", "Insurance Co.", "40,000,000", "Professional"],
        ["Green Future Endowment", "Endowment", "35,000,000", "Professional"],
        ["Family Office Alpha", "Family Office", "25,000,000", "Professional"],
        ["University of Stockholm", "Endowment", "20,000,000", "Professional"],
        ["Municipal Workers Pension", "Pension Fund", "30,000,000", "Professional"],
        ["Impact Partners III", "Fund of Funds", "25,000,000", "Professional"],
        ["GP Commitment", "General Partner", "6,700,000", "N/A"],
        ["Other LPs (12)", "Various", "28,300,000", "Various"],
    ]
    
    inv_table = Table(inv_data, colWidths=[2.2*inch, 1.3*inch, 1.5*inch, 1.5*inch])
    inv_table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), DARK_BLUE),
        ('TEXTCOLOR', (0, 0), (-1, 0), white),
        ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
        ('FONTNAME', (0, 1), (-1, -1), 'Helvetica'),
        ('FONTSIZE', (0, 0), (-1, -1), 8),
        ('ALIGN', (2, 0), (2, -1), 'RIGHT'),
        ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
        ('GRID', (0, 0), (-1, -1), 0.5, MEDIUM_GRAY),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [white, LIGHT_GRAY]),
        ('TOPPADDING', (0, 0), (-1, -1), 5),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 5),
    ]))
    story.append(inv_table)
    
    story.append(Spacer(1, 30))
    story.append(Paragraph(
        "This document is an excerpt for demonstration purposes only. The complete Limited Partnership "
        "Agreement contains additional terms and conditions. CONFIDENTIAL - For Authorized Recipients Only.",
        ParagraphStyle('Disclaimer', parent=body_style, fontSize=8, textColor=MEDIUM_GRAY, 
                      alignment=TA_CENTER, fontName='Helvetica-Oblique')
    ))
    
    doc.build(story)
    print(f"Created: {filename}")
    return filename


if __name__ == "__main__":
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    
    fund_report = create_fund_performance_report()
    lpa_doc = create_lpa_document()
    
    print("\nAll documents created successfully!")
