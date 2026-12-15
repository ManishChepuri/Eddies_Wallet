# Eddie's Wallet - Product Requirements Document

## Purpose and status

Eddie's Wallet is a toy project for learning better ways to code with AI, maximizing speed without compromising code quality.
Its proposed product is a fictional-money family wallet that helps a child learn about saving, borrowing and other money concepts through a parent-guided experience.
It is a learning simulation, not a bank, payment service or record of real money owed.

This document captures the confirmed shared understanding for a future local simulator MVP.
It is a product specification, not evidence that an app or backend exists, and does not authorize backend implementation, polished frontend design, deployment or production launch as part of this documentation task.
Earlier research and wireframes are context, not requirements where they conflict with the later confirmed interview.

## Outcomes and users

- **Child:** Understand the difference between available fictional money, money set aside for a goal and money owed on a loan.
- **Parent:** Guide a conversation and manage fictional wallet changes, chores and loans for their associated children.
- **Project:** Explore a coherent parent-and-child learning journey while practicing AI-assisted development with attention to code quality.

The selected learning demonstration is the connected wallet, goal and loan story in the acceptance criteria below.
No quantitative success targets or formal learning assessment have been agreed.

## MVP environment and boundaries

- Use Swift and SwiftUI on the laptop's latest available iPhone and iPad simulators.
  The planned test setup pairs a parent on the iPhone simulator with a child on the iPad simulator, but this is not a restriction on which role may use which device.
- Use local Supabase on the laptop and synthetic, resettable data, with no real child details.
- Support one parent account and multiple associated child accounts, with separate sign-ins and role-scoped access.
- The parent signs in with email and creates child accounts; children sign in with username and password.
- A child can reset their password through the parent, but the recovery mechanism and other recovery paths are not specified.
- Previously visited content should remain viewable from an in-session local cache when offline; show a friendly offline screen for content not yet visited.
  Submitting changes while offline is deferred and is not implied by offline viewing.
- Physical devices, remote access, cloud hosting and production distribution are outside this local MVP.
  No minimum iOS or iPadOS version has been selected.

## Agreed product requirements

### Identity and permissions

The parent can manage associated children's accounts and fictional wallets.
Each child can access only their own wallet and goals, while the parent can view associated children's goal progress.
Separate signed-in roles, rather than free mode switching, define access.

Only the parent can make external additions to or deductions from a child's fictional wallet.
A child cannot externally deposit or withdraw, send or spend money.
The child can move their own fictional money between their available wallet and their own savings goals; this is an internal allocation, not an external transaction or a permission to spend or send.
Role and family boundaries must be enforced by the system, not only by hiding controls.

### Wallet and activity

The parent can add fictional funds to and withdraw funds from a child's available wallet.
The available balance cannot fall below zero.
Reject an excessive parent withdrawal without changing the balance and explain that the family can consider a parent-assigned loan.
A parent can still withdraw available funds when a child has outstanding loan debt.
Show balances and transaction history so the family can understand wallet changes.

### Savings goals

A child can create, view, edit and remove their own goals, including their names and target amounts.
Each goal is a separate pot: money moved into it is no longer available in the wallet, and money moved back becomes available again.
A transfer in either direction cannot exceed its source balance; an invalid transfer changes neither balance.
A goal may hold more than its target, and the app indicates when the target is met.
When a child removes a goal, its remaining funds return to the available wallet in the same operation, with a visible record.
The parent can view the child's goals and progress.
A circular progress indicator was suggested as an idea for later design exploration, not as a mandatory layout.

### Loans and debt

After an in-person discussion, the parent can assign a loan to a child.
Assigning it deposits the principal into the child's available wallet at the same time and records a parent-entered interest rate as loan information.
There can be only one active loan per child.
There is no in-app loan request, offer, negotiation or acceptance flow in this MVP.

Display the child's debt as a negative amount alongside the wallet balance, separate from available funds.
The displayed amount is principal less recorded repayments and must clearly say that interest is not calculated yet.
Time-based interest is preferred for a later version, but interest-related UI is non-operating in the MVP: no interest accrual or clock runs.

Repayment is a distinct parent-initiated flow, not an ordinary withdrawal.
A positive partial or full repayment uses only available wallet funds, not funds directly from goal pots, and cannot exceed either the available balance or the remaining debt.
At zero debt, the loan is automatically marked paid off, its history remains visible and another loan can be assigned.

### Chores

The parent creates and marks a child's chores done.
Completion awards the specified fictional reward to the child's wallet; a zero-reward chore changes status without a wallet payment.
A child can view chores, but there is no child-ready signal or child-submission prerequisite; the family can discuss completion in person.
Chores are one-time, with no automatic recurrence; the parent can create or reestablish them.

If a chore was completed by mistake, the parent corrects the wallet separately and reestablishes the chore rather than using a dedicated reversal flow.
The no-negative-balance rule still applies to a manual correction; an insufficient-balance resolution has not been specified.

### Allowance and learning content

Provide an exploratory allowance UI only.
It does not save an operating schedule, run scheduling logic or make payments, and must not imply an automatic allowance is active.

Provide educational credit-card content using wording, pictures and diagrams, without a functioning card, credit account or credit spending flow.
Children can also explore the concepts of loans, savings goals and chores in the learning experience.
Exact lesson content and presentation remain to be designed.

## UX handoff for future design

This section gives a future designer the earlier low-fidelity UX work and the later confirmed product rules in one place.
The sketches are reference material, not approved visual design or a functioning prototype.
Their layout, sample names, amounts, dates, terms and navigation labels are illustrative.
Where the sketches or old flows conflict with the requirements above, **the confirmed requirements win**.
The earlier work was intentionally grayscale and did not establish a brand, color palette, typography or production design system.
A later design system for iPhone and iPad, covering tokens, components and content guidance, is archived at the repository root as `Eddie's Wallet.zip`; its own `README.md` is the entry point.

### Design context and screen inventory

The earlier review explored a family overview leading to an individual child's wallet, and a child wallet leading to loan and credit-card learning.
The parent and child use distinct signed-in identities, not a free role switch.
The parent manages associated children; each child sees only their own information.

| Surface | Design needs to convey | Status |
| --- | --- | --- |
| Sign-in and family | Parent email sign-in, parent-created child accounts, child username/password sign-in, and selection of an associated child | Agreed roles and actions; screen sequence and recovery mechanics are not specified |
| Parent child wallet | Available funds, activity, deposits, withdrawals, goal progress, loan assignment and repayment, chores, and exploratory allowance | Behaviors are agreed; placement and navigation remain design work |
| Child wallet | Available funds separately from negative loan debt, goals, chores, activity, and learning | Behaviors are agreed; placement and navigation remain design work |
| Goal detail | Goal name, target, saved amount, met state, internal transfers and removal | Child manages their own goal; parent can view progress |
| Loan detail | Parent-assigned principal and informational rate, principal-only remaining debt, repayments and paid-off history | Interest is not calculated; assignment and repayment are parent actions |
| Chores | Parent creation and completion, reward or zero reward, and completed status | No child-ready signal or automatic recurrence |
| Allowance and credit-card learning | An explicitly non-operating allowance element and educational card content | No active schedule, card, credit account or spending |
| Offline viewing | In-session cached content or a friendly offline screen for unvisited content | Offline submissions are deferred |

The earlier review requested that the iPad use the same home-screen concept as the phone, with the child's wallet balance and entry points to loan and credit-card learning, rather than a bullet-list split view.
Treat that as UX direction to explore across screen sizes, not as a finished layout or a restriction on which device a role can use.
A circular goal-progress indicator was also suggested for exploration, not mandated.

### Agreed journeys and states to design

1. **Entry and family:** The parent signs in, creates child accounts and selects an associated child for management.
   A child signs in separately, sees their own wallet and can reset their password through the parent.
   The detailed setup and recovery screens remain unspecified.
2. **Wallet and goals:** The parent adds fictional money.
   The child creates a goal and moves money into or out of its pot; the wallet and goal reflect the move.
   An over-source transfer leaves both balances unchanged, a met target is indicated even if savings exceed it, and removing a goal returns its funds to the wallet with a visible record.
3. **Withdrawal and loan:** An excessive parent withdrawal is rejected with an explanation and a suggestion to discuss a loan.
   After an in-person discussion, the parent assigns the loan, which credits the principal to the wallet and creates separate negative debt.
   The child can view loan information and educational material, but cannot request or assign a loan in the app.
4. **Repayment:** The parent opens a repayment flow distinct from withdrawal and pays from the available wallet, not directly from goal pots.
   Show that interest is not calculated, reject a repayment above either available funds or remaining debt, and show the paid-off state and retained history at zero.
   An ordinary withdrawal remains available while debt exists, subject to the wallet balance.
5. **Chores:** The parent creates and completes a one-time chore, with the reward added to the wallet when applicable.
   Show a completed status for a zero-reward chore without a payment; there is no child-ready step.
   A mistaken completion is handled through a separate parent balance correction and reestablishment of the chore, within the no-negative-balance rule.
6. **Learning and offline:** The child can explore loans and credit-card concepts and return to the wallet.
   Credit-card examples are educational only, and allowance and interest UI must not appear to run real scheduling, payments or accrual.
   Previously visited content remains viewable from the in-session cache while offline; unvisited content gets a friendly offline screen, with no promised offline submission.

Design the corresponding empty, success and error states without assuming unselected copy, layout, recovery mechanics or additional product rules.
The acceptance criteria below define the required outcomes, including the selected $10, $5 and $8 story.

### Earlier low-fidelity wireframes

The following text wireframes faithfully retain the earlier review's screen sequence and representative contents in a portable Markdown form.
They are **historical reference**, not a current clickable prototype, an approved final design, or a mandate to implement their exact controls.
The original review also supplied parent and child journey diagrams and an in-memory interactive demo; these text diagrams preserve their main screen relationships rather than the demo's interactive behavior.

**Important superseded examples:** P2-P4 and the child home show a saved or scheduled allowance; the confirmed MVP has an exploratory UI only, with no operating schedule.
The C2 example fee and C4 example credit spending are teaching illustrations, not a working fee, interest calculation, credit account or spending flow.
The old interactive demo's parent-funded goals and child chore submission/approval are also superseded by the confirmed child-managed goal transfers and parent-completed chores.
The sketches predate the agreed principal-only debt and repayment flows, so later design must add those rather than treat their absence as a product decision.

#### Parent iPhone reference

The historical flow was family overview to child wallet to allowance edit/review to a saved example, with cancel returning to the child wallet.
The saved schedule in that last step is superseded and must not be presented as operating in the MVP.

```text
P1  FAMILY OVERVIEW
+--------------------------+
| Parent account           |
| Family                   |
| Children                 |
| Alex             $24.00 >|
| Sam               $8.00 >|
| [Open Alex's wallet]     |
| Family  Activity Settings|
+--------------------------+

P2  CHILD WALLET
+--------------------------+
| < Family    Parent       |
| Alex's wallet            |
| Available: $24.00        |
| Allowance: $5.00/week *  |
| Next example: Friday *   |
| [Edit allowance] *       |
| Family  Activity Settings|
+--------------------------+

P3  EDIT AND REVIEW *
+--------------------------+
| < Alex       Parent      |
| Edit allowance           |
| Amount: $7.00            |
| Frequency: Weekly        |
| Effective: 1 May         |
| Review: $5 -> $7/week    |
| [Save example]  [Cancel] |
+--------------------------+

P4  SAVED EXAMPLE *
+--------------------------+
| < Family    Parent       |
| Alex's wallet            |
| Allowance updated        |
| Available: $24.00        |
| Current: $5.00/week      |
| Scheduled: $7/week       |
| from 1 May               |
+--------------------------+
* Historical schedule example, not operating MVP behavior.
```

#### Child iPhone reference

The historical child flow branches from the wallet to either a loan lesson and assigned-loan example or a credit-card lesson, with a path back to the wallet.
Parent assignment happens outside the child flow.

```text
C1  MY WALLET
+--------------------------+
| Child account       Alex |
| My wallet                |
| My fake money: $24.00    |
| Allowance: $7/week *     |
| [Explore a loan]         |
| [Explore a credit card]  |
| Wallet  Learn  Activity  |
+--------------------------+

C2  LOAN EXAMPLE *
+--------------------------+
| < My wallet    Learn     |
| How a loan works         |
| Borrowed: $10.00         |
| Example fee: $1.00       |
| Example total: $11.00    |
| [View assigned example]  |
| [Back]                   |
+--------------------------+

C3  ASSIGNED LOAN
+--------------------------+
| < My wallet    Learn     |
| My loan                  |
| Assigned by parent: $10  |
| Example loan information |
| No child request control |
| [Back to wallet]         |
+--------------------------+

C4  CARD EXAMPLE *
+--------------------------+
| < My wallet    Learn     |
| Credit card basics       |
| Example limit: $20.00    |
| Example spent: $6.00     |
| Remaining limit: $14.00  |
| $6.00 is owed back       |
| [Back]                   |
+--------------------------+
* Historical teaching or allowance examples, not functioning
  interest, fees, credit spending, or allowance scheduling.
```

#### iPad home references

These earlier larger-screen home sketches use the same starting concepts as the phone, rather than prescribing a separate navigation system.
Their values and the displayed allowance are examples; the current allowance remains UI-only.

```text
I1  PARENT FAMILY HOME
+----------------------------------+
| Parent account         Signed in |
| Family                           |
| Children                         |
| Alex                    $24.00 > |
| Sam                      $8.00 > |
| [Open Alex's wallet]             |
+----------------------------------+

I2  CHILD WALLET HOME
+----------------------------------+
| Child account               Alex |
| My wallet                        |
| My fake money: $24.00            |
| Allowance: $7.00/week *          |
| [Explore a loan]                 |
| [Explore a credit card]          |
+----------------------------------+
* Historical example, not an operating schedule.
```

The review's original static examples did not define screens for every later-confirmed journey.
The future designer should use the agreed journeys and states above to extend them, while keeping the historical sketches visibly distinct from current behavior.

### Illustrative extensions for the confirmed journeys

These additional text sketches translate the later decisions into design prompts; they were not part of the earlier wireframe review and are not approved layouts or finished UI.
Values are fictional examples, and the final arrangement, labels and transitions remain design work.

```text
CHILD WALLET: SEPARATE DEBT
+--------------------------------+
| My wallet                      |
| Available          $5.00       |
| Loan debt         -$6.00       |
| Interest not calculated yet    |
| [Goals] [Chores] [Learn]       |
+--------------------------------+

CHILD GOAL: INTERNAL TRANSFERS
+--------------------------------+
| My goal                        |
| Saved $5.00 of $10.00          |
| [Move into goal]               |
| [Move back to wallet]          |
| [Edit goal] [Remove goal]      |
+--------------------------------+
| Over-source: no balances move  |
| At target: show goal met       |
+--------------------------------+

PARENT LOAN: DISTINCT ACTIONS
+--------------------------------+
| Child wallet                   |
| Available          $5.00       |
| Loan debt         -$6.00       |
| Interest not calculated yet    |
| [Withdraw] [Repay loan]        |
| Repayment: [amount]            |
| Limited by wallet and debt     |
+--------------------------------+
| Paid off at zero; keep history |
+--------------------------------+

PARENT CHORES AND ALLOWANCE
+--------------------------------+
| Child's chores                 |
| Chore    Reward     Status     |
| [Mark done]                    |
| Zero reward: status only       |
| [Create or reestablish chore]  |
+--------------------------------+
| Allowance: explore only        |
| No schedule or payment runs    |
+--------------------------------+
```

Loan assignment is a separate parent action after an in-person discussion, and deposits principal while recording the informational rate.
If no loan is active, a future design can represent that state without implying an existing debt or allowing a second active loan.
Goal removal returns remaining funds to the wallet with a visible record; a mistaken chore completion is corrected manually under the wallet balance limit.

## Acceptance criteria for the future MVP

These describe observable behavior for the local simulator product, not tests performed for this document.

1. **Accounts and isolation:** A parent signs in with email and creates multiple synthetic child accounts.
   Each child signs in separately with a username and password, sees only their own information and cannot perform parent-only actions, including by bypassing the UI.
   The parent can view associated children's goal progress, and parent-assisted child password reset is available without assuming a particular mechanism.
2. **Connected learning story:** Starting from a zero available balance, the parent adds $10 and the child moves $5 into a goal.
   The wallet shows $5 available and the goal holds $5.
   The parent attempts an $8 withdrawal; it is rejected without changing either balance, with a suggestion to consider a loan.
   After an in-person discussion, the parent assigns a loan and its principal appears in the child's available wallet.
3. **Goal boundaries:** Transfers up to the source balance work in either direction, while a transfer above the source leaves both balances unchanged.
   A child can edit a goal, exceed its target and see it marked as met; removing it returns its remaining funds to the wallet with a visible record.
   The parent can see the progress, but another child cannot see that goal.
4. **Loans and repayment:** A loan records its rate as information and shows negative principal-only debt with an explicit interest-not-calculated label.
   A second active loan for the same child is not allowed.
   A positive partial repayment reduces available wallet funds and debt by the same amount; a repayment above either balance or debt is rejected without changing them.
   Exact full repayment is allowed, marks the loan paid off and retains its history; a new loan can then be assigned.
   An ordinary withdrawal remains possible while debt exists, subject to available funds.
5. **Chores:** A parent can complete a paid chore and see its reward added to the child's wallet without a child-ready signal.
   Completing a zero-reward chore changes its status without a payment.
   Chores do not recur automatically, and a mistaken completion can be addressed through a separate wallet correction and parent reestablishment, subject to the no-negative-balance rule.
6. **Non-operating features:** Interacting with allowance UI does not create an operating schedule or payment.
   Interest does not accrue as time passes, and credit-card material does not provide an operating account or spending functionality.
7. **Offline viewing:** Previously visited content remains viewable from the in-session local cache while offline, and unvisited content shows a friendly offline screen.
   No offline submission or synchronization behavior is promised.
8. **Fictional scope:** The two-simulator journey uses local services and synthetic, resettable data only, with no real-money integration or production deployment.

## Deferred work and unspecified details

- Automatic allowance scheduling and payments, offline submission, and recurring chores are deferred; none is implied by exploratory UI.
- The formula, timing, rounding and implementation of eventual time-based interest are not selected, and past loans are not assumed to receive retroactive interest.
- Parent-assisted password recovery is agreed, but its detailed implementation and other credential or data recovery are unspecified.
- Exact loan fields beyond the agreed principal and rate, detailed input rules, lesson content, accessibility and visual design details remain to be worked out without changing the agreed boundaries.
- A dedicated chore reversal and what happens when a manual correction exceeds available funds have not been specified.
- Physical-device support, remote connectivity, real child information, cloud infrastructure, legal and production distribution decisions are outside the current local MVP.

## Decision basis

This PRD follows the completed interview and its explicitly confirmed consolidated summary.
The earlier hosting, feature, market and UX investigations provide context, but examples such as parent-funded goals, child chore submissions, saved allowance schedules and in-app loan requests are superseded or were never agreed as MVP behavior.
