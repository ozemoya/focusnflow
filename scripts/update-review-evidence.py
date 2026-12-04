"""Update the existing review artifacts from the documented December 3 evidence.

Run with the bundled document runtime. Preserves the original layouts and run
styles; never claims a recording, student contribution or final submission.
"""
from pathlib import Path
import shutil
from pptx import Presentation
from docx import Document

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / 'docs'
STAGE = ROOT / 'preview-qa' / 'review-dec03'
STAGE.mkdir(parents=True, exist_ok=True)

def paragraph_text(paragraph, text):
    if not paragraph.runs:
        paragraph.add_run().text = text
    else:
        paragraph.runs[0].text = text
        for run in paragraph.runs[1:]:
            run.text = ''

deck_path = DOCS / 'FocusNFlow_Presentation_Review.pptx'
source = STAGE / 'source.pptx'
if not source.exists():
    shutil.copy2(deck_path, source)
deck = Presentation(source)

def shape_text(slide_index, shape_id, text):
    shape = next(s for s in deck.slides[slide_index].shapes if s.shape_id == shape_id)
    lines = text.split('\n')
    assert len(lines) == len(shape.text_frame.paragraphs)
    for paragraph, line in zip(shape.text_frame.paragraphs, lines):
        paragraph_text(paragraph, line)

shape_text(15, 4, 'A working demo without billing')
shape_text(15, 5, 'Local Auth, Firestore, Functions and Storage')
shape_text(15, 6, '\n'.join([
    '• Fictional accounts and protected group commands',
    '• Native image upload and retrieval passed locally',
    '• Spark remains at $0 with billing disabled']))
shape_text(16, 4, 'Verified live-service evidence')
shape_text(16, 5, 'Google, push and native crash verified')
shape_text(16, 6, '\n'.join([
    '• Both helper states passed; original value restored',
    '• Real trigger pushes and background tap passed',
    '• Analytics funnel saved; processed counts pending']))
shape_text(22, 5, 'Verify four artifacts before submitting')
shape_text(22, 6, '\n'.join([
    '• Repository, video, PowerPoint and tested APK',
    '• Final folder: Project 02 - Final #2',
    '• Due December 13, 2026 at 11:59 PM']))
notes = {
    4: 'December 3 update: the official checklist requires email/password and a social provider. Google authentication, fresh Firebase provider lookup and authenticated cold restart passed on the OMEN Android emulator. The local demo intentionally uses fictional email accounts only.',
    15: 'December 3 update: node scripts/local-demo.cjs start runs only demo-focusnflow and seeds fictional rooms. The actual main entry-point device test passed registration through the UI, callable group commands, local Storage upload/download and the private inbox with cloud controls disabled. Nine full backend scenarios and 56 Flutter tests passed. This uses local services on the OMEN and is not an Internet deployment. Build/install instructions and limits: docs/No_Billing_Demo.md. No billing upgrade is authorized.',
    16: 'December 3 update: live Remote Config helper false and true already passed with the original parameter restored. The user authorized Analytics terms; the console confirmed activation with United States and all optional data sharing off. Activation is not a measured funnel. Actual Google authentication and cold restart, direct/topic foreground messages, both local trigger messages and background tap passed. Crashlytics console shows the actual development native crash with readable Kotlin/Java stack. Release Dart obfuscation symbols are not claimed. The saved Discover-Join-Accept funnel still needs processed counts. Never treat a synthetic SDK probe as a completed feature workflow.',
    22: 'December 3 source check: the official deadline is December 13 at 11:59 PM. Submit repository and direct video URLs. README must directly link the PowerPoint and install-tested APK. The course assignment list identifies final Dropbox 4905468 as Project 02 - Final #2 and showed Not Submitted. Proposal 4905471 is not the final destination. A real 20–25 minute video with both members and genuine individual explanations remains required. FOC-U1, FOC-U2 and each presenter’s own lifecycle question need visible IDs and working evidence. Source: https://codd.cs.gsu.edu/~lhenry23/mad/Projects/Project2/fa/v2/Additional_Requirements.html and docs/Official_Requirements_Check.md.',
}
for index, text in notes.items():
    frame = deck.slides[index].notes_slide.notes_text_frame
    # Replace the outdated narrative on the scoped service/final slides.
    if index in [15, 16, 22]:
        paragraph_text(frame.paragraphs[0], text)
        for p in frame.paragraphs[1:]:
            paragraph_text(p, '')
    else:
        frame.add_paragraph().text = text
deck.save(STAGE / 'candidate.pptx')

for name in ['FocusNFlow_Technical_Report_Review', 'FocusNFlow_Questions_Only_Review']:
    path = DOCS / f'{name}.docx'
    original = STAGE / f'{name}-source.docx'
    if not original.exists():
        shutil.copy2(path, original)
    doc = Document(original)
    if 'Questions' in name:
        paragraph_text(doc.paragraphs[2], 'Working paraphrases reconciled with the official undergraduate prompts on December 3, 2026. Each presenter must explain personally owned evidence. Source: Presentation_Questions.html in the course Project 2 instructions; see docs/Official_Requirements_Check.md for the direct link.')
    else:
        replacements = {
            14: 'December 3 reconciliation: Firestore rules and the synthetic room catalog are deployed. Billing remains disabled on Spark. Google provider, current signing SHA-1 and refreshed OAuth clients are configured, and actual Google authentication plus cold restart passed. The user approved enabling Analytics with all optional sharing off; the study-action funnel is saved but processed event counts remain unverified. The official course pages were reread in Chrome and the final destination was identified. See Official_Requirements_Check.md.',
            16: '1. Keep billing disabled. Use the repeatable local Firebase demonstration for Functions, two Firestore triggers and Storage. The actual app entry-point native test passed fictional email registration, callable group commands, image upload/download and private inbox access. This is a computer-hosted demo, not cloud deployment. See No_Billing_Demo.md.',
            17: '2. Actual Google authentication passed on the OMEN Android emulator, independently checked against Firebase Auth google.com provider and a recent login. Cold restart retained the authenticated session. Local collaboration intentionally uses separate fictional email accounts; real Google login remains in the live build.',
            18: '3. Real direct/topic FCM, denied/granted permission, both emulated trigger pushes and background tap passed. The native development Crashlytics crash is captured with readable Kotlin/Java console stack. The saved Analytics funnel still needs processed genuine action counts. The live Remote Config toggle passed both states, with the original setting restored. Analytics activation alone does not establish event or funnel evidence.',
            22: '7. Both members must rehearse and record the real 20–25 minute presentation and provide its accessible video URL. The verified final folder is Project 02 - Final #2, Dropbox 4905468, due December 13, 2026 at 11:59 PM. It showed Not Submitted on December 3. Recheck all four artifacts before each member submits; no receipt is claimed.',
            38: 'These results use local emulators, not production deployment or two physical devices. The emulator uses host Node 24 while the deployment target remains Node 22. The user requires billing to stay disabled; the local launcher is the implemented alternative. Pure-local trigger tests skip transport; the explicit connected variant forwards new local trigger inbox items through real no-cost FCM to locally registered demo devices, verified natively. Trigger event IDs deduplicate durable inbox records, while external push has at most one attempted delivery per event/recipient and can fail. No exactly-once push delivery is claimed.',
        }
        for index, text in replacements.items():
            paragraph_text(doc.paragraphs[index], text)
    doc.save(path)
print('Prepared a scoped deck candidate and updated both review documents.')
from pathlib import Path
from docx import Document
p=Path('docs/FocusNFlow_Technical_Report_Review.docx')
d=Document(p)
updates={
1:'Myles Miller and Eziz Bagshiyev · December 3, 2026\nImplementation and evidence review; unresolved items remain explicit.',
2:'Completion status — December 3, 2026',
23:'The original signed statement and student IDs remain private. Project approval was confirmed by the user; the original instructor message was not inspected. Official instructions and the actual final folder were reread December 3; see Official_Requirements_Check.md. No final submission or receipt is claimed.',
25:'Implemented layers: Flutter screens and feature state call StudyApi, Firebase SDKs and authenticated callable Functions; Firestore snapshots update the UI. Firebase Auth supplies identity. Typed IDs never establish permission. The connected recording variant uses local collaboration services plus real no-cost messaging/config/diagnostics.',
27:'Owner profile rules are deployed and previously passed emulator/live boundary checks. Installed Android tests cover profile save/readback, course create/edit/delete and account-aware state. Local collaboration rules and service checks cover membership, private availability and synchronization; local results do not imply paid production deployment.',
28:'Timers use server anchors, remaining milliseconds, revisions and stable operation identities. Clock sampling bounds client display; unknown clock/connection is explicitly labeled. Transactions reject stale transitions, replay returns a fresh clock sample, and the three paired native phases verified cross-emulator start, pause and resume.',
29:'The room capacity/name composite index is deployed and its authenticated live query plus empty-result boundary passed. The disposable Auth probe was deleted. Existing paired native tests and local integration checks use fictional accounts and seeded synthetic records; no physical device or campus sensor measurement is claimed.',
}
for i,t in updates.items():
 p=d.paragraphs[i]
 p.runs[0].text=t
 for r in p.runs[1:]:r.text=''
d.save('docs/FocusNFlow_Technical_Report_Review.docx')


# Reconcile supplied peer feedback without inventing teammate ownership.
deck = Presentation(STAGE / 'candidate.pptx')
shape_text(18, 3, 'FOCUSNFLOW  /  18:00–19:00  /  Owner to confirm')
shape_text(19, 4, 'Uyiosa’s feedback and our response')
shape_text(19, 5, 'Clearer availability and a stronger timer finish')
shape_text(19, 6, '\n'.join([
    '• Old reports now say availability is unconfirmed',
    '• Larger timer and contrasting finished-state panel',
    '• Boundary, widget and native one-minute retests']))
frame = deck.slides[19].notes_slide.notes_text_frame
paragraph_text(frame.paragraphs[0], 'User supplied Uyiosa’s real feedback December 3: room filters and consistent design were clear; the stale label and timer/end message needed improvement. See Peer_Feedback_Response.md for the supplied wording, changes and actual retest evidence. Developer retesting is not a second peer review. The user confirmed project approval; the original instructor message was not inspected. Eziz’s actual contribution remains unknown, so the lifecycle presenter must confirm personally owned work.')
for para in frame.paragraphs[1:]: paragraph_text(para, '')
deck.save(STAGE / 'candidate.pptx')
doc = Document(DOCS / 'FocusNFlow_Technical_Report_Review.docx')
paragraph_text(doc.paragraphs[20], '5. The user supplied Uyiosa’s actual feedback and confirmed approval to work on this project. Clearer availability wording and a prominent timer finish address the feedback; exact developer retest results are recorded in Peer_Feedback_Response.md. No original instructor message or follow-up peer review is claimed.')
doc.save(DOCS / 'FocusNFlow_Technical_Report_Review.docx')
# December 3 follow-up: user-confirmed concept credit and observed event queue.
deck = Presentation(STAGE / 'candidate.pptx')
shape_text(16, 6, '\n'.join([
    '• Both helper states passed; original value restored',
    '• Real trigger pushes and background tap passed',
    '• Device events logged; funnel counts pending']))
shape_text(20, 6, '\n'.join([
    '• Eziz helped develop the FocusNFlow concept',
    '• AI-assisted implementation and checks are recorded',
    '• Each presenter must confirm technical ownership']))
for index, note in {
    16: 'Live Analytics funnel rechecked December 3: Today / December 3 still shows No data available. This is not verified zero counts. The dedicated actual-action native test passed; the Android measurement service logged discover_groups, join_group and accept_session in order with data_source=local_demo, debug mode disabled. At approximately 8:15 PM Eastern, the standard upload was queued for approximately 8:50 PM Eastern. A queued upload is not backend ingestion or a measured conversion. Keep counts unverified until visible in the saved Analytics exploration. Other live-service evidence remains as documented in Live_Service_Verification.md.',
    20: 'The user confirmed on December 3 that Eziz helped develop the FocusNFlow concept. Credit concept development only: no specific idea, implementation, test, commit or independent learning outcome was supplied. Each presenter must still explain personally understood technical/lifecycle evidence required by the course. See Team_Contributions.md. AI-assisted implementation, artifacts and checks are attributed in AI_Usage_Log.md.',
}.items():
    frame = deck.slides[index].notes_slide.notes_text_frame
    paragraph_text(frame.paragraphs[0], note)
    for paragraph in frame.paragraphs[1:]: paragraph_text(paragraph, '')
frame = deck.slides[19].notes_slide.notes_text_frame
for paragraph in frame.paragraphs:
    if 'Eziz’s actual contribution remains unknown' in paragraph.text:
        paragraph_text(paragraph, paragraph.text.replace('Eziz’s actual contribution remains unknown', 'Eziz helped develop the concept, as confirmed by the user; technical ownership is still unverified'))
deck.save(STAGE / 'candidate.pptx')
# User requested removal of the recurring footer from every slide.
deck = Presentation(STAGE / 'candidate.pptx')
removed = 0
for slide in deck.slides:
    for shape in list(slide.shapes):
        if shape.has_text_frame and 'Working evidence deck' in shape.text:
            shape._element.getparent().remove(shape._element)
            removed += 1
assert not any('working evidence deck' in shape.text.lower() for slide in deck.slides for shape in slide.shapes if shape.has_text_frame)
shape_text(16, 6, '\n'.join([
    '• Both helper states passed; original value restored',
    '• Real trigger pushes and background tap passed',
    '• Analytics receives feature events; funnel processing']))
frame = deck.slides[16].notes_slide.notes_text_frame
paragraph_text(frame.paragraphs[0], 'December 3 follow-up: the queued Analytics batch was uploaded successfully with HTTP 204 at 8:25 PM Eastern using the documented temporary Android development diagnostic mode. The live Realtime console then showed 3 discover_groups, 5 join_group and 3 accept_session events from disclosed synthetic tests. These are event counts, not funnel-user or conversion counts. The discovery condition now exactly matches discover_groups, followed indirectly by join_group and accept_session. The saved validation date range is fixed at December 2–3 rather than the moving Today preset. Processed funnel totals remain unverified until visible. Debug mode was restored to off. Billing remains disabled.')
for paragraph in frame.paragraphs[1:]: paragraph_text(paragraph, '')
deck.save(STAGE / 'candidate.pptx')
print(f'Removed {removed} recurring footers; preserved {len(deck.slides)} slides.')
