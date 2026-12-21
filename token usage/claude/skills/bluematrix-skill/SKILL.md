---
name: bluematrix-skill
description: BlueMatrix Skill. Use when Andrew asks to write, draft, or publish a Bernstein research note (or a section of one, e.g. Details or Investment Implications) and put it into BlueMatrix, or to build the note's exhibits in Excel. Covers the clarify → draft-in-chat → approval → BlueMatrix input → Bernstein-format charts → chart upload workflow, plus Bernstein house writing and chart style.
---

# BlueMatrix Skill

Workflow for turning notes and analysis into a Bernstein research note (US SMID-Cap & Global Software; senior analyst Peter Weed; RA Andrew Cheng; SRA Luwei Yang) and entering it into BlueMatrix.

## The workflow, in order. Never skip a gate.

### 1. Understand the context first
- Read everything Andrew gives you: notes, Peter's storyline, prior notes, data, the dashboard, FINDINGS.md / BRIEFING_for_Peter.md.
- Ask follow-up questions in chat for anything unclear, contradictory or missing:
  - which section(s) to write
  - the thesis
  - tickers and ratings
  - which figures to use
  - where the data conflicts with the storyline
- Batch the questions; don't ask one at a time. If something is clear, don't ask.

### 2. Draft in chat only
- Write the draft in the chat reply, not in files, unless Andrew asks.
- Write only the section(s) he asks for: the whole note, or a part such as Details or Investment Implications.
- Back every figure with a specific number and its source or exhibit. Never round away the specifics; never invent numbers.
- Where our data disagrees with Peter's framing, say so in a bracketed *[Note to Peter: …]* and suggest wording, unless Andrew says to just write the suggestion in.

### 3. Wait for Andrew's explicit OK
- Iterate on his edits.
- Don't touch BlueMatrix or the Excel files until he gives the final OK on the text.

### 4. Enter the approved text into BlueMatrix
- **Where:** https://bernstein-autonomous.bluematrix.com/sellside/Home.action. Andrew is already logged in.
- **Browser:** use Claude in Chrome (his real Chrome session). Load the Chrome tools in one ToolSearch call, call tabs_context_mcp, and work in a new tab.
- **Find the right document and section.** Ask Andrew which document or draft if it isn't obvious; never create a new report without his say-so. Put each part of the draft into its matching section (Details, Investment Implications, front page, exhibits).
- **Paste exactly the approved text.** Keep bold lead-ins as bold and keep paragraph breaks.
- **Only save drafts; never publish.** Never click submit, publish, send to compliance or distribute. Saving a draft is fine. Anything irreversible needs Andrew's explicit confirmation in chat.
- **Never type passwords.** If you hit a sign-in page or an MFA prompt, stop and ask Andrew to sign in.
- **Never reuse internal tokens.** Don't call BlueMatrix's internal APIs with captured CSRF or session tokens; use the on-page editor only.
- Take a screenshot after entering each section to confirm it landed correctly, and report what was entered where.
- **How pasting works (Creator editor).** Put the approved HTML on the macOS clipboard as HTML (`osascript -e 'set the clipboard to {«class HTML»:«data HTML<hex>», string:"…"}'`), click into the section's body-text component, press cmd+a (this selects only that component) and cmd+v. Bold, bullets and nested bullets survive.
- **Check the text after pasting:** hash the component text (whitespace stripped) in the page with JS, compare it with the approved HTML, and confirm the header shows "All changes saved".

### 5. Build the exhibits in the right Excel file, in Bernstein format
- **Which workbook:**
  - **Token-usage notes:** `/Users/andrewcheng/Claude Code/Token Usage tracking model/Token-Tracker_Dec-2026.xlsx`. Add a clearly named chart tab (e.g. `Note Exhibits`) with the data block next to each chart.
  - **Datadog notes:** the DDOG analysis workbook in `analysis/` (e.g. `Datadog - Post Q3 2026 - token signal scenario.xlsx`).
    - Never run a full recalculation there: Bloomberg/BlueMatrix formulas turn into #NAME?.
    - Set calculation to manual, recalc only the target sheet, then restore it.
  - **Other companies:** ask which workbook.
- **Before editing any workbook:**
  - copy it to `raw/backups/<name>_BEFORE-<change>_<date>.xlsx` and tell Andrew the path
  - if it's open in Excel with unsaved changes, ask before saving or discarding
- **How to edit:** Excel via AppleScript (see memory `excel-applescript-editing`). No Python, Node or LibreOffice on this Mac; Ruby 2.6 stdlib only.
- **Chart format (matches the token-usage workbook's charts):**
  - **Font:** Arial throughout. Axis labels and legend 8pt, chart title ~9.6pt, not bold.
  - **Series colors, in this order (the workbook theme accents):** #1E9BD7 light blue, #1F497D navy, #1CD8C0 teal, #0E6C60 dark green, #8C8C8C grey, #43377D purple. Text and axes are black (#000000).
  - **Lines:** 2pt (25400 EMU) for main series, 1–1.5pt for secondary. No markers unless there are few points; no smoothing.
  - **Layout:** legend at the bottom; no gridlines (or very light ones if needed); show missing data as gaps; no 3-D, shadows or rounded corners; white background.
  - **Number formats:** `0%` for shares and growth; `#,##0` for counts; `mmm-yy` for monthly date axes and `m/d/yyyy` for daily ones.
  - **Chart title** inside the chart: short and descriptive (e.g. "Token Usage for Coding Tasks on OpenRouter (in billions)").
- **After building:**
  - export or copy each chart for BlueMatrix
  - tell Andrew where each chart lives (sheet and cell range)
  - per the standing rule, update the docs and upload the changed workbook to the team GitHub

### 6. Put the charts into BlueMatrix with captions
- **Where captions go:** in each image's EDIT panel (Caption and Source fields), not in the body text; see "How charts go in" below.
- **Caption wording:** one sentence (or two) that states the takeaway, not just the topic. Our notes often run several lines. For example:
  - "Token usage for coding tasks through OpenRouter are an indication of new software features / projects being built…"
  - "Historically, AWS web metrics have dipped around Thanksgiving before flattening…"
- **Source (EDIT panel Source field):** `<data providers>, Bernstein analysis` (or "Bernstein research"), e.g. "OpenRouter, Bernstein analysis" or "Similarweb, Bernstein analysis" (BlueMatrix adds "Source:").
- Number the exhibits in the order the text references them, and make sure each in-text "(Exhibit N)" matches.
- **Publish charts through the BlueMatrix Excel plug-in, not as screenshots (Peter, 21-Dec).** The plug-in only runs on Andrew's work laptop. Build or refresh the charts in the right workbook, upload the workbook to GitHub, and tell Andrew. He publishes the charts with the plug-in and tells you when they're done. Then drag the *published* charts from the image library into the note and set Caption/Source/Image Type in each image's EDIT panel. The PNG upload steps below are a fallback only if Andrew asks for them.
- **How charts go in (learned Dec-2026, Creator editor):**
  - **Export.** `copy picture` each chart object in Excel, then write the clipboard `«class PNGf»` to `exports/<note>/exhibit_NN.png`. Excel's `save as picture` fails with a parameter error.
  - **Upload.** Open the left-side Images panel and send the PNGs with file_upload to its hidden file input. Only about 10 files go per upload, so send the rest in a second batch and check the list by filename.
- **Captions go in the image's own settings, never in the text boxes (Andrew, 11-Dec).**
  - Double-click the chart image. A small toolbar appears with three icons: trash (delete), a timer icon (revision history) and a gear with **EDIT**. Click **EDIT**.
  - A settings panel opens on the right with Rank, Image Type, Image Size, Caption, Sub-caption, Source, Alternative Text, Footnote and "Include in HTML Gallery".
  - Set **Image Type = Exhibit**. BlueMatrix numbers the exhibits itself (Rank) and renders the caption as "Exhibit N - <caption>" above the chart.
  - Type the caption sentence in **Caption**, without the "EXHIBIT N:" prefix.
  - Put the providers in **Source** without the "Source:" prefix (e.g. "OpenRouter, Bernstein analysis"). BlueMatrix renders it as italic "Source: …" under the chart.
  - Click **SAVE**, then reopen EDIT once to confirm the values stuck.
  - Don't type EXHIBIT or Source lines into the text components, so the text keeps only the note's paragraphs. Split the Details body only where a chart has to sit between paragraphs.
  - If the panel doesn't open from a click (for example, the tab is in the background and the screenshot is stale or offset), the EDIT button is `[data-automation-id="creator4DocumentContentImageSettingsEdit"]`. The Caption field is `#caption-field`: click it to open its editor, then type. Source is the `imageSettings.source` textarea. SAVE is `...ImageSettingsEditSave`. Clicking these on-page controls is fine; never call BlueMatrix's APIs directly.
  - Rank reads 1 on an image until its Image Type is saved; after that, Rank shows the exhibit's position (1–12). To confirm you have the right image open, check that the panel's Caption is empty or already holds that exhibit's caption.
  - Images re-render after they're clicked, so query the image again before measuring its position.
- **Removing text or whole text components (learned 11-Dec):**
  - Delete a component that's left empty with its own "Delete Component" control. Its automation id is `creator4DocumentContentComponentControlsDelete.<component-uuid>`, and the control only appears for the active component. Check that the uuid matches the component you mean, then confirm "Delete Component".
  - **Careful near empty sections.** A click that misses can land on a "Click to add component..." placeholder (for example, Financial Forecasts) and create a new empty component. Check that section's component count after any click near it, and delete anything you created by mistake.
  - When screenshots look stale or offset, the coordinates from `getBoundingClientRect()` are the ones clicks hit. Before any key press, confirm that `document.activeElement` is inside the intended component.
  - **Placing components.** Hover the bottom edge of a component and click the "+" that appears to add an empty component directly after it. Paste text into it, or drag a library thumbnail onto it to make an image component. Filter the library by filename first so the thumbnail is always in the same spot.
  - **Insert in reverse.** Shrink the first body component to its first chunk, then insert every later piece in reverse order right after it. The "+" then stays in the same place, and the final order comes out right.
  - **Long pastes scroll the page.** After each paste, click the gray margin and re-scroll with JS so the anchor component's bottom is back at the same y. Otherwise the next drop lands inside the text component. If an image does land inline, click it and use its small trash icon.
  - **Verify at the end.** List the components in order (text vs image); scroll to each image and read its chart title under its EXHIBIT line; re-hash the body text.

## Bernstein house style (from Peter's published notes)

**Title.** "<Coverage area>: <provocative claim or question>", e.g.:
- "Cybersecurity vs. Quantum: Likely little cyber revenue benefit"
- "Software: Recent outages bad for software? Worse signal for consumption infrastructure software?"

**Front page.**
- Open with an italic lede: one or two sentences saying what happened and our contrarian take.
- Then short paragraphs, each opening with a **bold lead-in sentence** that carries the argument.
- The prose under each lead-in gives the evidence.
- Lead-ins can trail off and continue: "The issue for cyber vendors: limited revenue opportunity…" then "…upside is further modernization tailwinds?"

**Voice.**
- Confident, conversational and opinionated: "We hate to rain on the parade, but…", "the reality is much more mundane", "We ARE probably within…".
- Plain English, light humour, coined phrases (Patchmageddon, vulnpocolypse, tokenmaxxing).
- First person plural: "we believe", "we think", "we observe".
- Hedge honestly where data is thin ("we aren't sure how extended this dip will be").

**Ticker table.** "BERNSTEIN TICKER TABLE": ticker, rating (O/M/U), currency, closing price, price target, TTM relative performance, adjusted EPS and P/E. Use the current published values; ask Andrew for them; never guess.

**INVESTMENT IMPLICATIONS.**
- Group by coverage: **SMID-Cap Software**, **Global Software**, **Networking & Communications Equipment**, **Amazon**, etc.
- Company-by-company paragraphs or bullets with bold company names.
- End with the rating or model action, e.g. "No change to our ratings or price targets." or "We maintain our Market-Perform rating…".

**DETAILS.**
- The long-form evidence. Bold question or claim lead-ins, e.g.:
  - "Where in the tech topology does encryption sit? Connections and data."
  - "Why the urgency now? …"
- Full paragraphs of explanation.
- Reference charts inline as "(Exhibit 1)" and "(Exhibit 1, Exhibit 2)".

**Numbers.**
- Specific and sourced: "+57%, +32% and +39% MoM", "79T → 236T a week", "0.87 correlation over six quarters".
- Percentages as `+15%`; "ppt" for percentage points; "QoQ", "YoY" and "MoM"; quarters as "Q4" or "Q1'27".

**Avoid.** Hype, unexplained jargon, figures without a source, and over-claiming causality.

## Token-usage note specifics

- **Structure:** follow Peter's storyline (memory `peter-storyline-token-note`) in his nine-beat order.
- **Format:** follow memory `findings-for-peter-format`.
- **Figures:** cite them from FINDINGS.md, BRIEFING_for_Peter.md and the dashboard exhibits. Map dashboard exhibit numbers to note exhibit numbers; never publish "Dash Ex." references.
- **Approved framing (10-Dec):**
  - "longer / deeper agent sessions" instead of "deeper-thinking models" (reasoning is ~1% of tokens)
  - "coding plateauing, the next wave hasn't arrived yet"
