
# Lighthour — AI-Powered Time Tracking App (Coding Agent PRD)

**Version:** 1.0  
**Author:** Miguel  
**Date:** February 2026  
**Status:** Draft

---

## Chapter 1 — Overview

Lighthour is a personal time tracking app for Mac and iPhone that prompts users every hour to describe what they’ve been doing. An LLM categorises and summarises the input, writes it to Google Calendar as events, and generates a weekly report every Sunday evening.

### Tasks
- [ ] Build macOS app experience (menu bar app)
- [ ] Build iOS app experience (quick entry via notification deep link)
- [ ] Implement hourly prompt + entry capture flow
- [ ] Implement LLM summarisation/categorisation pipeline
- [ ] Implement Google Calendar event sync
- [ ] Implement weekly report generation and delivery

---

## Chapter 2 — Problem Statement

Most time tracking tools require active logging, which creates friction and gets abandoned. People don’t know where their time actually goes. Lighthour flips this: it comes to the user once per hour with a single low-friction question, resulting in an accurate and categorised record of the day that syncs to Google Calendar automatically.

### Tasks
- [ ] Keep user input flow low-friction (single prompt, quick text entry)
- [ ] Minimise active/manual logging requirements
- [ ] Preserve clear history of time usage with categorisation and summaries

---

## Chapter 3 — Goals & Success Metrics

### Goals
- Consistent logging habit
- Fast input
- Accurate categorisation
- Weekly insight usage

### Success Metrics
- **Consistent logging habit:** ≥ 80% of hourly prompts answered in a week
- **Fast input:** Average response time < 60 seconds
- **Accurate categorisation:** User override rate < 15%
- **Weekly insight:** User opens weekly report ≥ once per week

### Tasks
- [ ] Instrument analytics for prompt delivery, response rate, and response time
- [ ] Track category overrides
- [ ] Track weekly report opens
- [ ] Build dashboard/logging for KPI monitoring (internal/admin)

---

## Chapter 4 — Target User

**Miguel** — a solo operator / entrepreneur who works across deep work, meetings, research, and admin tasks. Works primarily on Mac, uses iPhone when away from desk. Wants a clear picture of where time goes each week without manual effort.

### Tasks
- [ ] Design defaults for solo operators (sensible tracking hours)
- [ ] Ensure seamless Mac-first + iPhone companion experience
- [ ] Prioritise speed and minimal interaction count in key flows

---

## Chapter 5 — Platforms & Sync

### Platforms
- **macOS** (menu bar app)
- **iOS** (iPhone native app with push notifications)

Both platforms share data via a lightweight cloud sync layer (e.g., Firebase or Supabase).

### Tasks
- [ ] Define shared data model for entries, categories, reports, and settings
- [ ] Implement cross-device sync (Supabase/Firebase)
- [ ] Handle conflict resolution for edits across devices
- [ ] Persist local cache for offline/low-connectivity usage

---

## Chapter 6 — Core Features

## 6.1 Hourly Prompt

### Requirements
- Trigger every hour on the hour between configurable start and end time (e.g. 8:00 AM – 10:00 PM)
- **Mac:** non-blocking system notification or menu bar popover with text field
- **iPhone:** push notification deep-linking into quick-entry sheet
- If dismissed/ignored, re-prompt once after 10 minutes, then skip that hour (logged as “No entry”)
- Entries can be retroactively edited within 24 hours
- If phone is in Do Not Disturb, queue prompt and show when DND ends

### Tasks
- [ ] Create settings for tracking window (start/end time)
- [ ] Implement hourly scheduling on macOS
- [ ] Implement push notification flow on iOS
- [ ] Implement notification deep links to entry UI
- [ ] Implement one-time re-prompt after 10 minutes
- [ ] Implement skipped-hour logging as “No entry”
- [ ] Implement 24-hour retroactive edit window validation
- [ ] Implement DND-aware queueing/release behaviour (iOS)
- [ ] Add tests for scheduling edge cases (DST, timezone changes, app restarts)

---

## 6.2 LLM Processing

### Requirements
After submission, send entry text to an LLM (e.g. Claude API) with instructions to:

1. Summarise the entry into a clean 1–2 sentence description  
2. Categorise it into exactly one of the 6 categories  
3. Generate a short calendar event title (3–6 words)

### Categories
1. **Work** — Client work, meetings, emails, admin  
2. **Side-Projects / Entrepreneurship** — Business research, building products, strategy  
3. **Self Development** — Reading, courses, studying, journaling  
4. **Fitness & Health** — Gym, running, meal prep, doctor visits  
5. **Friends & Family** — Socialising, family time, calls with friends  
6. **Girlfriend** — Time spent with girlfriend

### Confirm/Correct Behaviour
- LLM response is parsed and displayed to the user
- 5-second “confirm or correct” window before commit
- User can change category if needed

### Tasks
- [ ] Define backend LLM request/response schema
- [ ] Implement prompt template and guardrails for exact single-category output
- [ ] Parse and validate LLM output (summary, category, title)
- [ ] Handle invalid/malformed responses with retry/fallback
- [ ] Build 5-second confirm/correct UI state
- [ ] Allow category override before commit
- [ ] Log overrides for quality metric tracking
- [ ] Ensure LLM is called via backend only (never directly from client)

---

## 6.3 Google Calendar Integration

### Requirements
Each confirmed entry is written to Google Calendar as an event:

- **Title:** LLM-generated short title
- **Time:** The completed hour block (e.g. 2:00 PM – 3:00 PM)
- **Description:** Full LLM summary + original user text
- **Calendar:** Dedicated “HourLog” calendar (created on first setup)
- **Colour:** Category-based calendar colour mapping

Google Calendar OAuth flow is completed during onboarding.

### Tasks
- [ ] Implement Google OAuth 2.0 onboarding flow
- [ ] Create or locate dedicated “HourLog” calendar on first setup
- [ ] Map categories to calendar colours
- [ ] Write confirmed entries as calendar events
- [ ] Implement idempotent writes to avoid duplicates
- [ ] Implement retry/backoff for transient failures / rate limits (429s)
- [ ] Store calendar sync metadata for updates/edits
- [ ] Support editing existing events when user edits an entry within 24h

---

## 6.4 Weekly Report

### Trigger
Every Sunday at 10:00 PM local time, send:
- iPhone push notification
- Mac menu bar notification

### Report Contents
- Total hours logged vs. total hours in tracked window
- Breakdown by category (hours + percentage + simple bar chart)
- Top 3 activities by time spent
- Comparison to previous week (↑↓ per category)
- One AI-generated insight/observation (example: “You spent 40% of your time in Deep Work — your highest this month.”)

### Delivery
- Viewable in-app
- Can be shared as a PDF or image

### Tasks
- [ ] Build weekly aggregation job (Sunday 10 PM local time)
- [ ] Compute tracked-window denominator and logged-hours numerator
- [ ] Compute per-category hours and percentages
- [ ] Compute top activities by time spent
- [ ] Compute week-over-week deltas by category
- [ ] Generate AI insight from weekly aggregates
- [ ] Build report UI (in-app view)
- [ ] Build export/share as PDF or image
- [ ] Trigger notifications on both platforms
- [ ] Handle timezone correctness for weekly cutoff

---

## Chapter 7 — User Flows

## 7.1 Onboarding Flow
1. Install app → Sign in with Apple / Google
2. Connect Google Calendar (OAuth)
3. Set tracking hours (start / end time)
4. Optionally rename or customise the 6 categories
5. Enable notifications (Mac + iPhone)

### Tasks
- [ ] Build sign-in flow (Apple / Google)
- [ ] Build Google Calendar connect step
- [ ] Build tracking hours setup step
- [ ] Build category customisation step (optional)
- [ ] Build notification permission step(s)
- [ ] Persist onboarding completion state
- [ ] Handle partially completed onboarding resume

---

## 7.2 Hourly Entry Flow
1. Notification appears → user taps/clicks
2. Text field opens (empty, optionally last entry for context)
3. User types what they did → submits
4. LLM processes (< 3 seconds target) → summary + category shown
5. User confirms or adjusts category → entry saved
6. Event written to Google Calendar

### Tasks
- [ ] Build quick-entry UI on macOS and iOS
- [ ] Implement submit → processing → confirm state machine
- [ ] Enforce latency budget instrumentation (< 3s target, < 5s hard requirement)
- [ ] Persist entry after confirmation
- [ ] Trigger calendar sync after commit
- [ ] Surface failures and retries gracefully

---

## 7.3 Weekly Report Flow
1. Sunday 10 PM → notification sent
2. User opens → sees full weekly breakdown
3. User can tap into any category to see individual entries
4. User can share or export report

### Tasks
- [ ] Implement weekly notification deep link
- [ ] Build report overview screen
- [ ] Build category drill-down screens
- [ ] Implement share/export actions
- [ ] Handle empty/partial week states

---

## Chapter 8 — Technical Architecture

### High-Level Flow
`[Mac App / iOS App]`  
→ `[Local entry + notification scheduler]`  
→ `[Cloud Sync Layer — Supabase / Firebase]`  
→ `[LLM API — Claude / OpenAI]`  
→ `[Google Calendar API]`  
→ `[Weekly report generator (serverless function)]`

### Key Tech Choices
- **Mac:** Swift + SwiftUI, menu bar app (LSUIElement)
- **iOS:** Swift + SwiftUI, push via APNs
- **Backend:** Supabase (Postgres + Auth + Edge Functions) or Firebase
- **LLM:** Claude API (claude-sonnet) via backend edge function (never called directly from client)
- **Calendar:** Google Calendar API v3 with OAuth 2.0
- **Report:** Generated server-side as HTML → rendered in-app

### Tasks
- [ ] Finalise backend choice (Supabase vs Firebase)
- [ ] Define database schema (users, entries, categories, settings, reports, sync metadata)
- [ ] Define API contracts between client and backend
- [ ] Implement auth/session management
- [ ] Implement edge/serverless functions for LLM processing and reports
- [ ] Implement secure secret management for API keys/OAuth credentials
- [ ] Define observability (logs, metrics, error tracking)
- [ ] Create architecture decision records (optional but recommended)

---

## Chapter 9 — Non-Functional Requirements

### Requirements
- **Privacy:** Raw user text is sent to the LLM API only for processing; not stored on server beyond 30 days unless user opts in. Data is associated only with the user account.
- **Latency:** LLM response and calendar write must complete within 5 seconds of submission.
- **Offline support:** Offline entries are queued locally and synced + processed when connectivity is restored.
- **Battery / performance:** Mac menu bar app uses < 1% CPU idle. iOS background tasks are minimal.
- **Notification reliability:** Hourly prompts must fire within ±2 minutes of scheduled time.

### Tasks
- [ ] Implement data retention policy and cleanup jobs
- [ ] Add opt-in mechanism for longer raw text retention (if included in v1)
- [ ] Instrument end-to-end latency tracing
- [ ] Build offline queue with retry/sync reconciliation
- [ ] Profile macOS idle CPU usage
- [ ] Minimise iOS background work and verify battery impact
- [ ] Add notification scheduling reliability monitoring
- [ ] Write tests for offline → online sync and delayed processing

---

## Chapter 10 — Out of Scope (v1)

- Android support
- Automatic activity detection (screen/app monitoring)
- Team/shared workspaces
- Custom LLM prompts by the user
- Integration with other calendars (Outlook, Apple Calendar)
- Time blocking / planning features

### Tasks
- [ ] Explicitly exclude out-of-scope items from v1 backlog
- [ ] Document future roadmap candidates separately

---

## Chapter 11 — Risks & Open Questions

### Risks & Mitigations
- **Notification fatigue** → Allow snooze, quiet hours, easy opt-out
- **LLM miscategorisation** → 5-second confirm window; easy override
- **Google Calendar rate limits** → Batch writes; handle 429s with backoff
- **User forgets to enter after prompt** → Re-prompt once; mark skipped hours clearly in UI
- **App battery drain on iOS** → Use silent push + local notifications; avoid background processing

### Open Questions
- Should categories be configurable from the start, or locked in v1?
- Should the weekly report be delivered only via notification, or also by email?
- What is the data retention policy for raw entries?

### Tasks
- [ ] Decide category configurability strategy for v1
- [ ] Decide weekly report delivery channels (notification-only vs +email)
- [ ] Finalise raw-entry retention policy
- [ ] Convert resolved open questions into implementation tickets

---

## Chapter 12 — Implementation Task Breakdown (Replaces Timeline/Milestones)

> This section replaces timeline-based milestones with execution-focused task groups for a coding agent.

## 12.1 Foundation Tasks
- [ ] Set up monorepo/project structure (macOS app, iOS app, backend/shared modules)
- [ ] Configure CI (build/test/lint)
- [ ] Configure environments (dev/staging/prod)
- [ ] Set up auth provider(s)
- [ ] Set up cloud backend (DB + functions + storage if needed)
- [ ] Set up secrets management
- [ ] Establish logging and error monitoring

## 12.2 Data & Domain Model Tasks
- [ ] Define schemas/models for users, entries, categories, settings
- [ ] Define sync state and retry metadata
- [ ] Define report aggregate schema/cache
- [ ] Add migrations and seed data for default categories

## 12.3 Onboarding & Settings Tasks
- [ ] Sign in flow
- [ ] Google Calendar OAuth connect flow
- [ ] Tracking hours configuration
- [ ] Category customisation
- [ ] Notification permissions
- [ ] Settings screen for prompt schedule / quiet hours / calendar reconnect

## 12.4 Hourly Logging Tasks (Core MVP)
- [ ] Notification scheduler (macOS/iOS)
- [ ] Quick entry UI
- [ ] Re-prompt logic (10 min)
- [ ] Skip-hour handling (“No entry”)
- [ ] 24h edit window
- [ ] Local persistence + sync state

## 12.5 LLM Processing Tasks
- [ ] Backend endpoint/function for processing entries
- [ ] Prompt + response schema
- [ ] Validation and fallback handling
- [ ] Confirm/correct UI (5 sec window)
- [ ] Category override persistence and analytics

## 12.6 Google Calendar Sync Tasks
- [ ] Create/find “HourLog” calendar
- [ ] Category→colour mapping
- [ ] Event create/update logic
- [ ] Idempotency keys / duplicate prevention
- [ ] Retry/backoff and rate-limit handling

## 12.7 Weekly Report Tasks
- [ ] Weekly aggregation function/job
- [ ] Metrics computation (totals, categories, top activities, WoW deltas)
- [ ] AI insight generation
- [ ] Report UI and category drill-down
- [ ] Share/export (PDF/image)
- [ ] Sunday 10 PM notifications

## 12.8 Reliability & Edge Case Tasks
- [ ] Offline queue + sync on reconnect
- [ ] Timezone / DST correctness
- [ ] DND queueing on iOS
- [ ] App restart recovery for scheduler
- [ ] Partial failure handling (LLM succeeds, calendar fails; vice versa)

## 12.9 Performance, Privacy, and QA Tasks
- [ ] End-to-end latency profiling (< 5s)
- [ ] macOS CPU idle profiling (< 1%)
- [ ] Data retention cleanup jobs
- [ ] Privacy policy implementation checks
- [ ] Integration tests (LLM stub + calendar stub)
- [ ] Beta/demo mode with simulated backend responses if needed

---

## Appendix — Coding Agent Notes

### Suggested Build Order (Task-First)
1. Foundation + data model
2. Onboarding + Apple Login
3. Hourly prompt + quick entry UI
4. LLM processing + confirm/correct
5. Google Calendar write path
6. Edit/retry/offline handling
7. Weekly report generation + UI
8. Exports, polish, and reliability hardening

### Acceptance Focus for v1
- User can complete onboarding and connect Google Calendar
- User receives hourly prompts in configured window
- User can submit text and confirm/correct LLM output
- Confirmed entries create/update HourLog calendar events
- Weekly report is generated and viewable on Sunday night
- Key latency, reliability, and privacy constraints are met