# 🔍 Transaction Intelligence & Root Cause Analysis
### *Diagnosing a Silent Revenue Leak in a Fintech Platform*

---
![Image](https://github.com/user-attachments/assets/b6e21516-23c8-4a1f-be56-16ce35febc4d)
## EXECUTIVE SUMMARY

In November 2025, a digital payment platform experienced a sudden and unexplained drop in transaction volume - a 26% decline that wiped out over ₦970,000 in monthly revenue, seemingly overnight.

No pricing changes. No marketing shifts. No obvious red flags.

To find the answer, I analyzed transaction records, customer segmentation data, support ticket logs, app deployment timelines - and built an interactive Power BI dashboard to surface the patterns hidden in the noise.

The root cause? **A single app release.**

On October 31st, a new Android version was deployed to 65% of the customer base without staged rollout or real-time monitoring. Within days, failed transactions spiked, support tickets flooded in, and nearly half of Android transactions vanished - all while the business appeared healthy from the outside.

**Key strategic actions to prevent recurrence:**
- Implement a post-release transaction monitoring system with real-time alerts
- Adopt phased (staged) deployment for all major app releases
- Establish Android-specific regression testing as a mandatory pre-release gate

---

## THE BUSINESS PROBLEM

> *"For a payment-driven business, a drop in transactions is never just a number — it's a warning signal that something in the system, product, or customer experience may be going wrong."*

**Payflow** is a fast-growing digital payment platform enabling users to send money across state borders, pay bills, and receive payments via mobile and web applications.

Like most fintech platforms, Payflow's business model is volume-driven:

**More transactions = More revenue.**

In late October 2025, everything looked fine - transaction volumes were stable, user growth was steady, no visible operational issues. Then November arrived, and the numbers told a different story.

The business needed answers to three critical questions:

1. **When** did the transaction decline begin, and how bad was it?
2. **Which customer segment** drove the decline?
3. **What was the root cause?**

---

## METHODOLOGY

**Data Source:** Synthetic fintech transaction dataset simulating real-world payment platform operations (Jan 2025 – Dec 2025)

**Dataset Tables:**
| Table | Key Fields |
|---|---|
| Transactions | Transaction ID, Customer ID, Date, Amount, Status, Device Type |
| Customers | Customer ID, Device Type, Segment |
| Support Tickets | Ticket ID, Customer ID, Date, Category |
| App Deployments | Deployment Date, Version, Platform, Rollback Date, Release Notes |

**Tools Used:** SQL (BigQuery), Power BI · DAX

**Analytical Approach:**
- Monthly transaction trend analysis
- Device-type segmentation (Android vs iOS vs Web)
- Failed transaction rate tracking
- Support ticket volume analysis
- App deployment timeline correlation

---

## DATA VISUALIZATION & INSIGHTS

### 📉 INSIGHT 1 — When Did the Decline Begin and How Significant Was It?

Plotting monthly transaction data made the problem immediately visible.
![Image](https://github.com/user-attachments/assets/af500d0f-0461-4ce9-ba44-5674a93b9a2e)

> The decline cost Payflow **over ₦970,000 in lost monthly revenue.**

At this point, the question shifted from **"Is there a problem?"** to **"Where did it come from?"**

---

### 📱 INSIGHT 2 — Which Customer Segment Drove the Decline?

Breaking down the customer base by device type revealed a critical concentration of risk:
<img width="572" height="466" alt="Image" src="https://github.com/user-attachments/assets/81f8cf41-5507-4be9-bc30-6014e94ee8d7" />

- **Android users → 65% of total customers**
- iOS + Web users → 35% of total customers

When transaction volume was analyzed by device type month-over-month, the pattern was impossible to ignore:

![Image](https://github.com/user-attachments/assets/32aca545-c013-4878-bcb8-24687067b2ca)

**Android transactions** in November nearly **halved** that of October 2025.

The overall platform decline was not a broad customer behavior shift - it was an Android-specific crisis, driven by the platform's largest segment.

---

### 🔎 INSIGHT 3 — What Was the Root Cause?

Three data signals aligned to tell the same story:

**Signal 1 — App Deployment Timeline**
On **October 31st**, Android version 3.6 was deployed — introducing a new payment gateway built for Android 12+ devices. This release went to 100% of Android users simultaneously.

**Signal 2 — Failed Transaction Spike**
![Image](https://github.com/user-attachments/assets/36c86e5b-fdec-4916-b170-94175a05d6be)

Despite having ~47% fewer total transactions in November, failed transactions hit their **monthly peak**: **5,098 failed transactions** — more than any previous month.

Users weren't transacting less because they wanted to. They were transacting less because transactions were *failing.*

**Signal 3 — Support Ticket Surge**

![Image](https://github.com/user-attachments/assets/51212bf8-b596-4c52-bc93-4134082d82c7)

Android support tickets spiked sharply in November:

| Month | Android Support Tickets |
|---|---|
| October 2025 | 2,363 |
| November 2025 | **3,340** |

**50% of Android-related complaints** fell under two categories: *failed transactions* and *app functionality issues.*
![Image](https://github.com/user-attachments/assets/2036d32a-c98a-4f5b-a0e0-c85129494592)

**The Verdict:**

> The October 31st Android app release was the root cause of the November transaction decline. Users were not transacting less due to reduced demand — a product release introduced a payment failure issue that silently blocked successful transactions for a large portion of the Android user base.

---

## RECOMMENDATIONS

**1. Implement a Post-Release Transaction Monitoring System**
The issue wasn't the release — it was the delay in detecting its impact. A real-time monitoring system that tracks failed transaction rates, support ticket velocity, and device-level transaction volume immediately after any deployment would have caught this within hours, not weeks.

**2. Adopt Staged / Phased Rollouts**
Releasing version 3.6 to 100% of Android users simultaneously exposed 65% of the customer base to risk at once. A phased approach — 5% → monitor → 25% → 50% → 100% — would have contained the blast radius and protected revenue while the issue was diagnosed.

**3. Establish Android-Specific Pre-Release Testing**
Given that Android represents nearly two-thirds of Payflow's customer base, Android regression testing across multiple OS versions must be a mandatory gate before any release. Issues in this segment carry disproportionate revenue risk.

**4. Build a Customer Risk & Impact Scorecard**
Create a deployment impact scoring model that estimates potential revenue exposure based on the affected segment size before any release is approved. This makes invisible risk visible to decision-makers.

---

## NEXT STEPS

- **Real-time transaction monitoring dashboard** — stream live transaction success/failure rates by device type, with threshold-based alerting for anomalies post-deployment
- **Expand root cause framework** — extend the analysis to include geographic transaction patterns, time-of-day failure clustering, and customer tenure effects
- **Customer impact scoring model** — build a pre-deployment risk model that quantifies potential revenue exposure based on segment size, historical failure rates, and release scope

---

## CONCLUSION

What looked like a mysterious revenue decline turned out to be a traceable, preventable product failure.

By combining transaction data, customer segmentation, support ticket analysis, and app deployment history, it became possible to pinpoint not just *that* something went wrong — but *exactly when*, *for whom*, and *why*.

The most dangerous business problems are the ones that don't announce themselves. This project is a demonstration that with the right data infrastructure and analytical approach, even silent failures leave a trail - and that trail can be followed all the way back to the source.

---

## PROJECT FILES

| File | Description |
|---|---|
| `transaction_analysis.pbix` | Power BI dashboard file |
| `data/transactions.csv` | Transaction records (Jan–Dec 2025) |
| `data/customers.csv` | Customer segmentation data |
| `data/support_tickets.csv` | Support ticket records |
| `data/app_deployments.csv` | App deployment & rollback timeline |

---

*Tools: SQL (BigQuery) · Power BI · DAX*
*Domain: Fintech · Transaction Analytics · Root Cause Analysis*
*Period Analyzed: January 2025 – December 2025*
