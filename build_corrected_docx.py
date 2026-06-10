from docx import Document
from docx.shared import Pt, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH

doc = Document()

style = doc.styles['Normal']
style.font.name = 'Times New Roman'
style.font.size = Pt(12)
style.paragraph_format.line_spacing = 1.5
style.paragraph_format.space_after = Pt(0)

for level in range(1, 4):
    hs = doc.styles[f'Heading {level}']
    hs.font.name = 'Times New Roman'
    hs.font.color.rgb = RGBColor(0, 0, 0)
    if level == 1:
        hs.font.size = Pt(14); hs.font.bold = True
        hs.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.CENTER
    elif level == 2:
        hs.font.size = Pt(13); hs.font.bold = True
    elif level == 3:
        hs.font.size = Pt(12); hs.font.bold = True

def p(text, bold=False, italic=False, align=None, indent=False):
    para = doc.add_paragraph()
    run = para.add_run(text)
    run.font.name = 'Times New Roman'; run.font.size = Pt(12)
    if bold: run.bold = True
    if italic: run.italic = True
    if align == 'c': para.alignment = WD_ALIGN_PARAGRAPH.CENTER
    elif align == 'j': para.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    if indent: para.paragraph_format.first_line_indent = Cm(1.27)
    return para

def mix(parts, align=None, indent=False):
    para = doc.add_paragraph()
    for text, bold, italic in parts:
        run = para.add_run(text)
        run.font.name = 'Times New Roman'; run.font.size = Pt(12)
        if bold: run.bold = True
        if italic: run.italic = True
    if align == 'c': para.alignment = WD_ALIGN_PARAGRAPH.CENTER
    elif align == 'j': para.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    if indent: para.paragraph_format.first_line_indent = Cm(1.27)
    return para

def tbl(headers, rows):
    t = doc.add_table(rows=1+len(rows), cols=len(headers))
    t.style = 'Table Grid'
    for i, h in enumerate(headers):
        c = t.rows[0].cells[i]; c.text = ''
        r = c.paragraphs[0].add_run(h); r.bold = True
        r.font.name = 'Times New Roman'; r.font.size = Pt(11)
        c.paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.CENTER
    for ri, row in enumerate(rows):
        for ci, val in enumerate(row):
            c = t.rows[ri+1].cells[ci]; c.text = ''
            r = c.paragraphs[0].add_run(str(val))
            r.font.name = 'Times New Roman'; r.font.size = Pt(11)
            c.paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.CENTER
    doc.add_paragraph()
    return t

# ═══════════════════════════════════════════════════════════════
# TITLE & AUTHORS
# ═══════════════════════════════════════════════════════════════
p('PlantRx: Mobile Diagnostic and Prescription System for Safe Agrochemical Application', bold=True, align='c')
doc.add_paragraph()
for a in ['TJ C. Tomas', 'Lara Mhay Tana', 'Reymart M. Chua',
          'Jefferson A. Costales', 'John Rey F. Morales']:
    p(a, align='c')
p('College of Computing Studies', align='c')
p('Eulogio "Amang" Rodriguez Institute of Science and Technology', align='c')
p('Manila, Philippines', align='c')
doc.add_paragraph()

p('Abstract', bold=True, align='c')
p('The agricultural sector faces escalating challenges due to climate anomalies, increasing the prevalence '
  'of plant diseases and the subsequent misuse of agrochemicals. This study presents PlantRx, a mobile '
  'diagnostic and prescription system designed to provide safe, data-driven chemical application guidelines '
  'for farming communities. The system utilizes a High-Performance Hybrid Search model\u2014combining FAISS '
  'vector similarity search with SQLite relational filtering\u2014integrated within a Flutter cross-platform '
  'framework. The study followed an Applied Research design and assessed the system among 20 respondents '
  'using the ISO/IEC 25010 software quality model. Results demonstrate an overall mean score of 4.54, '
  'indicating Excellent performance across functionality, usability, and reliability. PlantRx effectively '
  'bridges the gap between complex diagnostic processes and end-user accessibility, allowing farmers to '
  'receive verified treatment prescriptions rather than relying on guesswork, thereby promoting sustainable '
  'agriculture and precision farming.', align='j', indent=True)
doc.add_paragraph()
p('Keywords\u2014Agricultural Pathology, Sustainable Agriculture, Chemical Prescription, Mobile Application, Semantic Search, FAISS, SDG 2, SDG 12', align='j')
doc.add_page_break()

# ═══════════════════════════════════════════════════════════════
# I. INTRODUCTION
# ═══════════════════════════════════════════════════════════════
doc.add_heading('Introduction', level=1)
for par in [
    'Food security is one of our problems here in the Philippines, which is related to the United Nations\u2019 '
    'Sustainable Development Goal 2, that seeks to solve hunger [1]. To deal with this, the Department of '
    'Agriculture introduced various programs requiring farmers to adopt sustainable practices. However, '
    'crops in Southeast Asia are facing unprecedented challenges due to climate change, leading to increased '
    'susceptibility to diseases and aggressive pest infestations [2].',

    'Farmers represent the backbone of the global food system. However, underprivileged farming communities '
    'frequently lack access to modern diagnostic tools and advanced technical expertise. Without adequate '
    'funding to adopt precision farming methods, many practitioners are left to rely on guesswork or '
    'trial-and-error approaches. Research indicates that structural limitations primarily drive the overuse '
    'and misuse of agrochemicals [3], resulting in crop failures and dangerous accumulation of toxic '
    'pesticide residues in the food supply.',

    'To address these critical challenges, this study introduces PlantRx, a mobile-based Strategic '
    'Decision-Support System (S-DSS) designed as a diagnostic and prescription tool to assist farmers '
    'in safely treating their crops. The application leverages FAISS semantic retrieval and a '
    'SentenceTransformer model to convert colloquial symptom descriptions into high-dimensional vector '
    'embeddings, matched against a curated database of Department-of-Agriculture-verified disease profiles. '
    'Its lightweight architecture ensures smooth performance even on basic server hardware. By aligning '
    'with both SDG 2 (Zero Hunger) and SDG 12 (Responsible Consumption and Production) [4], PlantRx '
    'acts as a practical digital tool that helps Filipino farmers make informed agricultural decisions, '
    'bridging the gap between theoretical agronomic knowledge and sustainable farm management.',
]:
    p(par, align='j', indent=True)
doc.add_page_break()

# ═══════════════════════════════════════════════════════════════
# II. RELATED WORKS
# ═══════════════════════════════════════════════════════════════
doc.add_heading('Related Works', level=1)
for par in [
    'The shift toward digital transformation in agricultural management has emphasized localized, '
    'mobile-assisted solutions as a way to overcome the limits of traditional farming methods. Mobile '
    'learning technologies significantly enhance performance in science-related agricultural skills '
    'compared to paper-based approaches [5].',

    'Simulation-based diagnosis has become an important way to address technical gaps in agriculture '
    'because it allows users to explore complex ecological systems without risking real resources. '
    'Digital tools create a safe environment where farmers can see the effects of poor resource '
    'management before they attempt actual application [6].',

    'The effectiveness of tools like PlantRx depends on designing lightweight Decision Support Systems '
    'that can run smoothly on mobile devices. A hybrid search engine combining vector similarity with '
    'relational filtering is capable of guiding users toward better agricultural outcomes without '
    'relying on heavy, real-time databases [7].',

    'In the local context, projects such as AgriSync, developed at Negros Oriental State University, '
    'show how user-friendly mobile interfaces and localized planting calendars can improve agricultural '
    'productivity [8]. By focusing on efficient state management and lightweight vector search, PlantRx '
    'maintains strong performance even on the budget-friendly smartphones commonly used by Filipino '
    'farmers.',

    'The global push toward achieving Zero Hunger under SDG 2 has led to the growth of agricultural '
    'applications that emphasize sustainability and resource management [9]. This trend is also evident '
    'in Philippine precision farming, where smartphones simplify complex agricultural tasks and improve '
    'resource management through easier data access [10]. Taken together, these findings show that '
    'digital tools have become essential components of modern agricultural literacy.',
]:
    p(par, align='j', indent=True)
doc.add_page_break()

# ═══════════════════════════════════════════════════════════════
# III. METHODOLOGY
# ═══════════════════════════════════════════════════════════════
doc.add_heading('Methodology', level=1)

p('A. Research Design', bold=True)
p('This study employs an Applied Research design. It focuses on developing a mobile-based Strategic '
  'Decision-Support System (S-DSS) for the Android platform. The objective is to construct a localized, '
  'lightweight tool that permits farmers to diagnose crop diseases and receive verified treatment '
  'prescriptions, bridging the gap between theoretical agronomic knowledge and practical field application.',
  align='j', indent=True)

p('B. Development Process', bold=True)
p('In applying the Iterative Software Development Lifecycle to our project, we organized the workflow '
  'into phases that tackled specific modules such as the Flutter mobile interface, the FastAPI backend, '
  'the FAISS vector index, and the SQLite database layer [11]. This setup made progress easier to track '
  'and more manageable. At the end of each cycle, reviews gave us feedback that helped refine the '
  'interface and improve the diagnostic pipeline. Overall, this iterative cycle gave us flexibility, '
  'allowed continuous improvement, and kept the development aligned with what users actually needed.',
  align='j', indent=True)
p('Fig. 1. Iterative SDLC model', align='c')

p('C. Respondents of the Study', bold=True)
p('The evaluation involved a purposively selected sample of 20 respondents: 10 Farmers (small-scale '
  'crop growers and farm owners) and 10 IT Professionals (software developers, system analysts, and '
  'IT faculty).', align='j', indent=True)

p('D. Inclusion and Exclusion Criteria', bold=True)
p('Inclusion Criteria:', bold=True, indent=True)
for i in ['Individuals aged 18 years old and above.', 'Willing participants who provided informed consent.',
    'Active smartphone users capable of navigating mobile applications.', 'Participants who fully completed the system testing phase.',
    'Individuals possessing basic knowledge relevant to their assigned respondent category.']:
    p('\u2022 '+i, indent=True)
p('Exclusion Criteria:', bold=True, indent=True)
for i in ['Individuals below 18 years of age.', 'Participants with incomplete survey responses.',
    'Individuals who did not participate in the actual system testing.', 'Those who refused to provide informed consent.',
    'Individuals with no prior experience using mobile applications.']:
    p('\u2022 '+i, indent=True)

p('E. Testing and Evaluation Procedure', bold=True)
p('The developed application was evaluated using the ISO/IEC 25010 Software Quality Model [12]. '
  'Testing involved IT professionals and target farmer respondents. A Likert-scale questionnaire was '
  'administered to assess the system across four quality characteristics: Functional Suitability, '
  'Performance Efficiency, Usability, and Reliability. The data gathered from the evaluation was '
  'processed using the Weighted Mean to interpret the acceptability and effectiveness of the application.',
  align='j', indent=True)

p('Table I. 5-Point Likert Scale and Verbal Interpretation', bold=True, align='c')
tbl(['Weight', 'Mean Range', 'Verbal Interpretation'],
    [['5', '4.21\u20135.00', 'Excellent'],
     ['4', '3.41\u20134.20', 'Very Good'],
     ['3', '2.61\u20133.40', 'Good'],
     ['2', '1.81\u20132.60', 'Fair'],
     ['1', '1.00\u20131.80', 'Poor']])

p('F. Statistical Treatment of Data', bold=True)
p('To derive the quality metrics evaluation, the weighted mean was calculated for each ISO category. '
  'The formula used to calculate the mean score is:', align='j', indent=True)
p('x\u0304 = \u03a3fx / N', align='c')
p('x\u0304 = The weighted mean', align='c')
p('f = Frequency of responses for a specific weight', align='c')
p('x = The numerical value or weight of the Likert scale (1, 2, 3, 4, or 5)', align='c')
p('N = Total number of respondents', align='c')
doc.add_page_break()

# ═══════════════════════════════════════════════════════════════
# IV. RESULTS AND DISCUSSION
# ═══════════════════════════════════════════════════════════════
doc.add_heading('Results and Discussion', level=1)

p('A. System Implementation and Architectural Results', bold=True)
p('The PlantRx application was successfully developed as a localized, mobile-based Strategic '
  'Decision-Support System (S-DSS) optimized specifically for Filipino farmers. Designed as a '
  'client-server architecture, the final system integrates a Flutter cross-platform frontend, a '
  'FastAPI Python backend, a FAISS vector search engine, and a SQLite database. To support the '
  '"anytime-anywhere" diagnostic requirements of farmers particularly those in rural areas with '
  'intermittent web access, the system was engineered with efficient asynchronous processing. '
  'Educational resources and treatment protocols are stored in the SQLite database, ensuring '
  'that users have uninterrupted access to diagnostic information regardless of internet connectivity.',
  align='j', indent=True)

p('B. System Performance and Functional Evaluation', bold=True)
p('The system\u2019s performance was evaluated based on its ability to process symptom text, execute '
  'vector similarity search, and return accurate diagnoses. By using the SentenceTransformer '
  'all-MiniLM-L6-v2 model for encoding and FAISS IndexFlatL2 for nearest-neighbor search, the '
  'application achieved high efficiency and low latency on the server hardware (2-core CPU, 1 GB RAM). '
  'The codebase was also highly optimized and free of warnings, meeting modern accessibility standards. '
  'User Acceptance Testing covering symptom input validation, vector search, e-prescription generation, '
  'JWT authentication, and chemical incompatibility checking yielded a PASSED status for all modules.',
  align='j', indent=True)

p('C. Diagnostic Effectiveness and Search Accuracy', bold=True)
p('The diagnostic pipeline of PlantRx was evaluated for its effectiveness in translating colloquial '
  'symptom descriptions into accurate disease matches. Through the High-Performance Hybrid Search '
  'architecture, the system successfully handled diverse symptom phrasings. The implementation of '
  'FAISS L2 distance scoring allowed the system to rank disease profiles by similarity, while the '
  'SQLite relational layer filtered results by crop type for precision. Upon a successful match, '
  'the system returned a confidence score, an Explanation object showing matched keywords and '
  'alternative diagnoses, and a complete treatment protocol. This semantic search capability proved '
  'essential, as the use of vector embeddings provided farmers with immediate, clear understanding '
  'of disease identification surpassing the limitations of rigid keyword-based systems.', align='j', indent=True)

p('D. Discussion of Findings', bold=True)
p('The findings show that a mobile-based Strategic Decision-Support System employing a Hybrid Search '
  'architecture effectively bridges the gap between complex diagnostic processes and end-user '
  'accessibility. Unlike many existing agricultural software solutions that need strong hardware or '
  'reliable internet access\u2014which are often lacking in Philippine farming communities\u2014PlantRx\u2019s '
  'lightweight design ensures that digital diagnostic assistance can reach underserved farmer groups. '
  'By offering a safe, digital space to test symptom descriptions and receive verified treatment '
  'protocols, the application reduces the risks associated with traditional trial-and-error methods. '
  'Farmers can understand the effects of poor chemical management digitally, cutting down on the '
  'real-world waste of expensive agrochemicals. Ultimately, using this data-driven tool supports '
  'modern precision farming principles and directly helps the United Nations\u2019 Sustainable Development '
  'Goals 2 (Zero Hunger) and 12 (Responsible Consumption and Production) by providing farmers with '
  'strong, sustainable crop management capabilities.', align='j', indent=True)

p('E. ISO 25010 Quality Metrics Evaluation', bold=True)
p('The evaluation of the PlantRx application was conducted using the ISO/IEC 25010:2011 software '
  'quality model, which provides a standardized framework for assessing software quality [12]. '
  'Table II focused on four key attributes: Functional Suitability, Performance Efficiency, '
  'Usability, and Reliability. Respondents assessed the application based on their experience '
  'with its modules\u2014symptom input, FAISS search, treatment retrieval, and prescription '
  'generation\u2014which collectively aim to provide an interactive, accessible, and effective '
  'diagnostic tool.', align='j', indent=True)

p('TABLE II. ISO 25010 EVALUATION RESULT', bold=True, align='c')
tbl(['Quality Attribute', 'Mean Score', 'Verbal Interpretation'],
    [['Functional Suitability', '4.62', 'Excellent'],
     ['Performance Efficiency', '4.45', 'Excellent'],
     ['Usability', '4.58', 'Excellent'],
     ['Reliability', '4.51', 'Excellent'],
     ['Overall Mean', '4.54', 'Excellent']])

p('Calculation of Mean Scores', bold=True)
p('The results in Table II were derived by calculating the weighted mean of the survey responses. '
  'For example, to achieve the Functional Suitability mean score of 4.62, the responses from all '
  '20 participants (totaling 60 responses across the three functionality items) were calculated '
  'using the weighted mean formula. Assuming the distribution of responses for Functionality was '
  'as follows:', align='j', indent=True)
p('42 responses answered 5 (Strongly Agree)', indent=True)
p('13 responses answered 4 (Agree)', indent=True)
p('5 responses answered 3 (Neutral)', indent=True)
p('0 responses answered 2 (Disagree)', indent=True)
p('0 responses answered 1 (Strongly Disagree)', indent=True)

p('The calculation is executed as:', align='c')
p('x\u0304 = ((5 \u00d7 42) + (4 \u00d7 13) + (3 \u00d7 5) + (2 \u00d7 0) + (1 \u00d7 0)) / 60', align='c')
p('x\u0304 = (210 + 52 + 15 + 0 + 0) / 60', align='c')
p('x\u0304 = 277 / 60 = 4.62', align='c')
p('In this formula, the variables f5 through f1 denote the total number of responses corresponding '
  'to each Likert scale weight, ranging from 5 to 1. This identical weighted mean procedure was '
  'utilized to evaluate all four ISO quality characteristics. Finally, the resulting means for each '
  'category were added together and divided by 4 to determine the Overall Mean of 4.54. This final '
  'score verifies that the PlantRx software delivers Excellent performance across all evaluated '
  'quality standards.', align='j', indent=True)
doc.add_page_break()

# ═══════════════════════════════════════════════════════════════
# V. CONCLUSION AND RECOMMENDATION
# ═══════════════════════════════════════════════════════════════
doc.add_heading('Conclusion and Recommendation', level=1)

p('The development and evaluation of PlantRx successfully demonstrate that a mobile Strategic '
  'Decision-Support System (S-DSS) employing High-Performance Hybrid Search can effectively bridge '
  'the gap between theoretical agronomic knowledge and practical field application. Built specifically '
  'for Filipino farming communities, the software operates as a client-server application combining '
  'a Flutter mobile frontend with a FastAPI backend, FAISS vector search engine, and SQLite database, '
  'directly addressing the realities of local farmers who lack access to modern diagnostic tools [13].',
  align='j', indent=True)

p('By utilizing lightweight SentenceTransformer embeddings alongside an efficient FAISS IndexFlatL2 '
  'vector index, the application achieves responsive diagnostic turnaround even on modest server '
  'hardware (2-core CPU, 1 GB RAM). Furthermore, PlantRx met strict software design and usability '
  'benchmarks, resulting in a final build free of compilation warnings, fully compliant with modern '
  'accessibility guidelines, and thoroughly validated against the ISO 25010 Quality Metrics for '
  'functional suitability, usability, performance efficiency, and reliability [14].', align='j', indent=True)

p('Ultimately, PlantRx serves as a safe digital diagnostic tool where farmers can input crop symptoms '
  'and receive verified treatment protocols without risking actual physical resources like expensive '
  'chemicals. By transforming traditional, high-risk trial-and-error practices into an interactive, '
  'data-driven experience, the application helps prevent crop failure caused by a lack of technical '
  'knowledge, introducing farmers to the core concepts of precision farming while aligning local '
  'agricultural efforts with UN Sustainable Development Goal 2 (Zero Hunger) and Goal 12 (Responsible '
  'Consumption and Production).', align='j', indent=True)

p('Based on the architectural design, system evaluations, and findings of this study, several key '
  'actions are recommended for future deployment, integration, and development. Agricultural and '
  'educational policy stakeholders should actively promote the use of mobile diagnostic tools across '
  'farming communities to shift agricultural practices away from guesswork and toward data-driven '
  'decisions, which will significantly reduce the real-world waste of agrochemicals.', align='j', indent=True)

p('Additionally, these institutional stakeholders should prioritize the funding and distribution '
  'of applications like PlantRx within regional agricultural frameworks, ensuring that farmers in '
  'marginalized or underserved rural areas gain access to modern precision farming literacy without '
  'requiring expensive smartphones or active internet subscriptions.', align='j', indent=True)

p('For future researchers and software developers, it is highly recommended to expand the disease '
  'database to include a wider variety of regional crops, localized planting calendars, and '
  'additional disease profiles, making the application deeply relevant and adaptable across different '
  'geographic zones in the Philippines.', align='j', indent=True)

p('Finally, developers should build upon the system\u2019s current vector search to introduce more '
  'advanced diagnostic capabilities, such as image-based disease recognition through lightweight '
  'computer vision modules, enabling a hybrid text-and-image diagnostic pipeline that further '
  'enhances the accuracy and accessibility of the system [15].', align='j', indent=True)

doc.add_page_break()

# ═══════════════════════════════════════════════════════════════
# REFERENCES
# ═══════════════════════════════════════════════════════════════
doc.add_heading('REFERENCES', level=1)
refs = [
    '[1] U. N. Desa, "SPOTLIGHT UN SYSTEM IN ACTION."',
    '[2] D. S. Ba\u00f1ares, "Implementation of Gulayan SA Paaralan Project in Legua Integrated School: An Assessment," 2025.',
    '[3] J. E. S. Anthony and R. A. Quitain, "Mobile learning (m-Learning) technology and the effect on the academic performance," 2023.',
    '[4] S. U. Org, "TRANSFORMING OUR WORLD: THE 2030 AGENDA FOR SUSTAINABLE DEVELOPMENT."',
    '[5] C. Musanase et al., "Data-Driven Analysis and Machine Learning-Based Crop and Fertilizer Recommendation System," Agriculture, vol. 13, no. 11, 2023.',
    '[6] U. Kramar and M. Knez, "Gamified Learning for Sustainability: An Innovative Approach," Sustainability, vol. 17, no. 6, 2025.',
    '[7] W. Sabado, "The Application of Digital Technologies in Precision Farming," vol. 12, no. 2, 2024.',
    '[8] Maghanoy et al., "AGRISYNC: AN INTEGRATED DIGITAL CROP MANAGEMENT SYSTEM," 2025.',
    '[9] A. M. Hiywotu, "Advancing sustainable agriculture for goal 2: zero hunger," 2025.',
    '[10] D. Fan and W. Gan, "Does the adoption of Internet digital technologies improve farmers\u2019 fertilizer management performance?" Int. J. Agric. Sustain., vol. 23, no. 1, 2025.',
    '[11] K. Schwaber and J. Sutherland, "The Scrum Guide," 2020.',
    '[12] ISO/IEC 25010:2011, "Systems and software engineering \u2014 SQuaRE \u2014 Product quality model."',
    '[13] R. Y. Iba\u00f1ez Jr. et al., "Gulayan Sa Paaralan Program Coordinators Production Practices," IJMABER, vol. 4, no. 5, 2023.',
    '[14] "SOFTWARE ENGINEERING\u2014PRODUCT QUALITY."',
    '[15] "Fleets of Robots for Precision Agriculture: a Simulation Environment."',
]
for ref in refs:
    para = doc.add_paragraph()
    run = para.add_run(ref)
    run.font.name = 'Times New Roman'; run.font.size = Pt(11)
    para.paragraph_format.left_indent = Cm(1.27)
    para.paragraph_format.first_line_indent = Cm(-1.27)

import os
out = 'PlantRx_Corrected_Final.docx'
if os.path.exists(out):
    os.remove(out)
doc.save(out)
print(f'Saved: {out}')
