# PennyTrack AI — 30-Day Launch Campaign

> **Status:** Pre-launch · **Market:** India (INR) · **Model:** Free, no paid tier
> **Confirmed product facts:** income/expense tracking, budgets, savings goals, receipt capture with OCR/parsing, AI-assisted category suggestions, local-first storage, no bank connection, no cloud sync.
> **Last updated:** 1 November 2026
> **Owner:** Founder, PennyTrack AI

---

## Table of contents

1. [Launch gate and fact-check](#1-launch-gate-and-fact-check)
2. [Positioning and messaging](#2-positioning-and-messaging)
3. [Platform playbooks and ready-to-publish posts](#3-platform-playbooks-and-ready-to-publish-posts)
   - [Reddit — r/SideProject](#31-reddit--rsideproject)
   - [Hacker News — Show HN](#32-hacker-news--show-hn)
   - [Product Hunt](#33-product-hunt)
   - [Indie Hackers](#34-indie-hackers)
   - [Uneed](#35-uneed)
4. [30-day launch calendar](#4-30-day-launch-calendar)
5. [Tracking plan](#5-tracking-plan)
6. [Marketing checklist](#6-marketing-checklist)
7. [User acquisition strategy](#7-user-acquisition-strategy)
8. [Final note](#8-final-note)

---

## 1. Launch gate and fact-check

PennyTrack AI is **not public yet**, has **no launch assets**, **no analytics**, and the campaign is scheduled to **start this week**. That combination means **this week is a launch-readiness sprint, not a posting sprint.**

Do not publish "download now" posts until `[LIVE LINK]` actually works. A dead link on Product Hunt or Hacker News is very hard to recover from.

### Go/no-go gate — do not publish until all six are true

- [ ] Public landing page or store listing is live
- [ ] Download/early-access link works on a real phone
- [ ] Five real screenshots + one 45–60s demo exist
- [ ] Privacy policy + support email are live
- [ ] Analytics events + UTM links are firing
- [ ] You can answer "where does receipt OCR run?" honestly

### Fact-check before posting

No testimonials, ratings, user counts, awards, or press have been invented. Verify these before publishing:

1. **Platform:** Android only, iOS too, or web? The drafts assume Android-first. Swap the wording if not.
2. **OCR processing:** on-device or cloud API? If cloud, never say "nothing leaves your phone." Say: *"Saved transactions stay on your device; receipt images are processed by [provider]."*
3. **AI categorization:** model-based or rules-based? "AI-assisted suggestions" is safe if it genuinely suggests categories.
4. **Offline:** does core tracking work with no internet? Say "local-first," not "100% offline," unless verified.
5. **Analytics:** if you add PostHog/Firebase, disclose it and add an opt-out.
6. **Encryption:** don't say "encrypted" or "bank-level security" unless it is implemented.
7. **Pricing:** say "free right now," not "free forever," unless you have committed to that.
8. **Absences:** no bank sync, no cloud sync, no multi-device sync, no paid tier — confirm before stating them as design choices.

---

## 2. Positioning and messaging

### Primary one-liner

> PennyTrack AI is a local-first expense tracker for India: track income and expenses in INR, set budgets and savings goals, and scan receipts with AI — without connecting your bank.

### Alternatives

- "Track every rupee without handing over your bank data."
- "AI receipt scanning and budgeting that stays on your phone."
- "A finance app for people who don't want another company holding their transactions."

### Audience

Students, working professionals, freelancers, and young entrepreneurs in India.

### Confirmed proof points only

- Income/expense tracking in INR
- Monthly budgets
- Savings goals
- Receipt capture with OCR/parsing
- AI-assisted category suggestions
- Local-first: saved data stays on device; no bank connection; no cloud sync
- Free right now

### Objection handling

| Objection | Response |
|---|---|
| "Why not use [popular app]?" | "If you want bank sync and multi-device, they're a better fit. If you want local-first tracking and receipt scanning, try PennyTrack." |
| "Is my data safe?" | "No bank credentials. Saved transactions stay on your device. [Disclose OCR/analytics honestly.]" |
| "Does it sync?" | "Not yet. Local-only is the current design." |
| "Is the AI accurate?" | "It suggests a category; you can correct it. Indian merchant names are the hard part — that's what I'm testing." |
| "Is it free?" | "Free right now. No paid tier." |

### Never say

"Revolutionary," "game-changer," "bank-level security," "thousands of users," "free forever," "works 100% offline," "on-device AI" (unless true).

---

## 3. Platform playbooks and ready-to-publish posts

> Replace every `[BRACKET]` before publishing. If the live link, platform, and OCR details change, update the copy first.

### 3.1 Reddit — r/SideProject

#### Account and submission

1. Go to `reddit.com` → **Sign Up** → continue with Google/Apple/email → verify email → choose a username.
2. Join `r/SideProject`. Read the current rules and required flair — some subreddits require account age or karma.
3. Build 20–30 karma first by leaving genuine comments on other posts for 3–5 days. Brand-new accounts are often auto-filtered.
4. To post: **Create Post** → choose `r/SideProject` → add title, body, and native images → select the correct flair → post.
5. If the post is removed, message the mods politely; don't repost immediately.

#### Headline

> I built a local-first expense tracker for India that reads receipts — looking for honest feedback

#### Post copy

```text
Hey r/SideProject,

I've been building PennyTrack AI, a personal finance app for people in India who want to track their money without handing their bank data to another company.

What it does today:
- Track income and expenses in INR
- Set monthly budgets and savings goals
- Scan a receipt and let the app pull out the details
- Get an AI-suggested category when you add a transaction
- Keep your saved financial data on your phone — no bank connection, no cloud sync

What it doesn't do yet:
- No bank sync
- No multi-device sync
- No paid tier — it's free right now

I'm launching it this week. I'm looking for the unglamorous feedback: Where does onboarding break? Is the category suggestion actually useful? Would you trust a finance app that doesn't connect to your bank?

Try it: [LIVE LINK]
Short demo: [DEMO LINK]

If you try it, tell me one thing that confused you. That's more useful than a polite "looks cool."
```

*If the post goes out after launch, change "I'm launching it this week" to "I just launched it."*

#### Visuals

- 3–5 native images or a 30–45s GIF.
- Image 1: dashboard with INR totals and budget progress.
- Image 2: add-transaction screen with the AI category suggestion visible.
- Image 3: receipt scan → parsed result.
- Image 4: savings goal progress.
- Use real app screens and realistic sample data. No stock photos.

#### CTA

> Try it and tell me one thing that confused you.

#### Keywords/flair

- Flair: "I made this" / "Side Project" / "Finance" / "AI"
- Natural keywords: expense tracker India, local-first finance app, receipt scanner, INR budgeting, privacy, AI categorization.

#### Best time and strategy

- Tuesday–Thursday, **6:30–9:30 PM IST** (8–11 AM ET).
- Post as text with native images; keep the link in the body, not the title.
- Don't crosspost to five subreddits at once. One subreddit, one honest post.
- Reply to every comment for the first 4 hours.

#### Comment playbook

- Ask "What phone/Android version are you on?" for bugs.
- Don't argue with "this already exists." Acknowledge, state the difference, ask what they'd need.
- Move detailed bug reports to email/DM.
- Thank every honest critique, even the blunt ones.

#### Conversion

- UTM: `?utm_source=reddit&utm_medium=community&utm_campaign=launch_nov2026&utm_content=sideproject`
- Landing page headline should match the Reddit headline.
- After 24 hours, add a comment with a demo GIF if engagement is good.

---

### 3.2 Hacker News — Show HN

#### Account and submission

1. Go to `news.ycombinator.com` → **login** → **create account** → choose username/password. Email is optional.
2. Read the Show HN guidelines. The product must be something you made and something people can try.
3. Build a little history by commenting genuinely for a few days. New accounts can post, but history helps.
4. To submit: **submit** → title must start with `Show HN:` → add the URL → add text if needed.

#### Headline

> Show HN: PennyTrack AI – Local-first expense tracking for India

*64 characters — fits HN's title limit.*

#### Post copy

```text
Hi HN,

I built PennyTrack AI, a personal finance app for India. The core constraint: your transaction data stays on your device. No bank connection, no cloud account.

What works today:
- Income and expense tracking in INR
- Budgets and savings goals
- Receipt capture with OCR/parsing
- AI-assisted category suggestions

Tech: Flutter + SQLite (sqflite). [Add your AI approach here if you're comfortable sharing it.] The app is [Android/iOS/web].

Why local-first: I didn't want another finance app that asks for bank credentials or uploads every transaction. The trade-off is no automatic bank sync and no multi-device sync yet.

What I'm unsure about:
- Whether people will trust a finance app without bank sync
- How well category suggestions handle Indian merchants
- How much onboarding is too much

Link: [LIVE LINK]
60-second demo: [DEMO LINK]

I'd appreciate technical and product feedback. If you try it, tell me where it fails.
```

#### Visuals

- HN is text-only. Link to a 60s demo and screenshots hosted on your landing page, Imgur, or GitHub.
- Don't upload images in the post.

#### CTA

> Tell me where it fails.

#### Keywords

- No formal tags. Use natural keywords: local-first, SQLite, Flutter, expense tracker, receipt OCR, India, privacy.

#### Best time and strategy

- Tuesday–Thursday, **8–10 AM ET** (6:30–8:30 PM IST).
- Stay online for 6 hours.
- Don't post Friday afternoon or weekends.
- Don't ask for upvotes. HN will punish it.

#### Comment playbook

- Answer technical questions with specifics.
- Admit limitations plainly: "No, it doesn't sync yet."
- Don't argue with skeptics. Ask what would change their mind.
- If someone reports a bug: ask for device/OS/version, reproduce, follow up.
- No emojis, no marketing language, no competitor bashing.

#### Conversion

- Link directly to the landing page with the demo above the fold.
- If Android-only, say so in the first line.
- UTM: `?utm_source=hackernews&utm_medium=community&utm_campaign=launch_nov2026&utm_content=showhn`
- Make the first screen useful without a signup.

---

### 3.3 Product Hunt

#### Account and submission

1. Go to `producthunt.com` → **Sign up** with Google/X/email.
2. Complete your profile: photo, bio, X/LinkedIn links.
3. Look for **Submit** / **Launch a product** in the navigation. UI changes; search for "submit" if needed.
4. Add product name, tagline, URL, description, gallery, topics, and makers.
5. Create a **Coming Soon** page first if the option is available, to collect followers.
6. Schedule the launch. Self-hunting is allowed. Don't use upvote pods or ask for upvotes.

#### Headline/tagline

> Track every rupee. Keep your data on your phone.

*52 characters — fits PH's tagline limit.*

#### Description

```text
PennyTrack AI is a local-first expense tracker built for India.

Record income and expenses in INR, set monthly budgets and savings goals, and scan receipts instead of typing them. AI suggests a category as you add a transaction, so logging takes seconds.

Your saved financial data stays on your device. No bank connection. No cloud sync.

Free to use right now.
```

#### Topics/tags

Personal Finance · Productivity · Artificial Intelligence · Privacy · Android · Budgeting · India

#### Visuals

- Gallery: 6 images, first one is the hero.
  1. Dashboard with INR balance, monthly spend, budget progress.
  2. Add transaction with AI category suggestion visible.
  3. Receipt scan → parsed result.
  4. Budgets screen.
  5. Savings goals screen.
  6. Privacy explainer: "Your data stays on your device."
- Demo: 45–60s, captions, real app. Show receipt scan and AI suggestion in the first 15 seconds.
- Thumbnail: logo on a clean brand background.
- Check PH's current image dimensions before uploading; they change.

#### CTA

> Try it free — and tell me what's missing.

#### Best time and strategy

- Tuesday–Thursday, **12:01 AM PT** (1:31 PM IST in November).
- Be online 12+ hours. Reply to every comment.
- Notify your waitlist that you're live — but don't ask for upvotes.
- Don't launch on a Friday or a major holiday.

#### Maker's first comment

```text
Hi PH! I built PennyTrack AI because I wanted a finance app that didn't need bank access or upload my transactions. It's free right now.

I'd love feedback on two things: the onboarding flow and the AI category suggestions. What would make you trust a local-first finance app?

[LIVE LINK]
```

#### Comment playbook

- Reply within 30 minutes.
- Thank, answer, ask one follow-up question.
- Log feature requests in a spreadsheet; don't promise dates.
- Never argue publicly. Move detailed issues to email.

#### Conversion

- UTM: `?utm_source=producthunt&utm_medium=launch&utm_campaign=launch_nov2026`
- Landing page mirrors the tagline and hero image.
- Track installs per hour on launch day.
- Follow up with commenters after 48 hours.

---

### 3.4 Indie Hackers

#### Account and submission

1. Go to `indiehackers.com` → **Sign up** → complete your profile.
2. Add your product under **Products**.
3. Post in the **Show IH** group. Read the current posting guidelines first.

#### Headline

> Launching PennyTrack AI: a local-first expense tracker for India (Day 0)

#### Post copy

```text
Hey IH,

I'm launching PennyTrack AI this month. It's a personal finance app for India that keeps your transaction data on your device.

The problem: most finance apps want bank access or a cloud account. I wanted something simpler for students, freelancers, and young professionals who just want to see where their INR goes.

What's live:
- Income/expense tracking
- Budgets
- Savings goals
- Receipt scanning with OCR
- AI category suggestions
- Local-first storage

What's not live:
- Bank sync
- Multi-device sync
- Paid plans (free right now)

My goal for the first 30 days: 1,000 users and 100 honest feedback conversations. I'll share the numbers here, including the ones that don't look good.

Distribution plan:
- Reddit r/SideProject
- Hacker News Show HN
- Product Hunt
- Uneed
- Build in public and creator outreach

Ask: if you've launched a consumer finance app, what worked? And if you're in India, would you use a finance app that doesn't connect to your bank?

[LIVE LINK]
```

#### Visuals

- 3 screenshots + 30s GIF + logo.
- IH is text-first; images support the story, not replace it.

#### CTA

> Try it and tell me what's missing.

#### Tags

Show IH · Bootstrapping · Mobile · Fintech · India

#### Best time and strategy

- Tuesday–Thursday, **8–10 AM ET** (6:30–8:30 PM IST).
- Post as "Show IH," not a veiled ad.
- Update weekly with real numbers — including bad weeks.

#### Comment playbook

- Be candid about what's not working.
- Ask for specific advice, not generic encouragement.
- If someone offers an intro, follow up within 24 hours.
- Don't pitch in every reply.

#### Conversion

- UTM: `?utm_source=indiehackers&utm_medium=community&utm_campaign=launch_nov2026`
- Link to the landing page, not a raw APK.
- Offer a "founding feedback" group for early users — optional, no fake perks.

---

### 3.5 Uneed

#### Account and submission

1. Go to `uneed.best` → **Sign up**.
2. Find **Submit a product**.
3. Fill in name, tagline, URL, description, logo, screenshots, topics, pricing, and platform.
4. Choose the free or paid queue — check current options and timing, as they change.
5. Schedule the listing 2–3 days ahead.

#### Name

> PennyTrack AI

#### Tagline

> AI expense tracking that stays on your device.

#### Short description

> Track income and expenses in INR, set budgets and savings goals, and scan receipts with AI — local-first, no bank connection.

#### Long description

```text
PennyTrack AI is a personal finance app built for India. It helps you track income and expenses in INR, set monthly budgets and savings goals, and scan receipts instead of typing them. AI suggests categories as you add transactions, so logging takes seconds.

Your saved financial data stays on your device. There's no bank connection and no cloud sync. The app is designed local-first.

PennyTrack AI is free to use right now. It's built for students, working professionals, freelancers, and young entrepreneurs who want clarity without handing over bank credentials.
```

#### Visuals

- Logo 512×512
- 3 screenshots: dashboard, receipt scan, budgets
- OG image 1200×630
- Optional 30s GIF

#### CTA

> Try PennyTrack AI free — feedback welcome.

#### Tags

AI · Personal Finance · Productivity · Privacy · Android · India · Budgeting

#### Best time and strategy

- Submit 2–3 days ahead; schedule Tuesday–Thursday.
- Complete 100% of the listing. Incomplete listings get skipped.
- Share the listing with your audience, but don't ask for upvotes.

#### Comment playbook

- Thank people, answer questions, ask for feedback.
- Don't spam the same link across every Uneed page.

#### Conversion

- UTM: `?utm_source=uneed&utm_medium=directory&utm_campaign=launch_nov2026`
- Track clicks and installs separately.

---

## 4. 30-day launch calendar

**Day 1 = the day you start. If that's Monday 2 Nov 2026, Day 30 = Tuesday 1 Dec 2026.** If store review slips, shift the whole calendar; don't post dead links.

### Week 1 — Launch readiness (Days 1–7)

| Day | Focus | Actions | KPI |
|---|---|---|---|
| 1 | Positioning | Write one-liner, ICP, 3 proof points, 5 objection responses. Draft privacy policy + support email. | Copy approved |
| 2 | Assets | 5 screenshots, 45–60s demo, logo, OG image, 3 GIFs. Use real app screens. | Asset folder complete |
| 3 | Analytics | Install PostHog or Firebase; define 8 events; create UTM links; build a simple dashboard. | Events firing |
| 4 | Live link | Publish landing page; submit store build; test download on a real phone; fix blockers. | `[LIVE LINK]` works |
| 5 | Beta | Invite 20–50 testers from your network/college/WhatsApp; onboard manually; do 10 feedback calls. | 20 beta users, 10 calls |
| 6 | Soft launch | Waitlist email; build-in-public post; fix top 3 bugs. | 50 waitlist, 30 installs |
| 7 | Go/no-go | Test every link; load post drafts; schedule; brief support. | Checklist 100% |

### Week 2 — Community launches (Days 8–14)

| Day | Focus | Actions | KPI |
|---|---|---|---|
| 8 | Warm-up | Leave 10 genuine comments in r/SideProject and IH. No links. | 10 comments |
| 9 | Reddit launch | Post r/SideProject at 6:30 PM IST; reply for 4 hours. | 100 visits, 30 comments, 10 installs |
| 10 | Indie Hackers | Post "Show IH" at 6:30 PM IST. | 50 visits, 5 signups |
| 11 | Uneed | Submit/publish listing. | 30 visits |
| 12 | Feedback sprint | Ship 3 fixes from comments; reply to every unanswered comment. | 3 fixes shipped |
| 13 | Content | One Reel/Short + one LinkedIn post: "Why I built a local-first finance app." | 1,000 views |
| 14 | Review | Identify the best channel; double down next week. | Best channel chosen |

### Week 3 — Big launches (Days 15–21)

| Day | Focus | Actions | KPI |
|---|---|---|---|
| 15 | PH prep | Final gallery, maker comment, schedule. Test the link. | PH page ready |
| 16 | Product Hunt | Launch 12:01 AM PT / 1:31 PM IST. Be online 12 hours. | 150 visits, 40 installs |
| 17 | PH follow-up | Reply to all comments; thank makers; log feedback. | 100% replied |
| 18 | Hacker News | Show HN at 6:30 PM IST. Be online 6 hours. | 200 visits, 20 installs |
| 19 | Launch retro | Publish "what I learned" on IH; fix bugs. | 1 retro post |
| 20 | Creator outreach | 20 personalized emails to finance/student/freelancer creators. | 5 replies |
| 21 | Review | Check D7 retention and activation; plan week 4. | D7 baseline |

### Week 4 — Scale what works (Days 22–30)

| Day | Focus | Actions | KPI |
|---|---|---|---|
| 22 | Double down | Put 80% of effort into the best channel. | 50 installs |
| 23 | SEO #1 | Publish "Best expense tracker apps for India that don't connect to your bank" — honest comparison. | Published + indexed |
| 24 | SEO #2 | Publish "How freelancers in India can budget in INR." | Published |
| 25 | Community AMA | Host a feedback thread in IH or r/SideProject. | 20 comments |
| 26 | Partnerships | Contact 10 student clubs/freelancer groups; offer a budgeting workshop. | 10 conversations |
| 27 | Transparency post | Share real numbers: installs, activation, retention, what failed. | Published |
| 28 | Retention sprint | Fix the biggest onboarding drop-off; ship it. | 1 fix shipped |
| 29 | Month-2 roadmap | Pick top 3 features from feedback; publish. | Roadmap live |
| 30 | Review | Calculate conversion by channel; set 90-day goal. | 1,000 installs target; 40% activation; 25% D7 |

---

## 5. Tracking plan

No analytics are installed today. Pick **one** product-analytics tool — PostHog (funnels + retention, good free tier) or Firebase (easy Flutter setup). Add Plausible/GA4 for the website. Don't install three tools.

### App events (no financial data in properties)

| Event | Properties | Why |
|---|---|---|
| `app_open` | platform, app_version | Baseline |
| `onboarding_started` / `onboarding_completed` | step_count | Find drop-off |
| `transaction_created` | income/expense, category, ai_suggested, ai_accepted, amount_bucket | Core activation |
| `receipt_scan_started` / `completed` / `failed` | source, error_type | OCR quality |
| `budget_created` | category | Second activation step |
| `savings_goal_created` | category | Feature adoption |
| `screen_viewed` | screen_name | Navigation friction |
| `feedback_opened` | source | Feedback volume |

**Do not collect:** exact amounts, notes, merchant names, receipt images, bank details, names, phone numbers.

### Website events

`page_view`, `cta_click`, `waitlist_submit`, `store_click`, `faq_open`.

### UTM matrix

| Channel | `utm_source` | `utm_medium` | `utm_campaign` | `utm_content` |
|---|---|---|---|---|
| Reddit | `reddit` | `community` | `launch_nov2026` | `sideproject` |
| Hacker News | `hackernews` | `community` | `launch_nov2026` | `showhn` |
| Product Hunt | `producthunt` | `launch` | `launch_nov2026` | `ph` |
| Indie Hackers | `indiehackers` | `community` | `launch_nov2026` | `showih` |
| Uneed | `uneed` | `directory` | `launch_nov2026` | `listing` |

### Weekly scorecard

| Metric | Target |
|---|---|
| Site visits | 5,000 |
| Installs/signups | 1,000 |
| Activation (first transaction + first budget) | 40% |
| D1 retention | 35% |
| D7 retention | 25% |
| D30 retention | 15% |
| Feedback conversations | 100 |
| Crash-free sessions | 99%+ |

*These are planning targets, not guarantees.*

### Attribution

- UTM links for web
- Optional "How did you hear about us?" in onboarding
- Play Install Referrer if you want Android channel-level attribution

---

## 6. Marketing checklist

### Positioning

- [ ] One-liner, ICP, 3 proof points, 5 objections
- [ ] "What not to say" list agreed

### Product/store

- [ ] Public link works on a real phone
- [ ] Store listing: title, short description, screenshots, privacy policy
- [ ] Onboarding under 60 seconds; first transaction in under 3 taps
- [ ] Crash-free test on a low-end Android phone

### Assets

- [ ] 5 annotated screenshots
- [ ] 45–60s demo with captions
- [ ] Logo 1024×1024, PH thumbnail, OG image 1200×630
- [ ] 3 short GIFs for Reddit/IH
- [ ] Real sample data in INR; no fake testimonials

### Analytics

- [ ] Events firing
- [ ] UTM links created
- [ ] Dashboard shared with yourself (weekly review)
- [ ] Privacy disclosure + opt-out

### Accounts

- [ ] Reddit account with some karma; r/SideProject rules read
- [ ] HN account with a little history
- [ ] Product Hunt profile + Coming Soon page
- [ ] Indie Hackers product page
- [ ] Uneed listing

### Launch day

- [ ] Post copy proofread; placeholders replaced
- [ ] First comment ready
- [ ] Support inbox monitored
- [ ] Bug-fix window blocked
- [ ] No upvote begging, no fake accounts, no fake reviews

### Post-launch

- [ ] Reply to every comment within 24 hours
- [ ] Log every feature request
- [ ] Publish a real-numbers retro
- [ ] Double down on the best channel

---

## 7. User acquisition strategy

### Channel roles

| Channel | Role | Effort | Primary KPI |
|---|---|---|---|
| Product Hunt | Spike + credibility | High | Installs per hour |
| Hacker News | Technical trust + feedback | High | Comments, installs |
| Reddit | Honest feedback + early adopters | Medium | Comments, activation |
| Indie Hackers | Long-term relationships | Medium | Signups, advice |
| Uneed | Directory SEO/backlink | Low | Clicks |
| Creators | Reach + trust | High | Installs per creator |
| SEO/content | Compounding traffic | High | Organic visits |
| Communities | Retention/word of mouth | Medium | Referrals |

### 1,000-user math (illustrative targets — not promises)

| Source | Target installs |
|---|---|
| Product Hunt | 150 |
| Hacker News | 150 |
| Reddit r/SideProject | 100 |
| Indie Hackers | 30 |
| Uneed | 20 |
| Creators/communities | 250 |
| SEO/content | 150 |
| Waitlist/referrals | 150 |
| **Total** | **1,000** |

If a channel underperforms, shift effort. Don't fake numbers to hit the target.

### Funnel

1. **Awareness:** launch posts, creators, SEO, communities.
2. **Visit:** landing page with demo, proof points, privacy, FAQ.
3. **Install:** one clear CTA; Android link; no signup wall.
4. **Activation:** first transaction + first budget within 5 minutes.
5. **Retention:** D1/D7 check-ins; fix onboarding friction.
6. **Referral:** "Share with one friend who budgets" — no fake incentives.

### India-specific tactics

- College finance/business clubs: offer a free 30-minute "Budgeting 101" workshop.
- Freelancer communities: angle = irregular income, INR budgets, receipt scanning.
- Finance creators/CA influencers: personalized outreach; free access; no payment for fake reviews.
- LinkedIn: build-in-public posts with real screenshots and numbers.
- Instagram Reels/YouTube Shorts: 30–45s screen recordings; captions; English or Hinglish.
- WhatsApp groups: only with permission; share genuinely helpful budgeting tips, not links.
- Local language: don't claim Hindi UI support unless it exists.

### Creator outreach template

```text
Hi [Name],

I'm building PennyTrack AI, a local-first expense tracker for India. It scans receipts and suggests categories without connecting to a bank.

I'm not asking for a paid review. I'd love to give you free access and hear whether it's useful for your audience. If it isn't, no hard feelings.

Would you be open to trying it for 10 minutes?

[LIVE LINK]
```

### Content ideas

1. "Why I built a finance app that doesn't connect to your bank"
2. "How to budget in INR as a freelancer"
3. "Receipt scanning: what OCR gets right and wrong in India"
4. "The real cost of 'free' finance apps"
5. "A 50/30/20 budget for Indian salaries"
6. "What I learned from 100 feedback conversations"
7. "Local-first apps: what they are and why they matter"
8. "How students can track expenses without a bank link"
9. "Building PennyTrack AI in public: week 1"
10. "The onboarding mistake I fixed after 20 user calls"

### What not to do

- No fake accounts, fake upvotes, upvote pods, or purchased reviews.
- No mass DMs or link-dropping in communities that ban self-promotion.
- No "we're trending" claims unless true.
- No fake scarcity ("only 100 spots") unless real.
- No paying for installs before activation and retention are measured.

---

## 8. Final note

The campaign is designed around **honesty as the growth strategy**: local-first, no bank connection, free right now, and a founder asking for real feedback. That is a stronger story than another "AI finance app" with invented traction.

**Next step:** replace every `[BRACKET]` with the real link, platform, and OCR details. Then run the Day 1–7 readiness sprint before publishing any launch post.

---

## Appendix A — Placeholder checklist

| Placeholder | Replace with |
|---|---|
| `[LIVE LINK]` | Public Play Store / App Store / web link |
| `[DEMO LINK]` | 45–60s demo video or GIF |
| `[Android/iOS/web]` | Actual launch platform |
| `[Add your AI approach here]` | Model/API/on-device approach, only if comfortable |
| `[provider]` | OCR provider, if receipt images leave the device |
| `[Name]` | Creator's real name |

---

## Appendix B — Pre-publish fact-check (one page)

- [ ] The link works on a phone that is not yours.
- [ ] The app is available in the country you're targeting.
- [ ] The store listing says the same price as the post.
- [ ] OCR processing location is disclosed accurately.
- [ ] "Local-first" is true for saved transactions.
- [ ] "No bank connection" is true.
- [ ] "No cloud sync" is true.
- [ ] "Free right now" is true.
- [ ] No invented users, reviews, ratings, awards, or press.
- [ ] No fake urgency or scarcity.
- [ ] A support email is monitored.
- [ ] A privacy policy is linked.
