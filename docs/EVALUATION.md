# Verengai — Evaluation Protocol

Phase 8 of the roadmap in BRD §39. This is the instrument set for the study described in §37 and
framed in §38; it is not code, and none of it can be completed without participants.

> **Design and Evaluation of a Distraction-Free Mobile PDF Reading Application for Improving
> Academic Reading Continuity Among Postgraduate Students**

The claim under test is narrow and worth stating plainly, because it is what the whole design bets
on:

> Persistent reading state, simplified navigation and organised local document management improve
> the experience of reading academic PDFs on a phone.

Note what this study can and cannot show. It can show whether the features are usable and whether
users perceive an improvement. It **cannot** show improved reading comprehension or academic
outcomes, and no measure below should be written up as if it does.

---

## 1. Participants

**Target:** 10-15 postgraduate students who already read academic PDFs on a phone.

Twelve is the working number. Usability defect discovery saturates in the low teens for a single
homogeneous user group, and the sample is far too small for inferential claims about the population
— which is fine, because the analysis below is descriptive.

**Inclusion:** enrolled postgraduate; reads PDFs on an Android phone at least weekly; owns a device
running Android 7.0 or later.

**Exclusion:** involved in building or reviewing Verengai.

**Recruitment:** departmental mailing list and postgraduate common rooms. Record how each
participant was reached — a sample drawn entirely from one's own department is a limitation that
has to be named in the write-up rather than discovered by an examiner.

---

## 2. Design

A single-session, task-based usability study with a follow-up after several days.

Two sessions, because the product's central claim is about **returning** to a document. A protocol
that ends when the participant puts the phone down cannot test continuity at all, and this is the
one thing the study must not fail to measure.

| | Session 1 (~45 min) | Session 2 (~15 min, 3-7 days later) |
|---|---|---|
| Purpose | First use, core tasks, usability | Continuity after a real gap |
| Content | Tasks 1-6, SUS, satisfaction, interview | Task 7, short interview |

There is no control condition and no comparison against another reader. That is a deliberate scope
choice, and it means results are reported as *perceived* improvement and measured task performance,
never as a demonstrated advantage over existing apps.

---

## 3. Tasks

Drawn from BRD §37. Each is given as a goal, never as instructions — "find where you stopped", not
"tap Continue Reading". Participants are asked to think aloud.

Pre-loaded on the test device: a 73-page text PDF, a 300-page textbook, a scanned paper with no
text layer, and eight assorted documents so the library is not empty.

| # | Task | Success | Measure |
|---|---|---|---|
| 1 | Import a PDF that has been sent to you on WhatsApp | The document appears in the library | Time, success, assists |
| 2 | Find "Research Methodology" in your library | Document opened | Time, success, route taken |
| 3 | Read for a few minutes, then leave the app as you normally would | — | Observation only |
| 4 | Come back and carry on where you stopped | Lands on the same page | Time, **position correct y/n** |
| 5 | Mark the page you are on so you can find it again | Bookmark created | Time, success, assists |
| 6 | Find everywhere the document mentions "innovation" | Search used, result opened | Time, success |
| 7 | *(Session 2)* Carry on reading the book from last time | Same page, offset and zoom | **Continuity outcome** |

Task 4 and Task 7 are the study. The rest establish that the app is usable enough for those two to
mean anything.

**Assists** are counted as: hint given (1), task failed (2). An observer hint invalidates the timing
for that task, so record the time but exclude it from timing summaries.

---

## 4. Measures

### 4.1 Reading continuity — the primary outcome

For each resume event, record whether the app returned the participant to:

- the correct **page** (binary — the headline measure);
- approximately the correct **scroll position** within that page (observer judgement: same
  paragraph, roughly right, or wrong);
- the correct **zoom and theme**.

Reported as a proportion with an exact binomial confidence interval. With n=12 the interval will be
wide; report it anyway rather than a bare percentage.

Also record, separately, the participant's *own* judgement: "did it put you back where you
expected?" These can disagree, and where they do, that disagreement is the interesting finding.

### 4.2 Task performance

Time to completion, completion rate and assist count per task. Report medians and ranges, not means
— small samples with one very slow participant produce a mean that describes nobody.

### 4.3 System Usability Scale

The standard ten items, five-point Likert, administered after Session 1.

Scoring: odd items score (response − 1), even items score (5 − response); sum and multiply by 2.5
for a 0-100 figure. **This is not a percentage.** Interpret against the published norm of ~68 as
average, and report the individual scores alongside the mean given the sample size.

SUS is included because it is comparable across studies and cheap to administer. It measures
perceived usability of the whole app, so it cannot attribute a score to the continuity feature —
that is what §4.1 and the interview are for.

### 4.4 Perceived satisfaction

Five-point items on the dimensions named in BRD §37: ease of use, reading comfort, reliability,
organisation, usefulness. Reported per item; a composite would hide exactly the variation worth
seeing.

### 4.5 Technical reliability

Collected across all sessions:

- crashes;
- documents that failed to open;
- **lost reading states** — any instance where the app did not restore a position it should have;
- rendering errors (blank, garbled or mis-scaled pages).

Each is a count with a short description. A single lost reading state is a material finding for this
product and must be written up as one, not averaged away.

---

## 5. Procedure

**Session 1**

1. Consent (§7). Confirm the participant understands they may stop at any time.
2. Background: degree stage, current PDF reading habits, current app.
3. Hand over the test device with Verengai installed and the library pre-loaded.
4. Tasks 1-6, thinking aloud. The observer does not help until the participant is visibly stuck for
   ~60 seconds, then gives the smallest possible hint and records an assist.
5. SUS, then satisfaction items.
6. Semi-structured interview (§6).

**Between sessions**

Participants keep the device — or install on their own, if using their own phone — and are asked to
use it normally. No instruction to read a set amount; the gap is what matters, not the volume.

**Session 2**

1. Task 7, observed.
2. Short interview: what did you use it for, what annoyed you, did you go back to your old app.
3. Debrief and remove the app or wipe the test device.

---

## 6. Interview prompts

Open questions only. These are prompts, not a script.

- Walk me through what happened when you came back to the book.
- Was there a moment where it did something you did not expect?
- What did you do when you wanted to find a document?
- Is there anything you would have wanted that was not there?
- Would you keep using this? What would have to change first?
- *(If they mentioned their current app)* How did this compare?

---

## 7. Ethics and data handling

Ethical approval must be obtained before recruitment begins.

**Consent** covers: purpose, what is recorded, the right to withdraw without giving a reason, and
what happens to the data.

**Participants' own documents are never collected.** BRD §28 exists because academic PDFs contain
unpublished research, confidential work and paid materials. If a participant uses their own
documents, record only titles where necessary, and anonymise those. Do not copy files off the
device.

**Recording:** screen recording and audio only with explicit consent. Store on encrypted storage,
identify participants by code (P01…P12), keep the code-to-identity key separately, and destroy
recordings once transcription is complete.

**The app itself collects nothing.** It has no analytics and no network calls, so all study data is
what the observer writes down — which is a point worth making in the write-up, since it is unusual.

---

## 8. Analysis

Descriptive throughout. With n=12, significance testing would be theatre.

- Continuity: proportion correct, with a confidence interval, split by session.
- Task performance: per-task medians, ranges, completion and assist counts.
- SUS: individual scores, mean, and position against the 68 norm.
- Satisfaction: per-item distributions.
- Reliability: raw counts with descriptions.
- Qualitative: thematic analysis of think-aloud and interview transcripts. Code inductively, and
  report disconfirming cases — a participant who disliked the app is more informative than the
  eleven who did not.

**Triangulate** the measured continuity rate against the perceived one and against what participants
said. Where the app technically restored the position but the participant still felt lost, that is a
design finding about orientation cues, not a defect in persistence.

---

## 9. Threats to validity

Name these in the write-up rather than leaving them to be found.

| Threat | Why it matters | Mitigation |
|---|---|---|
| No control condition | Cannot claim advantage over existing readers | Report perceived improvement only |
| Researcher is the developer | Demand characteristics; participants soften criticism | Neutral framing, stress that criticism is the useful outcome, consider an independent observer |
| Small homogeneous sample | No generalisation | Report as formative; describe the sample fully |
| Short gap between sessions | Days, not the weeks the BRD describes | State the actual gap per participant |
| Test device unfamiliarity | Slows tasks, inflates times | Offer their own device where possible; record which was used |
| Pre-loaded library | Not their real collection | Task 2 uses a document they did not file themselves; note this |
| Novelty effect | Enthusiasm for anything new | Session 2 partially addresses; acknowledge it remains |

---

## 10. The SUS items

Brooke's System Usability Scale (1996), with "the system" read as Verengai. The wording is
deliberately left alone — altering the items breaks comparability with the published norms, which
is the only reason to use SUS rather than writing better questions.

Administered on a five-point scale from **1 = strongly disagree** to **5 = strongly agree**. Items
alternate in polarity on purpose; do not reorder them and do not "fix" the negatives.

| # | Item |
|---|---|
| 1 | I think that I would like to use this system frequently |
| 2 | I found the system unnecessarily complex |
| 3 | I thought the system was easy to use |
| 4 | I think that I would need the support of a technical person to be able to use this system |
| 5 | I found the various functions in this system were well integrated |
| 6 | I thought there was too much inconsistency in this system |
| 7 | I would imagine that most people would learn to use this system very quickly |
| 8 | I found the system very cumbersome to use |
| 9 | I felt very confident using the system |
| 10 | I needed to learn a lot of things before I could get going with this system |

**Scoring.** For odd items subtract 1 from the response. For even items subtract the response from
5. Sum the ten adjusted values (0-40) and multiply by 2.5, giving 0-100.

A worked example, so the arithmetic is not reinvented at analysis time:

> Responses `5 2 4 1 4 2 5 2 4 1`
> Odd (1,3,5,7,9): `4 3 3 4 3` = 17. Even (2,4,6,8,10): `3 4 3 3 4` = 17.
> Total 34 × 2.5 = **85**.

Again: 85 is not 85%. It is a score on a 0-100 scale where ~68 is average.

---

## 11. What to collect per participant

One sheet per participant, filed under their code.

```
Participant: P__          Sessions: 1 [ date ]   2 [ date ]   Gap: __ days
Device: test / own        Android version: __
Degree stage: __          Current PDF app: __

TASK          TIME   OUTCOME (pass/assist/fail)   NOTES
1 Import      ____   __________________________   _______________________
2 Locate      ____   __________________________   _______________________
3 Read+leave   --    --                           _______________________
4 Resume      ____   page ok? Y/N  scroll: same/near/wrong  zoom ok? Y/N
5 Bookmark    ____   __________________________   _______________________
6 Search      ____   __________________________   _______________________
7 Resume (S2) ____   page ok? Y/N  scroll: same/near/wrong  zoom ok? Y/N

SUS raw (1-5): __ __ __ __ __ __ __ __ __ __        Score: ____
Satisfaction (1-5): ease __  comfort __  reliability __  organisation __  usefulness __

Reliability events: crashes __  failed opens __  lost states __  render errors __
  Descriptions: _______________________________________________________

Participant's own words on resuming: _________________________________
Would keep using? ____________________________________________________
```
